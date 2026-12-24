import Foundation

/// Turns a stream of poses into a steady movement label that stays on throughout the movement.
struct MovementTracker {
    /// Long enough to hold most of a slow repetition.
    private static let windowLength: TimeInterval = 2.5
    /// Less motion than this is not enough to judge.
    private static let minimumLength: TimeInterval = 0.6
    /// How long a person may drop out of view before tracking starts over.
    private static let maximumGap: TimeInterval = 0.5
    private static let smoothingTime: TimeInterval = 0.2
    /// A label appears above the first threshold and goes away below the second, so that it
    /// does not flicker.
    private static let appearThreshold: Float = 0.6
    private static let disappearThreshold: Float = 0.4
    /// How much better another movement must score to replace the current one.
    private static let switchMargin: Float = 0.1

    private let classifier = MovementClassifier()
    private var window: [PoseFeatures] = []
    private var smoothedScores: [Movement: Float] = [:]
    private var current: Movement?

    /// Returns the movement that the person is doing, or nil if there is none.
    mutating func update(with pose: Pose) -> (movement: Movement, confidence: Float)? {
        let elapsed = window.last.map { pose.timestamp - $0.timestamp } ?? 0
        if elapsed > Self.maximumGap {
            self = MovementTracker()
        }
        window.append(PoseFeatures(pose: pose))
        window.removeAll { pose.timestamp - $0.timestamp > Self.windowLength }
        guard pose.timestamp - window[0].timestamp >= Self.minimumLength else { return nil }

        let weight = Float(1 - exp(-elapsed / Self.smoothingTime))
        for (movement, score) in classifier.scores(for: window) {
            let previous = smoothedScores[movement] ?? 0
            smoothedScores[movement] = previous + weight * (score - previous)
        }
        updateCurrent()
        return current.map { ($0, score(of: $0)) }
    }

    private mutating func updateCurrent() {
        if let movement = current, score(of: movement) < Self.disappearThreshold {
            current = nil
        }
        guard let best = Movement.allCases.max(by: { score(of: $0) < score(of: $1) }),
              score(of: best) >= Self.appearThreshold else { return }
        if let movement = current, score(of: best) < score(of: movement) + Self.switchMargin { return }
        current = best
    }

    private func score(of movement: Movement) -> Float {
        smoothedScores[movement] ?? 0
    }
}
