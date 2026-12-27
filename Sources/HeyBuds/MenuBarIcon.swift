import AppKit

enum MenuBarIcon {
    static func image(symbol name: String, label: String) -> NSImage? {
        guard let source = NSImage(systemSymbolName: name, accessibilityDescription: label) else { return nil }
        let symbol = source.withSymbolConfiguration(.init(pointSize: 14, weight: .regular, scale: .medium)) ?? source

        // A symbol's text baseline shifts the image-only status button upward.
        // Center both states in the same template, redrawn at the display's scale.
        let size = symbol.size
        let image = NSImage(size: NSSize(width: 20, height: 18), flipped: false) { bounds in
            symbol.draw(in: NSRect(x: bounds.midX - size.width / 2, y: bounds.midY - size.height / 2,
                                   width: size.width, height: size.height))
            return true
        }
        image.accessibilityDescription = label
        image.isTemplate = true
        return image
    }
}
