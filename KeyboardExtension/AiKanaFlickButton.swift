import UIKit

/// Flick tracking begins with touchesBegan, not long-press recognition.
/// This retains the true finger-down position even on fast downward flicks.
final class AiKanaFlickButton: UIButton {
    enum Phase { case began, changed, ended, cancelled }
    var onFlick: ((Phase, CGPoint) -> Void)?
    private var startPoint: CGPoint = .zero

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let onFlick, let touch = touches.first else {
            super.touchesBegan(touches, with: event)
            return
        }
        startPoint = touch.location(in: self)
        isHighlighted = true
        onFlick(.began, .zero)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let onFlick, let touch = touches.first else {
            super.touchesMoved(touches, with: event)
            return
        }
        let point = touch.location(in: self)
        onFlick(.changed, CGPoint(x: point.x - startPoint.x, y: point.y - startPoint.y))
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let onFlick, let touch = touches.first else {
            super.touchesEnded(touches, with: event)
            return
        }
        let point = touch.location(in: self)
        isHighlighted = false
        onFlick(.ended, CGPoint(x: point.x - startPoint.x, y: point.y - startPoint.y))
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let onFlick {
            isHighlighted = false
            onFlick(.cancelled, .zero)
        } else {
            super.touchesCancelled(touches, with: event)
        }
    }
}
