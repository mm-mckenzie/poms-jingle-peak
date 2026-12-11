import SpriteKit

/// Plays one level: steps the LevelSession and draws it.
final class LevelScene: GameScene {
    let levelId: String
    let session: LevelSession
    let theme: Theme
    let world = SKNode()
    let cam = SKCameraNode()
    let effects = SKNode()
    let pomNode = PomNode()
    var tileLayer: TileLayer!
    var actorNodes: [ObjectIdentifier: SKNode] = [:]
    var ropeNodes: [RopeNode] = []
    var backdrop: Backdrop!
    var snow: SKNode!
    var hud: HUD!
    var camCtl = LevelCamera()
    var isPausedGame = false
    var pauseOverlay: SKNode?
    var completeTimer: Double?
    var t = 0.0
    var snowLevel = 0.0

    init(router: SceneRouter, id: String, def: LevelDefinition) {
        levelId = id
        session = LevelSession(def: def)
        theme = Theme.named(def.data.theme)
        super.init(router: router)
        if let a = router.options.startAt, a.count == 2 {
            let p = LevelSession.tileToPx(a)
            session.pom = Pom(at: p); session.lastCheckpoint = p
        }
    }
    required init?(coder: NSCoder) { fatalError() }

    override func didMove(to view: SKView) {
        backgroundColor = theme.skyTop
        addChild(world)
        addChild(cam); camera = cam
        backdrop = Backdrop(theme: theme); cam.addChild(backdrop)
        snowLevel = session.def.data.snow
        snow = Snow.layers(intensity: snowLevel, size: size); snow.position = CGPoint(x: -size.width / 2, y: -size.height / 2)
        cam.addChild(snow)
        hud = HUD(viewSize: size); cam.addChild(hud)

        tileLayer = TileLayer(map: session.map, theme: theme)
        world.addChild(tileLayer)
        var avoid = Set<Int>()
        for a in session.def.data.actors { avoid.insert(Int(a.at[0])) }
        for c in session.def.data.checkpoints { avoid.insert(Int(c[0])) }
        avoid.insert(Int(session.def.data.goal[0])); avoid.insert(Int(session.def.data.start[0]))
        world.addChild(PropArt.decorate(map: session.map, theme: theme, avoid: avoid))
        for r in session.ropes { let n = RopeNode(rope: r); world.addChild(n); ropeNodes.append(n) }
        effects.zPosition = 40; world.addChild(effects)
        pomNode.effectsLayer = effects; pomNode.zPosition = 30
        world.addChild(pomNode)
        router.input.onControllerDisconnected = { [weak self] in self?.setPaused(true) }
        router.audio?.playMusic(session.def.data.music)
        syncVisuals(events: [], dt: 0)
    }

    override func willMove(from view: SKView) { router.input.onControllerDisconnected = nil }

    override func tick(input: InputState, dt: Double) {
        t += dt
        if input.pausePressed && completeTimer == nil { setPaused(!isPausedGame); return }
        if isPausedGame { (pauseOverlay as? PauseOverlay)?.tick(input: input, confirm: router.input.confirmPressed, back: router.input.backPressed); return }
        session.step(input, dt: dt)
        let ev = session.events
        handle(ev)
        let pomEvents = ev.compactMap { e -> PomEvent? in if case .pom(let p) = e { return p }; return nil }
        syncVisuals(events: pomEvents, dt: dt)
        if let ct = completeTimer {
            completeTimer = ct - dt
            if completeTimer! <= 0 { completeTimer = nil; finish() }
        }
    }

    func handle(_ events: [SessionEvent]) {
        var smashed: [(Int, Int)] = []
        for e in events {
            router.audio?.handle(e)
            switch e {
            case .levelComplete: if !session.isBoss { completeTimer = 1.2 } else { completeTimer = 0.1 }
            case .pom(.smashed): smashed.append(contentsOf: [])
            case .respawned:
                for (id, n) in actorNodes where !session.actors.contains(where: { ObjectIdentifier($0) == id }) { n.removeFromParent(); actorNodes[id] = nil }
            case .ornament, .collected: sparkleBurst(at: session.pom.body.box.center, color: Palette.gold)
            case .enemyDefeated: sparkleBurst(at: session.pom.body.box.center, color: .white)
            default: break
            }
        }
        if events.contains(where: { if case .pom(.smashed) = $0 { return true }; return false }) {
            // Find cells that changed since our copy and redraw them.
            var changed: [(Int, Int)] = []
            let old = tileLayer.map
            let pc = Int(session.pom.body.box.center.x / Tuning.tile), pr = Int(session.pom.body.box.center.y / Tuning.tile)
            for c in (pc - 4)...(pc + 4) { for r in (pr - 4)...(pr + 4) where old.tile(c, r) != session.map.tile(c, r) { changed.append((c, r)) } }
            smashed = changed
            tileLayer.update(map: session.map, changed: smashed)
            for (c, r) in smashed { iceBurst(at: CGPoint(x: (Double(c) + 0.5) * Tuning.tile, y: (Double(r) + 0.5) * Tuning.tile)) }
        }
    }

