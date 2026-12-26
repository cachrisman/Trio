import LoopKit
import SwiftUI
import Testing
@testable import Trio
import UIKit
import WatchKit

@Suite("Watch App Tests", .serialized) @MainActor final class TrioWatchAppTests {
    var watchState = WatchState()

    /// Lets main-queue work scheduled by WatchState (asyncAfter, async) run
    private func waitForMainQueue(_ seconds: Double) async throws {
        try await Task.sleep(for: .milliseconds(Int(seconds * 1000)))
    }

    // MARK: - Color Conversion Tests

    @Test("Hex string to color conversion") func testHexStringToColor() throws {
        // Given
        let whiteHex = "#FFFFFF"
        let blackHex = "#000000"
        let redHex = "#FF0000"
        let invalidHex = "invalid"

        // Then
        #expect(whiteHex.toColor() == Color.white)
        #expect(blackHex.toColor() == Color.black)
        #expect(redHex.toColor() == Color(red: 1, green: 0, blue: 0))
        #expect(invalidHex.toColor() == Color.black)
    }

    // MARK: - WatchState Tests

    @Test("WatchState initialization with default values") func testWatchStateInitialization() throws {
        #expect(watchState.currentGlucose == "--")
        #expect(watchState.currentGlucoseColorString == "#ffffff")
        #expect(watchState.glucoseValues.isEmpty)
        #expect(watchState.iob == "--")
        #expect(watchState.cob == "--")
        #expect(watchState.lastLoopTime == "--")
    }

    @Test("Bolus limits have correct default values") func testBolusLimits() throws {
        #expect(watchState.maxBolus == Decimal(10))
        #expect(watchState.bolusIncrement == Decimal(0.05))
    }

    @Test("Carb limits have correct default values") func testCarbLimits() throws {
        #expect(watchState.maxCarbs == Decimal(250))
    }

    @Test("Acknowledgment states transition correctly") func testAcknowledgmentStates() async throws {
        // Given - Initial state
        #expect(watchState.acknowledgementStatus == .pending)
        #expect(!watchState.showAcknowledgmentBanner)

        // When/Then - Success acknowledgment
        watchState.handleAcknowledgment(success: true, message: "Success")
        #expect(watchState.acknowledgementStatus == .success)
        #expect(watchState.acknowledgmentMessage == "Success")
        try await waitForMainQueue(0.5)
        #expect(watchState.showAcknowledgmentBanner)

        // When/Then - Failure acknowledgment
        watchState.handleAcknowledgment(success: false, message: "Error")
        #expect(watchState.acknowledgementStatus == .failure)
        #expect(watchState.acknowledgmentMessage == "Error")
    }

    // MARK: - Reachability must not touch entries in progress

    @Test("Phone reconnecting keeps the bolus being confirmed") func testReconnectKeepsBolusEntry() throws {
        // Given - the user is on the confirm screen, partway through dialing the crown
        watchState.bolusAmount = 3.0
        watchState.carbsAmount = 20
        watchState.confirmationProgress = 0.5

        // When - raising the wrist reconnects the phone
        watchState.handleReachabilityChange(isReachable: false)
        watchState.handleReachabilityChange(isReachable: true)

        // Then - the confirmed amount is still the one the user entered, not 0 U
        #expect(watchState.bolusAmount == 3.0)
        #expect(watchState.carbsAmount == 20)
        #expect(watchState.confirmationProgress == 0.5)
    }

    // MARK: - Treatment buttons need the phone

