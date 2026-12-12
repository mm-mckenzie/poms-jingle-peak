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

    override func didMove(to view: SKView) {
        backgroundColor = Palette.nightSky
        addMenuBackdrop(to: self, theme: "ridge")
        // Mountain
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
        mtn.zPosition = 1; addChild(mtn)

        let manifest = router.manifest
        let levels = manifest?.worlds.first?.levels ?? []
        ids = levels.map(\.id)
        points = levels.map { CGPoint(x: 140 + CGFloat($0.map[0]) * 1000, y: 90 + CGFloat($0.map[1]) * 560) }
        // Dotted path
        if points.count > 1 {
            let path = CGMutablePath(); path.move(to: points[0])
            for i in 1..<points.count {
                let a = points[i - 1], b = points[i]
                path.addQuadCurve(to: b, control: CGPoint(x: (a.x + b.x) / 2 + 60, y: (a.y + b.y) / 2 - 40))
            }
            let dashed = path.copy(dashingWithPhase: 0, lengths: [14, 12])
            let line = SKShapeNode(path: dashed); line.strokeColor = Palette.scarfWhite; line.lineWidth = 7; line.zPosition = 2
            addChild(line)
        }
        for (i, id) in ids.enumerated() {
            let unlocked = manifest.map { router.save.isUnlocked(id, manifest: $0) } ?? false
            let rec = router.save.data.levels[id]
            let node = SKSpriteNode(texture: EnemyArt.checkpoint(lit: rec?.cleared == true), size: CGSize(width: 48, height: 105))
            node.anchorPoint = CGPoint(x: 0.5, y: 0); node.position = points[i]; node.zPosition = 3
            node.alpha = unlocked ? 1 : 0.45
            addChild(node)
            let orn = UIArt.label("★ \(rec?.ornaments.count ?? 0)/3", size: 22, color: Palette.gold)
            orn.position = CGPoint(x: points[i].x + 62, y: points[i].y + 20); orn.zPosition = 4
            if unlocked { addChild(orn) }
        }
        // Start at the furthest unlocked level.
        if let m = manifest { index = ids.lastIndex { router.save.isUnlocked($0, manifest: m) } ?? 0 }
        if let last = router.lastLevelPlayed, let i = ids.firstIndex(of: last) { index = i }
        let fx = SKNode(); fx.zPosition = 9; addChild(fx)
        pom.effectsLayer = fx; pom.setScale(0.8); pom.zPosition = 10
        addChild(pom)
        pomState.body.onGround = true
        let hint = UIArt.label(router.input.hasController ? "Stick: choose    Ⓐ: play    or click a level" : "← → choose    Enter: play    or click a level", size: 24)
        hint.position = CGPoint(x: 640, y: 30); hint.zPosition = 20; addChild(hint)
        let back = UIArt.button("Title", size: CGSize(width: 130, height: 50), fontSize: 24)
        back.position = MapScene.backButton; back.zPosition = 20; addChild(back)
        corner = CornerButtons(router: router, autoUpdateSwitch: false); addChild(corner)
        updateName()
        router.audio?.playMusic("map")
    }

    func updateName() {
        nameLabel?.removeFromParent()
        guard !ids.isEmpty, let m = router.manifest else { return }
        let name = (try? LevelLoader.load(id: ids[index], dir: router.resources))?.data.name ?? ids[index]
        let l = UIArt.label("\(index + 1). \(name)", size: 44, color: Palette.scarfWhite)
        l.position = CGPoint(x: 640, y: 670); l.zPosition = 20
        addChild(l); nameLabel = l
        _ = m
    }

    static let backButton = CGPoint(x: 90, y: 675)

    /// The unlocked level whose lantern is under a point.
    func level(at p: CGPoint) -> Int? {
        guard let m = router.manifest else { return nil }
        return points.indices.first { i in
            abs(p.x - points[i].x - 15) < 62 && p.y > points[i].y - 22 && p.y < points[i].y + 112 && router.save.isUnlocked(ids[i], manifest: m)
        }
    }
    func play() { router.audio?.play(.menuSelect); router.startLevel(ids[index]) }

    override func tick(input: InputState, dt: Double) {
        if corner.tick(click: click) { return }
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
            if ni >= 0 && ni < ids.count && router.save.isUnlocked(ids[ni], manifest: m) {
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
