import SpriteKit

/// Level select: a snowy mountain path with lantern nodes from worlds.json.
final class MapScene: GameScene {
    var ids: [String] = []
    var points: [CGPoint] = []
    var index = 0
    let pom = PomNode()
    var pomState = Pom(at: .zero)
    var nameLabel: SKNode?
    var lastAxis: Int?      // nil until the first tick: a key still held from the last screen doesn't move Pom
    var mapPos: CGPoint?
    var corner: CornerButtons!
    var card: UpdateCard!
    var lessonCard: LessonCard!
    /// The part of the picture that belongs to the world on show.
    private let land = SKNode()
    private var switcher: SKNode?
    private var lastUp: Int?
    static let switchAt = CGPoint(x: 640, y: 76)

    override func didMove(to view: SKView) {
        backgroundColor = Palette.nightSky
        addMenuBackdrop(to: self, theme: "ridge")
        addChild(land)
        let fx = SKNode(); fx.zPosition = 9; addChild(fx)
        pom.effectsLayer = fx; pom.setScale(0.8); pom.zPosition = 10
        addChild(pom)
        pomState.body.onGround = true
        let pad = router.input.hasController
        let hint = UIArt.label(pad ? "Stick ← →: choose    ↑ ↓: switch world    Ⓐ: play" : "← → choose    ↑ ↓ switch world    Enter: play    or click", size: 22)
        hint.position = CGPoint(x: 640, y: 24); hint.zPosition = 20; addChild(hint)
        let back = UIArt.button("Title", size: CGSize(width: 130, height: 50), fontSize: 24)
        back.position = MapScene.backButton; back.zPosition = 20; addChild(back)
        corner = CornerButtons(router: router, autoUpdateSwitch: false); addChild(corner)
        card = UpdateCard(router: router); addChild(card)
        lessonCard = LessonCard(router: router); addChild(lessonCard)
        if let m = manifest, !m.worlds.isEmpty {
            if router.mapWorld == nil { router.mapWorld = router.lastLevelPlayed.flatMap { m.place(of: $0)?.world } ?? router.save.homeWorld(m) }
            let seen = router.save.visibleWorlds(m)
            showWorld(seen.contains(router.mapWorld!) ? router.mapWorld! : router.save.homeWorld(m), slide: 0)
        }
        router.audio?.playMusic("map")
    }

    private var manifest: WorldManifest? { router.manifest }
    private var world: Int { router.mapWorld ?? 0 }
    private func unlocked(_ i: Int) -> Bool { ids[i] == MapScene.workshop || (manifest.map { router.save.isUnlocked(ids[i], manifest: $0) } ?? false) }
    /// Santa's Workshop: the last stop on the road north once Santa has asked for the ornaments. Opens Santa's List.
    static let workshop = "santas-workshop"
    static let workshopAt = CGPoint(x: 1150, y: 430)