    @Test("Treatment buttons are disabled unless the phone is activated and reachable", arguments: [
        (false, false, false),
        (false, false, true),
        (false, true, false),
        (false, true, true),
        (true, false, false),
        (true, false, true),
        (true, true, false),
        (true, true, true)
    ]) func testTreatmentButtonsDisabledWhilePhoneUnreachable(hasSession: Bool, isActivated: Bool, isReachable: Bool) throws {
        let expectedUnavailable = !(hasSession && isActivated && isReachable)

        #expect(
            TrioMainWatchView.phoneCommandUnavailable(
                hasSession: hasSession,
                isActivated: isActivated,
                isReachable: isReachable
            ) == expectedUnavailable
        )
    }

    // MARK: - Bolus requests that must not be sent

    @Test("Zero bolus is refused on the watch", arguments: [
        Decimal(0),
        Decimal(-1)
    ]) func testZeroBolusRefused(amount: Decimal) async throws {
        watchState.sendBolusRequest(amount)

        #expect(watchState.acknowledgementStatus == .failure)
        #expect(watchState.acknowledgmentMessage == WatchState.invalidBolusAmountMessage)
        try await waitForMainQueue(0.5)
        #expect(!watchState.showCommsAnimation)
        #expect(watchState.showAcknowledgmentBanner)
    }

    @Test("Bolus with the phone unreachable says nothing was sent") func testUnreachableBolus() async throws {
        watchState.session = nil

        watchState.sendBolusRequest(3)

        #expect(watchState.acknowledgementStatus == .failure)
        #expect(watchState.acknowledgmentMessage == WatchState.phoneUnreachableMessage)
        try await waitForMainQueue(0.5)
        #expect(!watchState.showCommsAnimation)
        #expect(watchState.showAcknowledgmentBanner)
    }

    @Test("Other treatment requests with the phone unreachable say nothing was sent") func testUnreachableTreatments() throws {
        watchState.session = nil
        let requests: [() -> Void] = [
            { self.watchState.sendCarbsRequest(20) },
            { self.watchState.sendCancelOverrideRequest() },
            { self.watchState.sendActivateOverrideRequest(presetName: "Exercise") },
            { self.watchState.sendCancelTempTargetRequest() },
            { self.watchState.sendActivateTempTargetRequest(presetName: "Eating soon") }
        ]

        for request in requests {
            watchState.acknowledgementStatus = .pending
            watchState.acknowledgmentMessage = ""
            request()
            #expect(watchState.acknowledgementStatus == .failure)
            #expect(watchState.acknowledgmentMessage == WatchState.phoneUnreachableMessage)
        }
    }

    @Test("Requests the Watch Usage Mode does not allow are refused before sending") func testUsageModeRefusesRequests() throws {
        watchState.session = nil
        defer { watchState.watchUsageMode = .companion }
        let treatments: [() -> Void] = [
            { self.watchState.sendBolusRequest(3) },
            { self.watchState.sendCarbsRequest(20) }
        ]
        let adjustments: [() -> Void] = [
            { self.watchState.sendCancelOverrideRequest() },
            { self.watchState.sendActivateOverrideRequest(presetName: "Exercise") },
            { self.watchState.sendCancelTempTargetRequest() },
            { self.watchState.sendActivateTempTargetRequest(presetName: "Eating soon") }
        ]
        let cases: [(WatchUsageMode, [() -> Void], String)] = [
            (.adjustments, treatments, WatchUsageMode.notAllowedMessage),
            (.adjustments, adjustments, WatchState.phoneUnreachableMessage),
            (.view, treatments + adjustments, WatchUsageMode.notAllowedMessage)
        ]

        for (mode, requests, message) in cases {
            watchState.watchUsageMode = mode
            for request in requests {
                watchState.acknowledgementStatus = .pending
                watchState.acknowledgmentMessage = ""
                request()
                #expect(watchState.acknowledgementStatus == .failure)
                #expect(watchState.acknowledgmentMessage == message)
            }
        }
    }

    // MARK: - Waiting for the phone's answer

    @Test("Processing ends with a check-your-phone message when the phone never answers") func testAcknowledgmentTimeout() async throws {
        watchState.beginAwaitingAcknowledgment(timeout: 0.1)
        #expect(watchState.showCommsAnimation)
        #expect(watchState.acknowledgementStatus == .pending)

        try await waitForMainQueue(0.6)

        #expect(!watchState.showCommsAnimation)
        #expect(watchState.acknowledgementStatus == .failure)
        #expect(watchState.acknowledgmentMessage == WatchState.noAnswerMessage)
        #expect(watchState.showAcknowledgmentBanner)
    }

    @Test("An answer from the phone cancels the timeout") func testAcknowledgmentCancelsTimeout() async throws {
        watchState.beginAwaitingAcknowledgment(timeout: 0.1)

        watchState.handleAcknowledgment(success: true, message: "Bolus enacted successfully.")
        try await waitForMainQueue(0.6)

        #expect(watchState.acknowledgementStatus == .success)
        #expect(watchState.acknowledgmentMessage == "Bolus enacted successfully.")
    }

    @Test("A send error ends processing with the check-your-phone message") func testSendErrorEndsProcessing() async throws {
        watchState.beginAwaitingAcknowledgment(timeout: 60)

        // What the sendMessage error handler does
        watchState.handleMissingAcknowledgment()

        #expect(watchState.acknowledgementStatus == .failure)
        #expect(watchState.acknowledgmentMessage == WatchState.noAnswerMessage)
        try await waitForMainQueue(0.5)
        #expect(!watchState.showCommsAnimation)
    }

    @Test("A late timeout does not overwrite an answer already shown") func testMissingAcknowledgmentAfterAnswer() async throws {
        watchState.beginAwaitingAcknowledgment(timeout: 60)
        watchState.handleAcknowledgment(success: true, message: "Bolus enacted successfully.")
        try await waitForMainQueue(0.3)

        watchState.handleMissingAcknowledgment()

        #expect(watchState.acknowledgementStatus == .success)
        #expect(watchState.acknowledgmentMessage == "Bolus enacted successfully.")
    }

    // MARK: - Entries expire after 2 minutes

    private let entryStart = Date(timeIntervalSince1970: 1_800_000_000)

    /// An entry on the confirm screen: 20 g carbs and 3 U, last edited at `entryStart`
    private func enterMealBolus() {
        watchState.carbsAmount = 20
        watchState.bolusAmount = 3.0
        watchState.confirmationProgress = 0.5
        watchState.markEntryEdited(at: entryStart)
    }

    private func expectEntryCleared() {
        #expect(watchState.bolusAmount == 0)
        #expect(watchState.carbsAmount == 0)
        #expect(watchState.confirmationProgress == 0)
        #expect(watchState.entryEditedAt == nil)
    }

    @Test("An entry is fresh for 2 minutes after its last edit") func testEntryFreshness() throws {
        #expect(!watchState.isEntryFresh(at: entryStart), "no entry has been edited yet")

        watchState.markEntryEdited(at: entryStart)

        #expect(watchState.isEntryFresh(at: entryStart.addingTimeInterval(119)))
        #expect(watchState.isEntryFresh(at: entryStart.addingTimeInterval(120)))
        #expect(!watchState.isEntryFresh(at: entryStart.addingTimeInterval(121)))

        // Editing again restarts the clock
        watchState.markEntryEdited(at: entryStart.addingTimeInterval(100))
        #expect(watchState.isEntryFresh(at: entryStart.addingTimeInterval(200)))
    }

    @Test("Confirming an entry older than 2 minutes sends nothing and clears it") func testExpiredEntryNotSent() throws {
        enterMealBolus()

        watchState.sendConfirmedEntry(bolusAmount: 3.0, at: entryStart.addingTimeInterval(121))

        // The expired message, not "phone unreachable", shows nothing was attempted
        #expect(watchState.acknowledgementStatus == .failure)
        #expect(watchState.acknowledgmentMessage == WatchState.entryExpiredMessage)
        expectEntryCleared()
    }

    @Test("Confirming an entry with no recorded edit sends nothing") func testUneditedEntryNotSent() throws {
        watchState.bolusAmount = 3.0

        watchState.sendConfirmedEntry(bolusAmount: 3.0, at: entryStart)

        #expect(watchState.acknowledgmentMessage == WatchState.entryExpiredMessage)
        expectEntryCleared()
    }

    @Test("Confirming a fresh entry sends it and clears it") func testFreshEntrySent() throws {
        enterMealBolus()
        // No phone in tests: reaching the "unreachable" refusal proves the send was attempted
        watchState.session = nil

        watchState.sendConfirmedEntry(bolusAmount: 3.0, at: entryStart.addingTimeInterval(60))

        #expect(watchState.acknowledgmentMessage == WatchState.phoneUnreachableMessage)
        expectEntryCleared()
    }

    @Test("Logging carbs older than 2 minutes sends nothing") func testExpiredCarbsNotSent() throws {
        watchState.markEntryEdited(at: entryStart)

        watchState.sendCarbsEntry(20, at: entryStart.addingTimeInterval(121))

        #expect(watchState.acknowledgmentMessage == WatchState.entryExpiredMessage)
        expectEntryCleared()
    }

    @Test("Logging fresh carbs sends them") func testFreshCarbsSent() throws {
        watchState.markEntryEdited(at: entryStart)
        watchState.session = nil

        watchState.sendCarbsEntry(20, at: entryStart.addingTimeInterval(60))

        #expect(watchState.acknowledgmentMessage == WatchState.phoneUnreachableMessage)
        expectEntryCleared()
    }

    @Test("Returning to the app clears an entry older than 2 minutes") func testStaleEntryExpiresOnReturn() throws {
        enterMealBolus()

        #expect(!watchState.expireStaleEntry(at: entryStart.addingTimeInterval(120)))
        #expect(watchState.bolusAmount == 3.0)

        #expect(watchState.expireStaleEntry(at: entryStart.addingTimeInterval(121)))
        expectEntryCleared()
    }

    @Test("Returning to the app with no entry in progress changes nothing") func testNoEntryOnReturn() throws {
        #expect(!watchState.expireStaleEntry(at: entryStart))
    }

    @Test("Ring stops from the phone are kept only when well formed") func ringStopsFromPhone() {
        let payload: [[String: Any]] = [
            ["location": 0.0, "color": "#E65C5C"],
            ["location": 1.5, "color": "#A35CE6"],
            ["location": 0.5, "color": "not a colour"],
            ["location": Double.nan, "color": "#5CE65C"],
            ["color": "#5CE65C"]
        ]
        let stops = payload.compactMap(ComplicationRingStop.init(payload:))
        #expect(stops == [
            ComplicationRingStop(location: 0, colorHex: "#E65C5C"),
            ComplicationRingStop(location: 1, colorHex: "#A35CE6")
        ])
    }

    // MARK: - Watch reading seam

    private func makeSample(
        date: Date,
        mgdl: Double,
        syncIdentifier: String,
        trend: GlucoseTrend? = .flat,
        wasUserEntered: Bool = false
    ) -> NewGlucoseSample {
        NewGlucoseSample(
            date: date,
            quantity: LoopQuantity(unit: .milligramsPerDeciliter, doubleValue: mgdl),
            condition: nil,
            trend: trend,
            trendRate: nil,
            isDisplayOnly: false,
            wasUserEntered: wasUserEntered,
            syncIdentifier: syncIdentifier
        )
    }

    private func temporaryFileURL() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).json")
    }

    private func makeDataStore() -> TrioComplicationDataStore {
        // shared across instances, so it would leak between tests
        TrioComplicationDataStore.lastValidTimestamp = nil
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let defaults = UserDefaults(suiteName: "TrioWatchAppTests.\(UUID().uuidString)")
        let store = TrioComplicationDataStore(
            sharedContainerURLProvider: { dir },
            appGroupDefaultsProvider: { defaults }
        )
        store.reloadSink = {}
        store.scheduleDelayedWork = { _, _ in }
        store.installedKindsSource = { $0(nil) }
        return store
    }

    /// Points the seam at throwaway stores; returns them. Restore with the returned closure.
    private func installSeamStores() -> (data: TrioComplicationDataStore, history: WatchGlucoseHistoryStore, restore: () -> Void) {
        let previousDataStore = WatchReadingIngest.dataStore
        let previousHistoryStore = WatchReadingIngest.historyStore
        let previousColorComputer = WatchReadingIngest.colorComputer
        let previousGlucoseRange = WatchReadingIngest.glucoseRange

        let dataStore = makeDataStore()
        let historyStore = WatchGlucoseHistoryStore(fileURL: temporaryFileURL())
        WatchReadingIngest.dataStore = dataStore
        WatchReadingIngest.historyStore = historyStore
        WatchReadingIngest.colorComputer = WatchGlucoseColorComputer()
        WatchReadingIngest.glucoseRange = { WatchGlucoseRange() }

        return (dataStore, historyStore, {
            WatchReadingIngest.dataStore = previousDataStore
            WatchReadingIngest.historyStore = previousHistoryStore
            WatchReadingIngest.colorComputer = previousColorComputer
            WatchReadingIngest.glucoseRange = previousGlucoseRange
        })
    }

    private func runOwnBatch(_ samples: [NewGlucoseSample], state: WatchState) {
        WatchReadingIngest.recordOwnHistory(samples)
        state.applyOwnReadings(WatchCGMHost.readings(from: samples))
    }

    private func makeSnapshot(
        readingDate: Date,
        glucose: String = "120",
        trend: String = "Flat",
        delta: String = "+2",
        source: TrioComplicationDataSource,
        identity: G7ReadingIdentity?
    ) -> TrioComplicationSnapshot {
        TrioComplicationSnapshot(
            glucose: glucose,
            trend: trend,
            delta: delta,
            readingDate: readingDate,
            date: Date(),
            source: source,
            identity: identity
        )
    }

    @Test("A sync identifier parses to the sensor and its timestamp") func testIdentityParsesSyncIdentifier() throws {
        let expected = G7ReadingIdentity(sensorID: "ABC123", sensorTimestamp: 86400)
        #expect(G7ReadingIdentity(syncIdentifier: "473112 ABC123 86400") == expected)
        #expect(G7ReadingIdentity(syncIdentifier: "473112.25 ABC123 86400") == expected)
        #expect(G7ReadingIdentity(syncIdentifier: "invalid") == nil)
        #expect(G7ReadingIdentity(syncIdentifier: "473112 ABC123") == nil)
        #expect(G7ReadingIdentity(syncIdentifier: "473112 ABC123 notanumber") == nil)
    }

    @Test("Own readings since midnight count only the watch's, from today") func testBleReadingsSinceMidnight() {
        let calendar = Calendar.current
        let now = Date()
        let midnight = Int(calendar.startOfDay(for: now).timeIntervalSince1970)
        let nowEpoch = Int(now.timeIntervalSince1970)
        let store = WatchGlucoseHistoryStore(fileURL: temporaryFileURL())
        store.insert([
            StoredGlucoseReading(epochSeconds: midnight - 600, glucoseMgDl: 100, identity: nil, source: "ble"),
            StoredGlucoseReading(epochSeconds: max(midnight + 1, nowEpoch - 900), glucoseMgDl: 110, identity: nil, source: "ble"),
            StoredGlucoseReading(epochSeconds: max(midnight + 1, nowEpoch - 600), glucoseMgDl: 120, identity: nil, source: "wc")
        ])
        #expect(store.bleReadingsSinceMidnight(now: now, calendar: calendar) == 1)
    }

    @Test("The same reading from the watch and the phone is one history entry") func testSameReadingFromWatchAndPhoneIsOneEntry() throws {
        let epoch = Int(Date().timeIntervalSince1970) - 600
        let identity = G7ReadingIdentity(sensorID: "ABC123", sensorTimestamp: 86400)
        let ble = StoredGlucoseReading(epochSeconds: epoch, glucoseMgDl: 120, identity: identity, source: "ble")
        let wc = StoredGlucoseReading(epochSeconds: epoch + 1, glucoseMgDl: 120, identity: nil, source: "wc")

        let bleFirst = WatchGlucoseHistoryStore(fileURL: temporaryFileURL())
        bleFirst.insert(ble)
        bleFirst.insert(wc)
        let first = bleFirst.allReadings()
        #expect(first.count == 1)
        #expect(first.first?.source == "ble")

        let wcFirst = WatchGlucoseHistoryStore(fileURL: temporaryFileURL())
        wcFirst.insert(wc)
        wcFirst.insert(ble)
        let second = wcFirst.allReadings()
        #expect(second.count == 1)
        #expect(second.first?.source == "ble")
    }

    @Test("Readings of a new sensor are not deduped against the old one") func testNewSensorReadingsNotDedupedAgainstOld() throws {
        let epoch = Int(Date().timeIntervalSince1970) - 600
        let oldSensor = StoredGlucoseReading(
            epochSeconds: epoch,
            glucoseMgDl: 120,
            identity: G7ReadingIdentity(sensorID: "A", sensorTimestamp: 300),
            source: "ble"
        )
        let newSensor = StoredGlucoseReading(
            epochSeconds: epoch,
            glucoseMgDl: 120,
            identity: G7ReadingIdentity(sensorID: "B", sensorTimestamp: 300),
            source: "ble"
        )

        let store = WatchGlucoseHistoryStore(fileURL: temporaryFileURL())
        store.insert(oldSensor)
        store.insert(newSensor)
        #expect(store.allReadings().count == 2)

        let sameSensor = WatchGlucoseHistoryStore(fileURL: temporaryFileURL())
        sameSensor.insert(oldSensor)
        sameSensor.insert(oldSensor)
        #expect(sameSensor.allReadings().count == 1)
    }

    @Test("Legacy keys are cleared and a cached reading is never fresh") func testLegacyKeysClearedAndNoStaleFresh() throws {
        let suiteName = "TrioWatchAppTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let legacyKeys = [
            "g7ActiveSensorName",
            "g7ActivationEpoch",
            "G7WatchAdapter.sensorName",
            "G7WatchAdapter.killSwitch.centralReinit"
        ]
        for key in legacyKeys {
            defaults.set("legacy", forKey: key)
        }
        defaults.set(70, forKey: "WatchGlucoseColor.low")

        WatchReadingIngest.clearLegacyState(defaults: defaults)

        for key in legacyKeys {
            #expect(defaults.object(forKey: key) == nil)
        }
        #expect(defaults.integer(forKey: "WatchGlucoseColor.low") == 70)

        // written now, but the reading is 20 minutes old
        let readingDate = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970) - 20 * 60)
        let store = makeDataStore()
        store.save(
            makeSnapshot(readingDate: readingDate, source: .g7DirectBLE, identity: nil),
            triggerReload: false
        )
        let saved = try #require(store.latestSnapshot())
        #expect(saved.isStale())
        #expect(!saved.isStale(at: saved.readingDate.addingTimeInterval(60)))
    }

    @Test("The app and the complication agree on the newest reading") func testAppAndComplicationAgreeOnNewest() throws {
        let stores = installSeamStores()
        defer { stores.restore() }
        let dataStore = stores.data
        let historyStore = stores.history

        // the snapshot file stores whole seconds
        let now = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))
        let samples = [
            makeSample(date: now.addingTimeInterval(-600), mgdl: 110, syncIdentifier: "473112.5 ABC123 86100"),
            makeSample(date: now.addingTimeInterval(-300), mgdl: 118, syncIdentifier: "473112.5 ABC123 86400"),
            makeSample(date: now.addingTimeInterval(-60), mgdl: 125, syncIdentifier: "473112.5 ABC123 86700")
        ]

        WatchReadingIngest.recordOwnHistory(samples)
        watchState.applyOwnReadings(WatchCGMHost.readings(from: samples))

        #expect(watchState.newestReadingIsOwn)

        let snapshot = try #require(dataStore.latestSnapshot())
        #expect(snapshot.readingDate == watchState.glucoseValues.last?.date)
        #expect(snapshot.glucose == watchState.currentGlucose)
        #expect(snapshot.source == .g7DirectBLE)
        #expect(snapshot.identity == G7ReadingIdentity(sensorID: "ABC123", sensorTimestamp: 86700))
        #expect(snapshot.trend == "Flat")
        #expect(snapshot.delta == "+7")
        #expect(snapshot.delta == watchState.delta)
        #expect(snapshot.trend == watchState.trend)
        #expect(historyStore.allReadings().count == 3)
    }

    /// A phone watch-state payload as `acceptWatchStatePayload` takes it.
    private func phonePayload(at date: Date, readings: [(date: Date, glucose: Double)], glucoseText: String, units: String,
                              trend: String = "Flat", delta: String = "+1") -> [String: Any]
    {
        let isMmol = units == GlucoseUnits.mmolL.rawValue
        return [WatchMessageKeys.watchState: [
            WatchMessageKeys.date: date.timeIntervalSince1970,
            WatchMessageKeys.glucoseValues: readings.map { reading in
                ["glucose": reading.glucose, "date": reading.date.timeIntervalSince1970, "color": "#ffffff"] as [String: Any]
            },
            WatchMessageKeys.currentGlucose: glucoseText,
            WatchMessageKeys.trend: trend,
            WatchMessageKeys.delta: delta,
            WatchMessageKeys.units: units,
            WatchMessageKeys.glucoseRangeLow: isMmol ? 3.9 : 70.0,
            WatchMessageKeys.glucoseRangeHigh: isMmol ? 10.0 : 180.0
        ] as [String: Any]]
    }

    @Test("A phone reading after the watch's own of the same moment adds nothing")
    func testPhoneReadingAfterBLEOfSameMomentIsOneEntryAndSnapshotStaysBLE() throws {
        let stores = installSeamStores()
        defer { stores.restore() }

        let now = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))
        let state = WatchState()
        state.setAppActive(false)
        defer { state.glucoseRange = WatchGlucoseRange() }
        runOwnBatch(
            [makeSample(date: now.addingTimeInterval(-60), mgdl: 125, syncIdentifier: "473112.5 ABC123 86700")],
            state: state
        )

        state.acceptWatchStatePayload(phonePayload(
            at: Date(),
            readings: [(date: now.addingTimeInterval(-60), glucose: 126)],
            glucoseText: "126",
            units: GlucoseUnits.mgdL.rawValue
        ))

        let history = stores.history.allReadings()
        #expect(history.count == 1)
        #expect(history.first?.source == "ble")
        let snapshot = try #require(stores.data.latestSnapshot())
        #expect(snapshot.source == .g7DirectBLE)
        #expect(snapshot.glucose == "125")
        #expect(snapshot.glucose == state.currentGlucose)
    }

    @Test("Phone readings with no watch reading are written as wc")
    func testPhoneOnlyReadingsReachHistoryAndComplication() throws {
        let stores = installSeamStores()
        defer { stores.restore() }

        let now = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))
        let state = WatchState()
        state.setAppActive(false)
        defer { state.glucoseRange = WatchGlucoseRange() }

        state.acceptWatchStatePayload(phonePayload(
            at: Date(),
            readings: [
                (date: now.addingTimeInterval(-300), glucose: 110),
                (date: now.addingTimeInterval(-5), glucose: 118)
            ],
            glucoseText: "118",
            units: GlucoseUnits.mgdL.rawValue,
            delta: "+8"
        ))

        let history = stores.history.allReadings()
        #expect(history.count == 2)
        #expect(history.allSatisfy { $0.source == "wc" })
        #expect(!state.newestReadingIsOwn)
        let snapshot = try #require(stores.data.latestSnapshot())
        #expect(snapshot.source == .watchConnectivity)
        #expect(snapshot.glucose == "118")
        #expect(snapshot.delta == "+8")
        #expect(snapshot.readingDate == now.addingTimeInterval(-5))
        #expect(snapshot.glucose == state.currentGlucose)
        #expect(snapshot.delta == state.delta)
        #expect(snapshot.trend == state.trend)
    }

    @Test("A payload that switches units stores the right mg/dL")
    func testPayloadUnitsDecideTheConversion() throws {
        let now = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))

        // the saved range is still mg/dL when an mmol/L payload arrives
        do {
            let stores = installSeamStores()
            defer { stores.restore() }
            let state = WatchState()
            state.setAppActive(false)
            state.glucoseRange = WatchGlucoseRange()
            defer { state.glucoseRange = WatchGlucoseRange() }

            state.acceptWatchStatePayload(phonePayload(
                at: Date(),
                readings: [(date: now.addingTimeInterval(-5), glucose: 5.6)],
                glucoseText: "5.6",
                units: GlucoseUnits.mmolL.rawValue
            ))

            let history = stores.history.allReadings()
            #expect(history.count == 1)
            #expect(history.first?.glucoseMgDl == 101)
            #expect(history.first?.glucoseMgDl != 6)
            #expect(try #require(stores.data.latestSnapshot()).glucose == "5.6")
        }

        // the saved range is mmol/L when an mg/dL payload arrives
        do {
            let stores = installSeamStores()
            defer { stores.restore() }
            let state = WatchState()
            state.setAppActive(false)
            state.glucoseRange = WatchGlucoseRange(isMmol: true)
            defer { state.glucoseRange = WatchGlucoseRange() }

            state.acceptWatchStatePayload(phonePayload(
                at: Date(),
                readings: [(date: now.addingTimeInterval(-5), glucose: 126)],
                glucoseText: "126",
                units: GlucoseUnits.mgdL.rawValue
            ))

            let history = stores.history.allReadings()
            #expect(history.count == 1)
            #expect(history.first?.glucoseMgDl == 126)
            #expect(history.first?.glucoseMgDl != 2270)
        }
    }

    @Test("A stale payload's readings are written to the history too")
    func testStalePayloadStillReachesHistory() throws {
        let stores = installSeamStores()
        defer { stores.restore() }

        let now = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))
        let state = WatchState()
        state.setAppActive(false)
        defer { state.glucoseRange = WatchGlucoseRange() }

        state.acceptWatchStatePayload(phonePayload(
            at: Date().addingTimeInterval(-20 * 60),
            readings: [
                (date: now.addingTimeInterval(-25 * 60), glucose: 100),
                (date: now.addingTimeInterval(-20 * 60), glucose: 104)
            ],
            glucoseText: "104",
            units: GlucoseUnits.mgdL.rawValue
        ))

        let history = stores.history.allReadings()
        #expect(history.count == 2)
        #expect(history.allSatisfy { $0.source == "wc" })
    }

    @Test("A direct reading 200 s old and a newer phone reading: app and complication show the same one")
    func testPhoneReadingAfter200sDirectReadingAppAndSnapshotAgree() throws {
        let stores = installSeamStores()
        defer { stores.restore() }

        let now = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))
        let state = WatchState()
        state.setAppActive(false)
        defer { state.glucoseRange = WatchGlucoseRange() }
        runOwnBatch(
            [makeSample(date: now.addingTimeInterval(-200), mgdl: 125, syncIdentifier: "473112.5 ABC123 86700")],
            state: state
        )

        state.acceptWatchStatePayload(phonePayload(
            at: Date(),
            readings: [(date: now.addingTimeInterval(-20), glucose: 140)],
            glucoseText: "140",
            units: GlucoseUnits.mgdL.rawValue
        ))

        #expect(state.newestReadingIsOwn)
        let snapshot = try #require(stores.data.latestSnapshot())
        #expect(snapshot.source == .g7DirectBLE)
        #expect(snapshot.readingDate == now.addingTimeInterval(-200))
        #expect(snapshot.glucose == state.currentGlucose)
        #expect(snapshot.delta == state.delta)
        #expect(snapshot.trend == state.trend)
        #expect(stores.history.allReadings().count == 2)
    }

    @Test("After 330 s the phone's reading takes over and the snapshot follows")
    func testSwitchoverToThePhoneAfter330sUpdatesTheSnapshot() throws {
        let stores = installSeamStores()
        defer { stores.restore() }

        let now = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))
        let state = WatchState()
        state.setAppActive(false)
        defer { state.glucoseRange = WatchGlucoseRange() }
        runOwnBatch(
            [makeSample(date: now.addingTimeInterval(-200), mgdl: 125, syncIdentifier: "473112.5 ABC123 86700")],
            state: state
        )
        state.acceptWatchStatePayload(phonePayload(
            at: Date(),
            readings: [(date: now.addingTimeInterval(-20), glucose: 140)],
            glucoseText: "140",
            units: GlucoseUnits.mgdL.rawValue
        ))
        #expect(state.newestReadingIsOwn)

        // the direct reading is then 400 s old
        state.refreshShownReading(now: now.addingTimeInterval(200))

        #expect(!state.newestReadingIsOwn)
        let snapshot = try #require(stores.data.latestSnapshot())
        #expect(snapshot.source == .watchConnectivity)
        #expect(snapshot.readingDate == now.addingTimeInterval(-20))
        #expect(snapshot.glucose == state.currentGlucose)
        #expect(snapshot.delta == state.delta)
        #expect(snapshot.trend == state.trend)
    }

    @Test("At the 330 s switchover a phone reading within 1 s of the direct one still takes over the snapshot")
    func testPhoneTakeoverWithinOneSecondAtSwitchoverUpdatesSnapshot() throws {
        for offset in [0.0, 0.5] {
            let stores = installSeamStores()
            defer { stores.restore() }

            let now = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))
            let directDate = now.addingTimeInterval(-200)
            let state = WatchState()
            state.setAppActive(false)
            defer { state.glucoseRange = WatchGlucoseRange() }
            runOwnBatch(
                [makeSample(date: directDate, mgdl: 125, syncIdentifier: "473112.5 ABC123 86700", trend: .flat)],
                state: state
            )
            state.acceptWatchStatePayload(phonePayload(
                at: Date(),
                readings: [(date: directDate.addingTimeInterval(offset), glucose: 140)],
                glucoseText: "140",
                units: GlucoseUnits.mgdL.rawValue,
                trend: "Rising",
                delta: "+15"
            ))
            #expect(state.newestReadingIsOwn, "offset \(offset)")
            let direct = try #require(stores.data.latestSnapshot())
            #expect(direct.source == .g7DirectBLE, "offset \(offset)")

            // the direct reading is then 400 s old
            state.refreshShownReading(now: now.addingTimeInterval(200))

            #expect(!state.newestReadingIsOwn, "offset \(offset)")
            let snapshot = try #require(stores.data.latestSnapshot())
            #expect(snapshot.source == .watchConnectivity, "offset \(offset)")
            #expect(snapshot.glucose == "140", "offset \(offset)")
            #expect(snapshot.glucose == state.currentGlucose, "offset \(offset)")
            #expect(snapshot.trend == state.trend, "offset \(offset)")
            #expect(snapshot.delta == state.delta, "offset \(offset)")
            #expect(snapshot.trend != direct.trend, "offset \(offset)")
            #expect(snapshot.delta != direct.delta, "offset \(offset)")
            #expect(
                Int(snapshot.readingDate.timeIntervalSince1970) == Int(directDate.addingTimeInterval(offset).timeIntervalSince1970),
                "offset \(offset)"
            )
        }
    }

    @Test("A direct reading of the same second as the shown phone reading replaces its snapshot")
    func testSameSecondDirectReadingReplacesPhoneSnapshot() throws {
        let stores = installSeamStores()
        defer { stores.restore() }

        let now = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))
        let state = WatchState()
        state.setAppActive(false)
        defer { state.glucoseRange = WatchGlucoseRange() }

        state.acceptWatchStatePayload(phonePayload(
            at: Date(),
            readings: [(date: now.addingTimeInterval(-60), glucose: 120)],
            glucoseText: "120",
            units: GlucoseUnits.mgdL.rawValue,
            trend: "Flat",
            delta: "+1"
        ))
        #expect(!state.newestReadingIsOwn)
        #expect(try #require(stores.data.latestSnapshot()).source == .watchConnectivity)

        runOwnBatch(
            [
                makeSample(date: now.addingTimeInterval(-360), mgdl: 110, syncIdentifier: "473112.5 ABC123 85800"),
                makeSample(date: now.addingTimeInterval(-60), mgdl: 120, syncIdentifier: "473112.5 ABC123 86700", trend: .flat)
            ],
            state: state
        )

        #expect(state.newestReadingIsOwn)
        let snapshot = try #require(stores.data.latestSnapshot())
        #expect(snapshot.source == .g7DirectBLE)
        #expect(snapshot.readingDate == now.addingTimeInterval(-60))
        #expect(snapshot.identity == G7ReadingIdentity(sensorID: "ABC123", sensorTimestamp: 86700))
        #expect(snapshot.glucose == state.currentGlucose)
    }

    @Test("A batch that only backfills leaves the snapshot alone")
    func testBackfillOnlyBatchChangesHistoryNotSnapshot() throws {
        let stores = installSeamStores()
        defer { stores.restore() }

        let now = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))
        let state = WatchState()
        runOwnBatch(
            [makeSample(date: now.addingTimeInterval(-60), mgdl: 125, syncIdentifier: "473112.5 ABC123 86700")],
            state: state
        )
        #expect(try #require(stores.data.latestSnapshot()).readingDate == now.addingTimeInterval(-60))

        runOwnBatch(
            [
                makeSample(date: now.addingTimeInterval(-900), mgdl: 100, syncIdentifier: "473112.5 ABC123 85800"),
                makeSample(date: now.addingTimeInterval(-600), mgdl: 105, syncIdentifier: "473112.5 ABC123 86100")
            ],
            state: state
        )

        #expect(stores.history.allReadings().count == 3)
        let snapshot = try #require(stores.data.latestSnapshot())
        #expect(snapshot.readingDate == now.addingTimeInterval(-60))
        #expect(snapshot.glucose == "125")
    }

    @Test("After a cold start the complication delta is what the app shows")
    func testSnapshotDeltaFollowsTheAppNotPersistedHistory() throws {
        let stores = installSeamStores()
        defer { stores.restore() }

        let now = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))
        stores.history.insert(StoredGlucoseReading(
            epochSeconds: Int(now.addingTimeInterval(-600).timeIntervalSince1970),
            glucoseMgDl: 100,
            identity: G7ReadingIdentity(sensorID: "ABC123", sensorTimestamp: 86100),
            source: "ble"
        ))

        let state = WatchState()
        runOwnBatch(
            [makeSample(date: now.addingTimeInterval(-60), mgdl: 125, syncIdentifier: "473112.5 ABC123 86700")],
            state: state
        )

        // one chart point: the app keeps its default delta, and the complication shows the same (the store keeps "--")
        #expect(state.delta == "--")
        let snapshot = try #require(stores.data.latestSnapshot())
        #expect(snapshot.delta == state.delta)
        #expect(snapshot.delta != "+25")
    }

    @Test("A lower-priority copy of the same reading does not overwrite") func testSameIdentityLowerPriorityDoesNotOverwrite() throws {
        let store = makeDataStore()
        let readingDate = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970) - 300)
        let identityA = G7ReadingIdentity(sensorID: "A", sensorTimestamp: 300)
        let identityB = G7ReadingIdentity(sensorID: "B", sensorTimestamp: 300)

        let ble = makeSnapshot(readingDate: readingDate, source: .g7DirectBLE, identity: identityA)
        let phone = makeSnapshot(
            readingDate: readingDate.addingTimeInterval(0.5),
            trend: "FortyFiveUp",
            source: .watchConnectivity,
            identity: identityA
        )
        #expect(!store.shouldUpdate(new: phone, current: ble))
        #expect(store.shouldUpdate(new: ble, current: phone))

        // different identities within the same second: the higher-priority source still wins
        let phoneB = makeSnapshot(readingDate: readingDate, source: .watchConnectivity, identity: identityB)
        #expect(store.shouldUpdate(new: ble, current: phoneB))
        #expect(!store.shouldUpdate(new: phoneB, current: ble))

        // equal priority, equal content
        let bleB = makeSnapshot(readingDate: readingDate, source: .g7DirectBLE, identity: identityB)
        #expect(!store.shouldUpdate(new: bleB, current: ble))
    }

    // MARK: - Glucose Bobble kind

    @Test("The Bobbles are the sixth to ninth kinds, after upstream's five, and circular only")
    func testBobbleKindListedWithUpstreamKinds() {
        let kinds = ComplicationKind.allCases
        #expect(kinds.count == 9)
        #expect(Array(kinds.prefix(5)) == [.glucose, .gauge, .iob, .chart, .loop])
        #expect(Array(kinds.suffix(4)) == [
            .glucoseBobble,
            .glucoseBobbleClassic,
            .glucoseBobbleSmallArrow,
            .glucoseGradientRing
        ])
        #expect(ComplicationKind.glucoseBobble.widgetKind == TrioComplicationDataStore.glucoseBobbleComplicationKind)
        #expect(ComplicationKind.glucoseBobble.slots == [.circular])
        #expect(ComplicationKind.glucoseBobbleClassic.slots == [.circular])
        #expect(ComplicationKind.glucoseBobbleClassic.widgetKind == "TrioGlucoseBobbleClassicComplication")
        #expect(ComplicationKind.glucoseBobbleSmallArrow.slots == [.circular])
        #expect(ComplicationKind.glucoseBobbleSmallArrow.widgetKind == "TrioGlucoseBobbleSmallArrowComplication")
        #expect(ComplicationKind.glucoseGradientRing.slots == [.circular])
        #expect(ComplicationKind.glucoseGradientRing.widgetKind == "TrioGlucoseGradientRingComplication")
        #expect(!ComplicationKind.glucoseGradientRing.displayName.isEmpty)
        #expect(!ComplicationKind.glucoseGradientRing.summary.isEmpty)
        #expect(Set(kinds.map(\.widgetKind)).count == 9)
    }

    @Test("With Read on Apple Watch off the phone's reading is shown and the snapshot follows it")
    func testDirectReadingOffFallsBackToPhone() throws {
        let stores = installSeamStores()
        defer { stores.restore() }

        let now = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))
        let state = WatchState()
        state.setAppActive(false)
        defer { state.glucoseRange = WatchGlucoseRange() }
        let previousReads = state.watchReadsSensor
        defer { state.watchReadsSensor = previousReads }
        runOwnBatch(
            [makeSample(date: now.addingTimeInterval(-200), mgdl: 125, syncIdentifier: "473112.5 ABC123 86700")],
            state: state
        )

        let direct = try #require(stores.data.latestSnapshot())
        #expect(direct.source == .g7DirectBLE)
        #expect(direct.readingDate == now.addingTimeInterval(-200))

        var payload = phonePayload(
            at: Date(),
            readings: [(date: now.addingTimeInterval(-20), glucose: 140)],
            glucoseText: "140",
            units: GlucoseUnits.mgdL.rawValue
        )
        var inner = try #require(payload[WatchMessageKeys.watchState] as? [String: Any])
        inner[WatchMessageKeys.watchReadsSensor] = false
        payload[WatchMessageKeys.watchState] = inner
        state.acceptWatchStatePayload(payload)
        #expect(state.watchReadsSensor == false)

        state.refreshShownReading(now: now.addingTimeInterval(200))

        #expect(!state.newestReadingIsOwn)
        let snapshot = try #require(stores.data.latestSnapshot())
        #expect(snapshot.source == .watchConnectivity)
        #expect(snapshot.readingDate == now.addingTimeInterval(-20))
        #expect(snapshot.glucose == state.currentGlucose)
        #expect(snapshot.isStale(at: snapshot.readingDate.addingTimeInterval(TrioComplicationSnapshot.freshFor + 1)))
        #expect(!snapshot.isStale(at: snapshot.readingDate.addingTimeInterval(60)))

        // isStale is strict (>), so the direct reading is stale just past ownReadingFreshFor and fresh at it
        #expect(direct.isStale(at: direct.readingDate.addingTimeInterval(WatchState.ownReadingFreshFor + 1)))
        #expect(!direct.isStale(at: direct.readingDate.addingTimeInterval(TrioComplicationSnapshot.freshFor - 1)))
    }

    @Test("The watch's own reading is shown until it is no longer fresh, then the phone's takes over")
    func testOwnReadingExpiryBoundary() throws {
        let stores = installSeamStores()
        defer { stores.restore() }

        let readingDate = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))
        let state = WatchState()
        state.setAppActive(false)
        defer { state.glucoseRange = WatchGlucoseRange() }
        let previousReads = state.watchReadsSensor
        defer { state.watchReadsSensor = previousReads }
        runOwnBatch(
            [makeSample(date: readingDate, mgdl: 125, syncIdentifier: "473112.5 ABC123 86700")],
            state: state
        )

        // the phone's newest is 20 s older than the own reading: the own one is not shown for being newer by over 60 s
        var payload = phonePayload(
            at: Date(),
            readings: [(date: readingDate.addingTimeInterval(-20), glucose: 140)],
            glucoseText: "140",
            units: GlucoseUnits.mgdL.rawValue
        )
        var inner = try #require(payload[WatchMessageKeys.watchState] as? [String: Any])
        inner[WatchMessageKeys.watchReadsSensor] = true
        payload[WatchMessageKeys.watchState] = inner
        state.acceptWatchStatePayload(payload)
        #expect(state.watchReadsSensor == true)

        state.refreshShownReading(now: readingDate.addingTimeInterval(WatchState.ownReadingFreshFor - 1))
        #expect(state.newestReadingIsOwn)
        #expect(state.currentGlucose == "125")

        state.refreshShownReading(now: readingDate.addingTimeInterval(WatchState.ownReadingFreshFor))
        #expect(!state.newestReadingIsOwn)
        #expect(state.currentGlucose == "140")

        // the store follows the switchover although the phone reading is older than the stored own one (R22)
        let latest = try #require(stores.data.latestSnapshot())
        #expect(latest.source == .watchConnectivity)
        #expect(latest.glucose == state.currentGlucose)
        #expect(latest.readingDate == readingDate.addingTimeInterval(-20))
    }

    /// A phone payload whose newest reading is `phoneDate`, accepted by `state`.
    private func acceptPhone(_ state: WatchState, newest phoneDate: Date, glucose: Double = 140) {
        state.acceptWatchStatePayload(phonePayload(
            at: Date(),
            readings: [(date: phoneDate, glucose: glucose)],
            glucoseText: "\(Int(glucose))",
            units: GlucoseUnits.mgdL.rawValue
        ))
    }

    private func makeHealthKitReading(
        date: Date,
        mgDl: Int = 150,
        previousMgDl: Int? = 146,
        sampleUUID: UUID? = nil
    ) -> WatchHealthKitReading {
        WatchHealthKitReading(date: date, mgDl: mgDl, trend: "FortyFiveUp", previousMgDl: previousMgDl, sampleUUID: sampleUUID)
    }

    @Test("A deleted HealthKit sample drops the shown reading; a different uuid keeps it")
    func testRemoveHealthKitReadingBySampleUUID() {
        let stores = installSeamStores()
        defer { stores.restore() }
        let state = WatchState()
        state.setAppActive(false)
        defer { state.glucoseRange = WatchGlucoseRange() }

        let now = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))
        let uuid = UUID()
        acceptPhone(state, newest: now.addingTimeInterval(-120), glucose: 140)
        state.applyHealthKitReading(makeHealthKitReading(date: now.addingTimeInterval(-30), sampleUUID: uuid))
        #expect(state.shownSource == .healthKit)

        #expect(!state.removeHealthKitReading(sampleUUID: UUID()))
        #expect(state.shownSource == .healthKit)
        #expect(state.currentGlucose == "150")

        #expect(state.removeHealthKitReading(sampleUUID: uuid))
        #expect(state.shownSource == .phone)
        #expect(state.currentGlucose == "140")
    }

    @Test("The latest HealthKit sample is processed when newer or a same-epoch correction, and only backfilled when older")
    func testDecideLatestSample() {
        typealias F = WatchHealthKitFallback
        #expect(F.decideLatest(latestEpoch: 200, latestMgDl: 120, storedEpoch: 100, storedMgDl: 110) == .process)
        #expect(F.decideLatest(latestEpoch: 100, latestMgDl: 115, storedEpoch: 100, storedMgDl: 110) == .process)
        #expect(F.decideLatest(latestEpoch: 100, latestMgDl: 110, storedEpoch: 100, storedMgDl: 110) == .duplicate)
        #expect(F.decideLatest(latestEpoch: 50, latestMgDl: 105, storedEpoch: 100, storedMgDl: 110) == .olderBackfill)
        #expect(F.decideLatest(latestEpoch: 50, latestMgDl: 105, storedEpoch: 0, storedMgDl: 0) == .process)
    }

    @Test("displayDeltaString formats the same mg/dL inputs per unit")
    func testDisplayDeltaStringPerUnit() {
        #expect(WatchHealthKitFallback.displayDeltaString(previousMgDl: 140, currentMgDl: 150, isMmol: false) == "+10")
        #expect(WatchHealthKitFallback.displayDeltaString(previousMgDl: 140, currentMgDl: 150, isMmol: true) == "+0.6")
        #expect(WatchHealthKitFallback.displayDeltaString(previousMgDl: 150, currentMgDl: 140, isMmol: false) == "-10")
        #expect(WatchHealthKitFallback.displayDeltaString(previousMgDl: 150, currentMgDl: 140, isMmol: true) == "-0.6")
    }

    @Test("A shown HealthKit reading's delta follows a later unit change, and is -- without a previous sample")
    func testHealthKitDeltaFollowsUnitChange() throws {
        let stores = installSeamStores()
        defer { stores.restore() }
        let state = WatchState()
        state.setAppActive(false)
        defer { state.glucoseRange = WatchGlucoseRange() }

        let now = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))
        acceptPhone(state, newest: now.addingTimeInterval(-120))
        state.glucoseRange = WatchGlucoseRange(isMmol: false)
        state.applyHealthKitReading(makeHealthKitReading(date: now.addingTimeInterval(-30), mgDl: 150, previousMgDl: 140))
        #expect(state.shownSource == .healthKit)
        #expect(state.delta == "+10")

        state.glucoseRange = WatchGlucoseRange(isMmol: true)
        state.refreshShownReading(now: now)
        #expect(state.shownSource == .healthKit)
        #expect(state.delta == "+0.6")

        state.applyHealthKitReading(makeHealthKitReading(date: now.addingTimeInterval(-10), mgDl: 152, previousMgDl: nil))
        #expect(state.delta == "--")
    }

    @Test("The anchor is persisted only after the batch is processed, and not when there is none")
    func testAnchorPersistedAfterProcessing() {
        var events: [String] = []
        let anchor = Data([1, 2, 3])
        let outcome = WatchHealthKitFallback.processBatchThenPersistAnchor(
            newAnchor: anchor,
            process: { events.append("process"); return "fetched" },
            persist: { events.append("persist \($0.count)") }
        )
        #expect(outcome == "fetched")
        #expect(events == ["process", "persist 3"])

        events = []
        let skipped = WatchHealthKitFallback.processBatchThenPersistAnchor(
            newAnchor: nil,
            process: { events.append("process"); return "skipped" },
            persist: { events.append("persist \($0.count)") }
        )
        #expect(skipped == "skipped")
        #expect(events == ["process"])
    }

    @Test("A fresh HealthKit reading newer than the phone's by over 60 s is shown and published as HealthKit")
    func testHealthKitReadingNewerThanPhoneIsShown() throws {
        let stores = installSeamStores()
        defer { stores.restore() }
        let state = WatchState()
        state.setAppActive(false)
        defer { state.glucoseRange = WatchGlucoseRange() }

        let now = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))
        acceptPhone(state, newest: now.addingTimeInterval(-120))
        state.applyHealthKitReading(makeHealthKitReading(date: now.addingTimeInterval(-30)))
        state.refreshShownReading(now: now)

        #expect(state.shownSource == .healthKit)
        #expect(state.currentGlucose == "150")
        #expect(state.trend == "FortyFiveUp")
        #expect(state.delta == "+4")
        #expect(state.glucoseValues.last?.date == now.addingTimeInterval(-30))
        let latest = try #require(stores.data.latestSnapshot())
        #expect(latest.source == .healthKit)
        #expect(latest.glucose == "150")
    }

    @Test("A HealthKit reading within 60 s of the phone's newest is not shown")
    func testHealthKitReadingCloseToPhoneIsNotShown() throws {
        let stores = installSeamStores()
        defer { stores.restore() }
        let state = WatchState()
        state.setAppActive(false)
        defer { state.glucoseRange = WatchGlucoseRange() }

        let now = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))
        acceptPhone(state, newest: now.addingTimeInterval(-100))
        state.applyHealthKitReading(makeHealthKitReading(date: now.addingTimeInterval(-60)))
        state.refreshShownReading(now: now)

        #expect(state.shownSource == .phone)
        #expect(state.currentGlucose == "140")
    }

    @Test("The watch's own fresh reading wins over HealthKit")
    func testOwnReadingWinsOverHealthKit() throws {
        let stores = installSeamStores()
        defer { stores.restore() }
        let state = WatchState()
        state.setAppActive(false)
        defer { state.glucoseRange = WatchGlucoseRange() }

        let readingDate = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))
        runOwnBatch(
            [makeSample(date: readingDate.addingTimeInterval(-30), mgdl: 125, syncIdentifier: "473112.5 ABC123 86700")],
            state: state
        )
        state.applyHealthKitReading(makeHealthKitReading(date: readingDate))
        state.refreshShownReading(now: readingDate)

        #expect(state.shownSource == .own)
        #expect(state.currentGlucose == "125")
    }

    @Test("A stale own reading loses to a fresh HealthKit reading")
    func testStaleOwnReadingLosesToHealthKit() throws {
        let stores = installSeamStores()
        defer { stores.restore() }
        let state = WatchState()
        state.setAppActive(false)
        defer { state.glucoseRange = WatchGlucoseRange() }

        let now = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))
        runOwnBatch(
            [makeSample(date: now.addingTimeInterval(-600), mgdl: 125, syncIdentifier: "473112.5 ABC123 86700")],
            state: state
        )
        state.applyHealthKitReading(makeHealthKitReading(date: now.addingTimeInterval(-60)))
        state.refreshShownReading(now: now)

        #expect(state.shownSource == .healthKit)
        #expect(state.currentGlucose == "150")
    }

    @Test("A fresh own reading still beats a fresh HealthKit reading")
    func testFreshOwnReadingBeatsFreshHealthKit() throws {
        let stores = installSeamStores()
        defer { stores.restore() }
        let state = WatchState()
        state.setAppActive(false)
        defer { state.glucoseRange = WatchGlucoseRange() }

        let now = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))
        runOwnBatch(
            [makeSample(date: now.addingTimeInterval(-120), mgdl: 125, syncIdentifier: "473112.5 ABC123 86700")],
            state: state
        )
        state.applyHealthKitReading(makeHealthKitReading(date: now.addingTimeInterval(-30)))
        state.refreshShownReading(now: now)

        #expect(state.shownSource == .own)
        #expect(state.currentGlucose == "125")
    }

    @Test("An equal-timestamp HealthKit reading with a different value replaces the held one; an equal value is a no-op")
    func testHealthKitCorrectionReplacesHeldReading() throws {
        let stores = installSeamStores()
        defer { stores.restore() }
        let state = WatchState()
        state.setAppActive(false)
        defer { state.glucoseRange = WatchGlucoseRange() }

        let now = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))
        let date = now.addingTimeInterval(-30)
        acceptPhone(state, newest: now.addingTimeInterval(-120))
        state.applyHealthKitReading(makeHealthKitReading(date: date, mgDl: 150))
        state.refreshShownReading(now: now)
        #expect(state.shownSource == .healthKit)
        #expect(state.currentGlucose == "150")

        state.applyHealthKitReading(makeHealthKitReading(date: date, mgDl: 160))
        state.refreshShownReading(now: now)
        #expect(state.shownSource == .healthKit)
        #expect(state.currentGlucose == "160")

        // an equal-timestamp, equal-value reading is dropped: the overlay is not re-run, so the display stays
        state.applyHealthKitReading(makeHealthKitReading(date: date, mgDl: 160))
        #expect(state.shownSource == .healthKit)
        #expect(state.currentGlucose == "160")
    }

    @Test("Switching the HealthKit fallback off after a reading was shown stops selecting it")
    func testHealthKitNotSelectedAfterSwitchOff() throws {
        let stores = installSeamStores()
        defer { stores.restore() }
        let wasDisabled = WatchForkSwitch.healthKitFallback.isDisabled
        defer { WatchForkSwitch.healthKitFallback.setDisabled(wasDisabled) }
        let state = WatchState()
        state.setAppActive(false)
        defer { state.glucoseRange = WatchGlucoseRange() }

        let now = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))
        acceptPhone(state, newest: now.addingTimeInterval(-120))
        state.applyHealthKitReading(makeHealthKitReading(date: now.addingTimeInterval(-30)))
        state.refreshShownReading(now: now)
        #expect(state.shownSource == .healthKit)

        WatchForkSwitch.healthKitFallback.setDisabled(true)
        state.refreshShownReading(now: now)

        #expect(state.shownSource == .phone)
        #expect(state.currentGlucose == "140")
    }

    @Test("Toggling the HealthKit fallback off through WatchState re-selects the source immediately")
    func testSetHealthKitFallbackDisabledReselectsImmediately() throws {
        let stores = installSeamStores()
        defer { stores.restore() }
        let wasDisabled = WatchForkSwitch.healthKitFallback.isDisabled
        defer { WatchForkSwitch.healthKitFallback.setDisabled(wasDisabled) }
        let state = WatchState()
        state.setAppActive(false)
        defer { state.glucoseRange = WatchGlucoseRange() }

        let now = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))
        acceptPhone(state, newest: now.addingTimeInterval(-120))
        state.applyHealthKitReading(makeHealthKitReading(date: now.addingTimeInterval(-30), mgDl: 150))
        #expect(state.shownSource == .healthKit)
        #expect(state.currentGlucose == "150")

        // no refreshShownReading call: the toggle itself must re-run selection
        state.setHealthKitFallbackDisabled(true)

        #expect(state.shownSource == .phone)
        #expect(state.currentGlucose != "150")
        #expect(state.currentGlucose == "140")
    }

    @Test("With the HealthKit fallback switched off the reading is ignored")
    func testHealthKitReadingIgnoredWhenSwitchedOff() throws {
        let stores = installSeamStores()
        defer { stores.restore() }
        let wasDisabled = WatchForkSwitch.healthKitFallback.isDisabled
        WatchForkSwitch.healthKitFallback.setDisabled(true)
        defer { WatchForkSwitch.healthKitFallback.setDisabled(wasDisabled) }
        let state = WatchState()
        state.setAppActive(false)
        defer { state.glucoseRange = WatchGlucoseRange() }

        let now = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))
        acceptPhone(state, newest: now.addingTimeInterval(-120))
        state.applyHealthKitReading(makeHealthKitReading(date: now.addingTimeInterval(-30)))
        state.refreshShownReading(now: now)

        #expect(state.shownSource == .phone)
        #expect(state.currentGlucose == "140")
    }

    @Test("With the ingest layer switched off publishShown leaves the store untouched")
    func testPublishShownIsSkippedWhenIngestSwitchedOff() throws {
        let stores = installSeamStores()
        defer { stores.restore() }
        let wasDisabled = WatchForkSwitch.ingest.isDisabled
        WatchForkSwitch.ingest.setDisabled(true)
        defer { WatchForkSwitch.ingest.setDisabled(wasDisabled) }
        let state = WatchState()
        state.setAppActive(false)
        defer { state.glucoseRange = WatchGlucoseRange() }

        let now = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))
        acceptPhone(state, newest: now.addingTimeInterval(-30))
        WatchReadingIngest.publishShown(watchState: state)

        #expect(stores.data.latestSnapshot() == nil)
    }

    @Test("The Bobble's state from the data store's snapshot is the cold-start fallback")
    func testBobbleStateFromSnapshotIsTheColdStartFallback() throws {
        let readingDate = Date(timeIntervalSince1970: 1_700_000_000)
        let settings = ComplicationSlotSettings()

        // (a) the chart colour wins
        var charted = makeSnapshot(readingDate: readingDate, source: .watchConnectivity, identity: nil)
        charted.chartGlucoseColor = "#112233"
        #expect(ComplicationState.bobbleState(from: charted, settings: settings, units: "mg/dL")?.glucoseColorHex == "#112233")

        // (b) no colour at all falls back to white; the bubble colour is used when only it is present
        let plain = makeSnapshot(readingDate: readingDate, source: .watchConnectivity, identity: nil)
        #expect(ComplicationState.bobbleState(from: plain, settings: settings, units: "mg/dL")?.glucoseColorHex == "#ffffff")
        let bubble = TrioComplicationSnapshot(
            glucose: "120",
            trend: "Flat",
            delta: "+2",
            readingDate: readingDate,
            date: readingDate,
            glucoseColor: "#abcdef"
        )
        #expect(ComplicationState.bobbleState(from: bubble, settings: settings, units: "mg/dL")?.glucoseColorHex == "#abcdef")

        // (c) units
        let mmol = makeSnapshot(readingDate: readingDate, glucose: "5.6", source: .watchConnectivity, identity: nil)
        let mmolState = try #require(ComplicationState.bobbleState(from: mmol, settings: settings, units: nil))
        #expect(mmolState.units == "mmol/L")
        #expect(mmolState.glucoseValue == 5.6)
        let mgdl = makeSnapshot(readingDate: readingDate, glucose: "120", source: .watchConnectivity, identity: nil)
        #expect(ComplicationState.bobbleState(from: mgdl, settings: settings, units: nil)?.units == ComplicationState.defaultUnits)
        #expect(ComplicationState.bobbleState(from: mmol, settings: settings, units: "mg/dL")?.units == "mg/dL")

        // (d) nothing to show
        #expect(ComplicationState.bobbleState(from: nil, settings: settings, units: nil) == nil)
        for text in ["--", "!!", ""] {
            let placeholder = TrioComplicationSnapshot(
                glucose: text,
                trend: "Flat",
                delta: "+2",
                readingDate: readingDate,
                date: readingDate
            )
            #expect(ComplicationState.bobbleState(from: placeholder, settings: settings, units: nil) == nil)
        }

        // (e) the settings are carried over
        let custom = ComplicationSlotSettings(cornerValue: .iob, secondaryValue: .delta, staleMinutes: 20, colorMode: .monochrome)
        let carried = try #require(ComplicationState.bobbleState(from: mgdl, settings: custom, units: "mg/dL"))
        #expect(carried.cornerValue == .iob)
        #expect(carried.secondaryValue == .delta)
        #expect(carried.staleMinutes == 20)
        #expect(carried.colorMode == .monochrome)
        #expect(carried.date == readingDate)
        #expect(carried.history.isEmpty)
    }

    @Test("The Bobble's settings key follows only what the Bobble shows")
    func testBobbleSettingsKeyFollowsOnlyTheBobblesInputs() {
        var base = ComplicationSlotSettings()
        base.secondaryValue = .delta
        base.colorMode = .color
        base.staleMinutes = 15
        base.cornerValue = .nothing

        var otherColor = base
        otherColor.colorMode = .monochrome
        #expect(otherColor.bobbleSettingsKey != base.bobbleSettingsKey)

        var otherSecondary = base
        otherSecondary.secondaryValue = .iob
        #expect(otherSecondary.bobbleSettingsKey != base.bobbleSettingsKey)

        var otherStale = base
        otherStale.staleMinutes = 20
        #expect(otherStale.bobbleSettingsKey != base.bobbleSettingsKey)

        var otherCorner = base
        otherCorner.cornerValue = .cob
        #expect(otherCorner.bobbleSettingsKey == base.bobbleSettingsKey)

        for settings in [base, otherColor, otherSecondary, otherStale] {
            #expect(settings.bobbleSettingsKey == "\(settings.colorMode.rawValue),\(settings.secondaryValue == .delta),\(settings.staleMinutes)")
        }
    }

    @Test("The Bobble's content key follows the Bobble-only settings")
    func testBobbleContentKeyFollowsTheBobbleOnlySettings() {
        let settings = ComplicationSlotSettings()
        let defaults = GlucoseBobbleComplicationSettings()
        let baseKey = settings.bobbleContentKey(defaults)

        #expect(baseKey == settings.bobbleContentKey(GlucoseBobbleComplicationSettings()))
        #expect(baseKey.hasPrefix(settings.bobbleSettingsKey))

        var minutes = defaults
        minutes.showMinutesAgo = !defaults.showMinutesAgo
        #expect(settings.bobbleContentKey(minutes) != baseKey)

        let loopDate = Date(timeIntervalSince1970: 1_700_000_000)
        var state = ComplicationState.sample(units: "mg/dL", date: loopDate)
        state.loopDate = loopDate
        #expect(state.bobbleKeyLoopDate(defaults) == nil)
    }

    @Test("Upstream's reloader leaves the Bobble to the data store")
    func testUpstreamReloaderExcludesTheBobble() {
        let bobbleKind = ComplicationKind.glucoseBobble.widgetKind
        #expect(!WatchState.upstreamReloadedWidgetKinds.contains(bobbleKind))
        let others = ComplicationKind.allCases.filter { $0 != .glucoseBobble }.map(\.widgetKind)
        #expect(WatchState.upstreamReloadedWidgetKinds == Set(others))
        #expect(WatchState.upstreamReloadedWidgetKinds.contains("TrioGlucoseBobbleClassicComplication"))
        #expect(WatchState.upstreamReloadedWidgetKinds.contains("TrioGlucoseBobbleSmallArrowComplication"))
        #expect(WatchState.upstreamReloadedWidgetKinds.contains("TrioGlucoseGradientRingComplication"))
        #expect(WatchState.upstreamReloadedWidgetKinds.count == 8)
        #expect(TrioComplicationDataStore.allComplicationKinds == [TrioComplicationDataStore.glucoseBobbleComplicationKind])
    }

    @Test("A Bobble settings change reloads the Classic and the Small Arrow through upstream's reloader")
    func testBobbleSettingsUpstreamKindsAreTheOutsideArrowKinds() {
        #expect(WatchState.bobbleSettingsUpstreamKinds == ["TrioGlucoseBobbleClassicComplication", "TrioGlucoseBobbleSmallArrowComplication"])
        #expect(WatchState.bobbleSettingsUpstreamKinds.isSubset(of: WatchState.upstreamReloadedWidgetKinds))
    }

    @Test("Clearing the legacy state keeps the Bobble settings, drops the loop date and keeps the rest")
    func testClearLegacyStateKeepsTheBobbleSettingsAndDropsTheLoopDate() throws {
        let defaultsName = "TrioWatchAppTests.legacy.\(UUID().uuidString)"
        let sharedName = "TrioWatchAppTests.shared.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: defaultsName))
        let shared = try #require(UserDefaults(suiteName: sharedName))
        defer {
            defaults.removePersistentDomain(forName: defaultsName)
            shared.removePersistentDomain(forName: sharedName)
        }

        shared.set("legacy", forKey: "glucoseBobbleComplicationSettings")
        shared.set(1_700_000_000.0, forKey: GlucoseComplicationSnapshot.lastLoopDateKey)
        shared.set("keep", forKey: "unrelatedKey")

        WatchReadingIngest.clearLegacyState(defaults: defaults, sharedDefaults: shared)

        #expect(shared.string(forKey: "glucoseBobbleComplicationSettings") == "legacy")
        #expect(shared.object(forKey: GlucoseComplicationSnapshot.lastLoopDateKey) == nil)
        #expect(shared.string(forKey: "unrelatedKey") == "keep")
    }
}

