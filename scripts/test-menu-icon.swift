import AppKit

/// Measure just this synthetic item, without a screen capture or an audio device.
@main @MainActor struct MenuIconCheck {
    enum Failure: Error { case missingStatusButton, missingImage, missingBitmap, misaligned }

    static func main() async throws {
        NSApplication.shared.setActivationPolicy(.prohibited)
        let bar = NSStatusBar.system
        let item = bar.statusItem(withLength: NSStatusItem.variableLength)
        defer { bar.removeStatusItem(item) }
        guard let button = item.button else { throw Failure.missingStatusButton }
        // Classic retains the original symbol names for macOS 13–15.
        let pair = ProcessInfo.processInfo.environment["MAJOR"] == "15" ? "airpodspro" : "airpods.pro"
        var passed = true
        for connected in [true, false] {
            let name = connected ? pair : pair + ".chargingcase.wireless.fill"
            for title in (connected ? ["", "89%", "100% 90% 12%"] : [""]) {
                for original in [true, false] {
                    guard let image = original
                        ? NSImage(systemSymbolName: name, accessibilityDescription: "HeyBuds")
                        : MenuBarIcon.image(symbol: name, label: "HeyBuds") else { throw Failure.missingImage }
                    image.isTemplate = true
                    button.image = image
                    button.title = title
                    button.imagePosition = title.isEmpty ? .imageOnly : .imageLeading
                    button.appearsDisabled = !connected
                    try await Task.sleep(for: .milliseconds(300))
                    button.layoutSubtreeIfNeeded()
                    button.displayIfNeeded()
                    guard let window = button.window, let bitmap = button.bitmapImageRepForCachingDisplay(in: button.bounds)
                    else { throw Failure.missingBitmap }
                    button.cacheDisplay(in: button.bounds, to: bitmap)
                    let frame = window.convertToScreen(button.convert(button.bounds, to: nil))
                    let scale = window.backingScaleFactor
                    let top = window.frame.maxY - frame.maxY
                    var ink = CGRect.null
                    let threshold = connected ? 0.125 : 0.06
                    for y in 0..<bitmap.pixelsHigh {
                        for x in 0..<min(Int(30 * scale),bitmap.pixelsWide) {
                            if let pixel = bitmap.colorAt(x: x, y: y), pixel.alphaComponent > threshold {
                                ink = ink.union(CGRect(x: x, y: y, width: 1, height: 1))
                            }
                        }
                    }
                    let dy = top + ink.midY / scale - window.frame.height / 2
                    print("Icon", original ? "original" : "centered", name, title.isEmpty ? "only" : title,
                          "scale", scale, "thickness", bar.thickness, "window", window.frame.height, "button", frame.height,
                          "top", top, "width", ink.width / scale, "height", ink.height / scale, "dy", dy)
                    if !original {
                        passed = passed && !ink.isNull && abs(dy) <= 1 && ink.height / scale >= 11
                            && ink.height / scale < frame.height && ink.width / scale >= 14
                        if title.isEmpty { passed = passed && abs(ink.midX / scale - frame.width / 2) <= 1 }
                    }
                }
            }
        }
        guard passed else { throw Failure.misaligned }
    }
}
