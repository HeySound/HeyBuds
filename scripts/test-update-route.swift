// An isolated host for the previous release's Sparkle framework and signed feed.
import AppKit
import Sparkle

@main
@MainActor
final class UpdateRouteCheck: NSObject, NSApplicationDelegate, SPUUpdaterDelegate {
    private var controller: SPUStandardUpdaterController?

    static func main() {
        let app = NSApplication.shared
        let delegate = UpdateRouteCheck()
        app.setActivationPolicy(.accessory)
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let controller = SPUStandardUpdaterController(startingUpdater: false, updaterDelegate: self, userDriverDelegate: nil)
        self.controller = controller
        controller.startUpdater()
        controller.updater.checkForUpdateInformation()
        DispatchQueue.main.asyncAfter(deadline: .now() + 60) { self.fail("Timed out waiting for Sparkle") }
    }

    func updater(_ updater: SPUUpdater, didFindValidUpdate item: SUAppcastItem) {
        let input = CommandLine.arguments[1]
        let tag: String, release: String
        switch input {
        case "classic-v1.0":
            tag = "v2.0" // The original Classic image shared the modern release.
            release = "1.0-build32"
        case "classic-v1.0.1":
            tag = input
            release = "1.0.1-build33"
        case "v2.1", "2.1":
            tag = "v2.1"
            release = "2.1-build2100"
        case "v2.0.3", "2.0.3":
            tag = "v2.0.3"
            release = "2.0.3-build2003"
        case "0.6.9":
            tag = input // This tag hosts the unchanged build 31 archive.
            release = "0.6.8-build31"
        default:
            tag = input.hasPrefix("v") ? input : "v" + input
            release = String(tag.dropFirst())
        }
        let image = input.hasPrefix("classic-v") ? "HeyBudsClassic-universal.dmg" : "HeyBuds-arm64.dmg"
        let parts = release.components(separatedBy: "-build")
        let version = parts[0]
        let build = Int(item.versionString) ?? 0
        let owner = build < 32 || (1000..<2000).contains(build) ? "abaichuan1017" : "HeySound"
        let expected = "https://github.com/\(owner)/HeyBuds/releases/download/\(tag)/\(image)"
        guard item.displayVersionString == version, item.fileURL?.absoluteString == expected,
              CommandLine.arguments.count < 3 || CommandLine.arguments[2] == item.versionString,
              parts.count == 1 || (parts.count == 2 && parts[1] == item.versionString) else {
            return fail("Unexpected update \(item.displayVersionString), \(item.fileURL?.absoluteString ?? "")")
        }
        print("Sparkle offered HeyBuds \(version) (build \(item.versionString)) on \(ProcessInfo.processInfo.operatingSystemVersionString)")
        Foundation.exit(0)
    }

    func updaterDidNotFindUpdate(_ updater: SPUUpdater, error: Error) { fail(error.localizedDescription) }

    private func fail(_ message: String) {
        FileHandle.standardError.write(Data((message + "\n").utf8))
        Foundation.exit(1)
    }
}
