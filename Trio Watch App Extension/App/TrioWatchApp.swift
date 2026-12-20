import G7SensorKit
import SwiftUI
import UserNotifications
import WatchKit

@main struct TrioWatchApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @WKApplicationDelegateAdaptor private var delegate: TrioWatchAppDelegate

    /// The HealthKit read-grant request waits this long after the app becomes active, so it does not compete with the
    /// first screen. A new activation cancels one still pending.
    static let deferredHealthKitDelay: TimeInterval = 10
    @MainActor private static var deferredHealthKitWorkItem: DispatchWorkItem?

    @MainActor static func scheduleDeferredHealthKitSetup(
        after delay: TimeInterval = deferredHealthKitDelay,
        perform: @escaping @MainActor () -> Void = { WatchHealthKitFallback.shared.requestAuthorizationIfNeededAndRegister() }
    ) {
        deferredHealthKitWorkItem?.cancel()
        let work = DispatchWorkItem { MainActor.assumeIsolated { perform() } }
        deferredHealthKitWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: work)
    }

    /// Drops a pending deferred setup, so the request cannot run after the app has left the foreground.
    @MainActor static func cancelDeferredHealthKitSetup() {
        deferredHealthKitWorkItem?.cancel()
        deferredHealthKitWorkItem = nil
    }

    init() {
        // The drainer and the telemetry sink come first, before the host creates the sensor's central manager: a BLE
        // callback must not find the sink unset, and nothing enqueued before the drainer runs is lost.
        WatchTelemetryRing.shared.startDrainer()
        // WatchKit fills the level and state asynchronously once enabled, so the first read of a process is not empty
        WKInterfaceDevice.current().isBatteryMonitoringEnabled = true
        G7Telemetry.emit = { WatchTelemetryRing.shared.enqueueCoreTelemetry(payload: $0) }

        _ = WatchState.shared
        // restores the watch's own link to the sensor
        _ = WatchCGMHost.shared
        WatchReadingIngest.noteSensorContext()
        WatchLogger.shared.log(
            "event=watch_extension_launched source=wk_application_delegate "
                + "method=TrioWatchApp.init"
        )
        // Emit App Group diagnostics early, before any snapshot reads/writes.
        WatchLogger.shared.log(TrioComplicationDataStore.shared.diagnosticsSummary(context: "TrioWatchApp.init"))
        // the old fork build's passive G7 listener is gone: drop its watch-side state, then connect the fork's stores
        WatchReadingIngest.clearLegacyState()
        WatchReadingIngest.connectStore()
        // a reload WidgetKit never serviced before the last exit is asked for once more; also learns which kinds are on a face
        TrioComplicationDataStore.shared.reconcileUnservicedReloadOnLaunch()
        WatchNotificationHandler.shared.configure()
        WatchLogger.shared.info(.lifecycle, "App launched")

        // Read before anything sets the flag; .active (below) sets it. Not set here: the app also launches in the background (BLE relaunch, complication refresh), and a later background kill is not a crash.
        let previousRunWasForeground = WatchErrorReporter.previousRunWasForeground
        // Clear the stale flag now, before `.active` sets it for this run, so a background-only run can't re-report it
        WatchErrorReporter.markEnteredBackgroundOrInactiveImmediately()
        Task { await WatchErrorReporter.shared.startup(previousRunWasForeground: previousRunWasForeground) }
        ComplicationLogForwarder.shared.drain()
    }

    var body: some Scene {
        WindowGroup {
            TrioMainWatchView()
        }
        .onChange(of: scenePhase) { _, newScenePhase in
            WatchState.shared.setAppActive(newScenePhase == .active)
            switch newScenePhase {
            case .active: WatchTelemetryRing.shared.setScenePhase("active")
            case .inactive: WatchTelemetryRing.shared.setScenePhase("inactive")
            case .background: WatchTelemetryRing.shared.setScenePhase("background")
            @unknown default: break
            }
            if newScenePhase == .active {
                WatchErrorReporter.markBecameActiveImmediately()
            }
            if newScenePhase == .background || newScenePhase == .inactive {
                WatchErrorReporter.markEnteredBackgroundOrInactiveImmediately()
                TrioWatchApp.cancelDeferredHealthKitSetup()
                // TRIO-126: watchOS draws the face as the app closes; the store requests once more if the Bobble never ran since the open request, and at most once per session
                TrioComplicationDataStore.shared.requestCloseRefresh(caller: "close_refresh")
            }
            if newScenePhase == .background {
                WatchLogger.shared.info(.lifecycle, "App moved to background")
                WatchLogger.shared.didEnterBackground()
                WatchBackgroundRefresh.schedule()
            } else if newScenePhase == .active {
                WatchReadingIngest.noteSensorContext()
                ComplicationLogForwarder.shared.drain()
                // looking at the watch is a wake that is not the sensor's own
                WatchCGMHost.shared.recheckAcquisition()
                // the watch's own reading may have aged out while the app was suspended
                WatchState.shared.refreshShownReading()
                // TRIO-126: bring the Bobble up to date at once; the store makes it once per foreground session
                TrioComplicationDataStore.shared.requestOpenRefresh(caller: "open_refresh")
                WatchState.shared.refreshIfNeeded()
                Self.scheduleDeferredHealthKitSetup()
            }
        }
    }
}

@MainActor enum WatchBackgroundRefresh {
    private static let interval: TimeInterval = 15 * 60
    private static let settleTimeout: TimeInterval = 5
    private static let settlePoll: TimeInterval = 0.25

    static func schedule() {
        guard !WatchCGMHost.shared.isReadingDirectly else { return }
        WKApplication.shared().scheduleBackgroundRefresh(
            withPreferredDate: Date(timeIntervalSinceNow: interval),
            userInfo: nil
        ) { error in
            if let error = error {
                WatchLogger.shared.warning(.lifecycle, "Background refresh scheduling failed", error: error)
            }
        }
    }

    static func refresh(_ state: WatchState) async {
        WatchLogger.shared.info(.lifecycle, "Background refresh ran")
        schedule()
        WatchBatteryReport.sendIfChanged()
        await settle(state)
        state.ingestReceivedApplicationContext()
        await settle(state)
    }

    static func settle(_ state: WatchState) async {
        let deadline = Date(timeIntervalSinceNow: settleTimeout)
        repeat {
            do {
                try await Task.sleep(for: .seconds(settlePoll))
            } catch {
                return
            }
        } while state.isAwaitingDelivery && Date() < deadline
    }
}
