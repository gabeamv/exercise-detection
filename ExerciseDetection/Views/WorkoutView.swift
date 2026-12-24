import UIKit

/// The camera screen: preview, detection overlay, status text and camera switch.
final class WorkoutView: UIView {
    /// OpenCV adds its video layer to this view.
    let previewView = UIView()
    let switchCameraButton = UIButton(type: .system)

    private let videoAspectRatio: CGFloat
    private let overlayView = DetectionOverlayView()
    private let statusLabel = UILabel()

    /// - Parameter videoAspectRatio: Width divided by height of the video.
    init(videoAspectRatio: CGFloat) {
        self.videoAspectRatio = videoAspectRatio
        super.init(frame: .zero)
        backgroundColor = .black
        clipsToBounds = true

        statusLabel.textColor = .white
        statusLabel.font = .preferredFont(forTextStyle: .headline)
        statusLabel.adjustsFontForContentSizeCategory = true
        statusLabel.numberOfLines = 0
        statusLabel.textAlignment = .center
        statusLabel.shadowColor = .black
        statusLabel.shadowOffset = CGSize(width: 0, height: 1)

        switchCameraButton.setImage(UIImage(systemName: "arrow.triangle.2.circlepath.camera"), for: .normal)
        switchCameraButton.accessibilityLabel = "Switch camera"
        switchCameraButton.tintColor = .white
        switchCameraButton.backgroundColor = UIColor.black.withAlphaComponent(0.5)
        switchCameraButton.layer.cornerRadius = 28

        [previewView, overlayView, statusLabel, switchCameraButton].forEach(addSubview)
        [statusLabel, switchCameraButton].forEach { $0.translatesAutoresizingMaskIntoConstraints = false }
        NSLayoutConstraint.activate([
            switchCameraButton.widthAnchor.constraint(equalToConstant: 56),
            switchCameraButton.heightAnchor.constraint(equalToConstant: 56),
            switchCameraButton.centerXAnchor.constraint(equalTo: centerXAnchor),
            switchCameraButton.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor, constant: -16),
            statusLabel.leadingAnchor.constraint(equalTo: safeAreaLayoutGuide.leadingAnchor, constant: 24),
            statusLabel.trailingAnchor.constraint(equalTo: safeAreaLayoutGuide.trailingAnchor, constant: -24),
            statusLabel.bottomAnchor.constraint(equalTo: switchCameraButton.topAnchor, constant: -16),
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        // Fill the screen with the video without distorting it. The overlay has the same frame,
        // so detections in frame coordinates line up with the picture.
        let width = max(bounds.width, bounds.height * videoAspectRatio)
        let size = CGSize(width: width, height: width / videoAspectRatio)
        let frame = CGRect(
            x: bounds.midX - size.width / 2, y: bounds.midY - size.height / 2,
            width: size.width, height: size.height
        )
        previewView.frame = frame
        previewView.layer.sublayers?.forEach { $0.frame = previewView.bounds }
        overlayView.frame = frame
        overlayView.visibleRect = overlayView.convert(bounds.inset(by: safeAreaInsets), from: self)
        overlayView.setNeedsDisplay()
    }

    func show(_ state: DetectionState) {
        switch state {
        case .noPerson:
            overlayView.detection = nil
            statusLabel.text = "Step back until your whole body is in view."
        case .idle:
            overlayView.detection = nil
            statusLabel.text = "Start a movement."
        case .detected(let detection):
            overlayView.detection = detection
            statusLabel.text = nil
        }
    }

    func showProblem(_ message: String) {
        overlayView.detection = nil
        statusLabel.text = message
    }
}
