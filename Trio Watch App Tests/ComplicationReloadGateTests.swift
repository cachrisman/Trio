import Foundation
import Testing
@testable import Trio

@Suite("Complication reload gates", .serialized) @MainActor final class ComplicationReloadGateTests {
    // MARK: - Harnesses

    /// Isolated store with a manual clock, a captured scheduler and a counting reload sink.
    private final class TrailingHarness {
        let store: TrioComplicationDataStore
        var clock = Date()
        var reloads = 0
        var scheduled: [(delay: TimeInterval, work: DispatchWorkItem)] = []
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        /// TRIO-120: isolated app-group defaults (nil for the TRIO-118 tests), and captured store logs.
        let defaults: UserDefaults?
        private let suiteName: String?
        var logs: [String] = []
        var bobbleKindReloads = 0

        init(isolatedDefaults: Bool = false) {
            let dir = self.dir
            let suiteName = isolatedDefaults ? "trio120-\(UUID().uuidString)" : nil
            let defaults = suiteName.flatMap { UserDefaults(suiteName: $0) }
            self.suiteName = suiteName
            self.defaults = defaults
            TrioComplicationDataStore.lastValidTimestamp = nil
            store = TrioComplicationDataStore(
                sharedContainerURLProvider: { dir },
                appGroupDefaultsProvider: { defaults }
            )
            store.nowProvider = { [unowned self] in clock }
            store.reloadSink = { [unowned self] in reloads += 1 }
            store.kindReloadSink = { [unowned self] _ in bobbleKindReloads += 1 }
            store.scheduleDelayedWork = { [unowned self] delay, work in scheduled.append((delay, work)) }
            // Never ask WidgetKit in tests: the installed set is unknown until a test says otherwise.
            store.installedKindsSource = { $0(nil) }
            TrioComplicationDataStore.setLogForwarder { [weak self] in self?.logs.append($0) }
        }

        deinit {
            TrioComplicationDataStore.setLogForwarder(nil)
            try? FileManager.default.removeItem(at: dir)
            if let suiteName { UserDefaults().removePersistentDomain(forName: suiteName) }
        }

        static let bobbleKind = TrioComplicationDataStore.glucoseBobbleComplicationKind

        func setInstalled(_ kinds: Set<String>?) {
            store.installedKindsSource = { $0(kinds) }
            store.refreshInstalledKinds()
        }

        /// Seeds the persisted requested generation (the reload sink replaces the code that bumps it).
        func setRequestedGeneration(_ generation: Int) {
            defaults?.set(generation, forKey: "TrioComplication_reloadGeneration")
        }

        func skipLogs(caller: String) -> [String] {
            logs.filter { $0.contains("event=complication_reload_skipped") && $0.contains("caller=\(caller)") }
        }

        func snapshot(
            glucose: String, age: TimeInterval, source: TrioComplicationDataSource = .g7DirectBLE,
            glucoseColor: String? = nil, chart: String? = nil, recent: [[Int]]? = nil, identity: G7ReadingIdentity? = nil
        ) -> TrioComplicationSnapshot {
            let d = Date().addingTimeInterval(-age)
            return TrioComplicationSnapshot(
                glucose: glucose, trend: "Flat", delta: "+1", readingDate: d, date: d,
                state: nil, glucoseColor: glucoseColor, source: source, identity: identity,
                recentReadings: recent, chartGlucoseColor: chart
            )
        }

        /// Saves a reading `age` seconds before real now (the future-skew guard uses the real clock).
        func save(glucose: String, age: TimeInterval) {
            let d = Date().addingTimeInterval(-age)
            store.save(
                TrioComplicationSnapshot(
                    glucose: glucose, trend: "Flat", delta: "+1", readingDate: d, date: d,
                    state: nil, glucoseColor: nil, source: .g7DirectBLE, identity: nil
                )
            )
        }

        /// Runs every pending (non-cancelled) delayed item, as the interval expiring would.
        func runScheduled() {
            let items = scheduled
            scheduled.removeAll()
            items.forEach { $0.work.perform() }
        }
    }

    /// Store with the Bobble installed, an injected newest snapshot and a fixed clock.
    private final class OpenHarness {
        let h = TrailingHarness(isolatedDefaults: true)
        var current: TrioComplicationSnapshot
        let t0 = Date(timeIntervalSince1970: 1_700_000_000)