// MARK: - Bolus Confirmation Crown Hint Tests

/// The bolus confirmation screen fills its progress bar as the Digital Crown value goes up, and shows an arrow
/// icon in the toolbar saying which way to turn the crown. These tests check that arrow against the turn that
/// actually confirms, for every combination of the watch's wrist and Digital Crown settings.
@Suite("Bolus confirmation crown hint") struct BolusConfirmationCrownHintTests {
    /// Which way the crown turns, looking at the end of the crown from outside the watch.
    enum CrownTurn: Equatable {
        case clockwise
        case counterclockwise
    }

    /// The turn the hint icon tells the user to make.
    static func shownTurn(symbolName: String) -> CrownTurn? {
        switch symbolName {
        case "digitalcrown.arrow.clockwise.fill": return .clockwise
        case "digitalcrown.arrow.counterclockwise.fill": return .counterclockwise
        default: return nil
        }
    }

    /// The turn that raises the crown value and so fills the confirmation bar.
    ///
    /// watchOS reports crown rotation relative to the display, not the hardware: the value goes up when the edge
    /// of the crown nearest the screen rolls toward the top of the display, however the watch is worn. Looking at
    /// the end of the crown, that is clockwise when the crown sits on the right of the display and counterclockwise
    /// when it sits on the left. The Digital Crown setting is that side, as seen by the wearer, so the wrist does
    /// not change which way to turn.
    ///
    /// Left wrist with the crown on the right is the default, and the app already shows clockwise there.
    static func requiredTurn(crownOrientation: WKInterfaceDeviceCrownOrientation) -> CrownTurn {
        crownOrientation == .right ? .clockwise : .counterclockwise
    }

