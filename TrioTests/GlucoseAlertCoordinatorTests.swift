import Foundation
import Testing
import UserNotifications

@testable import Trio

@Suite("Trio Alerts: GlucoseAlertCoordinator breach/retract") struct GlucoseAlertCoordinatorTests {
    @Test("low breaches at or below threshold 70") func lowBreach() {
        #expect(GlucoseAlertCoordinator.breached(type: .low, latestMgDL: 70, thresholdMgDL: 70))
        #expect(!GlucoseAlertCoordinator.breached(type: .low, latestMgDL: 71, thresholdMgDL: 70))
    }

    @Test("low retracts only at threshold + margin (70 + 5)") func lowRetract() {
        #expect(!GlucoseAlertCoordinator.shouldRetract(
            type: .low, latestMgDL: 74, thresholdMgDL: 70, recoveryMarginMgDL: 5
        ))
        #expect(GlucoseAlertCoordinator.shouldRetract(
            type: .low, latestMgDL: 75, thresholdMgDL: 70, recoveryMarginMgDL: 5
        ))
    }

    @Test("urgentLow breaches at or below threshold 54") func urgentLowBreach() {
        #expect(GlucoseAlertCoordinator.breached(type: .urgentLow, latestMgDL: 54, thresholdMgDL: 54))
        #expect(!GlucoseAlertCoordinator.breached(type: .urgentLow, latestMgDL: 55, thresholdMgDL: 54))
    }

    @Test("high breaches at or above threshold 270") func highBreach() {
        #expect(GlucoseAlertCoordinator.breached(type: .high, latestMgDL: 270, thresholdMgDL: 270))
        #expect(!GlucoseAlertCoordinator.breached(type: .high, latestMgDL: 269, thresholdMgDL: 270))
    }

    @Test("high retracts only at threshold - margin (270 - 5)") func highRetract() {
        #expect(!GlucoseAlertCoordinator.shouldRetract(
            type: .high, latestMgDL: 266, thresholdMgDL: 270, recoveryMarginMgDL: 5
        ))
        #expect(GlucoseAlertCoordinator.shouldRetract(
            type: .high, latestMgDL: 265, thresholdMgDL: 270, recoveryMarginMgDL: 5
        ))
    }

    @Test(
        "type priority order: urgentLow < low < fallingFast < forecastedLow < high < risingFast < carbsRequired"
    ) func priorityOrder() {
        #expect(GlucoseAlertType.urgentLow.priority == 0)
        #expect(GlucoseAlertType.low.priority == 1)
        #expect(GlucoseAlertType.fallingFast.priority == 2)
        #expect(GlucoseAlertType.forecastedLow.priority == 3)
        #expect(GlucoseAlertType.high.priority == 4)
        #expect(GlucoseAlertType.risingFast.priority == 5)
        #expect(GlucoseAlertType.carbsRequired.priority == 6)
        #expect(GlucoseAlertType.urgentLow.priority < GlucoseAlertType.low.priority)
    }

    @Test("shouldRetract uses the default 5 mg/dL margin when omitted") func defaultMarginWiring() {
        #expect(GlucoseAlertCoordinator.shouldRetract(type: .low, latestMgDL: 75, thresholdMgDL: 70))
        #expect(!GlucoseAlertCoordinator.shouldRetract(type: .low, latestMgDL: 74, thresholdMgDL: 70))
    }

    // MARK: - Carbs Required predicates (mg/dL-based gates are no-ops)

    /// Carbs Required is determination-driven (`evaluateCarbsRequired(_:)`),
    /// not reading-driven. The shared mg/dL `breached` predicate must never
    /// return true for it, regardless of value / threshold combination.
    @Test("carbsRequired never breaches via the mg/dL predicate") func carbsRequiredNeverBreaches() {
        #expect(!GlucoseAlertCoordinator.breached(type: .carbsRequired, latestMgDL: 0, thresholdMgDL: 0))
        #expect(!GlucoseAlertCoordinator.breached(type: .carbsRequired, latestMgDL: 200, thresholdMgDL: 10))
        #expect(!GlucoseAlertCoordinator.breached(type: .carbsRequired, latestMgDL: 10, thresholdMgDL: 200))
    }

    @Test("carbsRequired never retracts via the mg/dL predicate") func carbsRequiredNeverRetractsViaMgDL() {
        #expect(!GlucoseAlertCoordinator.shouldRetract(
            type: .carbsRequired, latestMgDL: 100, thresholdMgDL: 10, recoveryMarginMgDL: 5
        ))
        #expect(!GlucoseAlertCoordinator.shouldRetract(
            type: .carbsRequired, latestMgDL: 0, thresholdMgDL: 50, recoveryMarginMgDL: 5
        ))
    }

    // MARK: - Falling / Rising Fast rate

    private static func readings(_ values: [Decimal], every minutes: Double) -> [(date: Date, glucose: Decimal)] {
        let now = Date()
        return values.enumerated().map { index, value in
            (date: now.addingTimeInterval(-Double(index) * minutes * 60), glucose: value)
        }
    }

    @Test("5-min readings: 45 mg/dL over 15 min is -15 mg/dL per 5 min") func rateFiveMinuteCadence() {
        let rate = GlucoseAlertCoordinator.rateMgDLPer5Minutes(readings: Self.readings([100, 115, 130, 145], every: 5))
        #expect(rate == -15)
    }

    @Test("1-min readings use the oldest reading within 15 min") func rateOneMinuteCadence() {
        let values = (0 ... 20).map { Decimal(100 + 2 * $0) }
        let rate = GlucoseAlertCoordinator.rateMgDLPer5Minutes(readings: Self.readings(values, every: 1))
        #expect(rate == -10)
    }

    @Test("Fewer than 3 readings or a span under 10 min gives no rate") func rateNeedsEnoughData() {
        #expect(GlucoseAlertCoordinator.rateMgDLPer5Minutes(readings: Self.readings([100, 130], every: 10)) == nil)
        #expect(GlucoseAlertCoordinator.rateMgDLPer5Minutes(readings: Self.readings([100, 110, 120], every: 4)) == nil)
        #expect(GlucoseAlertCoordinator.rateMgDLPer5Minutes(readings: []) == nil)
    }

    @Test("5-min readings: rising 30 mg/dL over 15 min is +10 mg/dL per 5 min") func rateRising() {
        let rate = GlucoseAlertCoordinator.rateMgDLPer5Minutes(readings: Self.readings([160, 150, 140, 130], every: 5))
        #expect(rate == 10)
    }

    @Test("No rate once a rise levels off") func rateNilAfterPeaking() {
        #expect(GlucoseAlertCoordinator.rateMgDLPer5Minutes(readings: Self.readings([155, 160, 140, 130], every: 5)) == nil)
    }

    @Test("No rate once the latest reading stops falling") func rateNilAfterBottomingOut() {
        #expect(GlucoseAlertCoordinator.rateMgDLPer5Minutes(readings: Self.readings([105, 100, 130, 145], every: 5)) == nil)
        #expect(GlucoseAlertCoordinator.rateMgDLPer5Minutes(readings: Self.readings([100, 100, 130, 145], every: 5)) == nil)
    }

    private static func recentReadings(
        _ values: [Decimal],
        every minutes: Double,
        newestAge: TimeInterval = 0,
        now: Date
    ) -> [(date: Date, glucose: Decimal, isManual: Bool, direction: BloodGlucose.Direction?)] {
        values.enumerated().map { index, value in
            (
                date: now.addingTimeInterval(-newestAge - Double(index) * minutes * 60),
                glucose: value,
                isManual: false,
                direction: .singleDown
            )
        }
    }

    @Test("latest reading carries the rate, and its per-minute delta is the rate over 5") func latestReadingCarriesRate() throws {
        let now = Date()
        let result = try #require(GlucoseAlertCoordinator.latestReading(
            from: Self.recentReadings([100, 115, 130, 145], every: 5, now: now),
            now: now
        ))
        #expect(result.reading.mgdl == 100)
        #expect(result.rateMgDLPer5Minutes == -15)
        #expect(result.reading.deltaPerMinute == -3)
        #expect(result.reading.direction == .singleDown)
    }

    @Test("latest reading has no rate or per-minute delta once the latest step opposes the trend")
    func latestReadingNilRateWhenBottomingOut() throws {
        let now = Date()
        let result = try #require(GlucoseAlertCoordinator.latestReading(
            from: Self.recentReadings([105, 100, 130, 145], every: 5, now: now),
            now: now
        ))
        #expect(result.reading.mgdl == 105)
        #expect(result.rateMgDLPer5Minutes == nil)
        #expect(result.reading.deltaPerMinute == nil)
    }

    @Test("latest reading omits the per-minute delta when the newest reading is manual")
    func latestReadingManualOmitsDelta() throws {
        let now = Date()
        var readings: [(date: Date, glucose: Decimal, isManual: Bool, direction: BloodGlucose.Direction?)] = [
            (date: now.addingTimeInterval(-2 * 60), glucose: 90, isManual: true, direction: nil)
        ]
        readings += Self.recentReadings([100, 115, 130, 145], every: 5, newestAge: 5 * 60, now: now)
        let result = try #require(GlucoseAlertCoordinator.latestReading(from: readings, now: now))
        #expect(result.reading.mgdl == 90)
        #expect(result.rateMgDLPer5Minutes == -15)
        #expect(result.reading.deltaPerMinute == nil)
    }

    @Test("latest reading is nil when the newest reading is older than 12 min") func latestReadingStale() {
        let now = Date()
        let readings = Self.recentReadings([100, 115, 130, 145], every: 5, newestAge: 13 * 60, now: now)
        #expect(GlucoseAlertCoordinator.latestReading(from: readings, now: now) == nil)
    }

    @Test("Gap: readings past the 15-min window are ignored") func rateIgnoresOldReadings() {
        let now = Date()
        let readings: [(date: Date, glucose: Decimal)] = [
            (now, 100), (now.addingTimeInterval(-5 * 60), 110), (now.addingTimeInterval(-10 * 60), 120),
            (now.addingTimeInterval(-25 * 60), 250)
        ]
        #expect(GlucoseAlertCoordinator.rateMgDLPer5Minutes(readings: readings) == -10)
    }

    private static func rateBreached(
        _ type: GlucoseAlertType,
        rate: Decimal?,
        threshold: Decimal = 10,
        latest: Decimal = 120,
        limit: Decimal? = 140
    ) -> Bool {
        GlucoseAlertCoordinator.rateBreached(
            type: type,
            rateMgDLPer5Minutes: rate,
            thresholdMgDLPer5Minutes: threshold,
            latestMgDL: latest,
            glucoseLimitMgDL: limit
        )
    }

    @Test("Falling Fast breaches at or faster than the selected rate") func fallingFastBreach() {
        #expect(Self.rateBreached(.fallingFast, rate: -10))
        #expect(!Self.rateBreached(.fallingFast, rate: -9.9))
        #expect(!Self.rateBreached(.fallingFast, rate: 10))
        #expect(!Self.rateBreached(.fallingFast, rate: nil))
    }

    @Test("Falling Fast fires only at or below its glucose limit") func fallingFastGlucoseLimit() {
        #expect(Self.rateBreached(.fallingFast, rate: -15, latest: 140, limit: 140))
        #expect(!Self.rateBreached(.fallingFast, rate: -15, latest: 141, limit: 140))
        #expect(Self.rateBreached(.fallingFast, rate: -15, latest: 250, limit: nil))
    }

    @Test("Rising Fast breaches at or faster than the selected rate") func risingFastBreach() {
        #expect(Self.rateBreached(.risingFast, rate: 10, latest: 160))
        #expect(!Self.rateBreached(.risingFast, rate: 9.9, latest: 160))
        #expect(!Self.rateBreached(.risingFast, rate: -15, latest: 160))
    }

    @Test("Rising Fast fires only at or above its glucose limit") func risingFastGlucoseLimit() {
        #expect(Self.rateBreached(.risingFast, rate: 15, latest: 140, limit: 140))
        #expect(!Self.rateBreached(.risingFast, rate: 15, latest: 139, limit: 140))
        #expect(Self.rateBreached(.risingFast, rate: 15, latest: 80, limit: nil))
    }

    @Test("Level types never breach on rate") func levelTypesIgnoreRate() {
        #expect(!Self.rateBreached(.low, rate: -50, threshold: 70, latest: 60))
        #expect(!Self.rateBreached(.high, rate: 50, threshold: 270, latest: 300))
    }

    @Test("Falling Fast retracts once the fall slows by 5 mg/dL per 5 min or the rate is unknown") func fallingFastRetract() {
        #expect(
            !GlucoseAlertCoordinator
                .rateShouldRetract(type: .fallingFast, rateMgDLPer5Minutes: -5, thresholdMgDLPer5Minutes: 10)
        )
        #expect(
            GlucoseAlertCoordinator
                .rateShouldRetract(type: .fallingFast, rateMgDLPer5Minutes: -4.9, thresholdMgDLPer5Minutes: 10)
        )
        #expect(
            GlucoseAlertCoordinator
                .rateShouldRetract(type: .fallingFast, rateMgDLPer5Minutes: nil, thresholdMgDLPer5Minutes: 10)
        )
    }

    @Test("Rising Fast retracts once the rise slows by 5 mg/dL per 5 min or the rate is unknown") func risingFastRetract() {
        #expect(
            !GlucoseAlertCoordinator
                .rateShouldRetract(type: .risingFast, rateMgDLPer5Minutes: 5, thresholdMgDLPer5Minutes: 10)
        )
        #expect(
            GlucoseAlertCoordinator
                .rateShouldRetract(type: .risingFast, rateMgDLPer5Minutes: 4.9, thresholdMgDLPer5Minutes: 10)
        )
        #expect(
            GlucoseAlertCoordinator
                .rateShouldRetract(type: .risingFast, rateMgDLPer5Minutes: nil, thresholdMgDLPer5Minutes: 10)
        )
    }

    @Test("Rate alarms never breach or retract via the mg/dL predicates") func rateTypesIgnoreLevelPredicates() {
        for type in [GlucoseAlertType.fallingFast, .risingFast] {
            #expect(!GlucoseAlertCoordinator.breached(type: type, latestMgDL: 40, thresholdMgDL: 3))
            #expect(!GlucoseAlertCoordinator.breached(type: type, latestMgDL: 400, thresholdMgDL: 3))
            #expect(!GlucoseAlertCoordinator.shouldRetract(type: type, latestMgDL: 400, thresholdMgDL: 3))
        }
    }
}

