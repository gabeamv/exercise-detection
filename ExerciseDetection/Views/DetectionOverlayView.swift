import UIKit

/// Draws the box, label and confidence of a detection over the camera preview.
final class DetectionOverlayView: UIView {
    var detection: MovementDetection? {
        didSet { setNeedsDisplay() }
    }

    /// The part of this view that is on screen. The label is kept inside it.
    var visibleRect: CGRect = .zero

    override init(frame: CGRect) {
        super.init(frame: frame)
        isOpaque = false
        isUserInteractionEnabled = false
        contentMode = .redraw
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override func draw(_ rect: CGRect) {
        guard let detection = detection else { return }
        let box = detection.boundingBox
            .applying(CGAffineTransform(scaleX: bounds.width, y: bounds.height))
            .intersection(visibleRect.insetBy(dx: 4, dy: 4))
        guard !box.isEmpty else { return }

        let color = UIColor.systemGreen
        color.setStroke()
        let outline = UIBezierPath(roundedRect: box, cornerRadius: 10)
        outline.lineWidth = 4
        outline.stroke()

        let text = NSAttributedString(
            string: "\(detection.movement.label)  \(Int((detection.confidence * 100).rounded()))%",
            attributes: [.font: UIFont.boldSystemFont(ofSize: 20), .foregroundColor: UIColor.black]
        )
        let textSize = text.size()
        var tag = CGRect(
            x: box.minX, y: box.minY - textSize.height - 12,
            width: textSize.width + 20, height: textSize.height + 8
        )
        // Move the tag inside the box when there is no room above it.
        if tag.minY < visibleRect.minY { tag.origin.y = box.minY + 4 }
        tag.origin.x = max(visibleRect.minX + 4, min(tag.minX, visibleRect.maxX - tag.width - 4))
        color.setFill()
        UIBezierPath(roundedRect: tag, cornerRadius: 6).fill()
        text.draw(at: CGPoint(x: tag.minX + 10, y: tag.minY + 4))
    }
}
