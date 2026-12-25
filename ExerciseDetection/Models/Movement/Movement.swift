import CoreGraphics

/// The workout movements that the app recognizes.
enum Movement: String, CaseIterable {
    case squat = "Squat"
    case lunge = "Lunge"
    case pushUp = "Push-up"
    case bicepCurl = "Bicep curl"
    case shoulderPress = "Shoulder press"
    case jumpingJack = "Jumping jack"
    case kettlebellSwing = "Kettlebell swing"
    case pullUp = "Pull-up"

    var label: String { rawValue }
}

/// A recognized movement and where it is in the frame.
struct MovementDetection {
    let movement: Movement
    /// How well the motion matches the movement, from 0 to 1. This is a rule-based score,
    /// not a measured probability.
    let confidence: Float
    /// Relative to the frame, with the origin at the top left.
    let boundingBox: CGRect
}

enum DetectionState {
    case noPerson
    /// Someone is in the frame, but is not doing a movement that the app knows.
    case idle
    case detected(MovementDetection)
}
