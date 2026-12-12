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
    /// Boss victory sequence clock (nil until Old Drift is defeated).
    var victoryT: Double?
    var treeStar: SKSpriteNode?
    var presentNode: SKSpriteNode?
    var t = 0.0
    var snowLevel = 0.0
    var shake = 0.0

    init(router: SceneRouter, id: String, def: LevelDefinition) {
        levelId = id
        session = LevelSession(def: def)
        theme = Theme.named(def.data.theme)
        super.init(router: router)
        if let a = router.options.startAt, a.count == 2 {
            let p = LevelSession.tileToPx(a)
            session.pom = Pom(at: p); session.lastCheckpoint = p
        }
        if let h = router.options.bossHits { (session.actors.first { $0 is OldDrift } as? OldDrift)?.hits = h }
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
        router.audio?.playMusic(session.def.data.music)
        if session.isBoss {
            let star = SKSpriteNode(texture: EnemyArt.treeStar(lit: false), size: CGSize(width: 140, height: 140))
            star.position = CGPoint(x: session.map.pixelWidth / 2, y: session.map.pixelHeight - 130)
            star.zPosition = 5; world.addChild(star); treeStar = star
        }
        syncVisuals(events: [], dt: 0)
    }

    /// After the last hit: Pom walks to Old Drift, gives him a present, and the treetop star lights up.
    func victoryInput(dt: Double) -> InputState {
        var inp = InputState()
        guard let vt = victoryT, let drift = session.actors.first(where: { $0.kind == "oldDrift" }) else { return inp }
        victoryT = vt + dt
        let dx = drift.box.center.x - session.pom.body.box.center.x
        if abs(dx) > 1.2 * Tuning.tile { inp.moveX = dx > 0 ? 0.55 : -0.55 }
        if vt < 1.0 && vt + dt >= 1.0 {
            let gift = SKSpriteNode(texture: PropArt.present(1).texture, size: CGSize(width: 56, height: 58))
            gift.position = CGPoint(x: session.pom.body.box.center.x, y: session.pom.body.box.maxY + 20); gift.zPosition = 45
            world.addChild(gift); presentNode = gift
            let target = CGPoint(x: drift.box.center.x, y: drift.box.minY + 40)
            gift.run(.sequence([.group([.move(to: target, duration: 0.8), .rotate(byAngle: .pi * 2, duration: 0.8)]), .scale(to: 1.3, duration: 0.15), .scale(to: 1, duration: 0.15)]))
            router.audio?.play(.menuSelect)
        }
        if vt < 2.0 && vt + dt >= 2.0, let star = treeStar {
            star.texture = EnemyArt.treeStar(lit: true)
            star.run(.sequence([.scale(to: 1.35, duration: 0.2), .scale(to: 1, duration: 0.25)]))
            star.run(.repeatForever(.sequence([.fadeAlpha(to: 0.8, duration: 0.5), .fadeAlpha(to: 1, duration: 0.5)])))
            sparkleBurst(at: Vec2(x: Double(star.position.x), y: Double(star.position.y)), color: Palette.gold)
            router.audio?.play(.ornament)
        }
        return inp
    }


    override func tick(input: InputState, dt: Double) {
        t += dt
        // The little pause button at the top (clicks arrive in scene coordinates).
        var pauseClicked = false
        if !isPausedGame, let c = click {
            let q = cam.convert(c, from: self)
            pauseClicked = hypot(q.x - HUD.pauseButton.x, q.y - HUD.pauseButton.y) < 30
        }
        if (input.pausePressed || pauseClicked) && completeTimer == nil { setPaused(!isPausedGame); return }
        if isPausedGame { (pauseOverlay as? PauseOverlay)?.tick(input: input, confirm: router.input.confirmPressed, back: router.input.backPressed); return }
        if router.options.defeatBoss, victoryT == nil, t > 1.0, let d = session.actors.first(where: { $0 is OldDrift }) as? OldDrift, !d.isBeaten {
            d.hits = OldDrift.maxHits - 1; d.hit(world: session)   // debug: --defeat-boss
            handle([.bossDefeated])   // hit() emitted outside step(), so deliver the event here
        }
        session.step(victoryT != nil ? victoryInput(dt: dt) : input, dt: dt)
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
            case .levelComplete: completeTimer = session.isBoss ? 1.6 : 1.2
            case .bossDefeated:
                victoryT = 0
                // Clear the remaining hazards so the celebration is safe.
                for a in session.actors where a.kind == "fallingIcicle" || a.kind == "giantSnowball" { a.alive = false }
            case .pom(.smashed): smashed.append(contentsOf: [])
            case .respawned:
                for (id, n) in actorNodes where !session.actors.contains(where: { ObjectIdentifier($0) == id }) { n.removeFromParent(); actorNodes[id] = nil }
            case .bossSlam: shake = 0.35
            case .bossHit: shake = 0.25
            case .healed: sparkleBurst(at: session.pom.body.box.center, color: Palette.candyRed)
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
            for c in (pc - 4)...(pc + 4) { for r in (pr - 4)...(pr + 4) where old.tile(c, r) == .breakable && session.map.tile(c, r) == .empty { changed.append((c, r)) } }
            smashed = changed
            tileLayer.update(map: session.map, changed: smashed)
            for (c, r) in smashed { iceBurst(at: CGPoint(x: (Double(c) + 0.5) * Tuning.tile, y: (Double(r) + 0.5) * Tuning.tile)) }
        }
    }

    func syncVisuals(events: [PomEvent], dt: Double) {
        pomNode.sync(session.pom, events: events, dt: dt)
        pomNode.isHidden = session.pom.state == .dead && session.deathTimer != nil && Int(t * 10) % 2 == 0
        let camX = cam.position.x
        for a in session.actors {
            let id = ObjectIdentifier(a)
            let n: SKNode
            if let existing = actorNodes[id] { n = existing } else { n = ActorViews.make(a); world.addChild(n); actorNodes[id] = n }
            // Nothing to animate (or draw) well outside the view.
            let far = a.kind != "avalanche" && (CGFloat(a.box.maxX) < camX - 1100 || CGFloat(a.box.minX) > camX + 1100)
            n.isPaused = far
            if far { n.isHidden = true; continue }
            n.isHidden = false
            ActorViews.sync(n, a, t: t)
        }
        for (i, r) in session.ropes.enumerated() {
            let far = abs(CGFloat(r.anchor.x) - camX) > 1300
            ropeNodes[i].isHidden = far
            if !far { ropeNodes[i].sync(r, t: t) }
        }
        let bounds = CGSize(width: session.map.pixelWidth, height: session.map.pixelHeight)
        cam.position = camCtl.update(target: session.pom.body.box.center, facing: session.pom.facing,
                                     sled: session.pom.power == .rocketSled, bounds: bounds, dt: dt)
        if shake > 0 {
            shake = max(0, shake - dt)
            cam.position.x += CGFloat(sin(t * 70) * 14 * shake / 0.35); cam.position.y += CGFloat(cos(t * 57) * 10 * shake / 0.35)
        }
        tileLayer.stream(camera: cam.position)
        backdrop.scroll(camera: cam.position)
        // Section snow (blizzards).
        var target = session.def.data.snow
        if let s = session.activeSection, let sn = session.def.data.sections[s].snow { target = sn }
        if abs(target - snowLevel) > 0.01 { snowLevel += (target - snowLevel) * min(1, dt * 1.5); Snow.setIntensity(snow, snowLevel) }
        hud.sync(session)
        if let d = session.actors.first(where: { $0 is OldDrift }) as? OldDrift { hud.syncBoss(d) }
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