        init() {
            current = h.snapshot(glucose: "100", age: 600)
            h.clock = t0
            h.setInstalled([TrailingHarness.bobbleKind])
            h.store.gateSnapshotOverride = { [unowned self] in current }
        }

        var epoch: Int { Int(current.readingDate.timeIntervalSince1970) }

        /// A provider run that rendered `rendered` (default: the store's current snapshot), recording its content key.
        func providerRun(
            _ kind: String, at offset: TimeInterval, epoch: Int? = nil, rendered: TrioComplicationSnapshot? = nil
        ) -> TrioComplicationDataStore.ProviderRunInfo {
            let snapshot = rendered ?? current
            return h.store.recordProviderRun(
                kind: kind, readingEpoch: epoch ?? Int(snapshot.readingDate.timeIntervalSince1970),
                renderedContentKey: h.store.contentKey(forKind: kind, snapshot: snapshot),
                now: t0.addingTimeInterval(offset)
            )
        }

        /// Same reading date, different glucose: the content key changes but the epoch does not.
        func sameReadingNewGlucose(_ glucose: String) -> TrioComplicationSnapshot {
            TrioComplicationSnapshot(
                glucose: glucose, trend: current.trend, delta: current.delta, readingDate: current.readingDate,
                date: current.date, state: nil, glucoseColor: nil, source: .g7DirectBLE, identity: nil
            )
        }

        func lines(_ event: String) -> [String] { h.logs.filter { $0.contains("event=\(event)") } }
    }

    // MARK: - TRIO-118: trailing reload after a debounced save

    @Test("TRIO-118 AC-1: save debounced after an earlier reload -> exactly one trailing reload at expiry")
    func testTrailingReloadAfterCoalescedReload() throws {
        let h = TrailingHarness()
        h.save(glucose: "100", age: 300) // not debounced (lastReload distantPast) -> reload 1
        #expect(h.reloads == 1)
        #expect(h.scheduled.isEmpty)
        h.clock.addTimeInterval(2)
        h.save(glucose: "110", age: 10) // newer reading within 30s -> debounced
        #expect(h.reloads == 1)
        #expect(h.scheduled.count == 1)
        #expect(abs(h.scheduled[0].delay - 28.5) < 0.01) // 30 - 2 + 0.5 margin
        h.clock.addTimeInterval(28.5)
        h.runScheduled()
        #expect(h.reloads == 2)
        #expect(h.scheduled.isEmpty)
    }

    @Test("TRIO-118 AC-1: a force reload just before the save does not cover it -> trailing reload still fires")
    func testTrailingReloadAfterForceReloadBeforeSave() throws {
        let h = TrailingHarness()
        h.save(glucose: "100", age: 300)
        #expect(h.reloads == 1)
        h.clock.addTimeInterval(1)
        h.store.forceReload(scheduleRetry: false) // fires before the newer snapshot exists
        #expect(h.reloads == 2)
        h.clock.addTimeInterval(1)
        h.save(glucose: "110", age: 10)
        #expect(h.reloads == 2) // debounced
        #expect(h.scheduled.count == 1)
        h.clock.addTimeInterval(29)
        h.runScheduled()
        #expect(h.reloads == 3)
    }

    @Test("TRIO-118 AC-2: two debounced saves inside the window -> still exactly one trailing reload")
    func testTrailingReloadAtMostOnePending() throws {
        let h = TrailingHarness()
        h.save(glucose: "100", age: 300)
        h.clock.addTimeInterval(2)
        h.save(glucose: "110", age: 20)
        h.clock.addTimeInterval(2)
        h.save(glucose: "120", age: 5)
        #expect(h.reloads == 1)
        #expect(h.scheduled.count == 1)
        h.clock.addTimeInterval(30)
        h.runScheduled()
        #expect(h.reloads == 2)
        #expect(h.scheduled.isEmpty)
    }

    @Test("TRIO-118 AC-2: a reload that fires after the newest save absorbs the pending trailing reload")
    func testTrailingReloadAbsorbedByLaterReload() throws {
        let h = TrailingHarness()
        h.save(glucose: "100", age: 300)
        h.clock.addTimeInterval(2)
        h.save(glucose: "110", age: 10)
        #expect(h.scheduled.count == 1)
        h.clock.addTimeInterval(1)
        h.store.forceReload(scheduleRetry: false) // after the newest save -> covers it
        #expect(h.reloads == 2)
        h.clock.addTimeInterval(40)
        h.runScheduled() // cancelled item: perform() is a no-op
        #expect(h.reloads == 2)
    }

