import Foundation
import HealthKit
import WatchKit

/// A glucose reading the watch got from HealthKit rather than from its own sensor link or the phone.
struct WatchHealthKitReading: Equatable {
    let date: Date
    let mgDl: Int
    /// `BloodGlucose.Direction` raw value ("Flat", "FortyFiveUp", ...), derived from the delta to the previous sample.
    let trend: String
    /// The previous sample's mg/dL, nil when there is no plausible previous sample. Unit-free on purpose: `WatchState`
    /// formats the delta with the unit current when the reading is shown, so a unit change can't leave a stale delta.
    let previousMgDl: Int?
    /// The HealthKit `uuid` of the sample, so a deletion of it in the Health app can drop the shown reading.
    let sampleUUID: UUID?
}

/// Fork layer (TRIO-113): a HealthKit glucose observer registered at process launch, so a background relaunch for
/// HealthKit delivery can show a reading while the watch's own sensor link is silent. It owns all the HealthKit
/// state; `WatchState` shows the reading it hands to `onReading` and `WatchReadingIngest.publishShown` publishes it.
@MainActor final class WatchHealthKitFallback {
    static let shared = WatchHealthKitFallback()

    /// Called on the main actor for every accepted reading, after it is in the history store.
    var onReading: ((WatchHealthKitReading) -> Void)?

    /// The HealthKit background-delivery watchdog allows 15 s; complete the observer callback well inside that.
    private static let fetchTimeoutSeconds: TimeInterval = 10.0

    private let launchContext = LaunchContext()

    private var store: HKHealthStore?
    private var glucoseObserverQuery: HKObserverQuery?
    private var hasInitializedSetupInProcess = false
    /// A deferred-path status check or authorization request has not completed yet.
    private var isAuthorizationRequestInFlight = false
    /// `enableBackgroundDelivery` succeeded in this process.
    private var hasEnabledBackgroundDeliveryInProcess = false
    /// The deferred foreground path retries a failed `enableBackgroundDelivery` once per process.
    private var hasRetriedBackgroundDeliveryInProcess = false

    private init() {}

    // MARK: - Registration at launch

