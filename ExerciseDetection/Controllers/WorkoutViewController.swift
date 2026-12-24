import AVFoundation
import UIKit

/// Connects the camera and the movement detector to the workout view.
final class WorkoutViewController: UIViewController {
    private let workoutView = WorkoutView(videoAspectRatio: OpenCVCamera.aspectRatio)
    private lazy var camera = OpenCVCamera(previewView: workoutView.previewView)
    /// Used only on the capture queue once the camera runs.
    private var detector: MovementDetector?

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func loadView() {
        view = workoutView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        workoutView.switchCameraButton.addAction(
            UIAction { [weak self] _ in self?.camera.switchCamera() },
            for: .touchUpInside
        )
        do {
            detector = try MovementDetector()
        } catch {
            workoutView.showProblem("Movement detection could not start. \(error.localizedDescription)")
            return
        }
        camera.delegate = self

        let center = NotificationCenter.default
        center.addObserver(
            self, selector: #selector(startCamera),
            name: UIApplication.didBecomeActiveNotification, object: nil
        )
        center.addObserver(
            self, selector: #selector(stopCamera),
            name: UIApplication.willResignActiveNotification, object: nil
        )
    }

    @objc private func startCamera() {
        guard OpenCVCamera.isAvailable else {
            workoutView.showProblem("This device has no camera. Run the app on an iPhone.")
            return
        }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            UIApplication.shared.isIdleTimerDisabled = true
            camera.start()
        case .notDetermined:
            // The app becomes active again after the permission alert, which can happen before
            // the answer arrives here. Starting twice is harmless.
            AVCaptureDevice.requestAccess(for: .video) { [weak self] _ in
                DispatchQueue.main.async { self?.startCameraIfActive() }
            }
        default:
            workoutView.showProblem("Allow camera access in Settings to detect your movements.")
        }
    }

    private func startCameraIfActive() {
        if UIApplication.shared.applicationState == .active { startCamera() }
    }

    @objc private func stopCamera() {
        UIApplication.shared.isIdleTimerDisabled = false
        camera.stop()
    }
}

extension WorkoutViewController: OpenCVCameraDelegate {
    func camera(_ camera: OpenCVCamera, didCapture frame: PreprocessedFrame) {
        guard let detector = detector else { return }
        do {
            let state = try detector.detect(in: frame, timestamp: CACurrentMediaTime())
            DispatchQueue.main.async { self.workoutView.show(state) }
        } catch {
            let message = "Detection failed. \(error.localizedDescription)"
            DispatchQueue.main.async { self.workoutView.showProblem(message) }
        }
    }
}
