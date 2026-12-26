import Foundation
import G7SensorKit
import LoopKit

/// The one seam between the watch's own sensor link (upstream's `WatchCGMHost`) and the fork's reading layers: the
/// 24 h history and the complication data store. A reading the watch's sensor delivers is written to the history first,
/// then the complication gets the snapshot of what WatchState shows.
@MainActor enum WatchReadingIngest {
    // Test seams; production uses the shared instances.
    static var dataStore: TrioComplicationDataStore = .shared
    static var historyStore: WatchGlucoseHistoryStore = .shared
    static var colorComputer: WatchGlucoseColorComputer = .shared
    static var glucoseRange: () -> WatchGlucoseRange = { WatchState.shared.glucoseRange }

    /// Identity of the direct readings recorded, by whole-second epoch, newest 50 kept; the snapshot of a shown direct reading carries it.
    private static var ownIdentities: [Int: G7ReadingIdentity] = [:]

    private static var loggedIngestSkip = false

    /// The fork's ingest layer is off: the history and the complication snapshot stay as they are. Logged once per process.
    private static var ingestIsOff: Bool {
        guard WatchForkSwitch.ingest.isDisabled else { return false }
        if !loggedIngestSkip {
            loggedIngestSkip = true
            WatchLogger.shared.info(.data, "Fork ingest switch is off: history and complication publishing skipped")
        }
        return true
    }

    /// The sensor's name for the telemetry lines, as the host's manager has it.
    static func noteSensorContext() {
        WatchTelemetryRing.shared.setSensorName((WatchCGMHost.shared.cgmManager as? G7CGMManager)?.sensorName ?? "nil")
    }

    /// Step 1 for a batch from the watch's own sensor, before `WatchState.applyOwnReadings`: every sample goes into the
    /// 24 h history, backfill included.
    static func recordOwnHistory(_ samples: [NewGlucoseSample]) {
        noteSensorContext()
        if ingestIsOff { return }
        let fresh = samples.filter { !$0.wasUserEntered }.sorted { $0.date < $1.date }
        if fresh.isEmpty { return }

        // the phone's current units, thresholds and scheme
        colorComputer.apply(range: glucoseRange())

        for sample in fresh {
            if let identity = G7ReadingIdentity(syncIdentifier: sample.syncIdentifier) {
                ownIdentities[Int(sample.date.timeIntervalSince1970)] = identity
            }
        }
        for key in ownIdentities.keys.sorted().dropLast(50) {
            ownIdentities.removeValue(forKey: key)
        }

        historyStore.insert(fresh.map { sample in
            StoredGlucoseReading(
                epochSeconds: Int(sample.date.timeIntervalSince1970),
                glucoseMgDl: Int(sample.quantity.doubleValue(for: .milligramsPerDeciliter)),
                identity: G7ReadingIdentity(syncIdentifier: sample.syncIdentifier),
                source: "ble"
            )
        })
    }

    /// The one writer of the complication data store's snapshot: it saves what WatchState SHOWS (the reading, its source,
    /// text, trend, delta and color), so the app and the complication agree by construction. Called wherever WatchState
    /// saves its own complication store, and after the direct reading is applied.
    static func publishShown(watchState: WatchState = .shared) {
        if ingestIsOff { return }
        guard let shown = watchState.shownReading,
              watchState.currentGlucose != "--", !watchState.currentGlucose.isEmpty
        else { return }

        let isOwn = watchState.shownSource == .own
        let source: TrioComplicationDataSource
        switch watchState.shownSource {
        case .own: source = .g7DirectBLE
        case .phone: source = .watchConnectivity
        case .healthKit: source = .healthKit
        }
        let range = watchState.glucoseRange
        colorComputer.apply(range: range)
        let mg = mgdl(fromDisplay: shown.glucose, isMmol: range.isMmol)
        let readingSecond = Int(shown.date.timeIntervalSince1970)
        let trend = watchState.trend ?? ""
        let delta = watchState.delta ?? "--"

        // the stored snapshot already is this: nothing to save
        let current = dataStore.latestSnapshot()
        if let current,
           Int(current.readingDate.timeIntervalSince1970) == readingSecond,
           current.source == source,
           current.glucose == watchState.currentGlucose,
           current.trend == trend,
           current.delta == delta
        {
            return
        }

        let snapshot = TrioComplicationSnapshot(
            glucose: watchState.currentGlucose,
            trend: trend,
            delta: delta,
            readingDate: shown.date,
            date: Date(),
            state: nil,
            glucoseColor: colorComputer.bubbleColorHex(for: mg),
            source: source,
            identity: isOwn ? ownIdentities[readingSecond] : nil,
            chartGlucoseColor: colorComputer.chartColorHex(for: mg)
        )
        // the store's `shouldUpdate` arbitrates; a change of source is never throttled away
        let sourceChanged = current?.source != source
        // WatchState itself decided to show the phone or HealthKit reading, so it is authoritative over the store's BLE-over-phone preference in the ±1 s window
        dataStore.save(snapshot, triggerReload: true, minInterval: sourceChanged ? 0 : 5, authoritative: !isOwn)
    }

