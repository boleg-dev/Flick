import AppKit

enum MenuBarIcon {
    static func update(_ button: NSButton, accessibilityGranted: Bool) {
        let image = accessibilityGranted ? ready : needsAccessibility
        if button.image !== image { button.image = image }
    }

    private static let ready: NSImage = {
        let image = NSImage(size: NSSize(width: 18, height: 18), flipped: true) { _ in
            let mark = NSBezierPath()
            mark.move(to: NSPoint(x: 2, y: 10.75))
            mark.appendArc(from: NSPoint(x: 0.75, y: 10.75), to: NSPoint(x: 0.75, y: 8), radius: 1.25)
            mark.appendArc(from: NSPoint(x: 0.75, y: 1.75), to: NSPoint(x: 3, y: 1.75), radius: 2)
            mark.appendArc(from: NSPoint(x: 13, y: 1.75), to: NSPoint(x: 13, y: 4), radius: 1.5)
            mark.appendRoundedRect(NSRect(x: 4.75, y: 6.25, width: 12.5, height: 10), xRadius: 2, yRadius: 2)

            mark.move(to: NSPoint(x: 7.75, y: 11.25))
            mark.line(to: NSPoint(x: 14.25, y: 11.25))
            mark.move(to: NSPoint(x: 12, y: 9))
            mark.line(to: NSPoint(x: 14.25, y: 11.25))
            mark.line(to: NSPoint(x: 12, y: 13.5))
            mark.lineWidth = 1.4
            mark.lineCapStyle = .round
            mark.lineJoinStyle = .round
            NSColor.black.setStroke()
            mark.stroke()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = "Flick"
        return image
    }()

    private static let needsAccessibility: NSImage? = {
        let base = NSImage(systemSymbolName: "exclamationmark.square", accessibilityDescription: "Flick")
        let image = base?.withSymbolConfiguration(.init(pointSize: 13, weight: .medium)) ?? base
        image?.isTemplate = true
        return image
    }()
}