    @Test(
        "Crown hint arrow matches the turn that confirms a bolus",
        arguments: [WKInterfaceDeviceWristLocation.left, .right],
        [WKInterfaceDeviceCrownOrientation.left, .right]
    ) func crownHintMatchesRequiredTurn(
        wristLocation: WKInterfaceDeviceWristLocation,
        crownOrientation: WKInterfaceDeviceCrownOrientation
    ) throws {
        let symbolName = BolusConfirmationView.crownHintSymbolName(
            wristLocation: wristLocation,
            crownOrientation: crownOrientation
        )
        let shown = try #require(Self.shownTurn(symbolName: symbolName))
        let required = Self.requiredTurn(crownOrientation: crownOrientation)

        #expect(shown == required)
    }

    @Test(
        "Crown hint icon is a symbol watchOS can draw",
        arguments: [WKInterfaceDeviceWristLocation.left, .right],
        [WKInterfaceDeviceCrownOrientation.left, .right]
    ) func crownHintSymbolExists(
        wristLocation: WKInterfaceDeviceWristLocation,
        crownOrientation: WKInterfaceDeviceCrownOrientation
    ) {
        let symbolName = BolusConfirmationView.crownHintSymbolName(
            wristLocation: wristLocation,
            crownOrientation: crownOrientation
        )
        #expect(UIImage(systemName: symbolName) != nil)
    }

