import Foundation

/// Bobble-only options of the Trio Glucose Bobble watch complication. Color, delta and stale threshold
/// follow the shared complication settings. Edited on the phone, sent to the watch in the watch-state
/// message, and handed to the complication through the watch's App Group.
struct GlucoseBobbleComplicationSettings: Codable, Hashable, Sendable {
    var showMinutesAgo: Bool = true

    init(showMinutesAgo: Bool = true) {
        self.showMinutesAgo = showMinutesAgo
    }

    /// Only the current key is listed; stored data may still carry the dropped `colorMode`, `showDelta`,
    /// `backgroundStyle` and `ringStyle` keys, which decoding ignores.
    private enum CodingKeys: String, CodingKey {
        case showMinutesAgo
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = GlucoseBobbleComplicationSettings()

        showMinutesAgo = try container.decodeIfPresent(Bool.self, forKey: .showMinutesAgo) ?? defaults.showMinutesAgo
    }

    static let defaultsKey = "glucoseBobbleComplicationSettings"

    static var sharedDefaults: UserDefaults? {
        guard let suiteName = Bundle.main.object(forInfoDictionaryKey: "AppGroupID") as? String,
              !suiteName.isEmpty
        else {
            return nil
        }
        return UserDefaults(suiteName: suiteName)
    }

    static func load() -> GlucoseBobbleComplicationSettings? {
        guard let data = sharedDefaults?.data(forKey: defaultsKey) else {
            return nil
        }
        return try? JSONDecoder().decode(GlucoseBobbleComplicationSettings.self, from: data)
    }

    func save() {
        guard let defaults = Self.sharedDefaults,
              let data = try? JSONEncoder().encode(self)
        else {
            return
        }
        defaults.set(data, forKey: Self.defaultsKey)
    }
}