/// Guards the #1428 invariant: "Use CGM App Alerts" suppression applies to
/// reading-driven alarms only. A CGM app can alarm on the current reading,
/// but it cannot compute Trio's oref forecast or carbsReq, so those alarms
/// must stay armed — which is also what the settings screen shows the user,
/// since only reading-driven types move into the "Handled by CGM App" section.
@Suite("Trio Alerts: CGM-ownership suppression scope") struct CGMOwnershipSuppressionScopeTests {
    @Test("Forecast and carbs-required alarms are not reading-driven") func determinationDrivenTypes() {
        #expect(!GlucoseAlertType.forecastedLow.isReadingDriven)
        #expect(!GlucoseAlertType.carbsRequired.isReadingDriven)
    }

    @Test("Only high/low/urgentLow/fallingFast/risingFast are reading-driven") func readingDrivenSetIsExact() {
        let readingDriven = Set(GlucoseAlertType.allCases.filter(\.isReadingDriven))
        #expect(readingDriven == [.high, .low, .urgentLow, .fallingFast, .risingFast])
    }

    @Test("CGM-owned retraction keeps determination-driven alarms firing") func retractsOnlyReadingDrivenAlarms() {
        let urgentLow = GlucoseAlert(type: .urgentLow)
        let low = GlucoseAlert(type: .low)
        let forecastedLow = GlucoseAlert(type: .forecastedLow)
        let high = GlucoseAlert(type: .high)
        let carbsRequired = GlucoseAlert(type: .carbsRequired)
        let alarms = [urgentLow, low, forecastedLow, high, carbsRequired]
        let firing = Set(alarms.map(\.id))

        let result = GlucoseAlertCoordinator.alarmsToRetractWhenCGMOwnsAlerts(firing: firing, in: alarms)

        #expect(result.map(\.id) == [urgentLow.id, low.id, high.id])
        #expect(!result.contains(forecastedLow))
        #expect(!result.contains(carbsRequired))
    }

