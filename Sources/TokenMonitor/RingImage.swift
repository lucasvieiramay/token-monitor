import AppKit
import SwiftUI
import UsageCore

enum RingImage {
    /// 16x16 ring for the menu bar. Below 80% it is a template image (follows the menu bar theme).
    static func make(percent: Double?) -> NSImage {
        let level = percent.map(UsageLevel.init(percent:)) ?? .normal
        let lineWidth: CGFloat = 2.4
        let image = NSImage(size: NSSize(width: 16, height: 16), flipped: false) { rect in
            let color: NSColor = switch level {
            case .normal: .black
            case .warning: .systemOrange
            case .critical: .systemRed
            }
            let ringRect = rect.insetBy(dx: lineWidth / 2 + 0.5, dy: lineWidth / 2 + 0.5)
            let track = NSBezierPath(ovalIn: ringRect)
            track.lineWidth = lineWidth
            color.withAlphaComponent(0.3).setStroke()
            track.stroke()

            if let percent, percent > 0 {
                let fraction = min(percent, 100) / 100
                let arc = NSBezierPath()
                arc.appendArc(withCenter: NSPoint(x: rect.midX, y: rect.midY), radius: ringRect.width / 2,
                              startAngle: 90, endAngle: 90 - 360 * fraction, clockwise: true)
                arc.lineWidth = lineWidth
                arc.lineCapStyle = .round
                color.setStroke()
                arc.stroke()
            }
            return true
        }
        image.isTemplate = level == .normal
        return image
    }
}

extension UsageLevel {
    var color: Color {
        switch self {
        case .normal: .accentColor
        case .warning: .orange
        case .critical: .red
        }
    }
}