    /// Draws one world's map. `slide`: which side it comes in from.
    private func showWorld(_ w: Int, slide: CGFloat) {
        guard let m = manifest else { return }
        router.mapWorld = w
        land.removeAllChildren(); land.removeAllActions()
        // Lessons for a world that is still a secret are left out, like the world itself.
        let levels = m.worlds[w].levels.filter { !m.worlds[w].isTutorial || router.save.isUnlocked($0.id, manifest: m) }
        let done = levels.map { router.save.data.levels[$0.id]?.cleared == true }
        land.addChild(m.worlds[w].isTutorial ? MapScene.schoolyard() : (m.worlds[w].id == "w2" ? TreeArt.map(lit: Array(done.dropLast()), healed: done.last == true) : (m.worlds[w].id == "w3" ? MapScene.north() : MapScene.mountain())))
        ids = levels.map(\.id)
        points = levels.map { CGPoint(x: 140 + CGFloat($0.map[0]) * 1000, y: 90 + CGFloat($0.map[1]) * 560) }
        if m.worlds[w].id == "w3" && router.save.data.questGiven { ids.append(MapScene.workshop); points.append(MapScene.workshopAt) }
        // Dotted path
        if points.count > 1 {
            let path = CGMutablePath(); path.move(to: points[0])
            for i in 1..<points.count {
                let a = points[i - 1], b = points[i]
                path.addQuadCurve(to: b, control: CGPoint(x: (a.x + b.x) / 2 + 60, y: (a.y + b.y) / 2 - 40))
            }
            let line = SKShapeNode(path: path.copy(dashingWithPhase: 0, lengths: [14, 12])); line.strokeColor = Palette.scarfWhite; line.lineWidth = 7; line.zPosition = 2
            land.addChild(line)
        }
        for (i, id) in ids.enumerated() {
            if id == MapScene.workshop {
                let t = router.save.ornamentTally(m), sign = SKSpriteNode(texture: PropArt.wreathSign().texture, size: CGSize(width: 96, height: 110))
                sign.anchorPoint = CGPoint(x: 0.5, y: 0); sign.position = points[i]; sign.zPosition = 3; land.addChild(sign)
                let tally = UIArt.label(router.save.data.rewardsUnlocked ? "★ \(t.have)/\(t.total) ✓" : "★ \(t.have)/\(t.total)", size: 24, color: Palette.gold)
                tally.position = CGPoint(x: points[i].x, y: points[i].y - 26); tally.zPosition = 4; land.addChild(tally)
                continue
            }
            let rec = router.save.data.levels[id]
            let node = SKSpriteNode(texture: EnemyArt.checkpoint(lit: rec?.cleared == true), size: CGSize(width: 48, height: 105))
            node.anchorPoint = CGPoint(x: 0.5, y: 0); node.position = points[i]; node.zPosition = 3
            node.alpha = unlocked(i) ? 1 : 0.45
            land.addChild(node)
            let orn = UIArt.label("★ \(rec?.ornaments.count ?? 0)/3", size: 22, color: Palette.gold)
            orn.position = CGPoint(x: points[i].x + 62, y: points[i].y + 20); orn.zPosition = 4
            if unlocked(i) { land.addChild(orn) }
        }
        index = router.save.startLevel(world: w, manifest: m)
        if let last = router.lastLevelPlayed, let i = ids.firstIndex(of: last) { index = i }
        mapPos = nil
        if slide != 0 { land.position.x = slide * 160; land.alpha = 0; land.run(.group([.moveTo(x: 0, duration: 0.2), .fadeIn(withDuration: 0.2)])) }
        showSwitcher(); updateName()
    }

    /// The world on show and its neighbour `d` steps away, among those that aren't secret.
    private func neighbour(_ d: Int) -> Int? { manifest.map(router.save.visibleWorlds)?.filter { d > 0 ? $0 > world : $0 < world }.min { abs($0 - world) < abs($1 - world) } }

    /// ◀ World name ▶ along the bottom. An arrow with nowhere to go is left out.
    private func showSwitcher() {
        guard let m = manifest else { return }
        switcher?.removeFromParent()
        let n = SKNode(); n.position = MapScene.switchAt; n.zPosition = 20
        n.addChild(UIArt.button(m.worlds[world].name, size: CGSize(width: 400, height: 54), fontSize: 28, color: Palette.navy))
        for (d, text) in [(-1, "◀"), (1, "▶")] {
            let name: String
            if let w = neighbour(d) { name = m.worlds[w].name } else if d > 0 && makerNext { name = "Maker World" } else { continue }
            let b = UIArt.button(text, size: CGSize(width: 70, height: 54), fontSize: 28); b.position.x = CGFloat(d) * 245; n.addChild(b)
            let l = UIArt.label(name, size: 20, color: Palette.gold); l.position.x = CGFloat(d) * 385; n.addChild(l)
        }
        addChild(n); switcher = n
    }

    /// Santa's reward: Maker World comes after the last world.
    private var makerNext: Bool { router.save.data.rewardsUnlocked && neighbour(1) == nil }
    /// Past the last world comes the first again (or Maker World, once it's open).
    private func changeWorld(_ d: Int) {
        if d > 0 && makerNext { router.audio?.play(.menuMove); router.goMakerMap(); return }
        guard let seen = manifest.map(router.save.visibleWorlds), seen.count > 1, let w = neighbour(d) ?? (d > 0 ? seen.first : seen.last) else { return }
        router.audio?.play(.menuMove); pomState.facing = Double(d)
        showWorld(w, slide: CGFloat(d))
    }

