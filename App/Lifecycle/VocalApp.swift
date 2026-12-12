import AppKit
import TapeUI

@main
@MainActor
final class VocalApp: NSObject, NSApplicationDelegate {
    private let signposts: ResponsivenessSignposts
    private var launched: LaunchedApp?

    static func main() {
        let signposts = ResponsivenessSignposts()
        let app = NSApplication.shared
        let delegate = VocalApp(signposts: signposts)
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }

    private init(signposts: ResponsivenessSignposts) {
        self.signposts = signposts
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        Task.detached(priority: .userInitiated) {
            ResponsivenessSignposts.interval("deck layers decode") { DeckLayers.preload() }
        }
        let launched: LaunchedApp
        do {
            launched = try LaunchedApp(signposts: signposts)
        } catch {
            NSAlert(error: error).runModal()
            NSApp.terminate(nil)
            return
        }
        self.launched = launched
        launched.start()
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard let launched else { return .terminateNow }
        return launched.quitDrain.reply()
    }
}
