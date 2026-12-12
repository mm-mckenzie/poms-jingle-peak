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
        let options = DebugOptions.parse(CommandLine.arguments)
        if options.offscreen { OffscreenLoop.current = OffscreenLoop(view: view); NSApp.setActivationPolicy(.prohibited) }
        else { window.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps: true) }

        router = SceneRouter(view: view, window: window, options: options)
        router.start()
    }

    func applicationWillTerminate(_ n: Notification) {
        guard let r = router, case .ready = r.updater.state else { return }
        if UpdateFeed.installsOnQuit(autoUpdate: r.save.data.settings.autoUpdate, ready: true) { r.updater.install(relaunch: false) }
    }

    /// The menu item: always answers, even when Auto Update is off.
    @objc func checkForUpdates(_ sender: Any?) {
        guard let r = router else { return }
        if let level = r.view.scene as? LevelScene, level.completeTimer == nil, level.victoryT == nil { level.setPaused(true) }
        r.updater.check { [weak r] in
            guard let r else { return }
            let a = NSAlert()
            var act: (() -> Void)?
            switch r.updater.state {
            case .ready(let v):
                a.messageText = "Version \(v) is ready"; a.informativeText = "The game will close, update and open again. Your progress is kept; a level in progress starts over."
                a.addButton(withTitle: "Update and Restart"); a.addButton(withTitle: "Later"); act = { r.updater.install(relaunch: true) }
            case .manual(let v):
                a.messageText = "Version \(v) is out"; a.informativeText = "This copy can't replace itself. Move the game to your Applications folder, or download the new version by hand."
                a.addButton(withTitle: "Open Download Page"); a.addButton(withTitle: "Later"); act = { r.updater.openDownloadPage() }
            case .failed(let why): a.messageText = "The update didn't work"; a.informativeText = why + " You can keep playing and try again later."
            case .checking, .downloading: a.messageText = "Still getting the update"; a.informativeText = "It will be ready in a moment."
            case .upToDate, .idle: a.messageText = "You have the newest version"; a.informativeText = "Pom's Jingle Peak \(Updater.currentVersion)"
            }
            if a.runModal() == .alertFirstButtonReturn { act?() }
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ app: NSApplication) -> Bool { true }

    func windowDidEnterFullScreen(_ n: Notification) { router?.fullscreenChanged(true) }
    func windowDidExitFullScreen(_ n: Notification) { router?.fullscreenChanged(false) }

    func buildMenu() {
        let main = NSMenu()
        let appItem = NSMenuItem(); main.addItem(appItem)
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "About Pom's Jingle Peak", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        let up = NSMenuItem(title: "Check for Updates…", action: #selector(checkForUpdates(_:)), keyEquivalent: ""); up.target = self
        appMenu.addItem(up)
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