    @Test("CGM-owned retraction skips reading-driven alarms that are not firing") func skipsNonFiringReadingDrivenAlarms() {
        let low = GlucoseAlert(type: .low)
        let high = GlucoseAlert(type: .high)

        let result = GlucoseAlertCoordinator.alarmsToRetractWhenCGMOwnsAlerts(firing: [high.id], in: [low, high])

        #expect(result == [high])
    }

    @Test("CGM-owned retraction with empty firing set returns nothing") func emptyFiringSetReturnsNothing() {
        let alarms = [GlucoseAlert(type: .urgentLow), GlucoseAlert(type: .low), GlucoseAlert(type: .high)]

        let result = GlucoseAlertCoordinator.alarmsToRetractWhenCGMOwnsAlerts(firing: [], in: alarms)

        #expect(result.isEmpty)
    }
}

@Suite("Trio Alerts: Carbs Required notification") struct CarbsRequiredNotificationTests {
    private final class Spy {
        var stored: [Decimal] = []
        var shouldThrow = false
    }

    private func makeHandler(spy: Spy, maxCarbs: Decimal = 100) -> CarbsRequiredLogHandler {
        let suite = "CarbsRequiredNotificationTests.\(UUID().uuidString)"
        return CarbsRequiredLogHandler(
            store: UserDefaultsLoggedCarbsAlertStore(defaults: UserDefaults(suiteName: suite)!),
            maxCarbs: { maxCarbs },
            storeCarbs: { grams in
                if spy.shouldThrow { throw CancellationError() }
                spy.stored.append(grams)
            }
        )
    }

