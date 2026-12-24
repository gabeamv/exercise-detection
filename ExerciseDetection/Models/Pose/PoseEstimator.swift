import Foundation
import MediaPipeTasksVision

/// Runs MediaPipe Pose Landmarker on video frames.
final class PoseEstimator {
    enum SetupError: LocalizedError {
        case missingModel

        var errorDescription: String? {
            "The pose model is missing from the app."
        }
    }

    private let landmarker: PoseLandmarker

    init() throws {
        guard let modelPath = Bundle.main.path(forResource: "pose_landmarker_lite", ofType: "task") else {
            throw SetupError.missingModel
        }
        landmarker = try PoseLandmarker(options: PoseLandmarkerOptions(
            baseOptions: BaseOptions(modelAssetPath: modelPath),
            runningMode: .video,
            numPoses: 1
        ))
    }

    /// Returns the most prominent person's pose, or nil when nobody is in the frame.
    /// Timestamps must increase from call to call.
    func estimatePose(in frame: PreprocessedFrame, timestamp: TimeInterval) throws -> Pose? {
        let image = try MPImage(rgbaData: [UInt8](frame.rgbaData), width: frame.width, height: frame.height)
        let result = try landmarker.detect(
            videoFrame: image,
            timestampInMilliseconds: Int(timestamp * 1000)
        )
        guard let landmarks = result.landmarks.first, let world = result.worldLandmarks.first else {
            return nil
        }
        return Pose(
            imageLandmarks: landmarks.map {
                PoseLandmark(position: SIMD3($0.x, $0.y, $0.z), visibility: $0.visibility ?? 0)
            },
            worldLandmarks: world.map {
                PoseLandmark(position: SIMD3($0.x, $0.y, $0.z), visibility: $0.visibility ?? 0)
            },
            timestamp: timestamp
        )
    }
}
