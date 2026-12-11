import AppKit
import SpriteKit

/// Owns shared services and switches between scenes.
final class SceneRouter {
    let view: GameView
    let window: NSWindow
    let input = InputManager()
    let save: SaveStore
    let resources: URL
    let options: DebugOptions
    var manifest: WorldManifest?
    private var framesRendered = 0

    init(view: GameView, window: NSWindow, options: DebugOptions) {
        self.view = view
        self.window = window
        self.options = options
        self.resources = Bundle.main.resourceURL ?? URL(fileURLWithPath: "Resources")
        self.save = SaveStore(dir: SaveStore.defaultDirectory())
        ActorRegistry.registerDefaults()
        manifest = try? LevelLoader.manifest(dir: resources)
        if save.data.settings.fullscreen && options.screenshot == nil { window.toggleFullScreen(nil) }
    }

    func start() {
        goTitle()
    }

    func show(_ scene: GameScene) {
        view.presentScene(scene, transition: .fade(with: NSColor(red: 0.1, green: 0.16, blue: 0.36, alpha: 1), duration: 0.35))
    }

    func goTitle() { show(TitleScene(router: self)) }

    func fullscreenChanged(_ on: Bool) {
        save.data.settings.fullscreen = on
        save.save()
    }

    /// Called every frame; handles --screenshot/--frames.
    func frameRendered() {
        framesRendered += 1
        if let path = options.screenshot, framesRendered == options.frames {
            Screenshot.write(view: view, to: path)
            NSApp.terminate(nil)
        }
    }
}