    @Test("TRIO-118: no trailing reload when the save's reload was not debounced")
    func testNoTrailingReloadWhenNotDebounced() throws {
        let h = TrailingHarness()
        h.save(glucose: "100", age: 300)
        h.clock.addTimeInterval(31)
        h.save(glucose: "110", age: 10)
        #expect(h.reloads == 2)
        #expect(h.scheduled.isEmpty)
    }

    // MARK: - TRIO-120: reload only when the face content changes

    @Test("TRIO-120 AC-1: a duplicate-skipped save then forceComplicationUpdate requests no reload and logs why")
    func testForceAfterDuplicateSaveRequestsNoReload() throws {
        let h = TrailingHarness(isolatedDefaults: true)
        let s1 = h.snapshot(glucose: "100", age: 300)
        h.store.save(s1)
        #expect(h.reloads == 1)

        h.clock.addTimeInterval(40)
        h.store.save(s1) // duplicate skipped: no write, no reload
        h.store.forceComplicationReload(s1)
        #expect(h.reloads == 1)
        let skips = h.skipLogs(caller: "force_update")
        #expect(skips.count == 1)
        #expect(skips.first?.contains("reason=no_new_content") == true)
    }

    @Test("TRIO-120 AC-1: save reload then force reload for the same reading -> exactly one reload")
    func testSaveThenForceSameReadingOneReload() throws {
        let h = TrailingHarness(isolatedDefaults: true)
        let s1 = h.snapshot(glucose: "100", age: 300)
        h.store.save(s1)
        #expect(h.reloads == 1)

        h.clock.addTimeInterval(0.008)
        h.store.forceComplicationReload(s1)
        #expect(h.reloads == 1)
        #expect(h.skipLogs(caller: "force_update").first?.contains("reason=already_requested") == true)

        // A genuinely newer reading still goes through the force path.
        h.clock.addTimeInterval(60)
        h.store.forceComplicationReload(h.snapshot(glucose: "110", age: 5))
        #expect(h.reloads == 2)
    }

    @Test("TRIO-120 AC-2: sleep-gap reload fires only for a newer epoch or an unserviced last request")
    func testSleepGapReloadGate() throws {
        // Serviced last request, no newer epoch -> skipped, rate limiter not consumed.
        let a = TrailingHarness(isolatedDefaults: true)
        a.store.save(a.snapshot(glucose: "100", age: 300))
        var fired = false
        a.store.requestSleepGapReload(onFired: { fired = true })
        #expect(a.reloads == 1)
        #expect(!fired)
        let skips = a.skipLogs(caller: "sleep_gap")
        #expect(skips.count == 1)
        #expect(skips.first?.contains("reason=no_newer_epoch") == true)

        // The store holds a newer epoch than the last request -> fires.
        a.clock.addTimeInterval(60)
        a.store.save(a.snapshot(glucose: "110", age: 5), triggerReload: false)
        a.store.requestSleepGapReload(onFired: { fired = true })
        #expect(a.reloads == 2)
        #expect(fired)

        // Last request unserviced (generation 7 requested, the Bobble saw 6) -> fires without a newer epoch.
        let b = TrailingHarness(isolatedDefaults: true)
        b.setInstalled([TrailingHarness.bobbleKind])
        b.store.save(b.snapshot(glucose: "100", age: 300))
        b.setRequestedGeneration(7)
        b.store.recordWidgetObservedGeneration(6, kind: TrailingHarness.bobbleKind)
        b.store.requestSleepGapReload()
        #expect(b.reloads == 2)
        b.store.recordWidgetObservedGeneration(7, kind: TrailingHarness.bobbleKind)
        b.store.requestSleepGapReload()
        #expect(b.reloads == 2) // serviced now, nothing newer
    }

