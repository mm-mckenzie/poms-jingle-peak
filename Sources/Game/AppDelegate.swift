import AppKit
import SpriteKit

final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    var window: NSWindow!
    var router: SceneRouter!

    func applicationDidFinishLaunching(_ note: Notification) {
        buildMenu()
        let size = NSSize(width: 1280, height: 720)
        window = NSWindow(contentRect: NSRect(origin: .zero, size: size),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable],
                          backing: .buffered, defer: false)
        window.title = "Pom's Jingle Peak"
        window.contentMinSize = NSSize(width: 640, height: 360)
        window.contentAspectRatio = size
        window.collectionBehavior = [.fullScreenPrimary]
        window.delegate = self
        let view = GameView(frame: NSRect(origin: .zero, size: size))
        window.contentView = view
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        router = SceneRouter(view: view, window: window, options: DebugOptions.parse(CommandLine.arguments))
        router.start()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ app: NSApplication) -> Bool { true }

    func windowDidEnterFullScreen(_ n: Notification) { router?.fullscreenChanged(true) }
    func windowDidExitFullScreen(_ n: Notification) { router?.fullscreenChanged(false) }

    func buildMenu() {
        let main = NSMenu()
        let appItem = NSMenuItem(); main.addItem(appItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "About Pom's Jingle Peak", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Hide Pom's Jingle Peak", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit Pom's Jingle Peak", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        let viewItem = NSMenuItem(); main.addItem(viewItem)
        let viewMenu = NSMenu(title: "View")
        let fs = NSMenuItem(title: "Toggle Full Screen", action: #selector(NSWindow.toggleFullScreen(_:)), keyEquivalent: "f")
        fs.keyEquivalentModifierMask = [.command, .control]
        viewMenu.addItem(fs)
        viewItem.submenu = viewMenu
        NSApp.mainMenu = main
    }
}