    private static func mountain() -> SKNode {
        let mtn = TextureCache.shared.sprite("map.mountain", size: CGSize(width: 1280, height: 720), anchor: .zero) { c in
            let p = CGMutablePath()
            p.move(to: CGPoint(x: -40, y: 0)); p.addLine(to: CGPoint(x: 560, y: 640)); p.addLine(to: CGPoint(x: 640, y: 690))
            p.addLine(to: CGPoint(x: 720, y: 650)); p.addLine(to: CGPoint(x: 1320, y: 0)); p.closeSubpath()
            c.fillStroke(p, fill: SKColor(hex: 0x5D6FA6), width: 6)
            let cap = CGMutablePath()
            cap.move(to: CGPoint(x: 430, y: 500)); cap.addLine(to: CGPoint(x: 560, y: 640)); cap.addLine(to: CGPoint(x: 640, y: 690))
            cap.addLine(to: CGPoint(x: 720, y: 650)); cap.addLine(to: CGPoint(x: 850, y: 510))
            for x in stride(from: 850.0, through: 430, by: -30) { cap.addLine(to: CGPoint(x: x, y: 500 + (Int(x / 30) % 2 == 0 ? -14 : 8))) }
            cap.closeSubpath()
            c.fillStroke(cap, fill: Palette.snowWhite, width: 5)
            // the giant tree on the summit
            c.poly([CGPoint(x: 610, y: 680), CGPoint(x: 670, y: 680), CGPoint(x: 640, y: 716)], fill: Palette.pine, width: 3)
        }
        mtn.zPosition = 1; return mtn
    }

    /// The road north: the frozen sea, the tundra under the northern lights, and Santa's workshop at the Pole.
    private static func north() -> SKNode {
        let n = TextureCache.shared.sprite("map.north", size: CGSize(width: 1280, height: 720), anchor: .zero) { c in
            for (i, col) in NorthArt.auroraColors.enumerated() {                          // the aurora
                let p = CGMutablePath(), y = 600.0 + Double(i) * 26
                p.move(to: CGPoint(x: 80, y: y)); p.addCurve(to: CGPoint(x: 1240, y: y + 40), control1: CGPoint(x: 420, y: y + 90), control2: CGPoint(x: 820, y: y - 80))
                c.addPath(p); c.setStrokeColor(col.withAlphaComponent(0.45).cgColor); c.setLineWidth(18); c.strokePath()
            }
            let sea = CGMutablePath(); sea.move(to: CGPoint(x: -40, y: -10)); sea.addLine(to: CGPoint(x: -40, y: 300))
            sea.addCurve(to: CGPoint(x: 1320, y: 260), control1: CGPoint(x: 400, y: 280), control2: CGPoint(x: 900, y: 200)); sea.addLine(to: CGPoint(x: 1320, y: -10)); sea.closeSubpath()
            c.fillStroke(sea, fill: SKColor(hex: 0x2C5E8A), width: 6)
            for (x, y, w) in [(90.0, 120.0, 90.0), (230, 70, 70), (360, 150, 80), (520, 90, 100), (700, 140, 70), (880, 80, 90)] {     // floes
                c.ellipse(CGRect(x: x, y: y, width: w, height: w * 0.3), fill: SKColor(hex: 0xDDEFFA), width: 4)
            }
            let land = CGMutablePath(); land.move(to: CGPoint(x: -40, y: 250)); land.addCurve(to: CGPoint(x: 1320, y: 300), control1: CGPoint(x: 300, y: 420), control2: CGPoint(x: 800, y: 300))
            land.addLine(to: CGPoint(x: 1320, y: 560)); land.addCurve(to: CGPoint(x: -40, y: 470), control1: CGPoint(x: 900, y: 600), control2: CGPoint(x: 300, y: 440)); land.closeSubpath()
            c.fillStroke(land, fill: SKColor(hex: 0xD3D7E6), width: 6)
            let pole = CGMutablePath(); pole.move(to: CGPoint(x: 600, y: 480)); pole.addCurve(to: CGPoint(x: 1320, y: 470), control1: CGPoint(x: 800, y: 620), control2: CGPoint(x: 1100, y: 640))
            pole.addLine(to: CGPoint(x: 1320, y: 300)); pole.addCurve(to: CGPoint(x: 600, y: 480), control1: CGPoint(x: 1000, y: 330), control2: CGPoint(x: 760, y: 380)); pole.closeSubpath()
            c.fillStroke(pole, fill: Palette.snowWhite, width: 6)
            let x = 1060.0, y = 520.0                                                           // Santa's workshop
            c.roundRect(CGRect(x: x, y: y, width: 170, height: 96), 6, fill: Palette.candyRed)
            c.poly([CGPoint(x: x - 16, y: y + 92), CGPoint(x: x + 186, y: y + 92), CGPoint(x: x + 85, y: y + 158)], fill: Palette.snowWhite)
            c.roundRect(CGRect(x: x + 66, y: y, width: 38, height: 58), 10, fill: Palette.wood)
            for k in [18.0, 122] { c.roundRect(CGRect(x: x + k, y: y + 40, width: 30, height: 30), 4, fill: Palette.windowGlow) }
            c.line(CGPoint(x: x + 210, y: y), CGPoint(x: x + 210, y: y + 120), color: Palette.outline, width: 9)     // the North Pole itself
            c.line(CGPoint(x: x + 210, y: y), CGPoint(x: x + 210, y: y + 120), color: Palette.scarfWhite, width: 5)
            c.circle(CGPoint(x: x + 210, y: y + 126), 9, fill: Palette.gold, width: 3)
            let px = 640.0, py = 330.0                                                         // the mail plane, waiting
            c.roundRect(CGRect(x: px, y: py, width: 80, height: 22), 11, fill: Palette.candyRed, width: 4)
            c.roundRect(CGRect(x: px + 24, y: py - 8, width: 36, height: 10), 5, fill: SKColor(hex: 0xC02A3A), width: 3)
            c.poly([CGPoint(x: px + 4, y: py + 18), CGPoint(x: px - 4, y: py + 38), CGPoint(x: px + 16, y: py + 22)], fill: Palette.candyRed, width: 3)
        }
        n.zPosition = 1; return n
    }

