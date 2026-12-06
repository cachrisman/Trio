import Foundation
import Testing
@testable import Trio

@Suite("Complication log", .serialized) @MainActor final class ComplicationLogTests {
    private final class DrainHarness {
        var now = Date(timeIntervalSince1970: 1_700_000_000)
        var size: Int? = 0
        var drains = 0
        lazy var scheduler = ComplicationLogDrainScheduler(
            now: { [unowned self] in now },
            fileSize: { [unowned self] in size },
            drain: { [unowned self] in drains += 1 }
        )
    }

    @Test("TRIO-119: drain(completion:) calls each completion once, including coalesced back-to-back calls")
    func testDrainCompletionRunsOncePerCall() async {
        let counts = LockedCounts()
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            ComplicationLogForwarder.shared.drain(completion: { counts.bump(0) })
            ComplicationLogForwarder.shared.drain(completion: {
                counts.bump(1)
                continuation.resume()
            })
        }
        // Serial queue: the second completion ran after the first.
        #expect(counts.values == [1, 1])
    }

    @Test("TRIO-119: afterPendingWork runs once, after a drain(completion:) issued just before it")
    func testAfterPendingWorkRunsAfterQueuedDrain() async {
        let order = LockedOrder()
        await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
            ComplicationLogForwarder.shared.drain(completion: { order.append("drain") })
            ComplicationLogForwarder.shared.afterPendingWork {
                order.append("after")
                continuation.resume()
            }
        }
        #expect(order.values == ["drain", "after"])
    }

    private final class LockedOrder: @unchecked Sendable {
        private let lock = NSLock()
        private var storage: [String] = []
        func append(_ s: String) { lock.lock(); storage.append(s); lock.unlock() }
        var values: [String] { lock.lock(); defer { lock.unlock() }; return storage }
    }

    private final class LockedCounts: @unchecked Sendable {
        private let lock = NSLock()
        private var storage = [0, 0]
        func bump(_ i: Int) { lock.lock(); storage[i] += 1; lock.unlock() }
        var values: [Int] { lock.lock(); defer { lock.unlock() }; return storage }
    }

    @Test("TRIO-119 AC-1: the first request drains, then none within 10 min, then one again")
    func testDrainRateLimit() {
        let h = DrainHarness()
        #expect(h.scheduler.drainIfDue() == .interval)
        #expect(h.drains == 1)

        h.now = h.now.addingTimeInterval(ComplicationLogDrainScheduler.minInterval - 1)
        #expect(h.scheduler.drainIfDue() == nil)
        h.now = h.now.addingTimeInterval(0.5)
        #expect(h.scheduler.drainIfDue() == nil)
        #expect(h.drains == 1)

        h.now = h.now.addingTimeInterval(1)
        #expect(h.scheduler.drainIfDue() == .interval)
        #expect(h.drains == 2)
    }

    @Test("TRIO-119 AC-1: a file past half the cap drains at once, ignoring the rate limit")
    func testDrainAtHalfCap() {
        let h = DrainHarness()
        _ = h.scheduler.drainIfDue()
        #expect(h.drains == 1)

        // Exactly half the cap is not past it.
        h.now = h.now.addingTimeInterval(5)
        h.size = ComplicationLogBuffer.sizeCapBytes / 2
        #expect(h.scheduler.drainIfDue() == nil)

        h.size = ComplicationLogBuffer.sizeCapBytes / 2 + 1
        #expect(h.scheduler.drainIfDue() == .size)
        #expect(h.drains == 2)

        // The file was drained away; the next request is back under the interval rule.
        h.size = 100
        h.now = h.now.addingTimeInterval(30)
        #expect(h.scheduler.drainIfDue() == nil)
        #expect(h.drains == 2)
    }

    @Test("TRIO-119 AC-1: a drain done elsewhere restarts the interval; a clock step back counts as due")
    func testNoteDrainAndClockStep() {
        let h = DrainHarness()
        h.scheduler.noteDrain()
        h.now = h.now.addingTimeInterval(60)
        #expect(h.scheduler.drainIfDue() == nil)

        h.now = h.now.addingTimeInterval(-3600)
        #expect(h.scheduler.drainIfDue() == .interval)
        #expect(h.drains == 1)
    }

    @Test("TRIO-119 AC-4: seq= is read from the end of a line, and only there")
    func testSequenceNumberParsing() {
        let line = "[2026-11-14T10:00:00+0100] [b:240] [X.swift:1] getTimeline → event=x battery_level_percent=80 seq=42"
        #expect(ComplicationLogBuffer.sequenceNumber(inLine: line) == 42)
        #expect(ComplicationLogBuffer.sequenceNumber(inLine: line + "  ") == 42)
        #expect(ComplicationLogBuffer.sequenceNumber(inLine: "[dropped 12 lines]") == nil)
        #expect(ComplicationLogBuffer.sequenceNumber(inLine: "a line from before seq numbers") == nil)
        #expect(ComplicationLogBuffer.sequenceNumber(inLine: "x seq=12 and then more") == nil)
        #expect(ComplicationLogBuffer.sequenceNumber(inLine: "x seq=") == nil)
        #expect(ComplicationLogBuffer.sequenceNumber(inLine: "x seq=-3") == nil)
        #expect(ComplicationLogBuffer.sequenceNumber(inLine: "x seq=99999999999999999999999") == nil)
    }

    @Test("TRIO-119 AC-4: the counter continues across instances (extension launches)")
    func testSequenceCounterPersists() {
        let suite = "trio119-\(UUID().uuidString)"
        defer { UserDefaults().removePersistentDomain(forName: suite) }
        let first = ComplicationLogSequenceCounter(defaults: UserDefaults(suiteName: suite))
        let firstRun: [Int] = [first.next(), first.next(), first.next()]
        #expect(firstRun == [1, 2, 3])

        let relaunched = ComplicationLogSequenceCounter(defaults: UserDefaults(suiteName: suite))
        #expect(relaunched.next() == 4)

        // Without defaults it counts in memory and restarts at 1 on the next launch.
        let memory = ComplicationLogSequenceCounter(defaults: nil)
        let memoryRun: [Int] = [memory.next(), memory.next()]
        #expect(memoryRun == [1, 2])
        #expect(ComplicationLogSequenceCounter(defaults: nil).next() == 1)
    }

    @Test("TRIO-119 AC-4: contiguous values are not gaps")
    func testGapDetectorNoGap() {
        var d = ComplicationLogGapDetector()
        #expect(d.observe(10) == .first)
        #expect(d.observe(11) == .contiguous)
        #expect(d.observe(12) == .contiguous)
        // A re-read line is not a loss.
        #expect(d.observe(12) == .duplicate)
        #expect(d.lastSeq == 12)
    }

    @Test("TRIO-119 AC-4: a gap reports the last seen value, the new one and the missing count")
    func testGapDetectorGap() {
        var d = ComplicationLogGapDetector(lastSeq: 5)
        #expect(d.observe(6) == .contiguous)
        #expect(d.observe(10) == .gap(from: 6, to: 10, missing: 3))
        #expect(d.observe(11) == .contiguous)
    }

    @Test("TRIO-119 AC-4: a gap across two drains is found from the remembered last seq")
    func testGapDetectorAcrossDrains() {
        var firstDrain = ComplicationLogGapDetector()
        for seq in 1...20 { _ = firstDrain.observe(seq) }

        // The next drain starts from what the first one persisted; lines 21-29 were truncated away.
        var secondDrain = ComplicationLogGapDetector(lastSeq: firstDrain.lastSeq)
        #expect(secondDrain.observe(30) == .gap(from: 20, to: 30, missing: 9))
        #expect(secondDrain.observe(31) == .contiguous)

        // No loss between drains: the first line of the next drain continues the count.
        var thirdDrain = ComplicationLogGapDetector(lastSeq: secondDrain.lastSeq)
        #expect(thirdDrain.observe(32) == .contiguous)
    }

    @Test("TRIO-119 AC-4: a counter reset is reported as a reset, not a huge gap, and counting resumes")
    func testGapDetectorReset() {
        var d = ComplicationLogGapDetector(lastSeq: 48_210)
        #expect(d.observe(1) == .reset(from: 48_210, to: 1))
        #expect(d.observe(2) == .contiguous)
        #expect(d.observe(5) == .gap(from: 2, to: 5, missing: 2))
    }

    @Test("TRIO-119 AC-2: the via= values are the delivery paths this code has")
    func testDeliveryPathValues() {
        #expect(ComplicationDeliveryPath.message.rawValue == "message")
        #expect(ComplicationDeliveryPath.userInfo.rawValue == "userInfo")
        #expect(ComplicationDeliveryPath.complicationUserInfo.rawValue == "complicationUserInfo")
        #expect(ComplicationDeliveryPath.applicationContext.rawValue == "applicationContext")
        #expect(ComplicationDeliveryPath.ble.rawValue == "ble")
        #expect(ComplicationDeliveryPath.healthkit.rawValue == "healthkit")
    }

    @Test("TRIO-119 AC-2: the top-level complication marker picks the userInfo path")
    func testDeliveryPathForUserInfo() {
        let payload: [String: Any] = ["watchState": [String: Any]()]
        #expect(ComplicationDeliveryPath.forUserInfo(payload.merging(["complicationTransfer": true]) { $1 }) == .complicationUserInfo)
        #expect(ComplicationDeliveryPath.forUserInfo(payload.merging(["complicationTransfer": false]) { $1 }) == .userInfo)
        #expect(ComplicationDeliveryPath.forUserInfo(payload) == .userInfo)
        #expect(ComplicationDeliveryPath.forUserInfo(["watchState": ["complicationTransfer": true]]) == .userInfo)
    }

    @Test("Fork switches default to enabled and round-trip")
    func testForkSwitchRoundTrip() {
        let defaults = UserDefaults.standard
        let keys = [
            WatchForkSwitch.ingest: "Trio.fork.ingestDisabled",
            .gating: "Trio.fork.gatingDisabled",
            .healthKitFallback: "Trio.fork.healthKitFallbackDisabled"
        ]
        for fork in WatchForkSwitch.allCases {
            let key = keys[fork]!
            let previous = defaults.object(forKey: key)
            defer {
                if let previous { defaults.set(previous, forKey: key) } else { defaults.removeObject(forKey: key) }
            }

            defaults.removeObject(forKey: key)
            #expect(fork.isEnabled)

            fork.setDisabled(true)
            #expect(fork.isDisabled)
            #expect(!fork.isEnabled)
            fork.setDisabled(false)
            #expect(fork.isEnabled)
        }
    }
}
