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
    lazy var makerShelf = MakerShelf(dir: save.dir)
    /// The Maker World slot last worked on, so Maker World opens on it.
    var makerSlot: Int?
    /// The Admin Panel (the level-testing panel): the tester's own, or Santa's reward for all 66 ornaments.
    var hasAdminPanel: Bool { isTester || save.data.rewardsUnlocked }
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
        else if options.scene == "credits" { goCredits { [weak self] in self?.goFinale() } }
        else if options.scene == "santas-list" { goSantasList() }
        else if options.scene == "maker-map" { goMakerMap() }
        else if options.scene == "hub" { goHub() }
        else if options.scene == "maker" { if makerShelf.slots[0] == nil { var l = MakerLevel.blank(); l.name = "Demo"; l.start = [2, 2]; l.goal = [50, 2]; makerShelf.save(l, slot: 0) }; goMaker(slot: 0) }
        else if options.scene == "ending3" { goEnding(world: 3) }
        else if let id = options.scene, id.hasPrefix("story-") {
            if let way = Story.arrivals[String(id.dropFirst(6))] { show(CutsceneScene(router: self, story: way) { [weak self] in self?.goMap() }) } else { startLevel(String(id.dropFirst(6))) }
        }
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
        guard let story = Story.scenes[id] else { goLevel(id); return }
        lastLevelPlayed = id
        show(CutsceneScene(router: self, story: story) { [weak self] in self?.goLevel(id) })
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
    /// Starting from the beginning shows the level's cutscene first, as in the real game (`intro`: not when restarting).
    func goTestRun(_ run: TestRun, intro: Bool = true) {
        guard hasAdminPanel, let def = try? LevelLoader.load(id: run.level, dir: resources) else { goTitle(); return }
        let play = { [weak self] in if let self { self.show(LevelScene(router: self, id: run.level, def: def, test: run)) } }
        if intro, run.checkpoint == nil, let story = Story.scenes[run.level] { show(CutsceneScene(router: self, story: story, then: play)) } else { play() }
    }
    /// A finished test run: a boss is followed by its ending and the way to the next world, then back to the panel.
    func finishTestRun(_ run: TestRun, boss: Bool) {
        guard boss, let w = manifest?.place(of: run.level)?.world else { goTestPanel(); return }
        show(EndingScene(router: self, world: w) { [weak self] in
            guard let self else { return }
            guard let m = self.manifest, m.worlds.indices.contains(w + 1), let story = Story.arrivals[m.worlds[w + 1].id] else { self.goTestPanel(); return }
            self.show(CutsceneScene(router: self, story: story) { [weak self] in self?.goTestPanel() })
        })
    }
    func goTestPanel() { if hasAdminPanel { show(TestPanelScene(router: self)) } else { goTitle() } }
    func goResults(_ r: LevelResult) {
        save.recordClear(level: r.levelId, ornaments: r.ornaments, peppermints: r.peppermints)
        // Finishing a world's last open level moves the map on to the next world.
        if let m = manifest, let (w, l) = m.place(of: r.levelId) {
            mapWorld = l == m.worlds[w].levels.lastIndex(where: { save.isUnlocked($0.id, manifest: m) }) ? save.worldAfter(w, m) : w
        }
        show(ResultsScene(router: self, result: r))
    }
    /// The map; but first, once, the cutscene that leads to a world that has just opened.
    func goMap() {
        // Santa beaten, but the game was quit before his quest: give it now (after the credits, if they never finished).
        if let m = manifest, save.finaleOwed(m) {
            if save.data.creditsSeen { goFinale() } else { goCredits { [weak self] in self?.goFinale() } }
            return
        }
        guard let m = manifest, let w = save.arrival(m), let story = Story.arrivals[m.worlds[w].id] else { show(MapScene(router: self)); return }
        show(CutsceneScene(router: self, story: story) { [weak self] in
            guard let self else { return }
            self.save.arrived(at: m.worlds[w].id); self.mapWorld = w; self.lastLevelPlayed = nil
            self.show(MapScene(router: self))
        })
    }
    /// After a boss: its ending; after Santa, the credits and then what Santa has to say.
    func goEnding(world: Int = 1) {
        show(EndingScene(router: self, world: world) { [weak self] in
            guard let self else { return }
            if world == 3 { self.goCredits { [weak self] in self?.goFinale() } } else { self.goMap() }
        })
    }
    func goCredits(then: @escaping () -> Void) { show(CreditsScene(router: self, skippable: save.data.creditsSeen, then: then)) }
    /// Santa's quest (once), and the rewards straight away if every ornament is already found. Ends on the road north.
    func goFinale() {
        guard let m = manifest else { goMap(); return }
        var steps = save.finale(m)
        mapWorld = m.worlds.firstIndex { $0.id == "w3" }
        func next() {
            guard !steps.isEmpty else { goMap(); return }
            switch steps.removeFirst() {
            case .quest:
                save.data.questGiven = true; save.save()      // given as soon as he starts asking
                show(CutsceneScene(router: self, story: Story.santaQuest) { next() })
            case .handOver:
                save.handOver(m)
                show(CutsceneScene(router: self, story: Story.handOver) { next() })
            }
        }
        next()
    }
    func goSantasList() { show(SantaListScene(router: self)) }

    // ── Maker World ──
    func goMakerMap() { show(MakerMapScene(router: self)) }
    func goMaker(slot: Int) { makerSlot = slot; show(MakerScene(router: self, slot: slot)) }
    func goMakerPlay(_ play: MakerPlay) {
        guard let def = try? play.level.definition() else { goMakerMap(); return }
        show(LevelScene(router: self, id: "maker", def: def, maker: play))
    }
    /// Back from playing a maker level. Finishing it from the start marks a level from a slot as beaten.
    func finishMakerPlay(_ play: MakerPlay, finished: Bool) {
        if let s = play.slot {
            if finished && play.fromStart, var l = makerShelf.slots[s], l == play.level { l.beaten = true; makerShelf.save(l, slot: s) }
            goMaker(slot: s)
        } else if play.fromHub { goHub() } else { goMakerMap() }
    }
    func goHub() { show(HubScene(router: self)) }
    /// Copies the level's code and opens a ready-made GitHub issue for it. Returns what to tell the player.
    func share(_ level: MakerLevel) -> String {
        NSPasteboard.general.clearContents(); NSPasteboard.general.setString(level.shareCode(), forType: .string)
        let (url, inLink) = HubFeed.shareLink(level)
        if !options.offscreen { NSWorkspace.shared.open(url) }
        return inLink ? "Your browser is opening. Press Submit there to send it." : "Code copied. Paste your code into the box."
    }
}
