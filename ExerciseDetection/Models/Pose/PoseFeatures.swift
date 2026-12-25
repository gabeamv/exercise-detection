import Foundation
import simd

/// A value for each side of the body.
struct Sides {
    var left: Float
    var right: Float

    var mean: Float { (left + right) / 2 }
    var smaller: Float { min(left, right) }
    var larger: Float { max(left, right) }
    var difference: Float { abs(left - right) }
}

/// The body angles that tell workout movements apart, in degrees.
struct PoseFeatures {
    let timestamp: TimeInterval
    /// 0 is a straight leg.
    let kneeFlexion: Sides
    /// 0 is a straight arm.
    let elbowFlexion: Sides
    /// Upper arm against the torso: 0 is hanging down, 180 is overhead.
    let armElevation: Sides
    /// Thigh against vertical: 0 is standing, 90 is a level thigh.
    let thighElevation: Sides
    /// Wrist height above the shoulder, in torso lengths. Negative is below.
    let wristHeight: Sides
    /// 0 is upright, 90 is lying or in a plank.
    let torsoTilt: Float
    /// Angle between the legs.
    let legSpread: Float
    /// Heights in the frame, from 0 at the top to 1 at the bottom. The angles above do not change
    /// when the whole body moves, but these do.
    let shoulderFrameHeight: Float
    let wristFrameHeight: Float
    /// Mean visibility of the arm and leg joints on the side that the camera sees best.
    let armVisibility: Float
    let legVisibility: Float

    init(pose: Pose) {
        let down = SIMD3<Float>(0, 1, 0)
        let shoulders = (pose.world(.leftShoulder) + pose.world(.rightShoulder)) / 2
        let hips = (pose.world(.leftHip) + pose.world(.rightHip)) / 2
        let torsoLength = max(simd_distance(shoulders, hips), 0.01)

        func sides(_ value: (Joint, Joint) -> Float, _ left: (Joint, Joint), _ right: (Joint, Joint)) -> Sides {
            Sides(left: value(left.0, left.1), right: value(right.0, right.1))
        }
        func direction(_ from: Joint, _ to: Joint) -> SIMD3<Float> {
            pose.world(to) - pose.world(from)
        }
        func flexion(_ a: Joint, _ b: Joint, _ c: Joint) -> Float {
            angle(direction(a, b), direction(b, c))
        }
        func visibility(_ left: [Joint], _ right: [Joint]) -> Float {
            let means = [left, right].map { side in
                side.map { pose.visibility($0) }.reduce(0, +) / Float(side.count)
            }
            return max(means[0], means[1])
        }

        timestamp = pose.timestamp
        kneeFlexion = Sides(
            left: flexion(.leftHip, .leftKnee, .leftAnkle),
            right: flexion(.rightHip, .rightKnee, .rightAnkle)
        )
        elbowFlexion = Sides(
            left: flexion(.leftShoulder, .leftElbow, .leftWrist),
            right: flexion(.rightShoulder, .rightElbow, .rightWrist)
        )
        armElevation = sides(
            { angle(direction($0, $1), hips - shoulders) },
            (.leftShoulder, .leftElbow), (.rightShoulder, .rightElbow)
        )
        thighElevation = sides(
            { angle(direction($0, $1), down) },
            (.leftHip, .leftKnee), (.rightHip, .rightKnee)
        )
        wristHeight = sides(
            { -direction($0, $1).y / torsoLength },
            (.leftShoulder, .leftWrist), (.rightShoulder, .rightWrist)
        )
        torsoTilt = angle(shoulders - hips, -down)
        legSpread = angle(direction(.leftHip, .leftAnkle), direction(.rightHip, .rightAnkle))
        shoulderFrameHeight = (pose.image(.leftShoulder).y + pose.image(.rightShoulder).y) / 2
        wristFrameHeight = (pose.image(.leftWrist).y + pose.image(.rightWrist).y) / 2
        armVisibility = visibility(
            [.leftShoulder, .leftElbow, .leftWrist], [.rightShoulder, .rightElbow, .rightWrist]
        )
        legVisibility = visibility(
            [.leftHip, .leftKnee, .leftAnkle], [.rightHip, .rightKnee, .rightAnkle]
        )
    }
}

/// The angle between two vectors in degrees.
private func angle(_ a: SIMD3<Float>, _ b: SIMD3<Float>) -> Float {
    let lengths = simd_length(a) * simd_length(b)
    guard lengths > 0 else { return 0 }
    return acos(max(-1, min(1, simd_dot(a, b) / lengths))) * 180 / .pi
}
