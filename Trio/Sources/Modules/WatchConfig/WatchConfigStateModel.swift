import Combine
import ConnectIQ
import LoopKit
import SwiftUI

extension WatchConfig {
    final class StateModel: BaseStateModel<Provider> {
        @Injected() private var garmin: GarminManager!
        @Injected() private var fetchGlucoseManager: FetchGlucoseManager!

        @Published var units: GlucoseUnits = .mgdL
        @Published var devices: [IQDevice] = []
        @Published var confirmBolusFaster = false
        @Published var showForecastWatch = false
        @Published var watchUsageMode: WatchUsageMode = .companion
        @Published var useCriticalAlertsWatch = false
        @Published var watchBatteryToNightscout = false
        /// The CGM can pass its configuration to the watch, which then reads it itself.
        @Published var cgmSharesWithWatch = false
        @Published var cgmName = ""
        @Published var watchReadsSensor = false
        @Published var uploadWatchReadingsToNightscout = false
        @Published var complicationCornerValue: WatchComplicationValue = WatchComplicationDefaults.cornerValue
        @Published var complicationSecondaryValue: WatchComplicationValue = WatchComplicationDefaults.secondaryValue
        @Published var complicationStaleMinutes: Int = WatchComplicationDefaults.staleMinutes
        @Published var complicationColorMode: WatchComplicationColorMode = WatchComplicationDefaults.colorMode
        @Published var complicationRingStops: [ComplicationRingStop] = []
        @Published var glucoseBobbleComplication = GlucoseBobbleComplicationSettings()
        @Published var sleepQuietStart = Date()
        @Published var sleepQuietEnd = Date()

        /// Garmin watch settings containing all watch-related configuration
        @Published var garminSettings = GarminWatchSettings()

        private(set) var preferences = Preferences()

        override func subscribe() {
            preferences = provider.preferences
            units = settingsManager.settings.units

            // Subscribe to the entire garminSettings struct from TrioSettings
            subscribeSetting(\.garminSettings, on: $garminSettings) { garminSettings = $0 }
            subscribeSetting(\.confirmBolusFaster, on: $confirmBolusFaster) { confirmBolusFaster = $0 }
            subscribeSetting(\.showForecastWatch, on: $showForecastWatch) { showForecastWatch = $0 }
            subscribeSetting(\.watchUsageMode, on: $watchUsageMode) { watchUsageMode = $0 }
            subscribeSetting(\.useCriticalAlertsWatch, on: $useCriticalAlertsWatch) { useCriticalAlertsWatch = $0 }
            subscribeSetting(\.uploadWatchReadingsToNightscout, on: $uploadWatchReadingsToNightscout) {
                uploadWatchReadingsToNightscout = $0
            }
            subscribeSetting(\.watchBatteryToNightscout, on: $watchBatteryToNightscout) { watchBatteryToNightscout = $0 }
            subscribeSetting(\.watchComplicationCornerValue, on: $complicationCornerValue) { complicationCornerValue = $0 }
            subscribeSetting(\.watchComplicationSecondaryValue, on: $complicationSecondaryValue) {
                complicationSecondaryValue = $0
            }
            subscribeSetting(\.watchComplicationStaleMinutes, on: $complicationStaleMinutes) { complicationStaleMinutes = $0 }
            subscribeSetting(\.watchComplicationColorMode, on: $complicationColorMode) { complicationColorMode = $0 }
            subscribeSetting(\.glucoseBobbleComplication, on: $glucoseBobbleComplication) { glucoseBobbleComplication = $0 }
            complicationRingStops = Self.previewRingStops(for: settingsManager.settings)

            let sleepMode = SleepModeProvider.shared
            sleepQuietStart = Self.date(fromMinutes: sleepMode.quietStartMinutes)
            sleepQuietEnd = Self.date(fromMinutes: sleepMode.quietEndMinutes)
            $sleepQuietStart
                .dropFirst()
                .removeDuplicates()
                .sink { SleepModeProvider.shared.quietStartMinutes = Self.minutes(from: $0) }
                .store(in: &lifetime)
            $sleepQuietEnd
                .dropFirst()
                .removeDuplicates()
                .sink { SleepModeProvider.shared.quietEndMinutes = Self.minutes(from: $0) }
                .store(in: &lifetime)

            devices = garmin.devices
            refreshWatchSensor()
        }

        private static func date(fromMinutes minutes: Int) -> Date {
            Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: Date()) ?? Date()
        }

        private static func minutes(from date: Date) -> Int {
            let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
            return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        }

        /// The CGM manager's own Read on Apple Watch is the source; this only shows it.
        func refreshWatchSensor() {
            let cgm = fetchGlucoseManager.cgmManager
            cgmSharesWithWatch = cgm is DeviceConfigurationSharing
            cgmName = cgm?.localizedTitle ?? ""
            watchReadsSensor = (cgm as? DeviceConfigurationSharing)?.isConfigurationSharingEnabled ?? false
        }

        static func previewRingStops(for settings: TrioSettings) -> [ComplicationRingStop] {
            let isDynamic = settings.glucoseColorScheme == .dynamicColor
            return Trio.complicationRingStops(
                highGlucoseColorValue: isDynamic ? Decimal(220) : settings.high,
                lowGlucoseColorValue: isDynamic ? Decimal(55) : settings.low,
                targetGlucose: Decimal(100),
                glucoseColorScheme: settings.glucoseColorScheme
            )
        }

        /// Prompts the user to select Garmin devices and updates the device list
        func selectGarminDevices() {
            garmin.selectDevices()
                .receive(on: DispatchQueue.main)
                .weakAssign(to: \.devices, on: self)
                .store(in: &lifetime)
        }

        /// Updates the Garmin manager with the current device list
        func deleteGarminDevice() {
            garmin.updateDeviceList(devices)
        }

        /// Handles watchface selection changes by automatically disabling data transmission
        /// to allow the user to switch watchfaces on their Garmin device without data conflicts
        func handleWatchfaceChange() {
            garminSettings.isWatchfaceDataEnabled = false
        }

        /// Resumes data transmission after user confirms they have switched watchface on their device
        func resumeDataTransmission() {
            garminSettings.isWatchfaceDataEnabled = true
        }
    }
}

extension WatchConfig.StateModel: SettingsObserver {
    func settingsDidChange(_ settings: TrioSettings) {
        units = settings.units
        complicationRingStops = Self.previewRingStops(for: settings)
    }
}
