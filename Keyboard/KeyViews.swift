import UIKit

enum Theme {
    static let background = UIColor(red: 0.118, green: 0.122, blue: 0.141, alpha: 1)
    static let bar = UIColor(red: 0.149, green: 0.157, blue: 0.180, alpha: 1)
    static let key = UIColor(red: 0.231, green: 0.239, blue: 0.271, alpha: 1)
    static let special = UIColor(red: 0.165, green: 0.173, blue: 0.196, alpha: 1)
    static let pressed = UIColor(red: 0.353, green: 0.365, blue: 0.408, alpha: 1)
    static let active = UIColor(red: 0.239, green: 0.482, blue: 1.0, alpha: 1)
    static let text = UIColor.white
    static let hint = UIColor(white: 0.55, alpha: 1)
}

/// Root view of the keyboard. Conforming to UIInputViewAudioFeedback enables key clicks.
final class KeyboardRootView: UIInputView, UIInputViewAudioFeedback {
    var enableInputClicksWhenVisible: Bool { true }
}

/// One key. Reports touch start / drag / end so it can do taps, flicks and key repeat.
final class KeyView: UIControl {
    let label = UILabel()
    var normalColor: UIColor = Theme.key { didSet { updateColor() } }

    var onBegin: (() -> Void)?
    /// Called while dragging with the offset from the touch-down point.
    var onMove: ((CGSize) -> Void)?
    /// Called on touch up with the offset and whether the finger was still on/near the key.
    var onEnd: ((CGSize, Bool) -> Void)?
    var onCancel: (() -> Void)?

    private var start = CGPoint.zero

    init(text: String, fontSize: CGFloat, bold: Bool = false) {
        super.init(frame: .zero)
        layer.cornerRadius = 7
        label.text = text
        label.textColor = Theme.text
        label.textAlignment = .center
        label.font = bold ? .boldSystemFont(ofSize: fontSize) : .systemFont(ofSize: fontSize)
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.5
        label.isUserInteractionEnabled = false
        addSubview(label)
        updateColor()
    }

    required init?(coder: NSCoder) { fatalError() }

    override func layoutSubviews() {
        super.layoutSubviews()
        label.frame = bounds.insetBy(dx: 2, dy: 0)
    }

    override var isHighlighted: Bool { didSet { updateColor() } }

    private func updateColor() {
        backgroundColor = isHighlighted ? Theme.pressed : normalColor
    }

    override func beginTracking(_ touch: UITouch, with event: UIEvent?) -> Bool {
        start = touch.location(in: self)
        onBegin?()
        return true
    }

    override func continueTracking(_ touch: UITouch, with event: UIEvent?) -> Bool {
        let p = touch.location(in: self)
        onMove?(CGSize(width: p.x - start.x, height: p.y - start.y))
        return true
    }

    override func endTracking(_ touch: UITouch?, with event: UIEvent?) {
        guard let touch = touch else { onCancel?(); return }
        let p = touch.location(in: self)
        let inside = bounds.insetBy(dx: -30, dy: -30).contains(p)
        onEnd?(CGSize(width: p.x - start.x, height: p.y - start.y), inside)
    }

    override func cancelTracking(with event: UIEvent?) {
        onCancel?()
    }
}

/// Lays out rows of keys by weight (10 units per row, short rows centered).
final class KeysView: UIView {
    private var rows: [[(view: UIView, weight: CGFloat)]] = []

    func setRows(_ newRows: [[(view: UIView, weight: CGFloat)]]) {
        subviews.forEach { $0.removeFromSuperview() }
        rows = newRows
        for row in rows { for k in row { addSubview(k.view) } }
        setNeedsLayout()
    }

    var allKeys: [UIView] { rows.flatMap { $0.map { $0.view } } }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard !rows.isEmpty else { return }
        let side: CGFloat = 3, top: CGFloat = 2, bottom: CGFloat = 4, gap: CGFloat = 3
        let rowH = (bounds.height - top - bottom) / CGFloat(rows.count)
        for (r, row) in rows.enumerated() {
            let sum = row.reduce(0) { $0 + $1.weight }
            let total = max(10, sum)
            let unit = (bounds.width - 2 * side) / total
            var x = side + (total - sum) * unit / 2
            let y = top + CGFloat(r) * rowH
            for k in row {
                let w = k.weight * unit
                k.view.frame = CGRect(x: x + gap, y: y + gap + 1, width: w - 2 * gap, height: rowH - 2 * gap - 2)
                x += w
            }
        }
    }
}