    @Test("category lists Log Carbs first, then 15 min / 1 hr / 3 hrs, no 6 hr") func categoryActions() {
        let category = NotificationCategoryFactory.createCarbsRequiredCategory()
        #expect(category.identifier == NotificationCategoryIdentifier.carbsRequired.rawValue)
        #expect(category.actions.map(\.identifier) == [
            CarbsRequiredNotification.logCarbsActionIdentifier,
            NotificationResponseAction.snooze15.rawValue,
            NotificationResponseAction.snooze1hr.rawValue,
            NotificationResponseAction.snooze3hr.rawValue
        ])
        #expect(category.actions.first?.options.contains(.authenticationRequired) == true)
        #expect(category.actions.first?.options.contains(.foreground) == false)
    }

    @Test("shared category keeps all four snoozes and no Log Carbs") func sharedCategoryUnchanged() {
        let category = NotificationCategoryFactory.createGlucoseCategory()
        #expect(category.identifier == NotificationCategoryIdentifier.trioAlert.rawValue)
        #expect(category.actions.map(\.identifier) == [
            NotificationResponseAction.snooze15.rawValue,
            NotificationResponseAction.snooze1hr.rawValue,
            NotificationResponseAction.snooze3hr.rawValue,
            NotificationResponseAction.snooze6hr.rawValue
        ])
    }

    private func reading(
        _ mgdl: Decimal = 75,
        delta: Decimal? = nil,
        direction: BloodGlucose.Direction? = nil
    ) -> GlucoseAlertCoordinator.LatestReading {
        .init(mgdl: mgdl, direction: direction, deltaPerMinute: delta, date: Date())
    }

    private func clause(
        _ mgdl: Decimal = 102,
        delta: Decimal? = nil,
        direction: BloodGlucose.Direction? = nil,
        units: GlucoseUnits = .mgdL,
        showDelta: Bool = true,
        showTrend: Bool = true
    ) -> String {
        GlucoseAlertCoordinator.readingClause(
            mgdl: mgdl,
            deltaPerMinute: delta,
            direction: direction,
            units: units,
            showDelta: showDelta,
            showTrend: showTrend
        )
    }

    @Test("reading clause shows delta and trend in mg/dL") func clauseMgdL() {
        #expect(clause(delta: Decimal(string: "-4.6")!, direction: .fortyFiveDown) == "102 mg/dL (-4.6/min), falling slowly")
    }

    @Test("reading clause omits delta and trend when toggled off") func clauseToggles() {
        let delta = Decimal(string: "-4.6")!
        #expect(clause(delta: delta, direction: .fortyFiveDown, showDelta: false) == "102 mg/dL, falling slowly")
        #expect(clause(delta: delta, direction: .fortyFiveDown, showTrend: false) == "102 mg/dL (-4.6/min)")
        #expect(clause(delta: delta, direction: .fortyFiveDown, showDelta: false, showTrend: false) == "102 mg/dL")
    }

    @Test("reading clause signs a positive delta") func clausePositiveDelta() {
        #expect(clause(delta: Decimal(string: "1.2")!, direction: .singleUp) == "102 mg/dL (+1.2/min), rising")
        #expect(clause(delta: 0, direction: .flat) == "102 mg/dL (+0.0/min), steady")
    }

    @Test("reading clause converts delta to mmol/L with two digits") func clauseMmolL() {
        let text = clause(180, delta: Decimal(string: "-2.0")!, direction: .doubleDown, units: .mmolL)
        #expect(text.contains("mmol/L (-0.11/min), falling quickly"))
    }

    @Test("reading clause skips a nil delta and an unmapped direction") func clauseMissingParts() {
        #expect(clause(delta: nil, direction: .flat) == "102 mg/dL, steady")
        #expect(clause(delta: 1, direction: nil) == "102 mg/dL (+1.0/min)")
        #expect(clause(delta: 1, direction: .notComputable) == "102 mg/dL (+1.0/min)")
        #expect(clause(delta: 1, direction: .none) == "102 mg/dL (+1.0/min)")
    }

    @Test("carbs body equals the plain text with Show Current Glucose off, even with a reading") func carbsBodyOff() {
        let configuration = GlucoseAlertConfiguration(showGlucoseDelta: true, showTrendDescription: true)
        let withReading = GlucoseAlertCoordinator.carbsRequiredBody(
            grams: 26, reading: reading(delta: -1, direction: .singleDown), configuration: configuration, units: .mgdL
        )
        let plain = String(format: String(localized: "To prevent LOW required %d g of carbs"), 26)
        #expect(withReading == plain)
    }

    @Test("carbs body appends glucose with Show Current Glucose on") func carbsBodyOn() {
        let configuration = GlucoseAlertConfiguration(
            showCurrentGlucose: true, showGlucoseDelta: true, showTrendDescription: true
        )
        let text = GlucoseAlertCoordinator.carbsRequiredBody(
            grams: 26, reading: reading(75, delta: Decimal(string: "-1.5")!, direction: .singleDown),
            configuration: configuration, units: .mgdL
        )
        #expect(text.contains("26"))
        #expect(text.hasSuffix(". Glucose 75 mg/dL (-1.5/min), falling."))
    }

    @Test("carbs body without a reading has no glucose even when on") func carbsBodyNoReading() {
        let configuration = GlucoseAlertConfiguration(showCurrentGlucose: true)
        let text = GlucoseAlertCoordinator.carbsRequiredBody(
            grams: 26, reading: nil, configuration: configuration, units: .mgdL
        )
        #expect(text.contains("26"))
        #expect(!text.contains("mg/dL"))
    }

    @Test("forecast body is the plain prediction with the toggle off") func forecastBodyOff() {
        let text = GlucoseAlertCoordinator.forecastedLowBody(
            minutes: 10, thresholdMgDL: 72, reading: reading(60), configuration: GlucoseAlertConfiguration(), units: .mgdL
        )
        #expect(text == "Your glucose may go below 72 mg/dL in 10 min.")
    }

    @Test("forecast body prefixes the glucose with the toggle on") func forecastBodyOn() {
        let configuration = GlucoseAlertConfiguration(
            showCurrentGlucose: true, showGlucoseDelta: true, showTrendDescription: true
        )
        let text = GlucoseAlertCoordinator.forecastedLowBody(
            minutes: 15, thresholdMgDL: 72,
            reading: reading(102, delta: Decimal(string: "-4.6")!, direction: .fortyFiveDown),
            configuration: configuration, units: .mgdL
        )
        #expect(text == "Glucose 102 mg/dL (-4.6/min), falling slowly. Your glucose may go below 72 mg/dL in 15 min.")
    }

    @Test("forecast body says already below when the reading is under the threshold") func forecastBodyAlreadyBelow() {
        let configuration = GlucoseAlertConfiguration(showCurrentGlucose: true)
        let text = GlucoseAlertCoordinator.forecastedLowBody(
            minutes: 5, thresholdMgDL: 72, reading: reading(70), configuration: configuration, units: .mgdL
        )
        #expect(text == "Glucose 70 mg/dL. Your glucose is already below 72 mg/dL.")
        let atThreshold = GlucoseAlertCoordinator.forecastedLowBody(
            minutes: 5, thresholdMgDL: 72, reading: reading(72), configuration: configuration, units: .mgdL
        )
        #expect(atThreshold.hasSuffix("Your glucose may go below 72 mg/dL in 5 min."))
    }

    @Test("amount and alert id round-trip through userInfo") func payloadRoundTrip() {
        let info = CarbsRequiredNotification.userInfo(grams: 26, alertID: "abc")
        let payload = CarbsRequiredNotification.payload(from: info)
        #expect(payload.grams == 26)
        #expect(payload.alertID == "abc")
    }

    @Test("logs the amount from the notification") func logsAmount() async {
        let spy = Spy()
        let outcome = await makeHandler(spy: spy).log(grams: 26, alertID: "a1")
        #expect(outcome == .logged)
        #expect(spy.stored == [26])
    }

    @Test("a repeated log with the same alert id is stored once") func duplicateIgnored() async {
        let spy = Spy()
        let handler = makeHandler(spy: spy)
        _ = await handler.log(grams: 26, alertID: "a1")
        #expect(await handler.log(grams: 26, alertID: "a1") == .alreadyLogged)
        #expect(await handler.log(grams: 15, alertID: "a2") == .logged)
        #expect(spy.stored == [26, 15])
    }

    @Test("missing or zero grams, or no alert id, is rejected") func invalidRejected() async {
        let spy = Spy()
        let handler = makeHandler(spy: spy)
        #expect(await handler.log(grams: nil, alertID: "a1") == .invalidRequest)
        #expect(await handler.log(grams: 0, alertID: "a1") == .invalidRequest)
        #expect(await handler.log(grams: 26, alertID: nil) == .invalidRequest)
        #expect(spy.stored.isEmpty)
    }

    @Test("a failed write does not block a retry of the same alert") func failedWriteAllowsRetry() async {
        let spy = Spy()
        let handler = makeHandler(spy: spy)
        spy.shouldThrow = true
        #expect(await handler.log(grams: 26, alertID: "a1") == .failed)
        spy.shouldThrow = false
        #expect(await handler.log(grams: 26, alertID: "a1") == .logged)
        #expect(spy.stored == [26])
    }

    @Test("amount above Max Carbs is rejected: not stored, alert not marked") func exceedsMaxCarbsRejected() async {
        let spy = Spy()
        let suite = UserDefaults(suiteName: "CarbsRequiredNotificationTests.\(UUID().uuidString)")!
        var max: Decimal = 20
        let handler = CarbsRequiredLogHandler(
            store: UserDefaultsLoggedCarbsAlertStore(defaults: suite),
            maxCarbs: { max },
            storeCarbs: { spy.stored.append($0) }
        )
        #expect(await handler.log(grams: 26, alertID: "a1") == .exceedsMaxCarbs)
        #expect(spy.stored.isEmpty)
        // Not marked: once the limit allows it, the same alert can still be logged, at the exact amount.
        max = 30
        #expect(await handler.log(grams: 26, alertID: "a1") == .logged)
        #expect(spy.stored == [26])
    }

    @Test("amount equal to Max Carbs is logged unchanged") func atMaxCarbsLogged() async {
        let spy = Spy()
        #expect(await makeHandler(spy: spy, maxCarbs: 20).log(grams: 20, alertID: "a1") == .logged)
        #expect(spy.stored == [20])
    }

    @Test("fractional grams are rejected") func fractionalRejected() async {
        let spy = Spy()
        #expect(await makeHandler(spy: spy).log(grams: 12.5, alertID: "a1") == .invalidRequest)
        #expect(spy.stored.isEmpty)
    }

    @Test("two handler entry points sharing a defaults suite dedupe the same alert") func guardSharedAcrossHandlers() async {
        let spy = Spy()
        let defaults = UserDefaults(suiteName: "CarbsRequiredNotificationTests.\(UUID().uuidString)")!
        func make() -> CarbsRequiredLogHandler {
            CarbsRequiredLogHandler(
                store: UserDefaultsLoggedCarbsAlertStore(defaults: defaults),
                maxCarbs: { 100 },
                storeCarbs: { spy.stored.append($0) }
            )
        }
        let phone = make()
        let watch = make()
        async let first = phone.log(grams: 26, alertID: "a1")
        async let second = watch.log(grams: 26, alertID: "a1")
        let outcomes = await [first, second]
        #expect(outcomes.filter { $0 == .logged }.count == 1)
        #expect(outcomes.filter { $0 == .alreadyLogged }.count == 1)
        #expect(spy.stored == [26])
    }

    @Test("logged alert ids persist and expire after 24 h") func storePersistsAndPrunes() {
        let defaults = UserDefaults(suiteName: "CarbsRequiredNotificationTests.\(UUID().uuidString)")!
        let t0 = Date(timeIntervalSince1970: 1_000_000)
        #expect(UserDefaultsLoggedCarbsAlertStore(defaults: defaults).markLogged("a1", now: t0))
        let reopened = UserDefaultsLoggedCarbsAlertStore(defaults: defaults)
        #expect(!reopened.markLogged("a1", now: t0.addingTimeInterval(60)))
        #expect(reopened.markLogged("a1", now: t0.addingTimeInterval(25 * 60 * 60)))
    }
}
