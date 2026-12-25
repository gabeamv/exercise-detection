import CoreGraphics
import Foundation
import simd

/// The MediaPipe Pose landmarks that the app uses. Raw values are MediaPipe's indices.
enum Joint: Int, CaseIterable {
    case leftShoulder = 11, rightShoulder
    case leftElbow, rightElbow
    case leftWrist, rightWrist
    case leftHip = 23, rightHip
    case leftKnee, rightKnee
    case leftAnkle, rightAnkle
}

struct PoseLandmark {
    var position: SIMD3<Float>
    /// How likely it is that the landmark is visible, from 0 to 1.
    var visibility: Float
}

/// One person's landmarks in one frame.
struct Pose {
    static let landmarkCount = 33

    /// Positions relative to the frame: x and y go from 0 to 1, with the origin at the top left.
    let imageLandmarks: [PoseLandmark]
    /// Positions in meters around the middle of the hips, with y pointing down.
    let worldLandmarks: [PoseLandmark]
    /// Seconds on a clock that never goes backwards.
    let timestamp: TimeInterval

    init?(imageLandmarks: [PoseLandmark], worldLandmarks: [PoseLandmark], timestamp: TimeInterval) {
        guard imageLandmarks.count == Pose.landmarkCount,
              worldLandmarks.count == Pose.landmarkCount else { return nil }
        self.imageLandmarks = imageLandmarks
        self.worldLandmarks = worldLandmarks
        self.timestamp = timestamp
    }

    func world(_ joint: Joint) -> SIMD3<Float> {
        worldLandmarks[joint.rawValue].position
    }

    func image(_ joint: Joint) -> SIMD3<Float> {
        imageLandmarks[joint.rawValue].position
    }

    func visibility(_ joint: Joint) -> Float {
        imageLandmarks[joint.rawValue].visibility
    }

    /// The box around the visible landmarks, relative to the frame.
    var boundingBox: CGRect? {
        let visible = imageLandmarks.filter { $0.visibility > 0.3 }.map(\.position)
        guard let first = visible.first else { return nil }
        let low = visible.reduce(first) { simd_min($0, $1) }
        let high = visible.reduce(first) { simd_max($0, $1) }
        let box = CGRect(
            x: CGFloat(low.x), y: CGFloat(low.y),
            width: CGFloat(high.x - low.x), height: CGFloat(high.y - low.y)
        )
        // Landmarks sit on the joints, so leave room for the body around them.
        let margin = 0.08 * max(box.width, box.height)
        let clamped = box.insetBy(dx: -margin, dy: -margin)
            .intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
        return clamped.isEmpty ? nil : clamped
    }
}
