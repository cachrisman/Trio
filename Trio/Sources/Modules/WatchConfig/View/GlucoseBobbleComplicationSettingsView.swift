import CoreData
import SwiftUI

struct GlucoseBobbleComplicationSettingsView: View {
    @ObservedObject var state: WatchConfig.StateModel

    /// The preview tints against a fixed 100 mg/dL target.
    private let previewTargetMgDl: Decimal = 100

    @FetchRequest(fetchRequest: {
        let request: NSFetchRequest<GlucoseStored> = GlucoseStored.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(keyPath: \GlucoseStored.date, ascending: false)]
        request.fetchLimit = 1
        return request
    }())
    private var latestGlucoseReadings: FetchedResults<GlucoseStored>

    @Environment(\.colorScheme) var colorScheme
    @Environment(AppState.self) var appState

    private var liveGlucoseTintColor: Color {
        Trio.getDynamicGlucoseColor(
            glucoseValue: previewGlucoseValue,
            highGlucoseColorValue: colorHighGlucose,
            lowGlucoseColorValue: colorLowGlucose,
            targetGlucose: colorTargetGlucose,
            glucoseColorScheme: state.settingsManager.settings.glucoseColorScheme
        )
    }

    /// Follows the shared Color Mode setting.
    private var sampleGlucoseColor: Color {
        switch state.complicationColorMode {
        case .color: return liveGlucoseTintColor
        case .monochrome: return .white
        }
    }

    private var previewGlucoseValue: Decimal {
        if let latest = latestGlucoseReadings.first {
            let mgdl = Decimal(latest.glucose)
            return state.units == .mgdL ? mgdl : mgdl.asMmolL
        }
        let isMgdL = state.units == .mgdL
        return isMgdL ? 112 : 112.asMmolL
    }

    private var previewGlucoseText: String {
        if let latest = latestGlucoseReadings.first {
            return Decimal(latest.glucose).formatted(for: state.units)
        }
        return Decimal(112).formatted(for: state.units)
    }

    private var colorLowGlucose: Decimal {
        let settings = state.settingsManager.settings
        let isMgdL = state.units == .mgdL
        let hardCodedLow = Decimal(55)
        let low = settings.glucoseColorScheme == .dynamicColor ? hardCodedLow : settings.low
        return isMgdL ? low : low.asMmolL
    }

    private var colorHighGlucose: Decimal {
        let settings = state.settingsManager.settings
        let isMgdL = state.units == .mgdL
        let hardCodedHigh = Decimal(220)
        let high = settings.glucoseColorScheme == .dynamicColor ? hardCodedHigh : settings.high
        return isMgdL ? high : high.asMmolL
    }

    private var colorTargetGlucose: Decimal {
        let isMgdL = state.units == .mgdL
        return isMgdL ? previewTargetMgDl : previewTargetMgDl.asMmolL
    }

    var body: some View {
        Form {
            Section {
                HStack {
                    Spacer()

                    ZStack {
                        Circle()
                            .fill(Color.black)

                        GlucoseBobbleContactView(
                            glucoseText: previewGlucoseText,
                            minutesAgoText: state.glucoseBobbleComplication.showMinutesAgo ? "3m" : nil,
                            deltaText: nil,
                            glucoseColor: sampleGlucoseColor,
                            rotationDegrees: GlucoseBobbleContactView.rotationDegrees(forTrend: "Flat"),
                            trendArrowPlacement: .insideRing,
                            trendArrowCount: 1,
                            showsTrendArrow: true,
                            ringFill: .black
                        )
                        .scaleEffect(120 / GlucoseBobbleContactView.Layout.nativeSize)
                    }
                    .frame(width: 120, height: 120)

                    Spacer()
                }
            }
            .listRowBackground(Color.chart)

            Section(
                header: Text("Glucose Bobble Options"),
                footer: Text(
                    "Color, the delta (Small Line) and when a reading counts as stale follow the Color Mode, Small Line and Mark Stale After settings above."
                )
            ) {
                Toggle("Show Reading Age", isOn: $state.glucoseBobbleComplication.showMinutesAgo)
            }
            .listRowBackground(Color.chart)
        }
        .scrollContentBackground(.hidden)
        .background(appState.trioBackgroundColor(for: colorScheme))
        .navigationTitle("Glucose Bobble Complication")
        .navigationBarTitleDisplayMode(.inline)
    }
}