    func syncVisuals(events: [PomEvent], dt: Double) {
        pomNode.sync(session.pom, events: events, dt: dt)
        pomNode.isHidden = session.pom.state == .dead && session.deathTimer != nil && Int(t * 10) % 2 == 0
        for a in session.actors {
            let id = ObjectIdentifier(a)
            let n: SKNode
            if let existing = actorNodes[id] { n = existing } else { n = ActorViews.make(a); world.addChild(n); actorNodes[id] = n }
            ActorViews.sync(n, a, t: t)
        }
        for (i, r) in session.ropes.enumerated() { ropeNodes[i].sync(r, t: t) }
        let bounds = CGSize(width: session.map.pixelWidth, height: session.map.pixelHeight)
        cam.position = camCtl.update(target: session.pom.body.box.center, facing: session.pom.facing,
                                     sled: session.pom.power == .rocketSled, bounds: bounds, dt: dt)
        backdrop.scroll(camera: cam.position)
        // Section snow (blizzards).
        var target = session.def.data.snow
        if let s = session.activeSection, let sn = session.def.data.sections[s].snow { target = sn }
        if abs(target - snowLevel) > 0.01 { snowLevel += (target - snowLevel) * min(1, dt * 1.5); Snow.setIntensity(snow, snowLevel) }
        hud.sync(session)
    }

    func sparkleBurst(at p: Vec2, color: SKColor) {
        for _ in 0..<8 {
            let s = SKSpriteNode(texture: PomArt.puff(), size: CGSize(width: 14, height: 14))
            s.color = color; s.colorBlendFactor = 1; s.position = CGPoint(x: p.x, y: p.y); s.zPosition = 45
            effects.addChild(s)
            let a = CGFloat.random(in: 0...(2 * .pi))
            s.run(.sequence([.group([.moveBy(x: cos(a) * 60, y: sin(a) * 60, duration: 0.4), .fadeOut(withDuration: 0.4)]), .removeFromParent()]))
        }
    }
    func iceBurst(at p: CGPoint) {
        for _ in 0..<10 {
            let s = SKSpriteNode(color: Palette.ice, size: CGSize(width: 10, height: 10))
            s.position = p; s.zPosition = 45; s.zRotation = .random(in: 0...3)
            effects.addChild(s)
            s.run(.sequence([.group([.moveBy(x: .random(in: -40...160), y: .random(in: -20...140), duration: 0.5), .fadeOut(withDuration: 0.5), .rotate(byAngle: 4, duration: 0.5)]), .removeFromParent()]))
        }
    }

    func setPaused(_ on: Bool) {
        guard on != isPausedGame else { return }
        isPausedGame = on
        if on {
            let o = PauseOverlay(scene: self); cam.addChild(o); pauseOverlay = o
        } else {
            pauseOverlay?.removeFromParent(); pauseOverlay = nil
        }
    }

    func finish() {
        let result = LevelResult(levelId: levelId, name: session.def.data.name, peppermints: session.peppermints,
                                 totalPeppermints: session.totalPeppermints, ornaments: session.ornaments, time: session.time,
                                 boss: session.isBoss)
        router.goResults(result)
    }
}

struct LevelResult {
    let levelId: String, name: String
    let peppermints: Int, totalPeppermints: Int
    let ornaments: Set<Int>
    let time: Double
    let boss: Bool
}

/// Minimal pause menu; Task 13 replaces it with the full menu.
class PauseOverlay: SKNode {
    weak var level: LevelScene?
    init(scene: LevelScene) {
        level = scene
        super.init()
        let dim = SKSpriteNode(color: SKColor.black.withAlphaComponent(0.5), size: scene.size); addChild(dim)
        let l = SKLabelNode(fontNamed: "Avenir-Black"); l.text = "Paused"; l.fontSize = 64; addChild(l)
        zPosition = 2000
    }
    required init?(coder: NSCoder) { fatalError() }
    func tick(input: InputState, confirm: Bool, back: Bool) {}
}