    @Test("A key a kit update adds to the CGM export keeps the watch's manager") func testSameSensorIgnoresNewKeys() throws {
        let g7 = try #require(watchCGMManagersByIdentifier["G7CGMManager"])
        let built: [String: Any] = ["sensorID": "ABC123", "activatedAt": Date(timeIntervalSince1970: 1000), "pairingCode": "1234"]
        var updated = built
        updated["calibrationAdviceSeen"] = false
        #expect(g7.sameSensor(built, updated))
        updated["sensorID"] = "XYZ789"
        #expect(!g7.sameSensor(built, updated))
        #expect(!g7.sameSensor(built, ["sensorID": "ABC123", "activatedAt": Date(timeIntervalSince1970: 1000)]))
    }
}

@Suite("Watch diagnostics labels") struct WatchDiagnosticsLabelsTests {
    @Test("BLE link: state 1 without a pending age is the idle wait") func bleLinkWaiting() {
        #expect(WatchDiagnosticsLabels.bleLinkText(stateRaw: 1, pendingAgeS: nil) == "waiting for sensor")
        #expect(WatchDiagnosticsLabels.bleLinkTier(stateRaw: 1, pendingAgeS: nil) == .secondary)
    }

    @Test("BLE link: state 1 with an age shows the age in yellow") func bleLinkConnecting() {
        #expect(WatchDiagnosticsLabels.bleLinkText(stateRaw: 1, pendingAgeS: 12) == "connecting · 12s")
        #expect(WatchDiagnosticsLabels.bleLinkTier(stateRaw: 1, pendingAgeS: 12) == .yellow)
    }

