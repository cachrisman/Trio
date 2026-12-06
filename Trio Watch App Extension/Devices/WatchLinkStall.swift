import Foundation
import G7SensorKit

/// Notices when the watch's own sensor link has gone quiet while the phone still delivers readings, so the
/// complication is silently riding the phone's relay. Detection, tier, fault and telemetry only.
///
/// Dropped from the old observer design on purpose:
/// - the Dexcom-side stall notification: its advice was written for an observer that could not restart the link;
/// - the central re-init escalation: the kit no longer offers it, and upstream's 60 s acquisition backstop in
///   `WatchCGMHost` owns recovery.
@MainActor final class WatchLinkStall {
    static let shared = WatchLinkStall()

    enum Tier: String {
        case none
        case stalled
        case unavailable
    }

    private enum Threshold {
        static let softMinutes = 12 // soft stall: own reading older than this
        static let hardMinutes = 30 // hard stall
        static let phoneFreshSeconds: TimeInterval = 7 * 60 // the phone counts as fresh within this
        static let connectRecentSeconds = 15 * 60 // a connect this recent means Trio-side
        static let evaluationInterval: TimeInterval = 5 * 60
    }

    private(set) var tier: Tier = .none
    /// "dexcom_side" or "trio_side" while a stall is flagged.
    private(set) var fault: String?

    private var lastEvaluatedAt: Date?

    private init() {}

    /// Own link stale while the phone is fresh means a stall. Both stale is a system-wide gap, not flagged.
    /// Recent connect but no reading is Trio-side (the link is up and extraction failed); otherwise the sensor's
    /// own link is down, which Trio can only observe.
    nonisolated static func classify(
        staleMinutes: Int,
        phoneFresh: Bool,
        sinceConnectSeconds: Int?
    ) -> (tier: Tier, fault: String?) {
        guard staleMinutes >= Threshold.softMinutes, phoneFresh else { return (.none, nil) }
        let tier: Tier = staleMinutes >= Threshold.hardMinutes ? .unavailable : .stalled
        let dexcomSide = sinceConnectSeconds.map { $0 < 0 || $0 > Threshold.connectRecentSeconds } ?? true
        return (tier, dexcomSide ? "dexcom_side" : "trio_side")
    }

    /// One pass per 5 minutes, so the blocking BLE diagnostics call below stays cheap.
    func evaluate(ownNewestReading: Date?, phoneNewestReading: Date?, now: Date = Date()) {
        if let lastEvaluatedAt, now.timeIntervalSince(lastEvaluatedAt) < Threshold.evaluationInterval { return }

        // No expected sensor (warmup, ended, none): ineligible, not a stall.
        guard let manager = WatchCGMHost.shared.cgmManager as? G7CGMManager, let sensorName = manager.sensorName else {
            clear()
            return
        }
        // Cold launch: nothing to compare yet.
        guard let ownNewestReading else { return }
        lastEvaluatedAt = now

        let staleMinutes = max(0, Int(now.timeIntervalSince(ownNewestReading)) / 60)
        let phoneFresh = phoneNewestReading.map { now.timeIntervalSince($0) < Threshold.phoneFreshSeconds } ?? false
        let sinceConnect = manager.lastConnect.map { Int(now.timeIntervalSince($0)) }
        let result = Self.classify(staleMinutes: staleMinutes, phoneFresh: phoneFresh, sinceConnectSeconds: sinceConnect)

        guard result.tier != .none, let fault = result.fault else {
            clear()
            return
        }
        tier = result.tier
        self.fault = fault

        // `rssi_age_s=-1`: no discovery yet this process. `last_rssi=127`: the Bluetooth "not available" value.
        let diagnostics = manager.sensor.diagnosticsSnapshot()
        let fields = "tier=\(result.tier.rawValue) direct_stale_min=\(staleMinutes) phone_fresh=\(phoneFresh) "
            + "fault=\(fault) since_connect_s=\(sinceConnect ?? -1) "
            + "last_rssi=\(diagnostics.lastDiscoverRSSI ?? 127) rssi_age_s=\(diagnostics.secondsSinceLastDiscover ?? -1)"
        WatchTelemetryRing.shared.enqueue(
            G7StructuredTelemetryLogLine.formatBleModule(
                sensorName: sensorName,
                event: "direct_ble_stall_detected",
                fields: fields
            )
        )
    }

    private func clear() {
        if tier != .none { tier = .none }
        fault = nil
    }
}