    /// Gentle snowy hills rising to Nan's schoolhouse.
    private static func schoolyard() -> SKNode {
        let s = TextureCache.shared.sprite("map.school", size: CGSize(width: 1280, height: 720), anchor: .zero) { c in
            let back = CGMutablePath(); back.move(to: CGPoint(x: -40, y: -10)); back.addLine(to: CGPoint(x: -40, y: 250))
            back.addCurve(to: CGPoint(x: 1320, y: 440), control1: CGPoint(x: 420, y: 420), control2: CGPoint(x: 820, y: 250)); back.addLine(to: CGPoint(x: 1320, y: -10)); back.closeSubpath()
            c.fillStroke(back, fill: SKColor(hex: 0x6477B0), width: 6)
            // the schoolhouse
            let x = 1010.0, y = 420.0
            c.roundRect(CGRect(x: x, y: y, width: 190, height: 110), 6, fill: Palette.candyRed)
            c.poly([CGPoint(x: x - 18, y: y + 106), CGPoint(x: x + 208, y: y + 106), CGPoint(x: x + 95, y: y + 178)], fill: Palette.snowWhite)
            c.roundRect(CGRect(x: x + 78, y: y + 158, width: 34, height: 44), 4, fill: Palette.wood)
            c.circle(CGPoint(x: x + 95, y: y + 176), 10, fill: Palette.gold, width: 3)
            c.poly([CGPoint(x: x + 68, y: y + 200), CGPoint(x: x + 122, y: y + 200), CGPoint(x: x + 95, y: y + 228)], fill: Palette.snowWhite, width: 4)
            c.roundRect(CGRect(x: x + 76, y: y, width: 38, height: 62), 12, fill: Palette.wood)
            for k in [22.0, 134] { c.roundRect(CGRect(x: x + k, y: y + 42, width: 34, height: 34), 4, fill: Palette.windowGlow) }
            let front = CGMutablePath(); front.move(to: CGPoint(x: -40, y: -10)); front.addLine(to: CGPoint(x: -40, y: 170))
            front.addCurve(to: CGPoint(x: 1320, y: 420), control1: CGPoint(x: 300, y: 330), control2: CGPoint(x: 860, y: 180)); front.addLine(to: CGPoint(x: 1320, y: -10)); front.closeSubpath()
            c.fillStroke(front, fill: SKColor(hex: 0x8EA2D6), width: 6)
            for (px, py, h) in [(250.0, 330.0, 70.0), (320, 340, 54), (700, 335, 66), (860, 330, 210)] {      // the last is the climbing class's tree
                for k in 0..<3 { let w = h * 0.5 - Double(k) * h * 0.12, b = py + Double(k) * h * 0.3; c.poly([CGPoint(x: px - w, y: b), CGPoint(x: px + w, y: b), CGPoint(x: px, y: b + h * 0.6)], fill: Palette.pine, width: 3) }
            }
        }
        s.zPosition = 1; return s
    }

