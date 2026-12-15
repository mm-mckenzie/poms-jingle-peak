import SpriteKit

/// Plays one level: steps the LevelSession and draws it.
final class LevelScene: GameScene {
    let levelId: String
    let test: TestRun?
    /// A maker level: never counts toward anything, and goes back to the maker afterwards.
    let maker: MakerPlay?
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
    /// Lantern-light overlay for caves; alpha follows how dark it should be.
    var darkness: SKSpriteNode?
    var trackNode = SKNode()
    let cues = BossCues()
    var lastPower: PowerKind?
    var lessons: LessonPlan
    var lessonPanel: LessonPanel?
    var nans: [SKNode] = []

    init(router: SceneRouter, id: String, def: LevelDefinition, test: TestRun? = nil, maker: MakerPlay? = nil) {
        levelId = id; self.test = test; self.maker = maker
        session = LevelSession(def: def)
        lessons = LessonPlan(def.data.lessons, climb: def.data.climb)
        theme = Theme.named(def.data.theme)
        super.init(router: router)
        if let a = router.options.startAt, a.count == 2 {
            let p = LevelSession.tileToPx(a)
            session.pom = Pom(at: p); session.lastCheckpoint = p
        }
        if let test {
            session.invincible = test.invincible
            if let c = test.checkpoint { session.begin(atCheckpoint: c) }
        }
        if let h = router.options.bossHits { (session.actors.first { $0 is Boss } as? Boss)?.hits = h }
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
        world.addChild(seaUnderFloes())
        let d = session.def.data
        var busy = d.actors.map(\.at) + d.checkpoints + [d.goal, d.start]
        for l in lessons.lessons { for c in 0...Int(Lesson.nanAhead) + 1 { busy.append([l.at[0] + Double(c), l.at[1]]) } }
        let columns = Set(busy.map { Int($0[0]) }), cells = Set(busy.flatMap { b in [0, 1].map { Int(b[0]) * 1000 + Int(b[1]) - $0 } })
        // When climbing, the same column is used over and over, so only the spot itself counts.
        world.addChild(PropArt.decorate(map: session.map, theme: theme) { c, r in d.climb ? cells.contains(c * 1000 + r) : columns.contains(c) })
        drawTracks()
        world.addChild(Guides.arrows(session.def)); world.addChild(Guides.powerEnds(session))
        if session.isBoss { world.addChild(cues) }
        for l in lessons.lessons {
            let n = StoryArt.nutmeg(); n.setScale(0.72); n.xScale = -0.72; n.zPosition = 9
            n.position = CGPoint(x: (l.at[0] + Lesson.nanAhead + 0.5) * Tuning.tile, y: l.at[1] * Tuning.tile); world.addChild(n); nans.append(n)
        }
        for r in session.ropes { let n = RopeNode(rope: r); world.addChild(n); ropeNodes.append(n) }
        effects.zPosition = 40; world.addChild(effects)
        pomNode.effectsLayer = effects; pomNode.zPosition = 30
        world.addChild(pomNode)
        router.audio?.playMusic(session.def.data.music)
        if session.actors.contains(where: { $0 is OldDrift }) {
            let star = SKSpriteNode(texture: EnemyArt.treeStar(lit: false), size: CGSize(width: 140, height: 140))
            star.position = CGPoint(x: session.map.pixelWidth / 2, y: session.map.pixelHeight - 130)
            star.zPosition = 5; world.addChild(star); treeStar = star
        }
        syncVisuals(events: [], dt: 0)
    }

