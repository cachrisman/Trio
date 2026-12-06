import Foundation

/// Pure decision for the loop-start race in the complication fast path (TRIO-144).
enum ComplicationFastPathLoopRace {
    /// Delay for a fast item when the coalescer finds a loop running, or nil when none is needed.
    ///
    /// The loop is running, so the coalescer's firing time cannot be promised. Returns nil when no
    /// eligible reading is waiting (`eligibleSince` nil) or a fast item is already pending.
    static func delayWhenLoopHoldsPush(eligibleSince: Date?, fastItemPending: Bool, now: Date) -> TimeInterval? {
        guard let eligibleSince, !fastItemPending else { return nil }
        return ComplicationFastPathPolicy.delay(
            elapsedSinceFirstEligible: now.timeIntervalSince(eligibleSince),
            coalescerFireIn: nil
        )
    }
}