    @Test("BLE link: state 2 is connected in green, nil state is a dash") func bleLinkConnectedAndNil() {
        #expect(WatchDiagnosticsLabels.bleLinkText(stateRaw: 2, pendingAgeS: nil) == "connected")
        #expect(WatchDiagnosticsLabels.bleLinkTier(stateRaw: 2, pendingAgeS: nil) == .green)
        #expect(WatchDiagnosticsLabels.bleLinkText(stateRaw: nil, pendingAgeS: nil) == "—")
        #expect(WatchDiagnosticsLabels.bleLinkTier(stateRaw: nil, pendingAgeS: nil) == .secondary)
    }

    @Test("Last scan: RSSI 127 or nil is a dash") func lastScanUnavailable() {
        #expect(WatchDiagnosticsLabels.lastScanText(rssi: 127, ageS: 10) == "—")
        #expect(WatchDiagnosticsLabels.lastScanText(rssi: nil, ageS: 10) == "—")
        #expect(WatchDiagnosticsLabels.lastScanTier(rssi: 127, ageS: 10) == .secondary)
    }

    @Test("Last scan: a stale discovery is secondary, a fresh one uses the RSSI tiers") func lastScanAgeAndTier() {
        #expect(WatchDiagnosticsLabels.lastScanText(rssi: -80, ageS: 900) == "-80 dBm · 15m ago")
        #expect(WatchDiagnosticsLabels.lastScanTier(rssi: -80, ageS: 900) == .secondary)
        #expect(WatchDiagnosticsLabels.lastScanText(rssi: -65, ageS: 42) == "-65 dBm · 42s ago")
        #expect(WatchDiagnosticsLabels.lastScanTier(rssi: -65, ageS: 42) == .green)
        #expect(WatchDiagnosticsLabels.lastScanText(rssi: -80, ageS: nil) == "-80 dBm")
        #expect(WatchDiagnosticsLabels.lastScanTier(rssi: -80, ageS: nil) == .secondary)
        #expect(WatchDiagnosticsLabels.lastScanTier(rssi: -80, ageS: 30) == .yellow)
        #expect(WatchDiagnosticsLabels.lastScanTier(rssi: -95, ageS: 30) == .red)
    }

