import SwiftUI
import WidgetKit

// MARK: - Provider

struct GlucoseBobbleComplicationProvider: TimelineProvider {
    typealias Entry = TrioGlucoseEntry

    func placeholder(in _: Context) -> TrioGlucoseEntry {
        TrioGlucoseEntry(date: Date(), content: .placeholder(TrioGlucoseProvider.preview))
    }

    func getSnapshot(in context: Context, completion: @escaping (TrioGlucoseEntry) -> Void) {
        if context.isPreview {
            completion(TrioGlucoseEntry(date: Date(), content: .placeholder(TrioGlucoseProvider.preview)))
            return
        }
        let store = TrioComplicationDataStore.shared
        let loaded = Self.loadContent(store: store)
        store.logGlucoseBobbleProviderCall(
            call: "snapshot",
            isPreview: context.isPreview,
            hasSnapshot: loaded.rendered != nil,
            dataAgeSeconds: Self.ageSeconds(since: loaded.rendered?.readingDate),
            loopAgeSeconds: Self.loopAgeSeconds(loaded),
            observedReloadGeneration: Self.telemetryReloadGeneration(store),
            settingsSummary: Self.settingsSummary(loaded.settings, loaded.bobble)
        )
        completion(TrioGlucoseEntry(date: Date(), content: loaded.content))
    }

    func getTimeline(in _: Context, completion: @escaping (Timeline<TrioGlucoseEntry>) -> Void) {
        // fork — record that this complication serviced the current reload generation, so
        // TrioComplicationDataStore does not treat the reload as dropped when this is the only Trio complication on the face.
        let store = TrioComplicationDataStore.shared
        // Read the generation once so the telemetry below reports the one actually recorded.
        let appGroupAvailable = store.isAppGroupAvailable()
        let currentGeneration = appGroupAvailable ? store.currentReloadGeneration() : nil
        // Record only a generation that exists. With none written there is no reload to service, and
        // writing 0 could lower a value the other providers already recorded in the same shared key.
        if let currentGeneration {
            store.recordWidgetObservedGeneration(currentGeneration, kind: ComplicationKind.glucoseBobble.widgetKind)
        }
        let observedReloadGeneration = appGroupAvailable ? (currentGeneration ?? 0) : -1

        let anchor = Self.roundedDownToMinute(Date())
        let loaded = Self.loadContent(store: store)

        // TRIO-120: seconds since this kind's previous run and whether this run carried a newer reading.
        let runInfo = store.recordProviderRun(
            kind: ComplicationKind.glucoseBobble.widgetKind,
            readingEpoch: loaded.rendered.map { Int($0.readingDate.timeIntervalSince1970) },
            // TRIO-126: the content key this run rendered, which the app's open check compares against.
            renderedContentKey: TrioComplicationDataStore.bobbleRenderedContentKey(
                loaded.rendered,
                settingsKey: loaded.settings.bobbleContentKey(loaded.bobble)
            )
        )

        // fork — telemetry for the Glucose Bobble's getTimeline path.
        store.logGlucoseBobbleProviderCall(
            call: "timeline",
            isPreview: false,
            hasSnapshot: loaded.rendered != nil,
            dataAgeSeconds: Self.ageSeconds(since: loaded.rendered?.readingDate),
            loopAgeSeconds: Self.loopAgeSeconds(loaded),
            observedReloadGeneration: observedReloadGeneration,
            settingsSummary: Self.settingsSummary(loaded.settings, loaded.bobble),
            runInfo: runInfo
        )

        if loaded.content.isPlaceholder {
            let entry = TrioGlucoseEntry(date: anchor, content: loaded.content)
            completion(Timeline(entries: [entry], policy: .never))
            return
        }

        let entries = Self.timelineDates(
            anchor: anchor,
            state: loaded.content.state,
            includeLoop: loaded.bobble.ringStyle == .loopStatus,
            includeAge: loaded.bobble.showMinutesAgo
        ).map {
            TrioGlucoseEntry(date: $0, content: loaded.content)
        }
        completion(Timeline(entries: entries, policy: .after(anchor.addingTimeInterval(60 * 60))))
    }

