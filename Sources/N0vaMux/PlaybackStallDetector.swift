/// Decides from periodic playhead samples whether video playback has silently
/// stopped. Kept free of AVFoundation so the rule is easy to check on its own.
struct PlaybackStallDetector {
    enum Verdict: Equatable {
        /// The playhead moved since the previous sample.
        case playing
        /// No conclusion yet: first sample, wallpaper not visible, or not
        /// stuck for long enough.
        case undecided
        /// Stuck for `threshold` visible samples in a row.
        case stalled
    }

    /// Smallest playhead change, in seconds, that counts as movement.
    private static let movementTolerance = 0.01

    /// Consecutive visible samples without movement that count as a stall.
    let threshold: Int
    /// Consecutive samples in which the playhead moved.
    private(set) var advancingSamples = 0
    private var stuckSamples = 0
    private var lastPosition: Double?

    init(threshold: Int = 3) {
        self.threshold = threshold
    }

    mutating func record(position: Double, isVisible: Bool) -> Verdict {
        guard isVisible else {
            // macOS may stop drawing covered or off-screen windows, so a still
            // playhead proves nothing there; count afresh once visible again.
            reset()
            return .undecided
        }

        let previous = lastPosition
        lastPosition = position
        guard let previous else {
            return .undecided
        }

        // Looping jumps the playhead back to the start, so any change counts
        // as movement, not only forward progress.
        if position.isFinite, previous.isFinite, abs(position - previous) > Self.movementTolerance {
            stuckSamples = 0
            advancingSamples += 1
            return .playing
        }

        advancingSamples = 0
        stuckSamples += 1
        return stuckSamples >= threshold ? .stalled : .undecided
    }

    mutating func reset() {
        lastPosition = nil
        stuckSamples = 0
        advancingSamples = 0
    }
}