    func updateName() {
        nameLabel?.removeFromParent()
        guard !ids.isEmpty else { return }
        let name = ids[index] == MapScene.workshop ? "Santa's Workshop" : (try? LevelLoader.load(id: ids[index], dir: router.resources))?.data.name ?? ids[index]
        let l = UIArt.label("\(index + 1). \(name)", size: 44, color: Palette.scarfWhite)
        l.position = CGPoint(x: 640, y: 670); l.zPosition = 20
        addChild(l); nameLabel = l
    }

    static let backButton = CGPoint(x: 90, y: 675)

    /// The unlocked level whose lantern is under a point.
    func level(at p: CGPoint) -> Int? {
        guard let m = router.manifest else { return nil }
        return points.indices.first { i in
            abs(p.x - points[i].x - 15) < 62 && p.y > points[i].y - 22 && p.y < points[i].y + 112 && (ids[i] == MapScene.workshop || router.save.isUnlocked(ids[i], manifest: m))
        }
    }
    func play() {
        guard unlocked(index) else { return }
        router.audio?.play(.menuSelect)
        if ids[index] == MapScene.workshop { router.lastLevelPlayed = MapScene.workshop; router.goSantasList() } else { router.startLevel(ids[index]) }
    }

    override func tick(input: InputState, dt: Double) {
        if card.tick(confirm: router.input.confirmPressed || input.jumpPressed, back: input.pausePressed, click: click, dt: dt) { return }
        switch lessonCard.tick(confirm: router.input.confirmPressed || input.jumpPressed, back: input.pausePressed, click: click, dt: dt) {
        case .none: break
        case .busy: return
        case .show(let lesson):
            if let w = manifest?.place(of: lesson)?.world { router.lastLevelPlayed = lesson; pomState.facing = -1; showWorld(w, slide: -1) }
            return
        }
        if corner.tick(click: click) { return }
        let up = input.moveY > 0.5 ? 1 : (input.moveY < -0.5 ? -1 : 0)
        if up != 0, let last = lastUp, up != last { lastUp = up; changeWorld(up); return }
        lastUp = up
        if let c = click, abs(c.y - MapScene.switchAt.y) < 30 {
            let x = c.x - MapScene.switchAt.x
            for d in [-1, 1] where abs(x - CGFloat(d) * 330) < 130 && (neighbour(d) != nil || d > 0 && makerNext) { changeWorld(d); return }     // the arrow or the name beside it
        }
        if !points.isEmpty {
            let target = points[index]
            pom.sync(pomState, events: [], dt: dt)
            let goal = CGPoint(x: target.x - 34, y: target.y)
            if mapPos == nil { mapPos = goal }
            let k = CGFloat(min(1, dt * 8))
            mapPos = CGPoint(x: mapPos!.x + (goal.x - mapPos!.x) * k, y: mapPos!.y + (goal.y - mapPos!.y) * k)
            pom.position = mapPos!
        }
        let axis = input.moveX > 0.5 ? 1 : (input.moveX < -0.5 ? -1 : 0)
        if axis != 0, let last = lastAxis, axis != last, let m = router.manifest {
            let ni = index + axis
            if ni >= 0 && ni < ids.count && (ids[ni] == MapScene.workshop || router.save.isUnlocked(ids[ni], manifest: m)) {
                index = ni; router.audio?.play(.menuMove); updateName()
                pomState.facing = Double(axis)
            }
        }
        lastAxis = axis
        if let p = pointer, let i = level(at: p), i != index {
            pomState.facing = i > index ? 1 : -1
            index = i; router.audio?.play(.menuMove); updateName()
        }
        if let c = click {
            if abs(c.x - MapScene.backButton.x) < 65 && abs(c.y - MapScene.backButton.y) < 25 { router.goTitle(); return }
            if level(at: c) != nil { play(); return }
        }
        if (router.input.confirmPressed || input.jumpPressed) && !ids.isEmpty {
            play()
        } else if input.pausePressed {
            router.goTitle()
        }
    }
}
