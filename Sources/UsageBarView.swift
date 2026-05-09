import AppKit

final class UsageBarView: NSView {

    struct Bar {
        let label: String
        let pct: Int?
        var isCodex: Bool = false
    }

    var bars: [Bar] = [] { didSet { needsDisplay = true } }
    var isLoading = false  { didSet { needsDisplay = true } }
    var hasError  = false  { didSet { needsDisplay = true } }

    private var prefObserver: NSObjectProtocol?

    override init(frame: NSRect) {
        super.init(frame: frame)
        prefObserver = NotificationCenter.default.addObserver(
            forName: .prefsChanged, object: nil, queue: .main
        ) { [weak self] _ in self?.needsDisplay = true }
    }

    required init?(coder: NSCoder) { fatalError() }

    deinit {
        if let obs = prefObserver { NotificationCenter.default.removeObserver(obs) }
    }

    // MARK: - Drawing

    override func draw(_ dirtyRect: NSRect) {
        guard !isLoading && !hasError else {
            // Outer border — only in error/loading state
            let borderPath = NSBezierPath(
                roundedRect: NSRect(x: 0.5, y: 0.5, width: bounds.width - 1, height: bounds.height - 1),
                xRadius: 3, yRadius: 3
            )
            borderPath.lineWidth = 1
            NSColor.white.withAlphaComponent(0.85).setStroke()
            borderPath.stroke()
            drawStatus()
            return
        }
        guard !bars.isEmpty else { return }

        let padH: CGFloat = 2
        let padV: CGFloat = 2
        let gap:  CGFloat = 3
        let barW: CGFloat = (bounds.width - padH * 2 - gap * CGFloat(bars.count - 1)) / CGFloat(bars.count)
        let barMaxH: CGFloat = bounds.height - padV * 2

        for (i, bar) in bars.enumerated() {
            let x = padH + CGFloat(i) * (barW + gap)
            let pct = bar.pct ?? 0

            let trackPath = NSBezierPath(
                roundedRect: NSRect(x: x + 0.5, y: padV + 0.5, width: barW - 1, height: barMaxH - 1),
                xRadius: 2, yRadius: 2
            )
            trackPath.lineWidth = 1
            NSColor.white.withAlphaComponent(0.7).setStroke()
            trackPath.stroke()

            if pct > 0 {
                let inset: CGFloat = 1.5
                let innerX = x + inset
                let innerY = padV + inset
                let innerW = barW - inset * 2
                let innerMaxH = barMaxH - inset * 2
                let fillH = max(2, innerMaxH * CGFloat(pct) / 100)
                NSGraphicsContext.saveGraphicsState()
                NSBezierPath(
                    roundedRect: NSRect(x: innerX, y: innerY, width: innerW, height: innerMaxH),
                    xRadius: 1.5, yRadius: 1.5
                ).setClip()
                fillColor(pct: pct, isCodex: bar.isCodex).setFill()
                NSBezierPath(
                    roundedRect: NSRect(x: innerX, y: innerY, width: innerW, height: fillH),
                    xRadius: 1.5, yRadius: 1.5
                ).fill()
                NSGraphicsContext.restoreGraphicsState()
            }
        }
    }

    private func drawStatus() {
        if isLoading {
            NSColor.tertiaryLabelColor.setFill()
            let r: CGFloat = 2.5
            NSBezierPath(ovalIn: NSRect(x: bounds.midX - r, y: bounds.midY - r,
                                        width: r * 2, height: r * 2)).fill()
            return
        }

        // Error — "!" centered inside the outer border
        let attrs: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: 13, weight: .bold),
            .foregroundColor: NSColor.white
        ]
        let str = NSAttributedString(string: "!", attributes: attrs)
        let size = str.size()
        str.draw(at: NSPoint(x: (bounds.width - size.width) / 2,
                             y: (bounds.height - size.height) / 2))
    }

    private func fillColor(pct: Int, isCodex: Bool) -> NSColor {
        if pct >= 90 { return .systemRed }
        if pct >= 70 { return .systemOrange }
        return isCodex ? AppPreferences.codexBarColor : AppPreferences.claudeBarColor
    }
}

extension UsageBarView {
    static func preferredWidth(barCount: Int) -> CGFloat {
        let padH: CGFloat = 2
        let gap:  CGFloat = 3
        let barW: CGFloat = 9
        return padH * 2 + barW * CGFloat(barCount) + gap * CGFloat(barCount - 1)
    }
}

extension Notification.Name {
    static let prefsChanged = Notification.Name("ClaudeCodexUsagePrefsChanged")
}
