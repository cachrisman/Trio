import G7SensorKit
import SwiftUI
import WatchKit

struct WatchDiagnosticsView: View {
    @State private var snapshot: TrioComplicationSnapshot?
    @State private var showConfirmation = false
    @State private var confirmationMessage = ""
    @State private var confirmationClearWorkItem: DispatchWorkItem? // coalesce overlapping clears

    @State private var ringPending: Int = 0
    @State private var ringBytes: UInt64 = 0
    @State private var drainCount: Int = 0
    @State private var drainBytes: UInt64 = 0
    @State private var isLoadingLogFiles: Bool = false
    /// Ticks every second to drive live countdown, age display, and nav title
    /// regardless of whether snapshot has changed (snapshot is Equatable — unchanged
    /// readings produce no-op @State assignments and no re-render without this).
    @State private var now: Date = Date()

    /// BLE diagnostics snapshot for the G7 section. Refreshed ONLY on the 5s branch of the polling
    /// task (and once in `.onAppear`) — `diagnosticsSnapshot()` blocks on the BLE queue and must
    /// NEVER be called at the 1 Hz tick rate.
    @State private var bleDiag: G7BLEDiagnosticsSnapshot?

    /// Scene phase, used **only** to drive the `isActive` `@State` flag via `.onChange`.
    /// **Do not read directly from inside the `.task` polling loop** — the task closure captures
    /// `self` (a value-type view struct) at task creation, so a captured `scenePhase` would be
    /// frozen at its initial value and would never reflect later scene-phase transitions.
    /// `isActive` (below) is the actual gate the loop reads, because `@State`-backed values are
    /// observed through SwiftUI's storage and are safe to read from a long-lived concurrent Task.
    @Environment(\.scenePhase) private var scenePhase

    /// `true` while the watch app is in `.active` scene phase. Mirror of `scenePhase` written via
    /// `.onChange(of: scenePhase)` and read from the 1Hz polling task to gate per-second work.
    /// Defaults to `true` so the very first ticks after `.onAppear` (before any scene-phase
    /// transition is observed) are not unnecessarily suppressed.
    @State private var isActive: Bool = true

    // Live-tunable edge-ring geometry (dial in on-wrist, then hardcode as defaults).
    // Behavioral values (fraction math, color thresholds) are deliberately NOT tunable.
    @AppStorage("g7.ring.cornerRadius") private var ringCornerRadius: Double = 37
    @AppStorage("g7.ring.lineWidth") private var ringLineWidth: Double = 6
    @AppStorage("g7.ring.insetX") private var ringInsetX: Double = 4
    @AppStorage("g7.ring.insetY") private var ringInsetY: Double = 3
    @AppStorage("g7.ring.trackOpacity") private var ringTrackOpacity: Double = 0