    @Test("Log row shows only the entries still to send") func logRing() {
        #expect(WatchDiagnosticsLabels.logRingText(pending: 0) == "0 to send")
        #expect(WatchDiagnosticsLabels.logRingText(pending: 12) == "12 to send")
    }
}

@Suite("Watch debug screen helpers", .serialized) @MainActor struct WatchDebugScreenTests {
    @Test("Pending log entries are nextSeq - 1 - ackedSeq, never negative") func pendingEntries() {
        #expect(WatchLogBacklog.pendingEntries(nextSeq: 1, ackedSeq: 0) == 0)
        #expect(WatchLogBacklog.pendingEntries(nextSeq: 11, ackedSeq: 4) == 6)
        #expect(WatchLogBacklog.pendingEntries(nextSeq: 11, ackedSeq: 10) == 0)
        #expect(WatchLogBacklog.pendingEntries(nextSeq: 5, ackedSeq: 9) == 0)
        #expect(WatchLogBacklog.pendingEntries(nextSeq: 0, ackedSeq: 0) == 0)
    }

    @Test("Upload is clean only with no pending entries and no drain files") func uploadClean() {
        #expect(WatchLogBacklog.isClean(pendingEntries: 0, drainFiles: 0))
        #expect(!WatchLogBacklog.isClean(pendingEntries: 1, drainFiles: 0))
        #expect(!WatchLogBacklog.isClean(pendingEntries: 0, drainFiles: 2))
    }

