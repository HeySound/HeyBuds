import AppKit
import Testing
@testable import HeyBuds

@Test @MainActor
func menuBarSymbolsUseCenteredTemplatesAtBothDisplayScales() throws {
    _ = NSApplication.shared
    for name in [EarbudIcon.pair, EarbudIcon.enclosure] {
        let image = try #require(MenuBarIcon.image(symbol: name, label: "HeyBuds"))
        #expect(image.isTemplate && image.accessibilityDescription == "HeyBuds")
        #expect(image.alignmentRect == NSRect(origin: .zero, size: image.size))
        for scale in [1, 2] {
            let width = Int(image.size.width) * scale, height = Int(image.size.height) * scale
            let bitmap = try #require(NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: width, pixelsHigh: height,
                bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB,
                bytesPerRow: 0, bitsPerPixel: 0))
            bitmap.size = image.size
            let context = try #require(NSGraphicsContext(bitmapImageRep: bitmap))
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = context
            image.draw(in: NSRect(origin: .zero, size: image.size))
            NSGraphicsContext.restoreGraphicsState()
            var ink = CGRect.null
            for x in 0..<width {
                for y in 0..<height where (bitmap.colorAt(x: x, y: y)?.alphaComponent ?? 0) > 0.12 {
                    ink = ink.union(CGRect(x: x, y: y, width: 1, height: 1))
                }
            }
            let factor = CGFloat(scale)
            #expect(ink.width >= 15 * factor && ink.width < CGFloat(width))
            #expect(ink.height >= 11 * factor && ink.height < CGFloat(height))
            #expect(abs(ink.midX - CGFloat(width) / 2) <= 1)
            #expect(abs(ink.midY - CGFloat(height) / 2) <= 1)
        }
    }
    #expect(MenuBarIcon.image(symbol: "heybuds.missing.symbol", label: "HeyBuds") == nil)
}
