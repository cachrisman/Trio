import Testing
@testable import Trio

@Suite("Watch link stall", .serialized) @MainActor final class WatchLinkStallTests {
    @Test("A fresh own reading is not a stall") func testFreshOwnReading() throws {
        let result = WatchLinkStall.classify(staleMinutes: 5, phoneFresh: true, sinceConnectSeconds: 60)
        #expect(result.tier == .none)
        #expect(result.fault == nil)
    }

    @Test("Just under the soft threshold is not a stall") func testBelowSoftThreshold() throws {
        let result = WatchLinkStall.classify(staleMinutes: 11, phoneFresh: true, sinceConnectSeconds: nil)
        #expect(result.tier == .none)
        #expect(result.fault == nil)
    }

    @Test("Stale 12 minutes with a fresh phone is stalled") func testSoftStall() throws {
        let result = WatchLinkStall.classify(staleMinutes: 12, phoneFresh: true, sinceConnectSeconds: 60)
        #expect(result.tier == .stalled)
        #expect(result.fault != nil)
    }

    @Test("Stale 29 minutes is still stalled") func testJustBelowHardThreshold() throws {
        let result = WatchLinkStall.classify(staleMinutes: 29, phoneFresh: true, sinceConnectSeconds: 60)
        #expect(result.tier == .stalled)
    }

    @Test("Stale 30 minutes with a fresh phone is unavailable") func testHardStall() throws {
        let result = WatchLinkStall.classify(staleMinutes: 30, phoneFresh: true, sinceConnectSeconds: 60)
        #expect(result.tier == .unavailable)
        #expect(result.fault != nil)
    }

    @Test("A stale phone is a system-wide gap, not a stall") func testPhoneStale() throws {
        let soft = WatchLinkStall.classify(staleMinutes: 20, phoneFresh: false, sinceConnectSeconds: 60)
        #expect(soft.tier == .none)
        #expect(soft.fault == nil)

        let hard = WatchLinkStall.classify(staleMinutes: 45, phoneFresh: false, sinceConnectSeconds: 60)
        #expect(hard.tier == .none)
        #expect(hard.fault == nil)
    }

    @Test("A connect inside 15 minutes is trio_side") func testRecentConnectIsTrioSide() throws {
        #expect(WatchLinkStall.classify(staleMinutes: 15, phoneFresh: true, sinceConnectSeconds: 0).fault == "trio_side")
        #expect(WatchLinkStall.classify(staleMinutes: 15, phoneFresh: true, sinceConnectSeconds: 15 * 60).fault == "trio_side")
    }

    @Test("No connect or an old one is dexcom_side") func testNoRecentConnectIsDexcomSide() throws {
        #expect(WatchLinkStall.classify(staleMinutes: 15, phoneFresh: true, sinceConnectSeconds: nil).fault == "dexcom_side")
        #expect(WatchLinkStall.classify(staleMinutes: 15, phoneFresh: true, sinceConnectSeconds: 15 * 60 + 1).fault == "dexcom_side")
        #expect(WatchLinkStall.classify(staleMinutes: 15, phoneFresh: true, sinceConnectSeconds: -1).fault == "dexcom_side")
    }

    @Test("The hard tier carries the fault too") func testHardStallFault() throws {
        let trio = WatchLinkStall.classify(staleMinutes: 40, phoneFresh: true, sinceConnectSeconds: 120)
        #expect(trio.tier == .unavailable)
        #expect(trio.fault == "trio_side")

        let dexcom = WatchLinkStall.classify(staleMinutes: 40, phoneFresh: true, sinceConnectSeconds: 3600)
        #expect(dexcom.tier == .unavailable)
        #expect(dexcom.fault == "dexcom_side")
    }
}