    /// After the last hit: Pom walks to Old Drift, gives him a present, and the treetop star lights up.
    func victoryInput(dt: Double) -> InputState {
        var inp = InputState()
        if let star = session.actors.first(where: { $0 is CrookedStar }) { return healing(star, dt: dt) }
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

    /// After the last set: the star sinks down, Pom ties his scarf round the crack, and it shines.
    private func healing(_ star: Actor, dt: Double) -> InputState {
        var inp = InputState(); guard let vt = victoryT else { return inp }
        victoryT = vt + dt
        let dx = star.box.center.x - session.pom.body.box.center.x
        if abs(dx) > 1.4 * Tuning.tile { inp.moveX = dx > 0 ? 0.6 : -0.6 } else { inp.moveX = 0 }
        if vt < 1.8 && vt + dt >= 1.8, let n = actorNodes[ObjectIdentifier(star)] {
            let b = SKSpriteNode(texture: TreeArt.bandage(), size: CGSize(width: 110, height: 51)); b.position.y = -34; b.zPosition = 2; b.setScale(2.4); b.alpha = 0; n.addChild(b)
            b.run(.group([.scale(to: 1, duration: 0.35), .fadeIn(withDuration: 0.2)])); router.audio?.play(.menuSelect)
        }
        if vt < 2.6 && vt + dt >= 2.6 {
            router.audio?.play(.ornament); Snow.setIntensity(snow, 0.8)
            for k in 0..<4 { let r = SKShapeNode(circleOfRadius: 60); r.strokeColor = Palette.gold; r.lineWidth = 14; r.position = CGPoint(x: star.box.center.x, y: star.box.center.y); r.zPosition = 9; r.alpha = 0; effects.addChild(r)
                r.run(.sequence([.wait(forDuration: Double(k) * 0.22), .fadeAlpha(to: 0.9, duration: 0.05), .group([.scale(to: 14, duration: 1.1), .fadeOut(withDuration: 1.1)]), .removeFromParent()])) }
            sparkleBurst(at: star.box.center, color: Palette.gold)
        }
        return inp
    }

    override func tick(input: InputState, dt: Double) {
        t += dt
        if let p = lessonPanel, !isPausedGame {      // Esc skips the lesson here instead of pausing
            let over = p.tick(confirm: anyConfirm(input), skip: input.pausePressed, click: click.map { cam.convert($0, from: self) }, dt: dt, audio: router.audio)
            if over { p.removeFromParent(); lessonPanel = nil }
            hud.prompt.isHidden = !over
            var still = session.pom; still.body.vel = .zero; pomNode.sync(still, events: [], dt: dt)      // he stands and listens
            let n = nans[lessons.next - 1]
            n.position.y = lessons.lessons[lessons.next - 1].at[1] * Tuning.tile + (p.speaking == .nutmeg ? abs(CGFloat(sin(t * 11))) * 7 : 0)
            return
        }
        // The little pause button at the top (clicks arrive in scene coordinates).
        var pauseClicked = false
        if !isPausedGame, let c = click {
            let q = cam.convert(c, from: self)
            pauseClicked = hypot(q.x - HUD.pauseButton.x, q.y - HUD.pauseButton.y) < 30
        }
        if (input.pausePressed || pauseClicked) && completeTimer == nil { setPaused(!isPausedGame); return }
        if isPausedGame { (pauseOverlay as? PauseOverlay)?.tick(input: input, confirm: router.input.confirmPressed, back: router.input.backPressed); return }
        if router.options.defeatBoss, victoryT == nil, t > 1.0, let d = session.actors.first(where: { $0 is Boss }) as? Boss, !d.isBeaten {
            d.hits = d.maxHits - 1; d.hit(world: session)   // debug: --defeat-boss
            handle([.bossDefeated])   // hit() emitted outside step(), so deliver the event here
        }
        session.step(victoryT != nil ? victoryInput(dt: dt) : input, dt: dt)
        let ev = session.events
        handle(ev)
        let pomEvents = ev.compactMap { e -> PomEvent? in if case .pom(let p) = e { return p }; return nil }
        syncVisuals(events: pomEvents, dt: dt)
        if !router.options.noLessons, completeTimer == nil, let l = lessons.due(session.pom) {
            let p = LessonPanel(l, pad: router.input.hasController); cam.addChild(p); lessonPanel = p
            hud.prompt.isHidden = true; router.audio?.play(.menuMove)
            return
        }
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
                for a in session.actors where ["fallingIcicle", "giantSnowball", "gloomShard", "gloomBeam"].contains(a.kind) { a.alive = false }
            case .pom(.smashed): smashed.append(contentsOf: [])
            case .respawned:
                for (id, n) in actorNodes where !session.actors.contains(where: { ObjectIdentifier($0) == id }) { n.removeFromParent(); actorNodes[id] = nil }
            case .pom(.fired): shake = 0.12; confetti(at: session.pom.body.box.center)
            case .gateOpened: shake = 0.2
            case .powerLost: if let p = lastPower { hud.prompt.powerEnded(p, at: t) }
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
        let loaded = (session.pom.flight?.wait ?? 0) > 0      // tucked inside a cannon
        pomNode.isHidden = loaded || session.pom.state == .dead && session.deathTimer != nil && Int(t * 10) % 2 == 0
        let camX = cam.position.x, camY = cam.position.y, climb = session.def.data.climb
        for a in session.actors {
            let id = ObjectIdentifier(a)
            let n: SKNode
            if let existing = actorNodes[id] { n = existing } else { n = ActorViews.make(a, tree: climb); world.addChild(n); actorNodes[id] = n }
            // Nothing to animate (or draw) well outside the view.
            let far = a.kind != "avalanche" && !(a is Slush) && (CGFloat(a.box.maxX) < camX - 1100 || CGFloat(a.box.minX) > camX + 1100
                || climb && (CGFloat(a.box.maxY) < camY - 800 || CGFloat(a.box.minY) > camY + 800))
            n.isPaused = far
            if far { n.isHidden = true; continue }
            n.isHidden = false
            ActorViews.sync(n, a, t: t, clock: session.time)
            if let g = a as? PowerupGift { n.alpha = session.pom.power == g.power ? 0.25 : 1 }   // already yours
        }
        for (i, r) in session.ropes.enumerated() {
            let far = abs(CGFloat(r.anchor.x) - camX) > 1300 || climb && abs(CGFloat(r.anchor.y) - camY) > 1300
            ropeNodes[i].isHidden = far
            if !far { ropeNodes[i].sync(r, t: t) }
        }
        let bounds = CGSize(width: session.map.pixelWidth, height: session.map.pixelHeight)
        cam.position = camCtl.update(target: session.pom.body.box.center, facing: session.pom.facing,
                                     sled: session.pom.power == .rocketSled, climb: climb, bounds: bounds, dt: dt)
        // In the plane the screen moves by itself: show exactly the part Pom has to stay inside.
        if let v = session.view { cam.position.x = CGFloat(v + Tuning.planeView / 2) }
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
        syncDarkness(dt: dt)
        hud.sync(session)
        if let d = session.actors.first(where: { $0 is Boss }) as? Boss {
            hud.syncBoss(d)
            if let o = d as? OldDrift { cues.sync(session, o, t: t) } else if let o = d as? CrookedStar { cues.sync(session, o, t: t) }
        }
        if let p = session.pom.power { lastPower = p }
        hud.prompt.sync(session, t: t, pad: router.input.hasController, lesson: lessons.current)
    }

    /// Cables behind gondolas and dotted trails for stars and trains, so their routes can be read ahead of time.
    /// Open water round the ice floes, so the gaps read as sea rather than sky.
    private func seaUnderFloes() -> SKNode {
        let sea = SKNode(); sea.zPosition = -2
        for f in session.actors.compactMap({ $0 as? IceFloe }) {
            let top = CGFloat(f.home.minY) - 14, x0 = CGFloat(f.home.minX) - 4 * 64, w = CGFloat(f.home.w) + 8 * 64
            let water = SKSpriteNode(color: SKColor(hex: 0x1C4E7A), size: CGSize(width: w, height: top + 64)); water.anchorPoint = CGPoint(x: 0, y: 1)
            water.position = CGPoint(x: x0, y: top); sea.addChild(water)
            let foam = SKSpriteNode(color: SKColor(hex: 0x8FC7E2), size: CGSize(width: w, height: 8)); foam.anchorPoint = CGPoint(x: 0, y: 1)
            foam.position = CGPoint(x: x0, y: top); sea.addChild(foam)
        }
        return sea
    }

    func drawTracks() {
        trackNode.zPosition = 1; world.addChild(trackNode)
        for p in session.platforms where !(p is Twinkle) && !(p is Bauble) {
            let path = CGMutablePath(), n = 48
            let lift: CGFloat = p is Gondola || p.kind == "cableCar" ? 93 : (p.kind == "toyTrain" ? -22 : -10)
            for k in 0...n {
                let h = p.trackPoint(Double(k) / Double(n)), q = CGPoint(x: CGFloat(h.x), y: CGFloat(h.y) + lift)
                if k == 0 { path.move(to: q) } else { path.addLine(to: q) }
            }
            let dotted = p.kind == "rideStar" || p.kind == "skyLantern"
            let line = SKShapeNode(path: dotted ? path.copy(dashingWithPhase: 0, lengths: [3, 22]) : path)
            line.strokeColor = dotted ? Palette.gold.withAlphaComponent(0.7) : Palette.outline.withAlphaComponent(0.75)
            line.lineWidth = dotted ? 7 : 5; line.lineCap = .round
            trackNode.addChild(line)
        }
    }

    func syncDarkness(dt: Double) {
        let data = session.def.data
        guard !data.dark.isEmpty || !data.darkRows.isEmpty else { return }
        let x = data.climb ? session.pom.body.box.center.y / Tuning.tile : session.pom.body.box.center.x / Tuning.tile
        let want: CGFloat = (data.climb ? data.darkRows : data.dark).contains { x >= $0[0] && x < $0[1] } ? 0.93 : 0
        if darkness == nil {
            let d = SKSpriteNode(texture: UIArt.lantern(), size: CGSize(width: 3000, height: 3000)); d.zPosition = 60; d.alpha = want; world.addChild(d); darkness = d
        }
        guard let d = darkness else { return }
        d.alpha += (want - d.alpha) * CGFloat(min(1, dt * 3)); d.isHidden = d.alpha < 0.01
        let c = session.pom.body.box.center
        d.position = CGPoint(x: c.x, y: c.y + 20); d.setScale(1 + 0.015 * CGFloat(sin(t * 9)))
    }

    func confetti(at p: Vec2) {
        for i in 0..<14 {
            let s = SKSpriteNode(color: [Palette.candyRed, Palette.gold, Palette.mint, Palette.ice][i % 4], size: CGSize(width: 12, height: 8))
            s.position = CGPoint(x: p.x, y: p.y); s.zPosition = 45; effects.addChild(s)
            let a = CGFloat.random(in: 0...(2 * .pi)), r = CGFloat.random(in: 50...120)
            s.run(.sequence([.group([.moveBy(x: cos(a) * r, y: sin(a) * r - 30, duration: 0.6), .rotate(byAngle: 8, duration: 0.6), .fadeOut(withDuration: 0.6)]), .removeFromParent()]))
        }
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
        if let test { router.finishTestRun(test, boss: session.isBoss); return }      // testing never counts as progress
        if let maker { router.finishMakerPlay(maker, finished: true); return }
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

