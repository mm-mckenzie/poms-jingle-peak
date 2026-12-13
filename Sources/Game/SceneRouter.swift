import AppKit
import QuartzCore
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
    private var scriptTime = 0.0
    private var scriptStart: CFTimeInterval = 0

    init(view: GameView, window: NSWindow, options: DebugOptions) {
        self.view = view
        self.window = window
        self.options = options
        self.resources = Bundle.main.resourceURL ?? URL(fileURLWithPath: "Resources")
        self.save = SaveStore(dir: SaveStore.defaultDirectory())
        ActorRegistry.registerDefaults()
        manifest = try? LevelLoader.manifest(dir: resources)
        if save.data.settings.fullscreen && options.screenshot == nil { window.toggleFullScreen(nil) }
        audio = AudioSystem(music: save.data.settings.music, sfx: save.data.settings.sfx)
    }

    var audio: AudioSystem?
    var lastLevelPlayed: String?
    let updater = Updater()
    /// The level-testing panel only exists on a Mac whose save folder holds a file called "tester".
    var isTester: Bool { FileManager.default.fileExists(atPath: save.dir.appendingPathComponent("tester").path) }
    var testChoice = TestRun()
    /// The updater has just swapped the game: say so on the title screen.
    var justUpdated = false
    /// The "new update" popup has been answered since the game started.
    var updateAnnounced = false
    /// The world the map shows; nil until it has been opened.
    var mapWorld: Int?

    func start() {
        // Before checking again, which tidies away the evidence.
        justUpdated = options.showUpdated || (!options.isAutomated || options.allowUpdates) && WhatsNew.shouldGreet(staged: updater.stagedVersion, current: Updater.currentVersion, greeted: save.data.greetedVersion)
        if save.data.settings.autoUpdate && (!options.isAutomated || options.allowUpdates) { updater.check() }
        // Owned by the router, not a scene, so a restart can't clear it: pause whatever level is showing.
        let pauseLevel: () -> Void = { [weak self] in
            if let level = self?.view.scene as? LevelScene, level.completeTimer == nil, level.victoryT == nil { level.setPaused(true) }
        }
        input.onControllerDisconnected = pauseLevel
        input.onFocusLost = pauseLevel
        if let l = options.level { goLevel(l) }
        else if options.scene == "map" { goMap() }
        else if options.scene == "tester" { goTestPanel() }
        else if let id = options.scene, id.hasPrefix("story-") { startLevel(String(id.dropFirst(6))) }
        else if options.scene?.hasPrefix("ending") == true { goEnding(world: options.scene == "ending2" ? 2 : 1) }
        else if options.scene == "results" { show(ResultsScene(router: self, result: LevelResult(levelId: "w1-1", name: "Gingerbread Village", peppermints: 97, totalPeppermints: 120, ornaments: [0, 2], time: 154, boss: false))) }
        else { goTitle() }
    }

    func show(_ scene: GameScene) {
        if options.offscreen { view.presentScene(scene); return }
        view.presentScene(scene, transition: .fade(with: NSColor(red: 0.1, green: 0.16, blue: 0.36, alpha: 1), duration: 0.35))
    }

    func goTitle() { show(TitleScene(router: self)) }

    func fullscreenChanged(_ on: Bool) {
        save.data.settings.fullscreen = on
        save.save()
    }

    /// --click x,y@frame: a synthetic mouse click for automated checks.
    func debugClick() -> CGPoint? { options.clicks.first { $0.frame == framesRendered }?.at }

    /// Called every frame; handles --screenshot/--frames.
    func frameRendered() {
        framesRendered += 1
        for k in options.keys where k.frame == framesRendered {
            for t in [NSEvent.EventType.keyDown, .keyUp] {
                if let e = NSEvent.keyEvent(with: t, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: window.windowNumber, context: nil, characters: "", charactersIgnoringModifiers: "", isARepeat: false, keyCode: k.code) { NSApp.postEvent(e, atStart: false) }
            }
        }
        if !options.inputScript.isEmpty {
            let now = OffscreenLoop.current?.time ?? CACurrentMediaTime()
            if scriptStart == 0 { scriptStart = now }
            scriptTime = now - scriptStart
            var acc = 0.0
            input.forced = nil
            for (inp, d) in options.inputScript { acc += d; if scriptTime < acc { input.forced = inp; break } }
        }
        if let dir = options.tour, let id = options.level, framesRendered % 40 == 0, let def = try? LevelLoader.load(id: id, dir: resources) {
            let n = framesRendered / 40 - 1
            if n > 0 { Screenshot.write(view: view, to: "\(dir)/\(id)-\(String(format: "%02d", n)).png") }
            guard n < def.data.checkpoints.count else { NSApp.terminate(nil); return }
            let s = LevelScene(router: self, id: id, def: def, test: TestRun(level: id, checkpoint: n, invincible: true))
            s.session.pom.body.box.x += options.tourShift * Tuning.tile
            view.presentScene(s)
        }
        if let path = options.screenshot, framesRendered == options.frames {
            Screenshot.write(view: view, to: path)
            NSApp.terminate(nil)
        }
    }
}

extension SceneRouter {
    /// From the map: the first level of a world and every boss open with a cutscene, then the level begins.
    func startLevel(_ id: String) {
        if let story = Story.scenes[id] { lastLevelPlayed = id; show(CutsceneScene(router: self, level: id, story: story)) } else { goLevel(id) }
    }
    func goLevel(_ id: String) {
        do {
            let def = try LevelLoader.load(id: id, dir: resources)
            lastLevelPlayed = id
            show(LevelScene(router: self, id: id, def: def))
        } catch {
            NSLog("PomsJinglePeak: failed to load level \(id): \(error)")
            goTitle()
        }
    }
    /// Plays a level for testing: nothing about it is remembered.
    func goTestRun(_ run: TestRun) {
        guard isTester, let def = try? LevelLoader.load(id: run.level, dir: resources) else { goTitle(); return }
        show(LevelScene(router: self, id: run.level, def: def, test: run))
    }
    func goTestPanel() { if isTester { show(TestPanelScene(router: self)) } else { goTitle() } }
    func goResults(_ r: LevelResult) {
        save.recordClear(level: r.levelId, ornaments: r.ornaments, peppermints: r.peppermints)
        // Finishing a world's last open level moves the map on to the next world.
        if let m = manifest, let (w, l) = m.place(of: r.levelId) {
            mapWorld = l == m.worlds[w].levels.lastIndex(where: { save.isUnlocked($0.id, manifest: m) }) ? save.worldAfter(w, m) : w
        }
        show(ResultsScene(router: self, result: r))
    }
    func goMap() { show(MapScene(router: self)) }
    func goEnding(world: Int = 1) { show(EndingScene(router: self, world: world)) }
}