    /// Registers the glucose `HKObserverQuery` and background delivery at process launch (including background
    /// relaunches), with no foreground gate. Never requests authorization: it registers only when already granted.
    func registerAtLaunchIfAuthorized(launchedInBackground: Bool) {
        launchContext.setLaunch(background: launchedInBackground)

        if WatchForkSwitch.healthKitFallback.isDisabled {
            WatchLogger.shared.log("event=healthkit_fallback_switch_off")
            return
        }

        let path = "launch"
        guard !hasInitializedSetupInProcess else {
            logRegistration(path: path, outcome: "skipped_duplicate")
            return
        }
        guard HKHealthStore.isHealthDataAvailable() else {
            logRegistration(path: path, outcome: "skipped_unavailable")
            return
        }
        guard let bgType = HKQuantityType.quantityType(forIdentifier: .bloodGlucose) else {
            logRegistration(path: path, outcome: "skipped_no_type")
            return
        }

        let store = HKHealthStore()
        store.getRequestStatusForAuthorization(toShare: [], read: Set([bgType])) { [weak self] status, error in
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    self?.handleAuthorizationStatus(status, error: error, store: store, sampleType: bgType, path: path)
                }
            }
        }
    }

    /// Foreground-gated counterpart of `registerAtLaunchIfAuthorized`, called 10 s after the app becomes active. Unlike
    /// the launch path it asks for the read grant when it was never decided, then registers in the same session. When
    /// setup already ran it only retries background delivery, once per process, if that has not succeeded yet.
    func requestAuthorizationIfNeededAndRegister() {
        let path = "deferred_foreground"
        if WatchForkSwitch.healthKitFallback.isDisabled {
            WatchLogger.shared.log("event=healthkit_fallback_switch_off path=\(path)")
            return
        }
        guard !hasInitializedSetupInProcess else {
            retryBackgroundDeliveryIfNeeded(path: path)
            return
        }
        guard HKHealthStore.isHealthDataAvailable() else {
            logRegistration(path: path, outcome: "skipped_unavailable")
            return
        }
        guard let bgType = HKQuantityType.quantityType(forIdentifier: .bloodGlucose) else {
            logRegistration(path: path, outcome: "skipped_no_type")
            return
        }

        guard !isAuthorizationRequestInFlight else {
            logRegistration(path: path, outcome: "skipped_in_flight")
            return
        }
        isAuthorizationRequestInFlight = true

        let store = HKHealthStore()
        store.getRequestStatusForAuthorization(toShare: [], read: Set([bgType])) { [weak self] status, error in
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    self?.handleAuthorizationStatus(
                        status,
                        error: error,
                        store: store,
                        sampleType: bgType,
                        path: path,
                        requestIfNeeded: true
                    )
                }
            }
        }
    }

    private func retryBackgroundDeliveryIfNeeded(path: String) {
        guard !hasEnabledBackgroundDeliveryInProcess, !hasRetriedBackgroundDeliveryInProcess else {
            logRegistration(path: path, outcome: "skipped_duplicate")
            return
        }
        guard let store, let bgType = HKQuantityType.quantityType(forIdentifier: .bloodGlucose) else {
            logRegistration(path: path, outcome: "skipped_no_store")
            return
        }
        hasRetriedBackgroundDeliveryInProcess = true
        logRegistration(path: path, outcome: "background_delivery_retry")
        enableBackgroundDelivery(store: store, sampleType: bgType, path: path)
    }

    /// Asks for the read grant (no write types), then registers whatever the user answered: a denied read is
    /// indistinguishable from no data, so the observer is harmless either way.
    private func requestAuthorization(store: HKHealthStore, sampleType: HKQuantityType, path: String) {
        logRegistration(path: path, outcome: "requesting_authorization")
        store.requestAuthorization(toShare: nil, read: Set([sampleType])) { [weak self] success, error in
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    guard let self else { return }
                    self.isAuthorizationRequestInFlight = false
                    if let error {
                        self.logRegistration(
                            path: path,
                            outcome: "authorization_request_failed",
                            detail: "error=\(error.localizedDescription)"
                        )
                        return
                    }
                    self.logRegistration(
                        path: path,
                        outcome: "authorization_request_completed",
                        detail: "success=\(success)"
                    )
                    self.finishObserverRegistration(store: store, sampleType: sampleType, path: path)
                }
            }
        }
    }

    private func handleAuthorizationStatus(
        _ status: HKAuthorizationRequestStatus,
        error: Error?,
        store: HKHealthStore,
        sampleType: HKQuantityType,
        path: String,
        requestIfNeeded: Bool = false
    ) {
        // Only the deferred path marks a request in flight; it stays marked while `requestAuthorization` runs
        var handsOverToRequest = false
        defer {
            if requestIfNeeded, !handsOverToRequest { isAuthorizationRequestInFlight = false }
        }
        guard !hasInitializedSetupInProcess else {
            logRegistration(path: path, outcome: "skipped_duplicate")
            return
        }
        if let error {
            logRegistration(
                path: path,
                outcome: "skipped_auth_status_unknown",
                detail: "error=\(error.localizedDescription)"
            )
            return
        }
        switch status {
        case .unnecessary:
            finishObserverRegistration(store: store, sampleType: sampleType, path: path)
        case .shouldRequest:
            if requestIfNeeded {
                // The status check may complete after the app left the foreground; the next activation retries
                guard WKApplication.shared().applicationState == .active else {
                    logRegistration(path: path, outcome: "skipped_not_foreground")
                    return
                }
                handsOverToRequest = true
                requestAuthorization(store: store, sampleType: sampleType, path: path)
            } else {
                logRegistration(path: path, outcome: "skipped_auth_not_determined")
            }
        case .unknown:
            logRegistration(path: path, outcome: "skipped_auth_status_unknown")
        @unknown default:
            logRegistration(
                path: path,
                outcome: "skipped_auth_status_unknown",
                detail: "request_status=\(status.rawValue)"
            )
        }
    }

    private func logRegistration(path: String, outcome: String, detail: String = "") {
        var line =
            "event=HK_REG path=\(path)"
                + " \(launchContext.fields())"
                + " outcome=\(outcome)"
                + " already_initialized=\(hasInitializedSetupInProcess)"
        if !detail.isEmpty {
            line += " \(detail)"
        }
        WatchLogger.shared.log(line)
    }

    private func finishObserverRegistration(store: HKHealthStore, sampleType: HKQuantityType, path: String) {
        guard !hasInitializedSetupInProcess else {
            logRegistration(path: path, outcome: "skipped_duplicate")
            return
        }
        setupGlucoseObserverQuery(store: store, sampleType: sampleType)
        enableBackgroundDelivery(store: store, sampleType: sampleType, path: path)
        logRegistration(
            path: path,
            outcome: "observer_installed",
            detail: "low_power_mode=\(ProcessInfo.processInfo.isLowPowerModeEnabled)"
        )
    }

    private func enableBackgroundDelivery(store: HKHealthStore, sampleType: HKQuantityType, path: String) {
        let launchContext = launchContext
        store.enableBackgroundDelivery(for: sampleType, frequency: .immediate) { [weak self] success, error in
            if error == nil, success {
                DispatchQueue.main.async {
                    MainActor.assumeIsolated { self?.hasEnabledBackgroundDeliveryInProcess = true }
                }
            }
            let outcome: String
            var detail = ""
            if let error {
                outcome = "failed"
                detail = "error=\(error.localizedDescription)"
                WatchLogger.shared.log(
                    "❌ hk_background_delivery_registration_failed error=\(error.localizedDescription)"
                )
            } else if success {
                outcome = "enabled"
                WatchLogger.shared.log(
                    "✅ hk_background_delivery_registered success=true low_power_mode=\(ProcessInfo.processInfo.isLowPowerModeEnabled)"
                )
            } else {
                outcome = "failed"
                WatchLogger.shared.log(
                    "⚠️ hk_background_delivery_registered success=false low_power_mode=\(ProcessInfo.processInfo.isLowPowerModeEnabled)"
                )
            }
            var line =
                "event=HK_REG phase=background_delivery path=\(path)"
                    + " \(launchContext.fields())"
                    + " outcome=\(outcome)"
            if !detail.isEmpty {
                line += " \(detail)"
            }
            WatchLogger.shared.log(line)
        }
    }

    // MARK: - Observer

    private func setupGlucoseObserverQuery(store: HKHealthStore, sampleType: HKQuantityType) {
        guard !hasInitializedSetupInProcess else { return }
        self.store = store
        let launchContext = launchContext
        let query = HKObserverQuery(sampleType: sampleType, predicate: nil) {
            @Sendable [weak self] _, completionHandler, error in
            let fireId = UUID()
            let enteredAtUptime = ProcessInfo.processInfo.systemUptime
            let launchContextFields = launchContext.fields()
            WatchLogger.shared.log(
                "event=HK_FIRE phase=entered fire_id=\(fireId) \(launchContextFields)"
            )
            let completionGate = HKObserverCompletionGate(
                fireId: fireId,
                enteredAtUptime: enteredAtUptime,
                launchContextFields: launchContextFields,
                timeoutSeconds: Self.fetchTimeoutSeconds,
                systemHandler: completionHandler
            )
            if let error {
                WatchLogger.shared.log("❌ hk_observer_error fire_id=\(fireId) error=\(error.localizedDescription)")
                completionGate.complete(outcome: "failed")
                return
            }
            // Flipping the switch back on takes effect at the next fire; off completes at once without fetching.
            if WatchForkSwitch.healthKitFallback.isDisabled {
                completionGate.complete(outcome: "skipped_switch_off")
                return
            }
            guard let self else {
                completionGate.complete(outcome: "skipped")
                return
            }
            Task { @MainActor in
                self.fetchLatestGlucose(fireId: fireId, completionGate: completionGate)
            }
        }
        hasInitializedSetupInProcess = true
        store.execute(query)
        glucoseObserverQuery = query
    }

    // MARK: - Fetch

    private func fetchLatestGlucose(fireId: UUID, completionGate: HKObserverCompletionGate) {
        guard let store,
              let bgType = HKQuantityType.quantityType(forIdentifier: .bloodGlucose)
        else {
            WatchLogger.shared.log("❌ hk_observer_guard_failed fire_id=\(fireId) reason=nil_store_or_type")
            completionGate.complete(outcome: "failed")
            return
        }

        let dataStore = TrioComplicationDataStore.shared
        let mgDlUnit = Self.mgDlUnit

        // Load the anchor; a decode failure falls back to nil, which bootstraps within the 24 h cap.
        var anchor: HKQueryAnchor?
        if let data = dataStore.hkGlucoseAnchor() {
            if let decoded = try? NSKeyedUnarchiver.unarchivedObject(ofClass: HKQueryAnchor.self, from: data) {
                anchor = decoded
            } else {
                WatchLogger.shared.log("⚠️ hk_anchor_decode_failed fire_id=\(fireId)")
            }
        } else {
            WatchLogger.shared.log("⚠️ hk_observer_nil_anchor fire_id=\(fireId)")
        }

        // Nil anchor: one anchored query bounded to 24 h by its predicate. With an anchor: no date cap. The same query
        // yields the samples and the anchor that covers them, so no sample can fall between processing and the anchor
        // (a separate "anchor at now" query would skip samples written, with a past startDate, in between).
        var predicate: NSPredicate?
        if anchor == nil {
            let twentyFourHoursAgo = Date().addingTimeInterval(-24 * 3600)
            predicate = HKQuery.predicateForSamples(
                withStart: twentyFourHoursAgo,
                end: nil,
                options: .strictStartDate
            )
        }
        let anchorWasNil = anchor == nil

        let query = HKAnchoredObjectQuery(
            type: bgType,
            predicate: predicate,
            anchor: anchor,
            limit: HKObjectQueryNoLimit,
            resultsHandler: { [weak self] _, samples, deletedObjects, newAnchor, error in
                let batch = Self.sampleBatch(samples as? [HKQuantitySample], mgDlUnit: mgDlUnit)
                let deletedUUIDs = (deletedObjects ?? []).map(\.uuid)
                let anchorData = newAnchor.flatMap {
                    try? NSKeyedArchiver.archivedData(withRootObject: $0, requiringSecureCoding: true)
                }
                Task { @MainActor in
                    guard let self else {
                        completionGate.complete(outcome: "skipped")
                        return
                    }
                    self.finishFetch(
                        fireId: fireId,
                        anchorWasNil: anchorWasNil,
                        batch: batch,
                        deletedUUIDs: deletedUUIDs,
                        newAnchor: anchorData,
                        error: error,
                        completionGate: completionGate
                    )
                }
            }
        )
        store.execute(query)
    }

    /// The part of a `HKQuantitySample` the processing needs, so only plain values cross to the main actor.
    private struct Sample {
        let date: Date
        let mgDl: Double
        let uuid: UUID
    }

    private nonisolated static func sampleBatch(_ samples: [HKQuantitySample]?, mgDlUnit: HKUnit) -> [Sample] {
        (samples ?? []).map { Sample(date: $0.startDate, mgDl: $0.quantity.doubleValue(for: mgDlUnit), uuid: $0.uuid) }
    }

    private nonisolated static var mgDlUnit: HKUnit {
        HKUnit.gramUnit(with: .milli).unitDivided(by: .literUnit(with: .deci))
    }

    /// Runs `process`, then persists `newAnchor` (when non-nil), and returns `process`'s outcome. The anchor is saved
    /// only after the samples it covers were processed, so a failure before this point re-reads them next fire.
    nonisolated static func processBatchThenPersistAnchor(
        newAnchor: Data?,
        process: () -> String,
        persist: (Data) -> Void
    ) -> String {
        let outcome = process()
        if let newAnchor {
            persist(newAnchor)
        }
        return outcome
    }

    /// Shared post-fetch processing for the bootstrap (nil anchor, 24 h predicate) and incremental
    /// `HKAnchoredObjectQuery`. Completes the gate exactly once on every path.
    private func finishFetch(
        fireId: UUID,
        anchorWasNil: Bool,
        batch: [Sample],
        deletedUUIDs: [UUID],
        newAnchor: Data?,
        error: Error?,
        completionGate: HKObserverCompletionGate
    ) {
        if let error {
            WatchLogger.shared.log("❌ hk_observer_query_error fire_id=\(fireId) error=\(error.localizedDescription)")
            completionGate.complete(outcome: "failed")
            return
        }

        // Stable batch events: `hk_sample_query_batch` (first fetch, nil anchor; kept although it is now an anchored
        // query) vs `hk_anchored_query_batch` (incremental), split so Better Stack filters are not misleading.
        let batchEventName = anchorWasNil ? "hk_sample_query_batch" : "hk_anchored_query_batch"
        WatchLogger.shared.log(
            "event=\(batchEventName) fire_id=\(fireId) anchor_was_nil=\(anchorWasNil) samples_count=\(batch.count)"
        )
        WatchResidentTelemetry.emitSample(checkpoint: "hk_batch", activationSequence: nil)

        let outcome = Self.processBatchThenPersistAnchor(
            newAnchor: newAnchor,
            process: {
                // deletions first, so a deleted sample can neither be shown nor seed a delta for this batch's samples
                applyDeletions(fireId: fireId, deletedUUIDs: deletedUUIDs)
                let live = batch.filter { !deletedUUIDs.contains($0.uuid) }
                return applyBatch(fireId: fireId, anchorWasNil: anchorWasNil, batch: live)
            },
            persist: { TrioComplicationDataStore.shared.saveHKGlucoseAnchor($0) }
        )
        completionGate.complete(outcome: outcome)
    }

    /// Drops the shown HealthKit reading and the stored last-received pair when their sample was deleted in HealthKit.
    /// History is left as is: `WatchGlucoseHistoryStore` has no removal API.
    private func applyDeletions(fireId: UUID, deletedUUIDs: [UUID]) {
        guard !deletedUUIDs.isEmpty else { return }
        let matchedShown = deletedUUIDs.contains { WatchState.shared.removeHealthKitReading(sampleUUID: $0) }
        let dataStore = TrioComplicationDataStore.shared
        // A deleted stored sample must neither seed a delta nor make a same-batch replacement with an earlier timestamp
        // look like old backfill. With no persisted uuid (e.g. first run after upgrade) a deletion does not reset the pair.
        if let storedUUID = dataStore.hkLastReceivedGlucoseSampleUUID(), deletedUUIDs.contains(storedUUID) {
            dataStore.setHKLastReceivedGlucoseEpoch(0)
            dataStore.setHKLastReceivedGlucoseValueMgDl(0)
            dataStore.setHKLastReceivedGlucoseSampleUUID(nil)
        }
        WatchLogger.shared.log(
            "event=hk_observer_deleted fire_id=\(fireId) deleted_count=\(deletedUUIDs.count) matched_shown=\(matchedShown)"
        )
    }

    enum LatestSampleDecision: Equatable {
        /// Newer than the stored last-received sample, or a same-epoch correction: derive, store and show it.
        case process
        /// Same epoch and same value as the stored sample: a re-fire.
        case duplicate
        /// Older than the stored sample (HealthKit backfill delivered out of order): history only.
        case olderBackfill
    }

    nonisolated static func decideLatest(
        latestEpoch: TimeInterval,
        latestMgDl: Double,
        storedEpoch: TimeInterval,
        storedMgDl: Double
    ) -> LatestSampleDecision {
        if latestEpoch < storedEpoch { return .olderBackfill }
        if latestEpoch == storedEpoch, Int(latestMgDl.rounded()) == Int(storedMgDl.rounded()) { return .duplicate }
        return .process
    }

    /// Picks the newest sample, derives delta/trend, updates history and hands the reading to `onReading`. Returns the
    /// observer outcome ("fetched" or "skipped").
    private func applyBatch(fireId: UUID, anchorWasNil: Bool, batch: [Sample]) -> String {
        let dataStore = TrioComplicationDataStore.shared
        let sortedByDate = batch.sorted { $0.date > $1.date }
        guard let latest = sortedByDate.first else {
            WatchLogger.shared.log("⚠️ hk_observer_no_new_samples fire_id=\(fireId)")
            return "skipped"
        }

        let latestEpoch = latest.date.timeIntervalSince1970
        let latestMgDl = latest.mgDl

        // Skip only a true duplicate (same epoch AND same value). A same-epoch correction (different value) must
        // still be processed, not dropped. Keeps the idempotency guard for the common re-fire of the newest sample.
        let storedEpoch = dataStore.hkLastReceivedGlucoseEpoch()
        switch Self.decideLatest(
            latestEpoch: latestEpoch,
            latestMgDl: latestMgDl,
            storedEpoch: storedEpoch,
            storedMgDl: dataStore.hkLastReceivedGlucoseValueMgDl()
        ) {
        case .duplicate:
            WatchLogger.shared.log("⚠️ hk_observer_skipped_known_epoch fire_id=\(fireId) epoch=\(Int(latestEpoch))")
            return "skipped"
        case .olderBackfill:
            // History only: no reading, delta or trend, and the stored pair never moves backwards.
            WatchGlucoseHistoryStore.shared.insert(
                StoredGlucoseReading(
                    epochSeconds: Int(latestEpoch),
                    glucoseMgDl: Int(latestMgDl.rounded()),
                    identity: nil,
                    source: "hk"
                )
            )
            WatchLogger.shared.log(
                "⚠️ hk_observer_backfill_older fire_id=\(fireId) epoch=\(Int(latestEpoch)) stored_epoch=\(Int(storedEpoch))"
            )
            return "skipped"
        case .process:
            break
        }

        var previousMgDl: Double?
        var previousEpoch: TimeInterval?
        if sortedByDate.count >= 2 {
            let prev = sortedByDate[1]
            previousMgDl = prev.mgDl
            previousEpoch = prev.date.timeIntervalSince1970
        } else {
            if storedEpoch > 0 {
                previousEpoch = storedEpoch
                previousMgDl = dataStore.hkLastReceivedGlucoseValueMgDl()
            }
        }

        let timeDelta = previousEpoch.map { latestEpoch - $0 } ?? 0
        let plausibilityOK = timeDelta > 0 && timeDelta < 15 * 60

        let hkMgDl = Int(latestMgDl.rounded()) // canonical integer mg/dL (HealthKit delivers integer-valued Double)
        var previousForDelta: Int?
        var deltaString = "--"
        var trendString = ""
        var trendDerived = false

        if let prev = previousMgDl, plausibilityOK {
            let deltaInt = Int((latestMgDl - prev).rounded())
            previousForDelta = Int(prev.rounded())
            // Log only; the shown delta is formatted by `WatchState` in the unit current at display time.
            deltaString = Self.displayDeltaString(
                previousMgDl: Int(prev.rounded()),
                currentMgDl: hkMgDl,
                isMmol: WatchState.shared.glucoseRange.isMmol
            )
            trendString = Self.trendString(fromDeltaMgDl: deltaInt)
            trendDerived = true
        }

        dataStore.setHKLastReceivedGlucoseEpoch(latestEpoch)
        dataStore.setHKLastReceivedGlucoseValueMgDl(latestMgDl)
        dataStore.setHKLastReceivedGlucoseSampleUUID(latest.uuid)

        let readingDate = latest.date
        let syncLag = Int(Date().timeIntervalSince(readingDate))

        // Stable tokens for validation / Better Stack: batch lines use `hk_sample_query_batch` | `hk_anchored_query_batch`
        // above; `query_type` uses `sampleQuery_bootstrap` | `anchoredQuery`. Do not rename casually.
        let queryLabel = anchorWasNil ? "sampleQuery_bootstrap" : "anchoredQuery"
        WatchLogger.shared.log(
            "🏥 hk_observer_fired fire_id=\(fireId) reading_epoch=\(Int(readingDate.timeIntervalSince1970)) sync_lag=\(syncLag) glucose=\(hkMgDl) delta=\(deltaString) trend=\(trendString) trend_derived=\(trendDerived) samples_in_batch=\(sortedByDate.count) query_type=\(queryLabel)"
        )

        // History first so the chart refresh includes the reading; WatchState shows it and publishes the complication.
        WatchGlucoseHistoryStore.shared.insert(
            StoredGlucoseReading(
                epochSeconds: Int(readingDate.timeIntervalSince1970),
                glucoseMgDl: hkMgDl,
                identity: nil,
                source: "hk"
            )
        )
        onReading?(WatchHealthKitReading(date: readingDate, mgDl: hkMgDl, trend: trendString, previousMgDl: previousForDelta, sampleUUID: latest.uuid))
        return "fetched"
    }

    // MARK: - Trend and delta

    /// Same integer threshold semantics as `BloodGlucose.Direction.init(trend:)` (raw direction strings).
    nonisolated static func trendString(fromDeltaMgDl delta: Int) -> String {
        switch delta {
        case ...(-30): return "DoubleDown"
        case -29 ... (-20): return "SingleDown"
        case -19 ... (-10): return "FortyFiveDown"
        case -9 ..< 10: return "Flat"
        case 10 ..< 20: return "FortyFiveUp"
        case 20 ..< 30: return "SingleUp"
        default: return "DoubleUp"
        }
    }

    /// The phone's delta text: mg/dL as a signed integer; mmol/L as the difference of the two values each rounded to
    /// one decimal (not a rounded difference), so watch and phone can't disagree on a half-boundary.
    nonisolated static func displayDeltaString(previousMgDl prev: Int, currentMgDl curr: Int, isMmol: Bool) -> String {
        guard isMmol else { return String(format: "%+d", curr - prev) }
        let exchangeRate: Decimal = 0.0555
        func mmolRounded(_ mgDl: Int) -> Decimal {
            var product = Decimal(mgDl) * exchangeRate
            var rounded = Decimal()
            NSDecimalRound(&rounded, &product, 1, .plain)
            return rounded
        }
        return String(format: "%+.1f", NSDecimalNumber(decimal: mmolRounded(curr) - mmolRounded(prev)).doubleValue)
    }
}