    /// mg/dL for a value in the unit a phone payload carried; one place so history and snapshot cannot disagree.
    nonisolated static func mgdl(fromDisplay glucose: Double, isMmol: Bool) -> Int {
        isMmol ? Int((glucose * WatchComplicationDefaults.mgdlPerMmol).rounded()) : Int(glucose.rounded())
    }

    /// The phone's readings ("wc") into the 24 h history. Called once, where WatchState adopts them. `isMmol` is the unit
    /// of the payload the readings came in, not of whatever range the watch held before.
    static func recordPhoneHistory(_ readings: [(date: Date, glucose: Double)], isMmol: Bool) {
        if ingestIsOff { return }
        let sorted = readings.sorted { $0.date < $1.date }
        if sorted.isEmpty { return }

        colorComputer.apply(range: glucoseRange())

        // the history dedupes against BLE entries by its identity rule; never overwrite here
        historyStore.insert(sorted.map {
            StoredGlucoseReading(
                epochSeconds: Int($0.date.timeIntervalSince1970),
                glucoseMgDl: mgdl(fromDisplay: $0.glucose, isMmol: isMmol),
                identity: nil,
                source: "wc"
            )
        })
    }

    /// Called once at launch: the data store's log lines go to the watch log, and its snapshots carry the 2 h sparkline
    /// series from the history.
    static func connectStore() {
        TrioComplicationDataStore.setLogForwarder { WatchLogger.shared.info(.data, $0) }
        dataStore.recentReadingsProvider = { WatchGlucoseHistoryStore.shared.recentReadingsCompact() }
        // the store cannot see the slot settings' type everywhere; hand it the same string the Bobble's provider computes
        dataStore.bobbleSettingsKeyProvider = {
            (ComplicationStore.load()?.slotSettings ?? ComplicationSlotSettings())
                .bobbleContentKey(GlucoseBobbleComplicationSettings.load() ?? GlucoseBobbleComplicationSettings())
        }
        dataStore.bobbleLastLoopDateProvider = {
            ComplicationStore.load()?.bobbleKeyLoopDate(GlucoseBobbleComplicationSettings.load() ?? GlucoseBobbleComplicationSettings())
        }
    }

    /// The old fork build's passive G7 listener is gone and upstream's `WatchCGMHost` owns the sensor, so the
    /// listener's watch-side identity and counters are dropped. The 24 h history file is kept (it still decodes), and a
    /// cached reading is never shown as fresh because freshness is judged against the reading's own timestamp.
    /// The fork's loop date in the App Group is dropped too (nothing reads it any more; the loop date comes from the saved
    /// complication state). The Bobble's own settings stay, so an upgrade keeps them. Idempotent and cheap; called at every launch.
    static func clearLegacyState(
        defaults: UserDefaults = .standard,
        sharedDefaults: UserDefaults? = GlucoseComplicationSnapshot.sharedDefaults
    ) {
        let legacyPrefix = "G7WatchAdapter."
        let legacyKeys = [
            "g7ActiveSensorName",
            "g7ActivationEpoch",
            "g7_active_sensor_name",
            "g7_activation_epoch",
            "G7DirectBLEObserver.sensorName"
        ]
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix(legacyPrefix) {
            defaults.removeObject(forKey: key)
        }
        for key in legacyKeys {
            defaults.removeObject(forKey: key)
        }
        sharedDefaults?.removeObject(forKey: GlucoseComplicationSnapshot.lastLoopDateKey)
        removeLegacyLogFiles()
    }

    /// `Documents/logs/watch_log_*.txt` came from the old file logger; the queued-file ring replaced it and nothing
    /// writes those names any more (`watch_log_daily.txt` included), so every match is a leftover. Once per launch.
    private static var removedLegacyLogFiles = false

    @discardableResult
    static func removeLegacyLogFiles(fileManager: FileManager = .default, logsDirectory: URL? = nil) -> (files: Int, bytes: UInt64) {
        if logsDirectory == nil {
            guard !removedLegacyLogFiles else { return (0, 0) }
            removedLegacyLogFiles = true
        }
        guard let directory = logsDirectory
            ?? fileManager.urls(for: .documentDirectory, in: .userDomainMask).first?.appendingPathComponent("logs", isDirectory: true),
            let urls = try? fileManager.contentsOfDirectory(at: directory, includingPropertiesForKeys: [.fileSizeKey])
        else { return (0, 0) }
        var files = 0
        var bytes: UInt64 = 0
        for url in urls where url.lastPathComponent.hasPrefix("watch_log_") && url.lastPathComponent.hasSuffix(".txt") {
            let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
            do {
                try fileManager.removeItem(at: url)
                files += 1
                bytes += UInt64(size)
            } catch {
                WatchLogger.shared.warning(.data, "event=legacy_log_delete_failed file=\(url.lastPathComponent) error=\(error.localizedDescription)")
            }
        }
        if files > 0 {
            WatchLogger.shared.info(.data, "event=legacy_watch_logs_removed files=\(files) bytes=\(bytes)")
        }
        return (files, bytes)
    }
}
