import Foundation

/// Kill switches for the fork's own layers. They never touch upstream behaviour, and they are read
/// in the watch app process only (plain `UserDefaults.standard`, not the App Group), so the
/// complication extension does not see them.
enum WatchForkSwitch: String, CaseIterable {
    case ingest
    case gating
    case healthKitFallback

    private var key: String {
        switch self {
        case .ingest: "Trio.fork.ingestDisabled"
        case .gating: "Trio.fork.gatingDisabled"
        case .healthKitFallback: "Trio.fork.healthKitFallbackDisabled"
        }
    }

    var isDisabled: Bool {
        UserDefaults.standard.bool(forKey: key)
    }

    var isEnabled: Bool {
        !isDisabled
    }

    func setDisabled(_ disabled: Bool) {
        UserDefaults.standard.set(disabled, forKey: key)
    }

    var title: String {
        switch self {
        case .ingest: "Reading ingest"
        case .gating: "Reload gating"
        case .healthKitFallback: "HealthKit fallback"
        }
    }

    var detail: String {
        switch self {
        case .ingest: "Off: readings no longer feed the history and the complication store."
        case .gating: "Off: the Bobble content gate and the open/close refresh let every reload through."
        case .healthKitFallback: "Off: the watch no longer falls back to HealthKit glucose."
        }
    }
}