    /// What the Bobble shows: the data store's snapshot when it holds a real reading (it also exists right after an
    /// upgrade from the fork build, before the watch app has saved a ComplicationState), else upstream's saved state,
    /// else a placeholder. The slot settings (Color Mode, Small Line, Mark Stale After) come from the saved state, or the
    /// defaults; the Bobble-only settings (age, background, ring) from their own App Group key, or the defaults. The loop
    /// date, which the store's snapshot does not carry, comes from the saved state and joins the rendered snapshot (and so
    /// the content key) only when the ring shows the loop.
    static func loadContent(store: TrioComplicationDataStore = .shared)
        -> (
            content: ComplicationContent,
            rendered: GlucoseComplicationSnapshot?,
            settings: ComplicationSlotSettings,
            bobble: GlucoseBobbleComplicationSettings
        )
    {
        let saved = ComplicationStore.load()
        let settings = saved?.slotSettings ?? ComplicationSlotSettings()
        let bobble = GlucoseBobbleComplicationSettings.load() ?? GlucoseBobbleComplicationSettings()
        let stored = store.latestSnapshot()
        let rendered = GlucoseComplicationSnapshot.make(from: stored, lastLoopDate: saved?.bobbleKeyLoopDate(bobble))
        if var state = ComplicationState.bobbleState(from: stored, settings: settings, units: saved?.units) {
            state.loopDate = saved?.loopDate
            return (.reading(state), rendered, settings, bobble)
        }
        if let saved {
            return (.reading(saved), nil, settings, bobble)
        }
        return (.placeholder(.placeholder), nil, settings, bobble)
    }

    /// One entry per minute for 30 minutes so the age text advances without a reload, then every 5 minutes through 55
    /// and every 15 minutes through 240 so a multi-hour reload drought stays honest (entries are budget-free), plus the
    /// moments the reading or loop turns stale, when the ring shows the loop, the moments the loop turns late or overdue,
    /// and, when the age is shown, each minute the reading turns older (reading-aligned, so the 5-minute grid cannot miss one).
    static func timelineDates(anchor: Date, state: ComplicationState, includeLoop: Bool = false, includeAge: Bool = false) -> [Date] {
        var offsets = (0 ..< 30).map { $0 * 60 }
        offsets += stride(from: 30, through: 55, by: 5).map { $0 * 60 }
        offsets += stride(from: 60, through: 240, by: 15).map { $0 * 60 }
        let grid = offsets.map { anchor.addingTimeInterval(TimeInterval($0)) }
        var transitions = state.staleTransitionDates(after: anchor, within: 240 * 60)
        if includeLoop {
            transitions += state.loopFreshnessTransitionDates(after: anchor, within: 240 * 60)
        }
        if includeAge {
            transitions += state.ageTransitionDates(after: anchor, within: 240 * 60)
        }
        let all = (grid + transitions).sorted()
        var unique: [Date] = []
        for date in all where unique.last != date {
            unique.append(date)
        }
        return unique
    }

    // Absolute arithmetic, not calendar components: rebuilding a date from local components is
    // ambiguous in the repeated hour when DST ends and can land an hour early.
    static func roundedDownToMinute(_ date: Date) -> Date {
        Date(timeIntervalSinceReferenceDate: (date.timeIntervalSinceReferenceDate / 60).rounded(.down) * 60)
    }

    // fork — telemetry helper: the current reload generation, read only. 0 when the App Group is
    // available but no generation has been written yet; -1 only when the App Group itself is unavailable.
    private static func telemetryReloadGeneration(_ store: TrioComplicationDataStore) -> Int {
        guard store.isAppGroupAvailable() else { return -1 }
        return store.currentReloadGeneration() ?? 0
    }

    // fork — telemetry helper: whole seconds from `date` to now, floored at 0; -1 when `date` is nil.
    private static func ageSeconds(since date: Date?) -> Int {
        guard let date else { return -1 }
        return max(0, Int(Date().timeIntervalSince(date)))
    }

    // fork — telemetry helper: the loop date's age in seconds when the ring shows the loop, else -1.
    private static func loopAgeSeconds(_ loaded: (
        content: ComplicationContent,
        rendered: GlucoseComplicationSnapshot?,
        settings: ComplicationSlotSettings,
        bobble: GlucoseBobbleComplicationSettings
    )) -> Int {
        guard loaded.bobble.ringStyle == .loopStatus, !loaded.content.isPlaceholder else { return -1 }
        return ageSeconds(since: loaded.content.state.loopDate)
    }

    static func settingsSummary(_ settings: ComplicationSlotSettings, _ bobble: GlucoseBobbleComplicationSettings = GlucoseBobbleComplicationSettings()) -> String {
        "color_mode=\(settings.colorMode.rawValue) small_line=\(settings.secondaryValue.rawValue) stale_minutes=\(settings.staleMinutes)"
            + " show_age=\(bobble.showMinutesAgo) background=\(bobble.backgroundStyle.rawValue) ring=\(bobble.ringStyle.rawValue)"
    }
}

// MARK: - Widget Configuration

struct TrioGlucoseBobbleComplication: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: ComplicationKind.glucoseBobble.widgetKind, provider: GlucoseBobbleComplicationProvider()) { entry in
            TrioComplicationEntryView(kind: .glucoseBobble, entry: entry)
        }
        .configurationDisplayName(ComplicationKind.glucoseBobble.displayName)
        .description(ComplicationKind.glucoseBobble.summary)
        .supportedFamilies([.accessoryCircular])
    }
}