// MARK: - Launch context

/// Launch-context telemetry fields for HK_REG / HK_FIRE lines (TRIO-113). Read from the observer's background queue,
/// so it is lock-protected rather than main-actor state.
private final class LaunchContext: @unchecked Sendable {
    private let lock = NSLock()
    private let launchUptime = ProcessInfo.processInfo.systemUptime
    private var context = "unknown"

    func setLaunch(background: Bool) {
        lock.lock()
        defer { lock.unlock() }
        context = background ? "background" : "foreground"
    }

    func fields() -> String {
        lock.lock()
        let context = context
        lock.unlock()
        let secondsSinceLaunch = Int(ProcessInfo.processInfo.systemUptime - launchUptime)
        return "launch_context=\(context) seconds_since_launch=\(secondsSinceLaunch)"
    }
}

// MARK: - Completion gate

/// TRIO-113: calls the `HKObserverQuery` completion handler exactly once per delivery (watchdog-safe): on the fetch's
/// outcome, or on the timeout, whichever comes first.
private final class HKObserverCompletionGate: @unchecked Sendable {
    private static let timeoutQueue = DispatchQueue(label: "com.trio.hk-observer-completion-gate-timeout")

    private let lock = NSLock()
    private var didComplete = false
    private let fireId: UUID
    private let enteredAtUptime: TimeInterval
    private let launchContextFields: String
    private let systemHandler: () -> Void
    private var timeoutWorkItem: DispatchWorkItem?

    init(
        fireId: UUID,
        enteredAtUptime: TimeInterval,
        launchContextFields: String,
        timeoutSeconds: TimeInterval,
        systemHandler: @escaping () -> Void
    ) {
        self.fireId = fireId
        self.enteredAtUptime = enteredAtUptime
        self.launchContextFields = launchContextFields
        self.systemHandler = systemHandler

        let work = DispatchWorkItem { [weak self] in
            self?.complete(outcome: "timeout")
        }
        timeoutWorkItem = work
        Self.timeoutQueue.asyncAfter(deadline: .now() + timeoutSeconds, execute: work)
    }

    func complete(outcome: String) {
        lock.lock()
        defer { lock.unlock() }
        guard !didComplete else { return }
        didComplete = true
        timeoutWorkItem?.cancel()
        timeoutWorkItem = nil

        let elapsedMs = Int((ProcessInfo.processInfo.systemUptime - enteredAtUptime) * 1000)
        WatchLogger.shared.log(
            "event=HK_FIRE phase=completion fire_id=\(fireId)"
                + " \(launchContextFields)"
                + " elapsed_ms=\(elapsedMs) outcome=\(outcome)"
        )
        systemHandler()
    }
}