    @Test("TRIO-120 AC-3: unserviced re-request, launch reconcile, debug Force Reload and Bobble settings reload ignore the gate")
    func testBypassingReloadsIgnoreContentGate() throws {
        func harness() -> TrailingHarness {
            let h = TrailingHarness(isolatedDefaults: true)
            h.store.save(h.snapshot(glucose: "100", age: 300))
            #expect(h.reloads == 1) // content now remembered; nothing changes below
            return h
        }

        let unserviced = harness()
        unserviced.setRequestedGeneration(9)
        unserviced.store.recordWidgetObservedGeneration(8, kind: TrailingHarness.bobbleKind)
        unserviced.store.performUnservicedCheckOnMain(generation: 9)
        #expect(unserviced.reloads == 2)

        let launch = harness()
        launch.setRequestedGeneration(9)
        launch.store.recordWidgetObservedGeneration(8, kind: TrailingHarness.bobbleKind)
        launch.store.reconcileUnservicedReloadOnLaunch()
        #expect(launch.reloads == 2)

        let debug = harness()
        debug.store.forceReload(scheduleRetry: false) // WatchDiagnosticsView's Force Reload
        #expect(debug.reloads == 2)

        let bobble = harness()
        bobble.store.bobbleSettingsKeyProvider = { "white,true,true,glucoseTint,loopStatus" }
        bobble.store.reloadGlucoseBobbleKind(caller: "bobble_settings")
        #expect(bobble.bobbleKindReloads == 1)
        #expect(bobble.reloads == 1) // only the Bobble kind, through its own sink
    }

    @Test("TRIO-120 AC-5: serviced only when every installed kind observed the generation")
    func testPerKindServicing() throws {
        let h = TrailingHarness(isolatedDefaults: true)
        h.setInstalled([TrailingHarness.bobbleKind])
        h.store.save(h.snapshot(glucose: "100", age: 300))
        h.setRequestedGeneration(5)

        // The Bobble was deferred -> unserviced, and the re-request fires.
        h.store.recordWidgetObservedGeneration(4, kind: TrailingHarness.bobbleKind)
        #expect(!h.store.isGenerationServiced(5))
        h.store.performUnservicedCheckOnMain(generation: 5)
        #expect(h.reloads == 2)

        // Observed -> serviced.
        h.store.recordWidgetObservedGeneration(5, kind: TrailingHarness.bobbleKind)
        #expect(h.store.isGenerationServiced(5))
        #expect(h.store.widgetObservedGeneration(kind: TrailingHarness.bobbleKind) == 5)
        // The legacy shared key is still written.
        #expect(h.defaults?.integer(forKey: "TrioComplication_widgetObservedReloadGeneration") == 5)
        #expect(h.store.widgetObservedGeneration() == 5)

        // Unknown or empty installed set: the old rule (any kind observing counts via the legacy key).
        for unknown in [nil, Set<String>()] as [Set<String>?] {
            let u = TrailingHarness(isolatedDefaults: true)
            u.setInstalled(unknown)
            u.store.recordWidgetObservedGeneration(4, kind: TrailingHarness.bobbleKind)
            #expect(u.store.isGenerationServiced(4)) // only Bobble observed
            #expect(!u.store.isGenerationServiced(5))
        }
    }

    @Test("A new loop date reloads the Bobble through the content gate; an unchanged one does not")
    func testBobbleLoopDateReload() throws {
        let h = TrailingHarness(isolatedDefaults: true)
        h.setInstalled([TrailingHarness.bobbleKind])
        h.store.save(h.snapshot(glucose: "100", age: 300))
        var loopDate: Date? = Date(timeIntervalSince1970: 1_700_000_000)
        h.store.bobbleLastLoopDateProvider = { loopDate }
        h.store.bobbleSettingsKeyProvider = { "white,true,true,glucoseTint,loopStatus" }

        // Baseline: the providers moved the Bobble's key, so this request fires and remembers it.
        h.clock.addTimeInterval(60)
        h.store.requestBobbleLoopReload()
        let baseline = h.reloads

        // (a) A new loop date moves the key: one reload.
        loopDate = Date(timeIntervalSince1970: 1_700_000_300)
        h.clock.addTimeInterval(60)
        h.store.requestBobbleLoopReload()
        #expect(h.reloads == baseline + 1)

        // (b) The same loop date again: nothing.
        h.clock.addTimeInterval(60)
        h.store.requestBobbleLoopReload()
        #expect(h.reloads == baseline + 1)
        #expect(h.skipLogs(caller: "bobble_loop").count == 1)

        // (c) A later loop date: requested again.
        loopDate = Date(timeIntervalSince1970: 1_700_000_600)
        h.clock.addTimeInterval(60)
        h.store.requestBobbleLoopReload()
        #expect(h.reloads == baseline + 2)
    }

