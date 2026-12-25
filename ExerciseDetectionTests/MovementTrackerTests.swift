import XCTest
@testable import ExerciseDetection

final class MovementTrackerTests: XCTestCase {
    private typealias Match = (movement: Movement, confidence: Float)

    /// Plays repetitions at 30 frames per second and returns the result of every frame.
    private func play(
        _ motion: Motion, repetitions: Int = 4, secondsEach: Double = 2, startingAt start: Double = 0,
        visibility: Float = 0.95, with tracker: inout MovementTracker
    ) -> [Match?] {
        (0..<Int(Double(repetitions) * secondsEach * 30)).map { frame in
            let time = Double(frame) / 30
            let progress = Float(1 - cos(time / secondsEach * 2 * .pi)) / 2
            return tracker.update(with: motion(progress).pose(at: start + time, visibility: visibility))
        }
    }

    private func play(_ motion: Motion, secondsEach: Double = 2, visibility: Float = 0.95) -> [Match?] {
        var tracker = MovementTracker()
        return play(motion, secondsEach: secondsEach, visibility: visibility, with: &tracker)
    }

    /// Checks that only this movement appears, and that it stays on once it has.
    private func assertDetects(
        _ movement: Movement, in motion: Motion, secondsEach: Double = 2,
        file: StaticString = #filePath, line: UInt = #line
    ) {
        let results = play(motion, secondsEach: secondsEach)
        guard let first = results.firstIndex(where: { $0 != nil }) else {
            return XCTFail("Nothing detected", file: file, line: line)
        }
        XCTAssertLessThan(Double(first) / 30, secondsEach * 1.25, "Detected too late", file: file, line: line)
        XCTAssertEqual(Set(results[first...].map { $0?.movement }), [movement], file: file, line: line)
        XCTAssertGreaterThan(results.last??.confidence ?? 0, 0.8, file: file, line: line)
    }

    func testDetectsSquat() { assertDetects(.squat, in: Motions.squat) }
    func testDetectsLunge() { assertDetects(.lunge, in: Motions.lunge) }
    func testDetectsPushUp() { assertDetects(.pushUp, in: Motions.pushUp) }
    func testDetectsBicepCurl() { assertDetects(.bicepCurl, in: Motions.bicepCurl) }
    func testDetectsOneArmCurl() { assertDetects(.bicepCurl, in: Motions.oneArmCurl) }
    func testDetectsShoulderPress() { assertDetects(.shoulderPress, in: Motions.shoulderPress) }
    func testDetectsJumpingJack() { assertDetects(.jumpingJack, in: Motions.jumpingJack, secondsEach: 1) }
    func testDetectsKettlebellSwing() { assertDetects(.kettlebellSwing, in: Motions.kettlebellSwing, secondsEach: 1.5) }
    func testDetectsDeepKettlebellSwing() { assertDetects(.kettlebellSwing, in: Motions.deepKettlebellSwing, secondsEach: 1.5) }
    func testDetectsPullUp() { assertDetects(.pullUp, in: Motions.pullUp) }
    func testDetectsSlowPullUp() { assertDetects(.pullUp, in: Motions.pullUp, secondsEach: 4) }
    func testDetectsSlowShoulderPress() { assertDetects(.shoulderPress, in: Motions.shoulderPress, secondsEach: 4) }
    func testDetectsSquatWithArmsForward() { assertDetects(.squat, in: Motions.armsForwardSquat) }
    func testDetectsSlowSquat() { assertDetects(.squat, in: Motions.squat, secondsEach: 4) }

    func testIgnoresOtherMotion() {
        for motion in [Motions.standing, Motions.armRaise, Motions.highKnees, Motions.deadlift, Motions.hang] {
            XCTAssertTrue(play(motion).allSatisfy { $0 == nil })
        }
    }

    func testIgnoresPoorlyVisibleBody() {
        XCTAssertTrue(play(Motions.squat, visibility: 0.3).allSatisfy { $0 == nil })
    }

    func testLabelGoesAwayAfterMovementStops() {
        var tracker = MovementTracker()
        XCTAssertNotNil(play(Motions.squat, with: &tracker).last!)
        XCTAssertNil(play(Motions.standing, startingAt: 8, with: &tracker).last!)
    }

    func testSwitchesBetweenMovements() {
        var tracker = MovementTracker()
        XCTAssertEqual(play(Motions.squat, with: &tracker).last!?.movement, .squat)
        XCTAssertEqual(play(Motions.bicepCurl, startingAt: 8, with: &tracker).last!?.movement, .bicepCurl)
    }

    func testStartsOverAfterPersonWasAway() {
        var tracker = MovementTracker()
        _ = play(Motions.squat, with: &tracker)
        XCTAssertNil(tracker.update(with: SyntheticBody().pose(at: 10)))
    }
}

final class PoseTests: XCTestCase {
    func testRejectsIncompleteLandmarks() {
        XCTAssertNil(Pose(imageLandmarks: [], worldLandmarks: [], timestamp: 0))
    }

    func testBoundingBoxSurroundsBodyInsideFrame() throws {
        let pose = SyntheticBody().pose(at: 0)
        let box = try XCTUnwrap(pose.boundingBox)
        for landmark in pose.imageLandmarks {
            XCTAssertTrue(box.contains(CGPoint(x: CGFloat(landmark.position.x), y: CGFloat(landmark.position.y))))
        }
        XCTAssertTrue(CGRect(x: 0, y: 0, width: 1, height: 1).contains(box))
    }

    func testNoBoundingBoxWhenNothingIsVisible() {
        XCTAssertNil(SyntheticBody().pose(at: 0, visibility: 0.1).boundingBox)
    }
}
