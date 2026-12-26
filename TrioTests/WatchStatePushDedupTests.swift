import Foundation
import Testing

@testable import Trio

@Suite("WatchStatePushDedup") struct WatchStatePushDedupTests {
    private let now = Date(timeIntervalSince1970: 1_000_000)

    private func makeState(date: Date) -> WatchState {
        var state = WatchState(date: date)
        state.iob = "1.0"
        state.lastLoopDate = Date(timeIntervalSince1970: 999_000)
        state.glucoseValues = [WatchGlucoseObject(date: Date(timeIntervalSince1970: 999_500), glucose: 110, color: "green")]
        return state
    }

    private var sent: Data? { WatchStatePushDedup.contentKey(makeState(date: now)) }

    @Test("same content with a different stamp is skipped") func sameContent() {
        let candidate = makeState(date: now.addingTimeInterval(5))
        #expect(WatchStatePushDedup.shouldSkipCoalescedPush(candidate: candidate, lastSent: sent))
    }

    @Test("nothing sent yet is never skipped") func noPreviousSend() {
        #expect(!WatchStatePushDedup.shouldSkipCoalescedPush(candidate: makeState(date: now), lastSent: nil))
    }

    @Test("changed iob is sent") func changedIob() {
        var candidate = makeState(date: now.addingTimeInterval(5))
        candidate.iob = "1.5"
        #expect(!WatchStatePushDedup.shouldSkipCoalescedPush(candidate: candidate, lastSent: sent))
    }

    @Test("changed lastLoopDate is sent") func changedLoopDate() {
        var candidate = makeState(date: now.addingTimeInterval(5))
        candidate.lastLoopDate = Date(timeIntervalSince1970: 999_300)
        #expect(!WatchStatePushDedup.shouldSkipCoalescedPush(candidate: candidate, lastSent: sent))
    }

    @Test("a newer glucose reading is sent") func newerReading() {
        var candidate = makeState(date: now.addingTimeInterval(5))
        candidate.glucoseValues.append(WatchGlucoseObject(date: Date(timeIntervalSince1970: 999_800), glucose: 115, color: "green"))
        #expect(!WatchStatePushDedup.shouldSkipCoalescedPush(candidate: candidate, lastSent: sent))
    }

    @Test("changed currentGlucoseColorString alone is sent") func changedColorString() {
        var candidate = makeState(date: now.addingTimeInterval(5))
        candidate.currentGlucoseColorString = "red"
        #expect(!WatchStatePushDedup.shouldSkipCoalescedPush(candidate: candidate, lastSent: sent))
    }

    @Test("a failed context update records nothing, so the identical state is sent") func failedUpdateNoPrevious() {
        let recorded = WatchStatePushDedup.recordedContent(
            previous: nil,
            state: makeState(date: now),
            contextUpdateSucceeded: false
        )
        #expect(recorded == nil)
        #expect(!WatchStatePushDedup.shouldSkipCoalescedPush(candidate: makeState(date: now), lastSent: recorded))
    }

    @Test("a successful context update records content that makes the identical state skip") func successfulUpdateRecords() {
        let recorded = WatchStatePushDedup.recordedContent(
            previous: nil,
            state: makeState(date: now),
            contextUpdateSucceeded: true
        )
        #expect(recorded != nil)
        #expect(WatchStatePushDedup.shouldSkipCoalescedPush(
            candidate: makeState(date: now.addingTimeInterval(5)),
            lastSent: recorded
        ))
    }

    @Test("a failed context update keeps the previous record") func failedUpdateKeepsPrevious() {
        let previous = sent
        var changed = makeState(date: now)
        changed.iob = "9.9"
        let recorded = WatchStatePushDedup.recordedContent(previous: previous, state: changed, contextUpdateSucceeded: false)
        #expect(recorded == previous)
    }
}