    @Test("TRIO-120 AC-6: a field the Bobble displays lets a gated request through; a field it does not display does not")
    func testContentKeyPerKind() throws {
        let h = TrailingHarness(isolatedDefaults: true)
        h.setInstalled([TrailingHarness.bobbleKind])
        var settings = "glucose,true,true,glucoseTint,trendGradient"
        h.store.bobbleSettingsKeyProvider = { settings }

        let identity = G7ReadingIdentity(sensorID: "SENSOR", sensorTimestamp: 1)
        let base = h.snapshot(
            glucose: "100", age: 300, source: .watchConnectivity, glucoseColor: "#FFFFFF", chart: "#00FF00",
            recent: [[1_700_000_000, 98], [1_700_000_300, 100]], identity: identity
        )
        var current = base
        h.store.gateSnapshotOverride = { current }
        h.store.save(base)
        #expect(h.reloads == 1)

        func gated() { h.store.forceComplicationReload(base) }
        func bobbleKey(_ s: TrioComplicationSnapshot) -> String {
            TrioComplicationDataStore.bobbleContentKey(for: s, lastLoopDate: nil, settingsKey: settings)
        }

        // Fields the Bobble does not display: identity, save date, a non-BLE source swap (WC vs HK).
        let hk = TrioComplicationSnapshot(
            glucose: base.glucose, trend: base.trend, delta: base.delta, readingDate: base.readingDate,
            date: base.date.addingTimeInterval(99), state: nil, glucoseColor: "#FFFFFF", source: .healthKit,
            identity: G7ReadingIdentity(sensorID: "OTHER", sensorTimestamp: 77),
            recentReadings: base.recentReadings, chartGlucoseColor: "#00FF00"
        )
        #expect(bobbleKey(base) == bobbleKey(hk))
        current = hk
        h.clock.addTimeInterval(60)
        gated()
        #expect(h.reloads == 1)
        #expect(h.skipLogs(caller: "force_update").count == 1)

        // The Bobble's chart colour changed: its key moves.
        var changed = TrioComplicationSnapshot(
            glucose: base.glucose, trend: base.trend, delta: base.delta, readingDate: base.readingDate,
            date: base.date, state: nil, glucoseColor: "#FFFFFF", source: .watchConnectivity, identity: identity,
            recentReadings: base.recentReadings, chartGlucoseColor: "#FF0000"
        )
        #expect(bobbleKey(changed) != bobbleKey(base))
        current = changed
        gated()
        #expect(h.reloads == 2)

        changed.chartGlucoseColor = "#0000FF"
        current = changed
        gated()
        #expect(h.reloads == 3)

        // Bobble input outside the snapshot: settings.
        settings = "white,true,true,glucoseTint,loopStatus"
        gated()
        #expect(h.reloads == 4)
        gated()
        #expect(h.reloads == 4) // nothing changed since the last request

        // Fields the Bobble does not display: bubble colour (the chart colour wins for the Bobble), state, BLE source, recent readings.
        func bobbleDiffers(_ s: TrioComplicationSnapshot) -> Bool {
            bobbleKey(s) != bobbleKey(changed)
        }
        func variant(
            glucoseColor: String? = "#FFFFFF", state: String? = nil, source: TrioComplicationDataSource = .watchConnectivity,
            recent: [[Int]]? = base.recentReadings
        ) -> TrioComplicationSnapshot {
            TrioComplicationSnapshot(
                glucose: base.glucose, trend: base.trend, delta: base.delta, readingDate: base.readingDate,
                date: base.date, state: state, glucoseColor: glucoseColor, source: source, identity: identity,
                recentReadings: recent, chartGlucoseColor: "#0000FF"
            )
        }
        #expect(!bobbleDiffers(variant(glucoseColor: "#FF8800")))
        #expect(!bobbleDiffers(variant(state: "Old")))
        #expect(!bobbleDiffers(variant(source: .g7DirectBLE)))
        #expect(!bobbleDiffers(variant(recent: [[1_700_000_000, 98]])))
        current = variant(glucoseColor: "#FF8800")
        gated()
        #expect(h.reloads == 4)
    }

