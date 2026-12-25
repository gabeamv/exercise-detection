import Foundation

/// Scores how well the last few seconds of motion match each movement.
///
/// MediaPipe Pose finds body landmarks but does not name movements. These rules do that: each one
/// multiplies soft conditions on posture and on how far the joints moved. To use a trained model
/// later, replace `scores(for:)`.
struct MovementClassifier {
    /// Returns a score from 0 to 1 for each movement.
    func scores(for window: [PoseFeatures]) -> [Movement: Float] {
        guard let deepest = window.max(by: { $0.kneeFlexion.mean < $1.kneeFlexion.mean }),
              let mostTilted = window.max(by: { $0.torsoTilt < $1.torsoTilt }),
              let armsHighest = window.max(by: { $0.wristHeight.mean < $1.wristHeight.mean }) else { return [:] }

        let knees = range(window, \.kneeFlexion)
        let elbows = range(window, \.elbowFlexion)
        let arms = range(window, \.armElevation)
        let wrists = range(window, \.wristHeight)
        let legSpread = Range(window.map(\.legSpread))
        let tilt = Range(window.map(\.torsoTilt))

        let upright = falling(tilt.middle, 35, 60)
        let legsStill = falling(max(knees.left.span, knees.right.span), 25, 45)
        let armVisibility = window.map(\.armVisibility).reduce(0, +) / Float(window.count)
        let legVisibility = window.map(\.legVisibility).reduce(0, +) / Float(window.count)

        // The hips hinge while straight arms swing: the hands are low when the torso leans forward,
        // and high when it is upright. In a squat with raised arms it is the other way around.
        let kettlebellSwing = rising(tilt.span, 20, 40)
            * rising(min(wrists.left.span, wrists.right.span), 0.4, 0.7)
            * falling(mostTilted.wristHeight.mean, -0.7, -0.4)
            * falling(armsHighest.torsoTilt, 20, 40)
            * falling(max(elbows.left.middle, elbows.right.middle), 45, 75)
            * falling(deepest.thighElevation.difference, 30, 50)

        // Deep swings bend the knees as much as a squat does.
        let squat = (1 - kettlebellSwing)
            * rising(min(knees.left.span, knees.right.span), 30, 65)
            * falling(deepest.thighElevation.difference, 30, 50)
            * falling(deepest.torsoTilt, 55, 75)

        // Both knees bend, but only the front thigh lifts.
        let lunge = rising(max(knees.left.span, knees.right.span), 30, 65)
            * rising(deepest.kneeFlexion.smaller, 30, 60)
            * rising(deepest.thighElevation.difference, 30, 50)
            * falling(deepest.torsoTilt, 40, 60)

        // Hands below the shoulders tell a push-up from a bench press.
        let pushUp = rising(tilt.middle, 50, 70)
            * rising(max(elbows.left.span, elbows.right.span), 30, 60)
            * falling(max(wrists.left.middle, wrists.right.middle), -0.3, 0)

        // One arm is enough for a curl or a press.
        let curl = upright * legsStill * max(
            curlScore(elbow: elbows.left, arm: arms.left),
            curlScore(elbow: elbows.right, arm: arms.right)
        )

        // The joints move the same way in a press and a pull-up. In a press the hands travel through
        // the frame, and in a pull-up the body does.
        let shoulderTravel = Range(window.map(\.shoulderFrameHeight)).span
        let wristTravel = Range(window.map(\.wristFrameHeight)).span
        let bodyShare = shoulderTravel / max(shoulderTravel + wristTravel, 0.001)
        let leftOverhead = overheadScore(elbow: elbows.left, arm: arms.left, wrist: wrists.left)
        let rightOverhead = overheadScore(elbow: elbows.right, arm: arms.right, wrist: wrists.right)
        let press = upright * legsStill * max(leftOverhead, rightOverhead) * falling(bodyShare, 0.35, 0.6)
        let pullUp = upright * min(leftOverhead, rightOverhead) * rising(bodyShare, 0.5, 0.7)

        let jumpingJack = upright
            * rising(min(arms.left.span, arms.right.span), 60, 100)
            * rising(legSpread.span, 10, 25)
            * falling(max(elbows.left.middle, elbows.right.middle), 60, 90)

        return [
            .squat: squat * legVisibility,
            .lunge: lunge * legVisibility,
            .pushUp: pushUp * armVisibility,
            .bicepCurl: curl * armVisibility,
            .shoulderPress: press * armVisibility,
            .jumpingJack: jumpingJack * min(armVisibility, legVisibility),
            .kettlebellSwing: kettlebellSwing * min(armVisibility, legVisibility),
            .pullUp: pullUp * armVisibility,
        ]
    }

    private func curlScore(elbow: Range, arm: Range) -> Float {
        rising(elbow.span, 40, 80) * falling(arm.high, 45, 70)
    }

    /// An arm that bends and straightens with the hand above the shoulder.
    private func overheadScore(elbow: Range, arm: Range, wrist: Range) -> Float {
        rising(elbow.span, 40, 80) * rising(arm.high, 85, 115) * rising(wrist.low, -0.5, -0.2)
    }
}

/// The spread of a value over the window, without the outliers that landmark jitter causes.
private struct Range {
    let low: Float
    let middle: Float
    let high: Float

    var span: Float { high - low }

    init(_ values: [Float]) {
        let sorted = values.sorted()
        func percentile(_ fraction: Float) -> Float {
            sorted[Int((Float(sorted.count - 1) * fraction).rounded())]
        }
        low = percentile(0.05)
        middle = percentile(0.5)
        high = percentile(0.95)
    }
}

private func range(_ window: [PoseFeatures], _ value: KeyPath<PoseFeatures, Sides>) -> (left: Range, right: Range) {
    (Range(window.map { $0[keyPath: value].left }), Range(window.map { $0[keyPath: value].right }))
}

/// Goes from 0 at `start` to 1 at `end`.
private func rising(_ value: Float, _ start: Float, _ end: Float) -> Float {
    max(0, min(1, (value - start) / (end - start)))
}

/// Goes from 1 at `start` to 0 at `end`.
private func falling(_ value: Float, _ start: Float, _ end: Float) -> Float {
    1 - rising(value, start, end)
}
