import Foundation

/// Ruling R28/R29: the coalesced push must not resend content the complication fast path already sent.
/// `WatchState.date` is only the send stamp, so "content" is the sorted-keys JSON encoding of everything except `date`.
/// Every encoded field counts, including ones `WatchState.==` leaves out such as `currentGlucoseColorString`.
/// Only the coalesced push uses this; explicit refreshes the watch requests always send.
enum WatchStatePushDedup {
    /// Deterministic encoding of `state` with the send stamp neutralized; nil when encoding fails.
    static func contentKey(_ state: WatchState) -> Data? {
        var copy = state
        copy.date = .distantPast
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        return try? encoder.encode(copy)
    }

    /// True only when `lastSent` is non-nil and has the same content key as `candidate`. A nil key never skips.
    static func shouldSkipCoalescedPush(candidate: WatchState, lastSent: Data?) -> Bool {
        guard let lastSent, let key = contentKey(candidate) else { return false }
        return key == lastSent
    }

    /// The record to keep after a push: the new content only when the application context update succeeded.
    static func recordedContent(previous: Data?, state: WatchState, contextUpdateSucceeded: Bool) -> Data? {
        contextUpdateSucceeded ? contentKey(state) : previous
    }
}