    @Test("TRIO-120 AC-7: provider runs record seconds since the previous run of that kind and a newer reading")
    func testProviderRunTelemetry() throws {
        let h = TrailingHarness(isolatedDefaults: true)
        let t0 = Date(timeIntervalSince1970: 1_700_000_000)
        let bobble = TrailingHarness.bobbleKind
        #expect(h.store.recordProviderRun(kind: bobble, readingEpoch: 1_000, now: t0)
            == .init(sincePrevRunSeconds: -1, newerReading: false))
        #expect(h.store.recordProviderRun(kind: bobble, readingEpoch: 1_300, now: t0.addingTimeInterval(60))
            == .init(sincePrevRunSeconds: 60, newerReading: true))
        #expect(h.store.recordProviderRun(kind: bobble, readingEpoch: 1_300, now: t0.addingTimeInterval(360))
            == .init(sincePrevRunSeconds: 300, newerReading: false))
    }

    // MARK: - TRIO-126: open and close refresh

    @Test("TRIO-126 AC-1: open with one kind behind -> one immediate reload, not debounced after another reload")
    func testOpenRefreshRequestsForKindBehind() throws {
        let o = OpenHarness()
        // A reload that covers the newest reading, then the Bobble renders an older reading.
        o.h.store.forceReload(scheduleRetry: false, caller: "test")
        #expect(o.h.reloads == 1)
        _ = o.providerRun(TrailingHarness.bobbleKind, at: 1, epoch: o.epoch - 300)

        o.h.store.requestOpenRefresh() // same clock instant as the reload: inside the 5 s debounce
        #expect(o.h.reloads == 2)
        let open = try #require(o.lines("complication_open_refresh").first)
        #expect(open.contains("caller=open_refresh") && open.contains("action=requested") && open.contains("behind=bobble"))
        #expect(open.contains("store_epoch=\(o.epoch)") && open.contains("bobble_rendered_epoch=\(o.epoch - 300)"))
        #expect(o.h.skipLogs(caller: "open_refresh").isEmpty)
    }

    @Test("TRIO-126 AC-1: open with every kind current -> no reload, skip logged")
    func testOpenRefreshSkipsWhenCurrent() throws {
        let o = OpenHarness()
        o.h.store.forceReload(scheduleRetry: false, caller: "test")
        _ = o.providerRun(TrailingHarness.bobbleKind, at: 1)

        o.h.store.requestOpenRefresh()
        #expect(o.h.reloads == 1)
        #expect(try #require(o.lines("complication_open_refresh").first).contains("action=skipped"))
        #expect(o.h.skipLogs(caller: "open_refresh").count == 1)
    }

    @Test("TRIO-126 AC-1: open saves the newest reading it holds and requests for a kind whose content changed")
    func testOpenRefreshSavesNewestReading() throws {
        let o = OpenHarness()
        o.h.store.gateSnapshotOverride = nil
        let newest = o.h.snapshot(glucose: "140", age: 30)
        o.h.store.requestOpenRefresh(newest: newest)
        #expect(o.h.store.latestSnapshot()?.glucose == "140")
        #expect(o.h.reloads == 1)
        #expect(try #require(o.lines("complication_open_refresh").first).contains("action=requested"))
    }

    @Test("TRIO-126 AC-2: open requested, no provider run -> close requests once more; a second close does not")
    func testCloseRefreshRequestsWhenNoProviderRun() throws {
        let o = OpenHarness()
        o.h.store.requestOpenRefresh() // nothing ever rendered: the Bobble is behind
        #expect(o.h.reloads == 1)

        o.h.store.requestCloseRefresh()
        #expect(o.h.reloads == 2)
        let close = try #require(o.lines("complication_close_refresh").first)
        #expect(close.contains("caller=close_refresh") && close.contains("action=requested") && close.contains("pending=bobble"))

        o.h.store.requestCloseRefresh() // dual path: resign active, then background
        #expect(o.h.reloads == 2)
        #expect(o.lines("complication_close_refresh").count == 1)
    }

    @Test("TRIO-126 AC-2: every kind ran since the open request -> close requests nothing; only the idle kind is named otherwise")
    func testCloseRefreshSkipsWhenKindsRan() throws {
        let o = OpenHarness()
        o.h.store.requestOpenRefresh()
        #expect(o.h.reloads == 1)
        _ = o.providerRun(TrailingHarness.bobbleKind, at: 4)
        o.h.store.requestCloseRefresh()
        #expect(o.h.reloads == 1)
        #expect(try #require(o.lines("complication_close_refresh").first).contains("action=skipped"))

        // Next foreground session: the Bobble did not run, so it is the pending kind.
        o.h.clock = o.t0.addingTimeInterval(100)
        o.current = o.h.snapshot(glucose: "110", age: 60)
        o.h.store.requestOpenRefresh()
        #expect(o.h.reloads == 2)
        o.h.store.requestCloseRefresh()
        #expect(o.h.reloads == 3)
        #expect(try #require(o.lines("complication_close_refresh").last).contains("pending=bobble"))
    }

    @Test("TRIO-126 AC-2: a second open in the same foreground session and a close after a skipped open request nothing")
    func testOpenIsIdempotentPerSession() throws {
        let o = OpenHarness()
        o.h.store.requestOpenRefresh()
        o.h.store.requestOpenRefresh() // scene phase and ExtensionDelegate both fire
        #expect(o.h.reloads == 1)
        #expect(o.lines("complication_open_refresh").count == 1)

        let skipped = OpenHarness()
        skipped.h.store.forceReload(scheduleRetry: false, caller: "test")
        _ = skipped.providerRun(TrailingHarness.bobbleKind, at: 1)
        skipped.h.store.requestOpenRefresh()
        skipped.h.store.requestCloseRefresh()
        #expect(skipped.h.reloads == 1)
        #expect(skipped.lines("complication_close_refresh").isEmpty)
    }

    @Test("TRIO-126 AC-3: open_to_run latency appears on the first provider run of each kind after an open only")
    func testOpenToRunLatencyOncePerKindPerOpen() throws {
        let o = OpenHarness()
        // Before any open there is no latency.
        #expect(o.providerRun(TrailingHarness.bobbleKind, at: -50).openToRunSeconds == nil)

        o.h.store.requestOpenRefresh()
        let open = try #require(o.lines("complication_open_refresh").first)
        #expect(open.contains("open_at_epoch=\(Int(o.t0.timeIntervalSince1970))"))

        #expect(o.providerRun(TrailingHarness.bobbleKind, at: 7).openToRunSeconds == 7)
        #expect(o.providerRun(TrailingHarness.bobbleKind, at: 20).openToRunSeconds == nil)

        // A later open starts a new measurement.
        o.h.store.requestCloseRefresh()
        o.h.clock = o.t0.addingTimeInterval(1_000)
        o.h.store.requestOpenRefresh()
        #expect(o.providerRun(TrailingHarness.bobbleKind, at: 1_004).openToRunSeconds == 4)
        #expect(o.providerRun(TrailingHarness.bobbleKind, at: 1_010).openToRunSeconds == nil)
    }

    @Test("TRIO-126 review 1: a dropped reload advances the requested key but not the rendered one -> open still requests")
    func testOpenComparesRenderedKeyNotRequestedKey() throws {
        let o = OpenHarness()
        o.h.store.forceReload(scheduleRetry: false, caller: "test")
        _ = o.providerRun(TrailingHarness.bobbleKind, at: 1)

        // Same reading, new content; the reload for it is requested but WidgetKit drops it (no provider run).
        o.current = o.sameReadingNewGlucose("123")
        o.h.store.forceReload(scheduleRetry: false, caller: "test")
        #expect(o.h.reloads == 2)

        o.h.store.requestOpenRefresh()
        #expect(o.h.reloads == 3)
        let open = try #require(o.lines("complication_open_refresh").first)
        #expect(open.contains("action=requested") && open.contains("behind=bobble"))
    }

    @Test("TRIO-126 review 1: a kind with no recorded run key counts as behind")
    func testOpenTreatsMissingRenderedKeyAsBehind() throws {
        let o = OpenHarness()
        o.h.store.forceReload(scheduleRetry: false, caller: "test")
        _ = o.h.store.recordProviderRun(kind: TrailingHarness.bobbleKind, readingEpoch: o.epoch, now: o.t0) // no key
        o.h.store.requestOpenRefresh()
        #expect(o.h.reloads == 2)
        #expect(try #require(o.lines("complication_open_refresh").first).contains("behind=bobble"))
    }

    @Test("TRIO-126 review 2: unknown set at open -> kinds already requested at open are not requested again")
    func testOpenRecheckDoesNotDoubleRequest() throws {
        let o = OpenHarness()
        o.h.setInstalled(nil)
        var arrive: ((Set<String>?) -> Void)?
        o.h.store.installedKindsSource = { arrive = $0 }
        o.h.store.requestOpenRefresh() // nothing rendered: the Bobble is behind, requested at open
        #expect(o.h.reloads == 1)
        arrive?([TrailingHarness.bobbleKind])
        #expect(o.h.reloads == 1)
    }

    @Test("TRIO-126 re-review 3: the launch-time forced update 1 s after the open reload does not reload again")
    func testLaunchForceUpdateDuringOpenDoesNotReloadAgain() throws {
        let o = OpenHarness()
        o.h.store.requestOpenRefresh()
        #expect(o.h.reloads == 1)
        o.h.clock = o.t0.addingTimeInterval(1) // unserviced: no provider has run yet
        o.h.store.forceComplicationReload(o.current)
        #expect(o.h.reloads == 1)
        o.current = o.sameReadingNewGlucose("101") // the harness gate reads `current`
        o.h.store.forceComplicationReload(o.current) // new content still reloads
        #expect(o.h.reloads == 2)
    }

    @Test("TRIO-126 re-review 2: a provider run after the open request that rendered old content does not satisfy the close")
    func testCloseRefreshChecksRenderedContent() throws {
        let o = OpenHarness()
        o.h.store.requestOpenRefresh()
        #expect(o.h.reloads == 1)
        let old = o.h.snapshot(glucose: "90", age: 900) // loaded before the open saved the newest reading
        _ = o.providerRun(TrailingHarness.bobbleKind, at: 4, rendered: old)
        o.h.store.requestCloseRefresh()
        #expect(o.h.reloads == 2)
        #expect(try #require(o.lines("complication_close_refresh").first).contains("pending=bobble"))
    }

    @Test("TRIO-126 review 3: an unserviced open request is rechecked at 120 s and re-requested once")
    func testUnservicedOpenRequestGetsRecheck() throws {
        let o = OpenHarness()
        o.h.store.requestOpenRefresh() // first request, not marked as an unserviced retry
        #expect(o.h.reloads == 1)
        o.h.setRequestedGeneration(1) // the reload sink stands in for the code that bumps it; no provider observes it

        // Launch reconcile right after the open must not double the request.
        o.h.store.reconcileUnservicedReloadOnLaunch()
        #expect(o.h.reloads == 1)

        // The 120 s unserviced check: not rate-limited by the open, so it re-requests.
        o.h.store.performUnservicedCheckOnMain(generation: 1)
        #expect(o.h.reloads == 2)
        #expect(o.lines("complication_reload_unserviced").last?.contains("action=re_request") == true)

        // Its usual 15 min rate limit still applies.
        o.h.store.performUnservicedCheckOnMain(generation: 1)
        #expect(o.h.reloads == 2)
        #expect(o.lines("complication_reload_unserviced").last?.contains("action=rate_limited") == true)
    }

    @Test("R22: an authoritative save from a different source takes over whatever its age; same source does not")
    func testAuthoritativeDifferentSourceTakesOverWhateverItsAge() throws {
        let h = TrailingHarness(isolatedDefaults: true)
        // readingDates in the past relative to the real clock (the future-skew guard uses it)
        let t = Date().addingTimeInterval(-300)
        func snap(_ glucose: String, source: TrioComplicationDataSource, at date: Date) -> TrioComplicationSnapshot {
            TrioComplicationSnapshot(
                glucose: glucose, trend: "Flat", delta: "+1", readingDate: date, date: date,
                state: nil, glucoseColor: nil, source: source, identity: nil
            )
        }

        h.store.save(snap("125", source: .g7DirectBLE, at: t))
        #expect(h.store.latestSnapshot()?.source == .g7DirectBLE)

        // (a) a non-authoritative older phone save is rejected
        h.store.save(snap("140", source: .watchConnectivity, at: t.addingTimeInterval(-20)))
        #expect(h.store.latestSnapshot()?.source == .g7DirectBLE)
        #expect(h.store.latestSnapshot()?.readingDate == t)

        // an authoritative save of the SAME source that is older is still rejected
        h.store.save(snap("120", source: .g7DirectBLE, at: t.addingTimeInterval(-20)), authoritative: true)
        #expect(h.store.latestSnapshot()?.glucose == "125")
        #expect(h.store.latestSnapshot()?.readingDate == t)

        // (b) an authoritative older phone save replaces it
        h.store.save(snap("140", source: .watchConnectivity, at: t.addingTimeInterval(-20)), authoritative: true)
        let latest = try #require(h.store.latestSnapshot())
        #expect(latest.source == .watchConnectivity)
        #expect(latest.glucose == "140")
        #expect(latest.readingDate == t.addingTimeInterval(-20))
    }
}
