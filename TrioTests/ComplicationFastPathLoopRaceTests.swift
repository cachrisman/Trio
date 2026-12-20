import Foundation
import Testing

@testable import Trio

@Suite("ComplicationFastPathLoopRace") struct ComplicationFastPathLoopRaceTests {
    private let now = Date(timeIntervalSince1970: 1_000_000)

    @Test("reading while not looping schedules no fast item") func notLooping() {
        #expect(ComplicationFastPathPolicy.delay(elapsedSinceFirstEligible: 0, coalescerFireIn: 0.5) == nil)
    }

    @Test("loop starting after the reading re-arms the remainder of 1 s") func loopStarts() {
        let d = ComplicationFastPathLoopRace.delayWhenLoopHoldsPush(
            eligibleSince: now.addingTimeInterval(-0.5), fastItemPending: false, now: now
        )
        #expect(d != nil)
        #expect(abs((d ?? 0) - 0.5) < 0.0001)
    }

    @Test("fires immediately once more than 1 s has elapsed") func overdue() {
        let d = ComplicationFastPathLoopRace.delayWhenLoopHoldsPush(
            eligibleSince: now.addingTimeInterval(-1.5), fastItemPending: false, now: now
        )
        #expect(d == 0)
    }

    @Test("nil when nothing is eligible") func noEligible() {
        #expect(ComplicationFastPathLoopRace.delayWhenLoopHoldsPush(eligibleSince: nil, fastItemPending: false, now: now) == nil)
    }

    @Test("nil when a fast item is already pending") func pending() {
        let d = ComplicationFastPathLoopRace.delayWhenLoopHoldsPush(
            eligibleSince: now.addingTimeInterval(-0.5), fastItemPending: true, now: now
        )
        #expect(d == nil)
    }

    @Test("a reading is not sent again after the fast send") func notResent() {
        #expect(!ComplicationFastPathPolicy.isNewer(stateEpoch: 100, lastSentEpoch: 100))
        #expect(ComplicationFastPathPolicy.isNewer(stateEpoch: 101, lastSentEpoch: 100))
    }
}