    private let dataStore = TrioComplicationDataStore.shared

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f
    }()

    init() {}

    // MARK: - Nav title

    private var navTitle: String {
        guard let s = snapshot, s.readingDate != .distantPast else { return "Debug" }
        let t = trendSymbol(s.trend)
        var parts = [s.glucose, t, s.delta].filter { !$0.isEmpty }
        parts.append(nextReadingCountdown(s.readingDate, relativeTo: now))
        return parts.joined(separator: " ")
    }

    // MARK: - Body

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 8) {
                glucoseHeadlineView

                Divider().padding(.vertical, 4)

                sectionHeader("G7 DIRECT BLE")
                G7DirectBleDebugSection(now: now, diag: bleDiag)

                Divider().padding(.vertical, 4)

                sectionHeader("LOGS")
                logFilesView

                Divider().padding(.vertical, 4)

                sectionHeader("DATA STORE")
                dataStoreStateView

                Divider().padding(.vertical, 4)

                sectionHeader("FORK LAYERS")
                forkLayersView

                Divider().padding(.vertical, 4)

                sectionHeader("ACTIONS")
                actionsView
                    .padding(.bottom, 8)

                Divider().padding(.vertical, 4)

                sectionHeader("RING TUNING")
                ringTuningView
            }
            .padding(.horizontal, 8)
        }
        .navigationTitle(navTitle)
        .onAppear {
            loadSnapshot()
            loadLogFileStats()
            bleDiag = Self.currentBleDiagnostics() // seed once; 5s tick thereafter
        }
        .onChange(of: scenePhase) { _, newPhase in
            isActive = (newPhase == .active)
        }
        // Unified 1s task — snapshot every tick, file stats every 5s.
        // `now` updated unconditionally to drive countdown/age even when snapshot is unchanged.
        //
        // **Invariant:** the loop continues running while the view exists, but skips work
        // (no `now` tick, no `loadSnapshot()`, no `loadLogFileStats()`) whenever the watch app
        // is not in `.active` scene phase. This eliminates 1Hz log-store reads (and the
        // `latestSnapshot()` cascade) while the user is on the watch face or in another app.
        //
        // **Correctness note:** the gate reads `isActive` (a `@State`-backed mirror of
        // `scenePhase`) instead of `scenePhase` directly. The `.task` closure captures `self`
        // by value at task creation, so a directly-captured `@Environment(\.scenePhase)` would
        // be **frozen** at the value present at view first-appear and would never observe later
        // background ↔ active transitions, defeating the suspension entirely.
        .task {
            var tick = 0
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard isActive else { continue }
                now = Date()
                loadSnapshot()
                tick += 1
                if tick % 5 == 0 {
                    loadLogFileStats()
                    // 5s cadence ONLY — the snapshot blocks on the BLE queue; never move this to the 1 Hz path.
                    bleDiag = Self.currentBleDiagnostics()
                }
            }
        }
        .overlay(edgeCycleRing)
        .overlay(confirmationOverlay)
    }

    @MainActor private static func currentBleDiagnostics() -> G7BLEDiagnosticsSnapshot? {
        (WatchCGMHost.shared.cgmManager as? G7CGMManager)?.sensor.diagnosticsSnapshot()
    }

    // MARK: - Glucose Headline

    @ViewBuilder
    private var glucoseHeadlineView: some View {
        if let s = snapshot {
            HStack(spacing: 8) {
                Text(s.glucose)
                    .foregroundColor(glucoseColor(for: s.glucose))
                    .fontWeight(.bold)
                Text(s.trend.isEmpty ? "—" : trendSymbol(s.trend))
                Text(s.delta)
            }
            .font(.title)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.vertical, 2)
        } else {
            Text("No snapshot available")
                .foregroundColor(.secondary)
                .frame(maxWidth: .infinity, alignment: .center)
        }
    }

    // MARK: - Fork layers

    /// One switch per layer the fork adds on top of upstream; never upstream behaviour.
    private var forkLayersView: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(WatchForkSwitch.allCases, id: \.rawValue) { forkSwitch in
                ForkSwitchRow(forkSwitch: forkSwitch)
            }
        }
    }

    // MARK: - Edge cycle ring

    /// Full-perimeter ring tracing the screen edge; fills clockwise from top-center over the 5-min
    /// CGM cycle (reference = the last connect). Stepped from the 1 Hz `now` tick — NO
    /// `.animation` (resume-sweep glitch); trim-based — NO `.rotationEffect`.
    private var edgeCycleRing: some View {
        let lastConnect = (WatchCGMHost.shared.cgmManager as? G7CGMManager)?.lastConnect
        let fraction = g7CountdownFraction(from: lastConnect, to: now) // next-connect cycle, matches the "Next connect:" row
        return ZStack {
            EdgeRingShape(cornerRadius: CGFloat(ringCornerRadius), insetX: CGFloat(ringInsetX), insetY: CGFloat(ringInsetY))
                .stroke(Color.white.opacity(ringTrackOpacity), lineWidth: CGFloat(ringLineWidth))
            EdgeRingShape(cornerRadius: CGFloat(ringCornerRadius), insetX: CGFloat(ringInsetX), insetY: CGFloat(ringInsetY))
                .trim(from: 0, to: fraction)
                .stroke(g7CountdownRingColor(fraction), style: StrokeStyle(lineWidth: CGFloat(ringLineWidth), lineCap: .round))
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }

    private var ringTuningView: some View {
        VStack(alignment: .leading, spacing: 4) {
            ringStepper("Corner", $ringCornerRadius, range: 20...80, step: 1, format: "%.0f")
            ringStepper("Width", $ringLineWidth, range: 1...6, step: 1, format: "%.0f")
            ringStepper("Inset X", $ringInsetX, range: -12...12, step: 1, format: "%.0f")
            ringStepper("Inset Y", $ringInsetY, range: -12...12, step: 1, format: "%.0f")
            ringStepper("Track", $ringTrackOpacity, range: 0...0.5, step: 0.02, format: "%.2f")
        }
        .font(.caption)
    }

    private func ringStepper(_ label: String, _ value: Binding<Double>, range: ClosedRange<Double>, step: Double, format: String) -> some View {
        // Plain -/+ Buttons instead of a native Stepper. The watchOS Stepper binds the
        // Digital Crown to its value (so the crown adjusted a knob instead of scrolling the view) and
        // its focus-mode buttons occluded the wrapping label. Plain Buttons don't capture the crown, so
        // the ScrollView keeps it for vertical scroll; +/- adjust the value, clamped to `range`.
        HStack(spacing: 4) {
            Text(label)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Spacer(minLength: 2)
            Text(String(format: format, value.wrappedValue))
                .monospacedDigit()
                .foregroundColor(.secondary)
                .lineLimit(1)
            Button {
                value.wrappedValue = max(range.lowerBound, value.wrappedValue - step)
            } label: {
                Image(systemName: "minus.circle")
            }
            .buttonStyle(.plain)
            Button {
                value.wrappedValue = min(range.upperBound, value.wrappedValue + step)
            } label: {
                Image(systemName: "plus.circle")
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Data Store State Section

    private var dataStoreStateView: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let s = snapshot {
                HStack {
                    Text("Source:")
                    Spacer()
                    Text(s.source?.shortLabel ?? "?")
                        .foregroundColor(.cyan)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }

                HStack {
                    Text("Reading:")
                    Spacer()
                    Text(formatTime(s.readingDate))
                        .foregroundColor(ageColor(s.readingDate, relativeTo: now))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }

                HStack {
                    Text("Saved:")
                    Spacer()
                    Text(formatTime(s.date))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
            }

            // always visible — most useful when there's no snapshot yet
            HStack {
                Text("Last reload:")
                Spacer()
                Text(formatTime(dataStore.lastReloadTimestamp))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }

            // TRIO-004
            HStack {
                Text("Last data:")
                Spacer()
                Text(formatDataAge(dataStore.lastDataReceivedAt(), relativeTo: now))
                    .foregroundColor(dataStore.lastDataReceivedAt().map { ageColor($0, relativeTo: now) })
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }

            HStack {
                Text("Debounce:")
                Spacer()
                if dataStore.isDebounceActive {
                    HStack(spacing: 4) {
                        Circle().fill(Color.red).frame(width: 8, height: 8)
                        Text("\(Int(dataStore.secondsUntilNextReloadAllowed))s")
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                    .foregroundColor(.red)
                } else {
                    HStack(spacing: 4) {
                        Circle().fill(Color.green).frame(width: 8, height: 8)
                        Text("Ready")
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                    }
                    .foregroundColor(.green)
                }
            }
        }
        .font(.caption)
    }

    // MARK: - Log Files Section

    private var logFilesView: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("Watch Logs:")
                Spacer()
                Text(WatchDiagnosticsLabels.logRingText(pending: ringPending, bytes: ringBytes))
                    .foregroundColor(.secondary)
            }
            HStack {
                Text("Drain Files:")
                Spacer()
                Text("\(drainCount) files, \(formatBytes(drainBytes))")
                    .foregroundColor(.secondary)
            }
            // composite upload status replaces bare Pending row
            HStack {
                Text("Upload:").lineLimit(1)
                Spacer()
                uploadStatusView
            }
        }
        .font(.caption)
    }

    @ViewBuilder
    private var uploadStatusView: some View {
        if !WatchLogBacklog.isClean(pendingEntries: ringPending, drainFiles: drainCount) {
            // entries the phone has not acknowledged, or drain files not yet forwarded
            HStack(spacing: 4) {
                Circle().fill(Color.orange).frame(width: 8, height: 8)
                Text("\(ringPending) pending · \(drainCount) drain files")
                    .foregroundColor(.orange)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
        } else {
            HStack(spacing: 4) {
                Circle().fill(Color.green).frame(width: 8, height: 8)
                Text("Clean")
                    .foregroundColor(.green)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
        }
    }

    @MainActor private func loadLogFileStats() {
        guard !isLoadingLogFiles else { return }
        isLoadingLogFiles = true
        let sharedContainerURL = dataStore.appGroupContainerURL
        Task {
            // isLoadingLogFiles always cleared via MainActor.run at end;
            // no early returns inside Task body so this path is always reached.
            let fileManager = FileManager.default
            var dcCount = 0
            var dcBytes: UInt64 = 0

            let defaults = UserDefaults.standard
            let pending = WatchLogBacklog.pendingEntries(
                nextSeq: (defaults.object(forKey: "WatchLogRing.nextSeq") as? NSNumber)?.uint64Value ?? 1,
                ackedSeq: (defaults.object(forKey: "WatchLogRing.ackedSeq") as? NSNumber)?.uint64Value ?? 0
            )
            var ringTotal: UInt64 = 0
            if let ringFiles = try? fileManager.contentsOfDirectory(
                at: WatchLogRing.defaultDirectory, includingPropertiesForKeys: [.fileSizeKey]
            ) {
                for file in ringFiles {
                    ringTotal += UInt64((try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0)
                }
            }

            if let containerURL = sharedContainerURL {
                let drainsDir = containerURL.appendingPathComponent("logs", isDirectory: true)
                if let files = try? fileManager.contentsOfDirectory(
                    at: drainsDir, includingPropertiesForKeys: [.fileSizeKey]
                ) {
                    for file in files
                        where file.lastPathComponent.hasPrefix("complication_log.drain.")
                        && file.lastPathComponent.hasSuffix(".txt") {
                        dcCount += 1
                        if let attrs = try? fileManager.attributesOfItem(atPath: file.path),
                           let size = attrs[.size] as? UInt64 {
                            dcBytes += size
                        }
                    }
                }
            }

            await MainActor.run {
                ringPending = pending
                ringBytes = ringTotal
                drainCount = dcCount
                drainBytes = dcBytes
                isLoadingLogFiles = false
            }
        }
    }

    private func formatBytes(_ bytes: UInt64) -> String {
        WatchDiagnosticsLabels.formatBytes(bytes)
    }

    // MARK: - Actions Section

    private var actionsView: some View {
        VStack(spacing: 8) {
            Button {
                flushWatchLogs()
            } label: {
                HStack {
                    Image(systemName: "square.and.arrow.up")
                    Text("Flush Logs")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(.purple)

            Button {
                WatchLogger.shared.log("🔧 Debug: Force Reload tapped")
                // scheduleRetry: false — debug view one-shot; no retry needed.
                dataStore.forceReload(scheduleRetry: false)
                WatchState.shared.reloadInstalledComplications()
                triggerConfirmation(message: "✅ Reload triggered!")
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    loadSnapshot()
                }
            } label: {
                HStack {
                    Image(systemName: "arrow.clockwise")
                    Text("Force Reload")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(.blue)

            Button {
                WatchLogger.shared.log("🔧 Debug: Request Fresh Data tapped")
                let sent = WatchState.shared.requestWatchStateUpdate()
                triggerConfirmation(message: sent ? "📡 Requesting…" : "📵 Phone unreachable")
            } label: {
                HStack {
                    Image(systemName: "iphone.radiowaves.left.and.right")
                    Text("Request Data")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.bordered)
            .tint(.orange)
        }
    }

    private func flushWatchLogs() {
        WatchLogger.shared.log("⌚️ DEBUG manual flush requested", force: true)
        // the drained complication lines land in the ring after the drain, so ship once more in the same tap
        ComplicationLogForwarder.shared.drain(completion: { WatchLogger.shared.shipNow() })
        triggerConfirmation(message: "📤 Logs flushed")
    }

    // MARK: - Confirmation Overlay

    private var confirmationOverlay: some View {
        Group {
            if showConfirmation {
                VStack {
                    Spacer()
                    Text(confirmationMessage)
                        .font(.caption)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(.ultraThinMaterial)
                        .cornerRadius(8)
                        .padding(.bottom, 20)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.3), value: showConfirmation)
    }

    // MARK: - Helpers

    private func sectionHeader(_ title: String) -> some View {
        Text(title)
            .font(.caption2)
            .fontWeight(.semibold)
            .foregroundColor(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 4)
    }

    @MainActor private func loadSnapshot() {
        snapshot = dataStore.latestSnapshot()
    }

    // renamed from showConfirmation(message:) to eliminate property/method name collision
    @MainActor private func triggerConfirmation(message: String) {
        confirmationMessage = message
        showConfirmation = true
        // cancel the prior 1.5s clear before scheduling a new one, so rapid taps don't let an
        // earlier clear hide a later confirmation.
        confirmationClearWorkItem?.cancel()
        let work = DispatchWorkItem { showConfirmation = false }
        confirmationClearWorkItem = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5, execute: work)
    }

    private func formatTime(_ date: Date) -> String {
        if date == .distantPast { return "--" }
        return Self.timeFormatter.string(from: date)
    }

    private func formatDataAge(_ date: Date?, relativeTo now: Date) -> String {
        guard let date else { return "—" }
        let age = max(0, Int(now.timeIntervalSince(date)))
        if age < 60 { return "\(age)s ago" }
        if age < 3600 {
            let m = age / 60
            let s = age % 60
            return "\(m)m \(s)s ago"
        }
        let h = age / 3600
        let m = (age % 3600) / 60
        return "\(h)h \(m)m ago"
    }

    private func ageColor(_ date: Date, relativeTo now: Date = Date()) -> Color {
        if date == .distantPast { return .secondary }
        let age = now.timeIntervalSince(date)
        if age < 300 { return .green }
        if age < 900 { return .yellow }
        return .red
    }

    private func glucoseColor(for value: String) -> Color {
        guard let glucose = Double(value) else { return .secondary }
        // Match the main bubble — use the shared user-threshold / dynamic-color computer
        // instead of hard-coded 70/180, so the debug header color tracks the user's settings.
        return WatchGlucoseColorComputer.shared.bubbleColor(for: Int(glucose.rounded()))
    }

    // trend arrow → unicode symbol for nav title
    private func trendSymbol(_ trend: String) -> String {
        switch trend {
        case "DoubleDown": return "↓↓"
        case "SingleDown": return "↓"
        case "FortyFiveDown": return "↘"
        case "Flat": return "→"
        case "FortyFiveUp": return "↗"
        case "SingleUp": return "↑"
        case "DoubleUp": return "↑↑"
        default: return trend.isEmpty ? "" : "~"
        }
    }

    // countdown to anticipated next reading
    // G7 nominal cadence is 5 min; all current sources (BLE, Phone, HK) deliver on this schedule.
    private static let expectedReadingCadence: TimeInterval = 300

    private func nextReadingCountdown(_ date: Date, relativeTo now: Date = Date()) -> String {
        if date == .distantPast { return "--" }
        let remaining = Int(date.addingTimeInterval(Self.expectedReadingCadence).timeIntervalSince(now))
        if remaining < 0 { return "⚠️+\(abs(remaining))s" }
        return "\(remaining)s"
    }
}

/// One fork layer's switch. Reads and writes `UserDefaults` through `WatchForkSwitch`, so the toggle
/// owns a local copy of its state.
private struct ForkSwitchRow: View {
    let forkSwitch: WatchForkSwitch
    @State private var isOn: Bool

    init(forkSwitch: WatchForkSwitch) {
        self.forkSwitch = forkSwitch
        _isOn = State(initialValue: forkSwitch.isEnabled)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Toggle(isOn: $isOn) {
                Text(forkSwitch.title)
                    .font(.caption)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            Text(forkSwitch.detail)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .onChange(of: isOn) { _, newValue in
            if forkSwitch == .healthKitFallback {
                WatchState.shared.setHealthKitFallbackDisabled(!newValue)
            } else {
                forkSwitch.setDisabled(!newValue)
            }
            WatchLogger.shared.info(
                .lifecycle,
                "event=fork_switch_toggled switch=\(forkSwitch.rawValue) enabled=\(newValue)"
            )
        }
    }
}

/// G7 debug rows: read the watch's own manager from this type's `body` so updates observe reliably (vs. a
/// `private var` on the parent). DATA STORE / log stats still use the unified 1s task poll.
private struct G7DirectBleDebugSection: View {
    /// Driven by parent's 1s tick so countdown rows re-render even when underlying state is unchanged.
    let now: Date

    /// BLE diagnostics polled by the PARENT at the 5s cadence only (the call blocks on the BLE queue —
    /// never refresh at 1 Hz). nil until first poll.
    let diag: G7BLEDiagnosticsSnapshot?

    /// G7 nominal cadence (matches `WatchDiagnosticsView.expectedReadingCadence`).
    private static let expectedCadence: TimeInterval = 300

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f
    }()

    private var host: WatchCGMHost { WatchCGMHost.shared }
    private var manager: G7CGMManager? { host.cgmManager as? G7CGMManager }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("G7 acquisition:")
                Spacer()
                Text(G7BackgroundHints.isWatchAcquisitionArmEnabled ? "upstream" : "stock")
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            HStack {
                Text("Last connect:")
                Spacer()
                Text(formatG7Time(manager?.lastConnect))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            HStack {
                Text("Next connect:")
                Spacer()
                Text(nextConnectCountdown(manager?.lastConnect))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            HStack {
                Text("Last BLE EGV:")
                Spacer()
                Text(lastBleEGVText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            HStack {
                Text("Since EGV:")
                Spacer()
                Text(sinceEGVDisplay)
                    .foregroundColor(sinceEGVColor)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            HStack {
                Text("Status:")
                Spacer()
                Text(host.sensorStateText ?? lifecycleText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            HStack {
                Text("Reading directly:")
                Spacer()
                Text(isReadingDirectlyNow ? "yes" : "no")
                    .foregroundColor(isReadingDirectlyNow ? .green : .secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            HStack {
                Text("Sensor link:")
                Spacer()
                Text(sensorLinkIsUp ? "up" : "down")
                    .foregroundColor(sensorLinkIsUp ? .green : .secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            HStack {
                Text("Sensor problem:")
                Spacer()
                Text(host.hasSensorProblem ? "yes" : "no")
                    .foregroundColor(host.hasSensorProblem ? .red : .secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            HStack {
                Text("Sensor ended:")
                Spacer()
                Text(host.sensorHasEnded ? "yes" : "no")
                    .foregroundColor(host.sensorHasEnded ? .red : .secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            if let warmupEndsAt = host.warmupEndsAt {
                HStack {
                    Text("Warmup ends:")
                    Spacer()
                    Text(formatG7Time(warmupEndsAt))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                }
            }
            HStack {
                Text("BLE link:")
                Spacer()
                Text(bleLinkText)
                    .foregroundColor(bleLinkColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            HStack {
                Text("Last scan:")
                Spacer()
                Text(signalText)
                    .foregroundColor(signalColor)
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            HStack {
                Text("Stall:")
                Spacer()
                Text(stallText + (WatchLinkStall.shared.fault.map { " · " + ($0 == "dexcom_side" ? "dex" : "trio") } ?? ""))
                    .foregroundColor(stallColor)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            HStack {
                Text("Sensor:")
                Spacer()
                Text(manager?.sensorName ?? "—")
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            HStack {
                Text("Live source:")
                Spacer()
                Text(liveSourceText)
                    .foregroundColor(.cyan)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            HStack {
                Text("Was restored:")
                Spacer()
                Text(formatG7Time(WatchState.shared.bleLastRestoreAt))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
        }
        .font(.caption)
    }

    /// "HH:mm:ss · 123", the value in the user's unit; "—" when the manager has no reading.
    private var lastBleEGVText: String {
        guard let manager, let date = manager.latestReadingTimestamp, date != .distantPast else { return "—" }
        var text = formatG7Time(date)
        if let mgDl = manager.latestReading?.glucose {
            let range = WatchState.shared.glucoseRange
            text += " · " + Decimal(Int(mgDl)).formatted(for: range.isMmol ? .mmolL : .mgdL)
        }
        return text
    }

    /// The manager's lifecycle, for when it has no state text of its own (the ordinary case).
    private var lifecycleText: String {
        guard let manager else { return "—" }
        switch manager.lifecycleState {
        case .ok: return "OK"
        case .searching: return "searching"
        case .unpaired: return "unpaired"
        case .connecting: return "connecting"
        case .warmup: return "warmup"
        case .gracePeriod: return "grace period"
        case .failed: return "failed"
        case .expired: return "expired"
        @unknown default: return "OK"
        }
    }

    /// A fresh reading of the watch's own is what is shown now; a manager merely existing says nothing about readings.
    private var isReadingDirectlyNow: Bool {
        WatchState.shared.shownSource == .own
    }

    /// The host learns of the link from log lines, so it reads down after a relaunch until the next connect; the BLE
    /// snapshot (peripheral state 2 = connected) covers that gap.
    private var sensorLinkIsUp: Bool {
        host.isTalkingToSensor || diag?.activePeripheralStateRaw == 2
    }

    private var liveSourceText: String {
        switch WatchState.shared.shownSource {
        case .own: return "BLE"
        case .phone: return "Phone"
        case .healthKit: return "HK"
        }
    }

    // Peripheral-state name + connect-pending age. `diag` nil (no poll yet) and
    // `activePeripheralStateRaw` nil (no active peripheral) both render "—".
    private var bleLinkText: String {
        WatchDiagnosticsLabels.bleLinkText(
            stateRaw: diag?.activePeripheralStateRaw,
            pendingAgeS: diag?.connectPendingAgeS
        )
    }

    private var bleLinkColor: Color {
        color(for: WatchDiagnosticsLabels.bleLinkTier(
            stateRaw: diag?.activePeripheralStateRaw,
            pendingAgeS: diag?.connectPendingAgeS
        ))
    }

    // RSSI of the last scan discovery, not the live link.
    private var signalText: String {
        WatchDiagnosticsLabels.lastScanText(rssi: diag?.lastDiscoverRSSI, ageS: diag?.secondsSinceLastDiscover)
    }

    private var signalColor: Color {
        color(for: WatchDiagnosticsLabels.lastScanTier(rssi: diag?.lastDiscoverRSSI, ageS: diag?.secondsSinceLastDiscover))
    }

    private func color(for tier: WatchDiagnosticsLabels.Tier) -> Color {
        switch tier {
        case .green: return .green
        case .yellow: return .yellow
        case .red: return .red
        case .secondary: return .secondary
        }
    }

    private var stallText: String {
        switch WatchLinkStall.shared.tier {
        case .none: return "—"
        case .stalled: return "stalled"
        case .unavailable: return "unavailable"
        }
    }

    private var stallColor: Color {
        switch WatchLinkStall.shared.tier {
        case .none: return .green
        case .stalled: return .yellow
        case .unavailable: return .red
        }
    }

    /// Minutes since the watch's own newest reading; -1 when it has none yet.
    private var minutesSinceEGV: Int {
        guard let date = manager?.latestReadingTimestamp, date != .distantPast else { return -1 }
        return max(0, Int(now.timeIntervalSince(date)) / 60)
    }

    private var sinceEGVDisplay: String {
        let m = minutesSinceEGV
        return m < 0 ? "—" : "\(m)m"
    }

    private var sinceEGVColor: Color {
        let m = minutesSinceEGV
        if m < 0 { return .secondary }
        if m < 6 { return .green }
        if m <= 15 { return .yellow }
        return .red
    }

    private func formatG7Time(_ date: Date?) -> String {
        guard let date, date != .distantPast else { return "--" }
        return Self.timeFormatter.string(from: date)
    }

    /// Mirrors `WatchDiagnosticsView.nextReadingCountdown` semantics: "Ns" when in the future,
    /// "⚠️+Ns" when overdue (last connect + cadence has already passed). "--" if no connect yet.
    private func nextConnectCountdown(_ lastConnect: Date?) -> String {
        guard let lastConnect, lastConnect != .distantPast else { return "--" }
        let remaining = Int(lastConnect.addingTimeInterval(Self.expectedCadence).timeIntervalSince(now))
        if remaining < 0 { return "⚠️+\(abs(remaining))s" }
        return "\(remaining)s"
    }
}

// Caller-side ring helpers — fraction of the 5-min cadence elapsed since `reference`,
// clamped to [0, 1] (computed from the existing 1 Hz `now` tick); yellow at 90%, red once overdue.
private func g7CountdownFraction(from reference: Date?, to now: Date) -> Double {
    guard let reference, reference != .distantPast else { return 0 }
    return min(1, max(0, now.timeIntervalSince(reference) / 300))
}

private func g7CountdownRingColor(_ fraction: Double) -> Color {
    if fraction < 0.9 { return .green }
    if fraction < 1.0 { return .yellow }
    return .red
}

// Rounded-rect perimeter traced from TOP-CENTER clockwise, so a caller's
// `.trim(from: 0, to: fraction)` fills clockwise from 12 o'clock without any rotation. y-down
// SwiftUI space. Corner radius + insets are supplied from the live tuning panel. If the arc renders
// counter-clockwise on device, flip the `clockwise:` booleans (geometry is dialed in on-wrist).
private struct EdgeRingShape: Shape {
    var cornerRadius: CGFloat
    var insetX: CGFloat
    var insetY: CGFloat

    func path(in rect: CGRect) -> Path {
        let r = rect.insetBy(dx: insetX, dy: insetY)
        let cr = min(cornerRadius, min(r.width, r.height) / 2)
        var p = Path()
        p.move(to: CGPoint(x: r.midX, y: r.minY)) // top-center
        p.addLine(to: CGPoint(x: r.maxX - cr, y: r.minY)) // top edge -> right
        p.addArc(center: CGPoint(x: r.maxX - cr, y: r.minY + cr), radius: cr,
                 startAngle: .degrees(-90), endAngle: .degrees(0), clockwise: false)
        p.addLine(to: CGPoint(x: r.maxX, y: r.maxY - cr)) // right edge -> bottom
        p.addArc(center: CGPoint(x: r.maxX - cr, y: r.maxY - cr), radius: cr,
                 startAngle: .degrees(0), endAngle: .degrees(90), clockwise: false)
        p.addLine(to: CGPoint(x: r.minX + cr, y: r.maxY)) // bottom edge -> left
        p.addArc(center: CGPoint(x: r.minX + cr, y: r.maxY - cr), radius: cr,
                 startAngle: .degrees(90), endAngle: .degrees(180), clockwise: false)
        p.addLine(to: CGPoint(x: r.minX, y: r.minY + cr)) // left edge -> top
        p.addArc(center: CGPoint(x: r.minX + cr, y: r.minY + cr), radius: cr,
                 startAngle: .degrees(180), endAngle: .degrees(270), clockwise: false)
        p.addLine(to: CGPoint(x: r.midX, y: r.minY)) // close at top-center
        return p
    }
}

#Preview {
    NavigationStack {
        WatchDiagnosticsView()
    }
}

/// The watch log ring's backlog, from the two sequence counters the ring keeps in `UserDefaults`.
enum WatchLogBacklog {
    /// Entries appended but not yet acknowledged by the phone: `nextSeq - 1 - ackedSeq`, never negative.
    static func pendingEntries(nextSeq: UInt64, ackedSeq: UInt64) -> Int {
        let lastSeq = nextSeq > 0 ? nextSeq - 1 : 0
        return lastSeq > ackedSeq ? Int(clamping: lastSeq - ackedSeq) : 0
    }

    static func isClean(pendingEntries: Int, drainFiles: Int) -> Bool {
        pendingEntries == 0 && drainFiles == 0
    }
}

/// Text and colour decisions for the debug screen's BLE link, last-scan and log rows, kept view-free so they can be tested.
enum WatchDiagnosticsLabels {
    enum Tier: Equatable {
        case green, yellow, red, secondary
    }

    /// Peripheral state (CBPeripheralState raw) plus connect-pending age. State 1 without an age is the normal idle
    /// state in direct mode: a pending connect waiting for the sensor's next advertisement.
    static func bleLinkText(stateRaw: Int?, pendingAgeS: Int?) -> String {
        guard let raw = stateRaw else { return "—" }
        switch raw {
        case 0:
            return "disconnected"
        case 1:
            if let age = pendingAgeS {
                return "connecting · \(age)s"
            }
            return "waiting for sensor"
        case 2:
            return "connected"
        case 3:
            return "disconnecting"
        default:
            return "state:\(raw)"
        }
    }

    static func bleLinkTier(stateRaw: Int?, pendingAgeS: Int?) -> Tier {
        guard let raw = stateRaw else { return .secondary }
        if raw == 1 { return pendingAgeS == nil ? .secondary : .yellow }
        return raw == 2 ? .green : .secondary
    }

    /// RSSI of the last scan discovery: "-80 dBm · 15m ago". RSSI 127 (BT "not available") or nil ⇒ "—".
    static func lastScanText(rssi: Int?, ageS: Int?) -> String {
        guard let rssi, rssi != 127 else { return "—" }
        guard let s = ageS else { return "\(rssi) dBm" }
        let ageText = s < 60 ? "\(s)s ago" : "\(s / 60)m ago"
        return "\(rssi) dBm · \(ageText)"
    }

    static func lastScanTier(rssi: Int?, ageS: Int?) -> Tier {
        guard let rssi, rssi != 127 else { return .secondary }
        guard let s = ageS, s <= 300 else { return .secondary }
        if rssi >= -70 { return .green }
        if rssi >= -90 { return .yellow }
        return .red
    }

    /// Pending entries still to send, and the bytes the ring keeps as acknowledged history.
    static func logRingText(pending: Int, bytes: UInt64) -> String {
        "\(pending) to send · \(formatBytes(bytes)) kept"
    }

    static func formatBytes(_ bytes: UInt64) -> String {
        if bytes < 1024 { return "\(bytes) B" }
        return "\(bytes / 1024) KB"
    }
}
