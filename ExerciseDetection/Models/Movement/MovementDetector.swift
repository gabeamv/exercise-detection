import Foundation

/// Finds the person in each frame and the movement they are doing. Use it from one queue.
final class MovementDetector {
    private let estimator: PoseEstimator
    private var tracker = MovementTracker()

    init() throws {
        estimator = try PoseEstimator()
    }

    func detect(in frame: PreprocessedFrame, timestamp: TimeInterval) throws -> DetectionState {
        guard let pose = try estimator.estimatePose(in: frame, timestamp: timestamp),
              let box = pose.boundingBox else { return .noPerson }
        guard let match = tracker.update(with: pose) else { return .idle }
        return .detected(MovementDetection(
            movement: match.movement,
            confidence: match.confidence,
            boundingBox: box
        ))
    }
}