    @Test("Legacy watch_log files are removed and counted, other files stay") func legacyLogCleanup() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("legacy-logs-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: dir) }
        try Data(count: 10).write(to: dir.appendingPathComponent("watch_log_1.txt"))
        try Data(count: 5).write(to: dir.appendingPathComponent("watch_log_daily.txt"))
        try Data(count: 7).write(to: dir.appendingPathComponent("other.txt"))

        let removed = WatchReadingIngest.removeLegacyLogFiles(logsDirectory: dir)

        #expect(removed.files == 2)
        #expect(removed.bytes == 15)
        #expect(FileManager.default.fileExists(atPath: dir.appendingPathComponent("other.txt").path))
        #expect(!FileManager.default.fileExists(atPath: dir.appendingPathComponent("watch_log_1.txt").path))
    }

    @Test("A new activation cancels the pending deferred HealthKit setup") func deferredHealthKitScheduling() async throws {
        var fired = 0
        TrioWatchApp.scheduleDeferredHealthKitSetup(after: 0.2) { fired += 1 }
        TrioWatchApp.scheduleDeferredHealthKitSetup(after: 0.2) { fired += 1 }
        try await Task.sleep(for: .milliseconds(500))
        #expect(fired == 1)
    }

    @Test("Leaving the foreground cancels the pending deferred HealthKit setup") func deferredHealthKitCancel() async throws {
        var fired = 0
        TrioWatchApp.scheduleDeferredHealthKitSetup(after: 0.2) { fired += 1 }
        TrioWatchApp.cancelDeferredHealthKitSetup()
        try await Task.sleep(for: .milliseconds(500))
        #expect(fired == 0)
    }
}
