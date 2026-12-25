import Foundation
import simd
@testable import ExerciseDetection

/// A simple jointed figure for building poses without a camera. Angles are in degrees.
struct SyntheticBody {
    var torsoLean: Float = 0
    /// Left and right thigh, forward from vertical.
    var thighs: (Float, Float) = (0, 0)
    var knees: (Float, Float) = (5, 5)
    /// Upper arm against the torso.
    var arms: (Float, Float) = (10, 10)
    var elbows: (Float, Float) = (10, 10)
    /// Raises the arms to the sides instead of to the front.
    var armsSideways = false
    /// Each leg, outwards from vertical.
    var legSpread: Float = 0

    /// Keeps the hands in place in the frame instead of the hips, as on a pull-up bar.
    var hangsFromHands = false

    func pose(at timestamp: TimeInterval, visibility: Float = 0.95) -> Pose {
        var world = Array(repeating: PoseLandmark(position: .zero, visibility: visibility), count: Pose.landmarkCount)
        func set(_ joint: Joint, _ position: SIMD3<Float>) { world[joint.rawValue].position = position }
        /// Points down at 0 and forward at 90.
        func swing(_ angle: Float) -> SIMD3<Float> { SIMD3(sin(angle * .pi / 180), cos(angle * .pi / 180), 0) }

        let neck = -0.5 * swing(-torsoLean)
        func addSide(
            _ side: Float, thigh: Float, knee: Float, arm: Float, elbow: Float,
            shoulderJoint: Joint, elbowJoint: Joint, wristJoint: Joint,
            hipJoint: Joint, kneeJoint: Joint, ankleJoint: Joint
        ) {
            let hip = SIMD3<Float>(0, 0, side * 0.12)
            let outward = SIMD3<Float>(0, 0, side * tan(legSpread * .pi / 180))
            let kneePosition = hip + 0.42 * simd_normalize(swing(thigh) + outward)
            set(hipJoint, hip)
            set(kneeJoint, kneePosition)
            set(ankleJoint, kneePosition + 0.42 * simd_normalize(swing(thigh - knee) + outward))

            func armDirection(_ angle: Float) -> SIMD3<Float> {
                armsSideways
                    ? SIMD3(0, cos(angle * .pi / 180), side * sin(angle * .pi / 180))
                    : swing(angle - torsoLean)
            }
            let shoulder = neck + SIMD3<Float>(0, 0, side * 0.18)
            let elbowPosition = shoulder + 0.28 * armDirection(arm)
            set(shoulderJoint, shoulder)
            set(elbowJoint, elbowPosition)
            set(wristJoint, elbowPosition + 0.25 * armDirection(arm + elbow))
        }
        addSide(
            -1, thigh: thighs.0, knee: knees.0, arm: arms.0, elbow: elbows.0,
            shoulderJoint: .leftShoulder, elbowJoint: .leftElbow, wristJoint: .leftWrist,
            hipJoint: .leftHip, kneeJoint: .leftKnee, ankleJoint: .leftAnkle
        )
        addSide(
            1, thigh: thighs.1, knee: knees.1, arm: arms.1, elbow: elbows.1,
            shoulderJoint: .rightShoulder, elbowJoint: .rightElbow, wristJoint: .rightWrist,
            hipJoint: .rightHip, kneeJoint: .rightKnee, ankleJoint: .rightAnkle
        )

        let offsetY = hangsFromHands ? 0.1 - 0.4 * world[Joint.leftWrist.rawValue].position.y : 0.5
        let image = world.map {
            PoseLandmark(position: $0.position * 0.4 + SIMD3(0.5, offsetY, 0), visibility: visibility)
        }
        return Pose(imageLandmarks: image, worldLandmarks: world, timestamp: timestamp)!
    }
}

/// The body at a point of a repetition, from 0 (start) to 1 (deepest or highest point).
typealias Motion = (Float) -> SyntheticBody

enum Motions {
    static let standing: Motion = { _ in SyntheticBody() }
    static let squat: Motion = { SyntheticBody(torsoLean: 35 * $0, thighs: (85 * $0, 85 * $0), knees: (5 + 100 * $0, 5 + 100 * $0)) }
    static let lunge: Motion = { SyntheticBody(torsoLean: 5, thighs: (20 + 65 * $0, -15), knees: (15 + 75 * $0, 15 + 75 * $0)) }
    static let pushUp: Motion = { SyntheticBody(torsoLean: 80, thighs: (-80, -80), arms: (80 - 85 * $0, 80 - 85 * $0), elbows: (5 + 85 * $0, 5 + 85 * $0)) }
    static let bicepCurl: Motion = { SyntheticBody(elbows: (5 + 130 * $0, 5 + 130 * $0)) }
    static let oneArmCurl: Motion = { SyntheticBody(elbows: (5 + 130 * $0, 10)) }
    static let shoulderPress: Motion = { SyntheticBody(arms: (30 + 140 * $0, 30 + 140 * $0), elbows: (130 - 125 * $0, 130 - 125 * $0)) }
    static let jumpingJack: Motion = { SyntheticBody(arms: (10 + 160 * $0, 10 + 160 * $0), armsSideways: true, legSpread: 25 * $0) }
    static let kettlebellSwing: Motion = { SyntheticBody(torsoLean: 60 * $0, thighs: (35 * $0, 35 * $0), knees: (5 + 40 * $0, 5 + 40 * $0), arms: (90 - 50 * $0, 90 - 50 * $0)) }
    static let deepKettlebellSwing: Motion = { SyntheticBody(torsoLean: 50 * $0, thighs: (60 * $0, 60 * $0), knees: (5 + 75 * $0, 5 + 75 * $0), arms: (90 - 60 * $0, 90 - 60 * $0)) }
    static let pullUp: Motion = { SyntheticBody(knees: (30, 30), arms: (170 - 140 * $0, 170 - 140 * $0), elbows: (5 + 130 * $0, 5 + 130 * $0), hangsFromHands: true) }
    static let armsForwardSquat: Motion = { SyntheticBody(torsoLean: 35 * $0, thighs: (85 * $0, 85 * $0), knees: (5 + 100 * $0, 5 + 100 * $0), arms: (10 + 115 * $0, 10 + 115 * $0)) }
    static let deadlift: Motion = { SyntheticBody(torsoLean: 65 * $0, thighs: (25 * $0, 25 * $0), knees: (5 + 30 * $0, 5 + 30 * $0), arms: (65 * $0, 65 * $0)) }
    static let hang: Motion = { _ in SyntheticBody(arms: (170, 170), hangsFromHands: true) }
    static let armRaise: Motion = { SyntheticBody(arms: (10 + 160 * $0, 10 + 160 * $0), armsSideways: true) }
    static let highKnees: Motion = { SyntheticBody(thighs: (90 * $0, 0), knees: (5 + 90 * $0, 5)) }
}
