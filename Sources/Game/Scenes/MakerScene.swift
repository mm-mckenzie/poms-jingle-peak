import AppKit
import SpriteKit

/// A maker level being played: from its slot (then back to the editor) or from a code or the hub (then back to Maker World).
struct MakerPlay {
    var level: MakerLevel
    var slot: Int?
    /// From the very start: finishing it then marks the level as beaten.
    var fromStart = true
    /// Picked in Community Levels: goes back there afterwards.
    var fromHub = false
}

/// One thing on the maker's palette.
struct MakerTool {
    let name: String
    let tile: Character?
    let kind: String?
    var props: [String: Double]? = nil
    static let eraser = MakerTool(name: "Eraser", tile: nil, kind: nil)
    static let all: [MakerTool] = [
        .init(name: "Ground", tile: "#", kind: nil), .init(name: "Ice", tile: "I", kind: nil), .init(name: "Candy platform", tile: "=", kind: nil),
        .init(name: "Spikes", tile: "^", kind: nil), .init(name: "Frozen block", tile: "F", kind: nil),
        .init(name: "Start", tile: nil, kind: "start"), .init(name: "Finish", tile: nil, kind: "goal"), .init(name: "Lantern (checkpoint)", tile: nil, kind: "checkpoint"),
        .init(name: "Peppermint", tile: nil, kind: "peppermint"), .init(name: "Golden ornament (3 at most)", tile: nil, kind: "goldenOrnament"),
        .init(name: "Cocoa (a heart back)", tile: nil, kind: "cocoa"), .init(name: "Rope", tile: nil, kind: "rope", props: ["length": 4]),
        .init(name: "Marshmallow", tile: nil, kind: "marshmallow"),
        .init(name: "Gift: Gust Scarf", tile: nil, kind: "powerupGift", props: ["power": 0]), .init(name: "Gift: Rocket Sled", tile: nil, kind: "powerupGift", props: ["power": 1]),
        .init(name: "Gift: Sticky Mittens", tile: nil, kind: "powerupGift", props: ["power": 2]), .init(name: "Gift: Jingle Boots", tile: nil, kind: "powerupGift", props: ["power": 3]),
        .init(name: "Grumpy Gift", tile: nil, kind: "grumpyGift"), .init(name: "Holly Hedgehog", tile: nil, kind: "hollyHedgehog"), .init(name: "Jingle Bat", tile: nil, kind: "jingleBat"),
        .init(name: "Fruitcake Blob", tile: nil, kind: "fruitcakeBlob"), .init(name: "Nutcracker", tile: nil, kind: "nutcracker"), .init(name: "Penguin", tile: nil, kind: "penguin"),
        .init(name: "Squirrel", tile: nil, kind: "squirrel"), .init(name: "Gloomling", tile: nil, kind: "gloomling"), .init(name: "Tangle", tile: nil, kind: "tangle"),
        .init(name: "Seal", tile: nil, kind: "seal"), .init(name: "Snow Hare", tile: nil, kind: "snowHare"), .init(name: "Toy Soldier", tile: nil, kind: "toySoldier"),
        .init(name: "Tape Bug", tile: nil, kind: "tapeBug"), eraser,
    ]
    /// A little picture for the palette and the grid, about 64 px tall at scale 1.
    func icon() -> SKNode {
        if let t = tile { return MakerTool.tileIcon(t) }
        switch kind {
        case nil: let l = UIArt.label("✕", size: 44, color: Palette.candyRed); l.position.y = 16; return l
        case "start": let p = PomNode(); p.setScale(0.55); var s = Pom(at: .zero); s.body.onGround = true; p.sync(s, events: [], dt: 0); return p
        case "goal": let g = SKSpriteNode(texture: EnemyArt.goal(), size: CGSize(width: 50, height: 72)); g.anchorPoint = CGPoint(x: 0.5, y: 0); return g
        case "rope":
            let n = SKNode(), l = SKShapeNode(rect: CGRect(x: -3, y: 0, width: 6, height: 64), cornerRadius: 3); l.fillColor = Palette.gold; l.strokeColor = Palette.outline; n.addChild(l); return n
        case let k?:
            guard let a = ActorRegistry.make(kind: k, at: [0.5, 0], props: props ?? [:]) else { return SKNode() }
            let n = ActorViews.make(a); n.zPosition = 0
            if let s = n.childNode(withName: "sprite") as? SKSpriteNode { let k = min(1, 64 / max(s.size.width, s.size.height)); n.setScale(k); if s.anchorPoint.y > 0.3 { s.position.y = s.size.height / 2 } }
            for c in n.children where c is SKLabelNode || c.children.contains(where: { $0 is SKLabelNode }) { c.removeFromParent() }    // gift labels
            return n
        }
    }
    static func tileIcon(_ t: Character) -> SKNode {
        let colors: [Character: SKColor] = ["#": SKColor(hex: 0xA0673E), "I": Palette.ice, "=": Palette.candyRed, "^": SKColor(hex: 0xBFD3EE), "F": SKColor(hex: 0x8FD3F0)]
        let n = SKShapeNode(rect: CGRect(x: -26, y: 4, width: 52, height: 52), cornerRadius: 6)
        n.fillColor = colors[t] ?? .gray; n.strokeColor = Palette.outline; n.lineWidth = 3
        if t == "#" { let cap = SKShapeNode(rect: CGRect(x: -26, y: 42, width: 52, height: 14), cornerRadius: 6); cap.fillColor = Palette.snowWhite; cap.strokeColor = Palette.outline; cap.lineWidth = 2; n.addChild(cap) }
        if t == "^" { let p = CGMutablePath(); p.move(to: CGPoint(x: -22, y: 8)); p.addLine(to: CGPoint(x: -11, y: 48)); p.addLine(to: CGPoint(x: 0, y: 8)); p.addLine(to: CGPoint(x: 11, y: 48)); p.addLine(to: CGPoint(x: 22, y: 8)); let s = SKShapeNode(path: p); s.fillColor = .white; s.strokeColor = Palette.outline; s.lineWidth = 2; n.addChild(s) }
        if t == "=" { for x in stride(from: -20.0, to: 26, by: 12) { let s = SKShapeNode(rect: CGRect(x: x, y: 8, width: 5, height: 44)); s.fillColor = .white; s.strokeColor = .clear; n.addChild(s) } }
        return n
    }
}

/// Maker World's map: eight slots, the community hub, and pasting a code from a friend.
final class MakerMapScene: GameScene {
    private var selected = 0, lastAxis: (Int, Int)?, message: SKNode?, t = 0.0
    private static let backAt = CGPoint(x: 150, y: 675), hubAt = CGPoint(x: 500, y: 76), pasteAt = CGPoint(x: 780, y: 76)
    private func slotCenter(_ i: Int) -> CGPoint { CGPoint(x: 205 + CGFloat(i % 4) * 290, y: 480 - CGFloat(i / 4) * 230) }

    override func didMove(to view: SKView) {
        backgroundColor = Palette.nightSky
        addMenuBackdrop(to: self, theme: "wrapping")
        let title = UIArt.label("Maker World", size: 56, color: Palette.gold); title.position = CGPoint(x: 640, y: 660); title.zPosition = 20; addChild(title)
        let back = UIArt.button("◀ The Road North", size: CGSize(width: 260, height: 50), fontSize: 22); back.position = MakerMapScene.backAt; back.zPosition = 20; addChild(back)
        let hub = UIArt.button("Community", size: CGSize(width: 240, height: 58), fontSize: 28, color: Palette.holly); hub.position = MakerMapScene.hubAt; hub.zPosition = 20; addChild(hub)
        let paste = UIArt.button("Paste a code", size: CGSize(width: 240, height: 58), fontSize: 28, color: Palette.navy); paste.position = MakerMapScene.pasteAt; paste.zPosition = 20; addChild(paste)
        let hint = UIArt.label("Pick a slot to build a level. Maker levels never count toward ornaments.", size: 21); hint.position = CGPoint(x: 640, y: 22); hint.zPosition = 20; addChild(hint)
        if let s = router.makerSlot { selected = s }
        drawSlots()
        router.audio?.playMusic("wrapping")
    }

    private let slotLayer = SKNode()
    private func drawSlots() {
        slotLayer.removeFromParent(); slotLayer.removeAllChildren(); addChild(slotLayer)
        for (i, l) in router.makerShelf.slots.enumerated() {
            let c = slotCenter(i)
            let card = UIArt.panel(CGSize(width: 270, height: 200)); card.position = c; card.zPosition = 10; slotLayer.addChild(card)
            if i == selected { let ring = SKShapeNode(rectOf: CGSize(width: 286, height: 216), cornerRadius: 22); ring.strokeColor = Palette.gold; ring.lineWidth = 6; ring.position = c; ring.zPosition = 11; slotLayer.addChild(ring) }
            let num = UIArt.label("Slot \(i + 1)", size: 20, color: Palette.gold); num.position = CGPoint(x: c.x, y: c.y + 66); num.zPosition = 12; slotLayer.addChild(num)
            let name = UIArt.label(l?.name ?? "Empty", size: l == nil ? 26 : 25, color: l == nil ? SKColor(white: 0.75, alpha: 1) : Palette.scarfWhite); name.position = CGPoint(x: c.x, y: c.y + 12); name.zPosition = 12; slotLayer.addChild(name)
            let sub = UIArt.label(l.map { "\($0.width)×\($0.height)" + ($0.beaten ? "   Beaten ✓" : "") } ?? "Click to make one", size: 19, color: l?.beaten == true ? Palette.mint : SKColor(white: 0.8, alpha: 1))
            sub.position = CGPoint(x: c.x, y: c.y - 40); sub.zPosition = 12; slotLayer.addChild(sub)
        }
    }

    private func say(_ text: String) {
        message?.removeFromParent()
        let m = UIArt.label(text, size: 24, color: Palette.gold); m.position = CGPoint(x: 640, y: 140); m.zPosition = 30; addChild(m); message = m
        m.run(.sequence([.wait(forDuration: 3), .fadeOut(withDuration: 0.4), .removeFromParent()]))
    }

    override func tick(input: InputState, dt: Double) {
        t += dt
        guard t > 0.2 else { return }
        if let c = click {
            if abs(c.x - MakerMapScene.backAt.x) < 130 && abs(c.y - MakerMapScene.backAt.y) < 25 { leave(); return }
            if abs(c.x - MakerMapScene.hubAt.x) < 120 && abs(c.y - MakerMapScene.hubAt.y) < 29 { router.audio?.play(.menuSelect); router.goHub(); return }
            if abs(c.x - MakerMapScene.pasteAt.x) < 120 && abs(c.y - MakerMapScene.pasteAt.y) < 29 { paste(); return }
            if let i = (0..<MakerShelf.count).first(where: { abs(c.x - slotCenter($0).x) < 135 && abs(c.y - slotCenter($0).y) < 100 }) { selected = i; open(); return }
        }
        let axis = (input.moveX > 0.5 ? 1 : (input.moveX < -0.5 ? -1 : 0), input.moveY > 0.5 ? -1 : (input.moveY < -0.5 ? 1 : 0))
        if let last = lastAxis, axis != last, axis != (0, 0) {
            let n = selected + axis.0 + axis.1 * 4
            if (0..<MakerShelf.count).contains(n) { selected = n; router.audio?.play(.menuMove); drawSlots() }
        }
        lastAxis = axis
        if router.input.confirmPressed || input.jumpPressed { open() }
        else if input.pausePressed { leave() }
    }
    private func leave() { router.audio?.play(.menuSelect); router.mapWorld = router.manifest?.worlds.firstIndex { $0.id == "w3" }; router.goMap() }
    private func open() {
        router.audio?.play(.menuSelect); router.makerSlot = selected
        if router.makerShelf.slots[selected] == nil { router.makerShelf.save(.blank(), slot: selected) }
        router.goMaker(slot: selected)
    }
    private func paste() {
        let text = NSPasteboard.general.string(forType: .string) ?? ""
        guard let level = try? MakerLevel.from(code: text) else { say(text.isEmpty ? "Copy a level code first, then press this." : "That isn't a level code."); router.audio?.play(.hurt); return }
        guard level.start != nil, level.goal != nil else { say("That level has no start or finish."); return }
        router.audio?.play(.menuSelect)
        router.goMakerPlay(MakerPlay(level: level, slot: nil))
    }
}

/// The level maker: the grid, a palette along the bottom, buttons along the top. Saves on every change.
final class MakerScene: GameScene {
    let slot: Int
    private(set) var level: MakerLevel
    private var undo: [MakerLevel] = []
    private var tool = 0
    private var scroll = CGPoint.zero        // the bottom-left cell on show, in cells
    private let grid = SKNode(), things = SKNode(), cursor = SKShapeNode(rectOf: CGSize(width: 32, height: 32))
    private var tiles: TileLayer!
    private var bar = SKNode(), status: SKNode?, paletteNode = SKNode()
    private var shareAsk: SKNode?
    private static let shareYes = CGPoint(x: 530, y: 232), shareNo = CGPoint(x: 770, y: 232)
    private var naming: String?, deleteArmed = 0.0, t = 0.0, lastCell: (Int, Int)?, wasDown = false, pressOnGrid = false, scrollWait = 0.0
    static let cell: CGFloat = 32, gridY: CGFloat = 150, gridH: CGFloat = 480
    static var cols: Int { Int(1280 / cell) }
    static var rows: Int { Int(gridH / cell) }
    private static let buttons: [(id: String, text: String, x: CGFloat, w: CGFloat)] = [
        ("back", "◀ Back", 70, 120), ("name", "Name", 230, 180), ("look", "Look", 410, 160), ("music", "Music", 580, 160),
        ("size", "Size", 745, 150), ("undo", "Undo", 880, 100), ("play", "Play", 995, 110), ("share", "Share", 1112, 100), ("delete", "🗑", 1225, 90),
    ]

    init(router: SceneRouter, slot: Int) {
        self.slot = slot; level = router.makerShelf.slots[slot] ?? .blank()
        super.init(router: router)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func didMove(to view: SKView) {
        backgroundColor = Theme.named(level.theme).skyTop
        let sky = SKSpriteNode(color: Theme.named(level.theme).skyBottom, size: CGSize(width: 1280, height: MakerScene.gridH)); sky.anchorPoint = .zero; sky.position.y = MakerScene.gridY; sky.zPosition = -10; addChild(sky)
        grid.position = CGPoint(x: 0, y: MakerScene.gridY); grid.zPosition = 1; addChild(grid)
        let crop = SKCropNode(); let mask = SKSpriteNode(color: .white, size: CGSize(width: 1280, height: MakerScene.gridH)); mask.anchorPoint = .zero; crop.maskNode = mask
        grid.addChild(crop); gridContent = crop
        cursor.strokeColor = Palette.gold; cursor.lineWidth = 3; cursor.fillColor = Palette.gold.withAlphaComponent(0.15); cursor.zPosition = 5; cursor.isHidden = true; grid.addChild(cursor)
        let shelf = SKSpriteNode(color: Palette.navy, size: CGSize(width: 1280, height: MakerScene.gridY)); shelf.anchorPoint = .zero; shelf.zPosition = 2; addChild(shelf)
        let top = SKSpriteNode(color: Palette.navy, size: CGSize(width: 1280, height: 720 - MakerScene.gridY - MakerScene.gridH)); top.anchorPoint = .zero; top.position.y = MakerScene.gridY + MakerScene.gridH; top.zPosition = 2; addChild(top)
        addChild(bar); bar.zPosition = 20; addChild(paletteNode); paletteNode.zPosition = 20
        rebuild(); drawPalette()
        router.audio?.playMusic(level.music)
    }
    private var gridContent = SKCropNode()

    // ── drawing ──
    private func rebuild() {
        gridContent.removeAllChildren()
        let world = SKNode(); world.setScale(MakerScene.cell / CGFloat(Tuning.tile)); world.position = CGPoint(x: -scroll.x * MakerScene.cell, y: -scroll.y * MakerScene.cell)
        gridContent.addChild(world)
        let lines = SKShapeNode(); let p = CGMutablePath()
        for c in 0...level.width { p.move(to: CGPoint(x: CGFloat(c) * 64, y: 0)); p.addLine(to: CGPoint(x: CGFloat(c) * 64, y: CGFloat(level.height) * 64)) }
        for r in 0...level.height { p.move(to: CGPoint(x: 0, y: CGFloat(r) * 64)); p.addLine(to: CGPoint(x: CGFloat(level.width) * 64, y: CGFloat(r) * 64)) }
        lines.path = p; lines.strokeColor = SKColor.white.withAlphaComponent(0.12); lines.lineWidth = 2; world.addChild(lines)
        if let map = try? TileMap(ascii: level.tiles.joined(separator: "\n")) {
            tiles = TileLayer(map: map, theme: Theme.named(level.theme)); world.addChild(tiles)
            tiles.stream(camera: CGPoint(x: (scroll.x + CGFloat(MakerScene.cols) / 2) * 64, y: (scroll.y + CGFloat(MakerScene.rows) / 2) * 64))
        }
        func put(_ n: SKNode, _ at: [Double], z: CGFloat = 3) { n.position = CGPoint(x: (at[0] + 0.5) * 64, y: at[1] * 64); n.zPosition = z; world.addChild(n) }
        for th in level.things { put(MakerTool(name: "", tile: nil, kind: th.type, props: th.props).icon(), th.at) }
        for r in level.ropes { let l = SKShapeNode(rect: CGRect(x: -4, y: -r.length * 64, width: 8, height: r.length * 64 + 64)); l.fillColor = Palette.gold; l.strokeColor = Palette.outline; l.lineWidth = 2; put(l, r.at) }
        if let s = level.start { let n = MakerTool.all.first { $0.kind == "start" }!.icon(); n.setScale(1.1); put(n, s, z: 4) }
        if let g = level.goal { let n = SKSpriteNode(texture: EnemyArt.goal(), size: CGSize(width: 100, height: 144)); n.anchorPoint = CGPoint(x: 0.5, y: 0); put(n, g, z: 4) }
        drawBar()
    }
    private func drawBar() {
        bar.removeAllChildren()
        for b in MakerScene.buttons {
            var text = b.text
            switch b.id {
            case "name": text = naming.map { $0 + "▌" } ?? level.name
            case "look": text = "Look: " + Theme.named(level.theme).id
            case "music": text = "♪ " + level.music
            case "size": text = "\(level.width)×\(level.height)"
            case "delete": text = deleteArmed > 0 ? "Sure?" : "Delete"
            default: break
            }
            let n = UIArt.button(text, size: CGSize(width: b.w, height: 44), fontSize: text.count > 12 ? 17 : 20,
                                 color: b.id == "play" ? Palette.holly : (b.id == "delete" ? Palette.candyRed : (naming != nil && b.id == "name" ? Palette.pine : Palette.navy)))
            n.position = CGPoint(x: b.x, y: 690); bar.addChild(n)
        }
        status?.removeFromParent()
        let problems = level.problems(forSharing: true).filter { $0 != .notBeaten }
        let words: [MakerProblem: String] = [.noStart: "needs a Start", .noGoal: "needs a Finish", .badName: "needs a name (letters and numbers)", .tooMany: "has too many things"]
        let state = level.beaten ? "Beaten ✓  Ready to share" : (problems.isEmpty ? "Finish it once from the start to share it" : "This level " + problems.compactMap { words[$0] }.joined(separator: " and "))
        let s = UIArt.label("\(MakerTool.all[tool].name)   ·   \(state)", size: 20, color: level.beaten ? Palette.mint : Palette.gold)
        s.position = CGPoint(x: 640, y: 645); s.zPosition = 21; addChild(s); status = s
    }
    private func paletteSpot(_ i: Int) -> CGPoint { CGPoint(x: 52 + CGFloat(i % 16) * 78, y: 110 - CGFloat(i / 16) * 70) }
    private func drawPalette() {
        paletteNode.removeAllChildren()
        for (i, tl) in MakerTool.all.enumerated() {
            let p = paletteSpot(i)
            let box = SKShapeNode(rectOf: CGSize(width: 70, height: 62), cornerRadius: 10)
            box.fillColor = i == tool ? Palette.gold.withAlphaComponent(0.35) : SKColor.white.withAlphaComponent(0.08); box.strokeColor = i == tool ? Palette.gold : .clear; box.lineWidth = 3
            box.position = p; paletteNode.addChild(box)
            let icon = tl.icon(); icon.setScale(icon.xScale * 0.7); icon.position = CGPoint(x: p.x, y: p.y - 23); paletteNode.addChild(icon)
        }
    }

    // ── changes ──
    private func change(_ f: (inout MakerLevel) -> Void) {
        let before = level
        f(&level)
        guard level != before else { return }
        undo.append(before); if undo.count > 50 { undo.removeFirst() }
        router.makerShelf.save(level, slot: slot)
    }
    private func cell(at p: CGPoint) -> (Int, Int)? {
        guard p.y >= MakerScene.gridY, p.y < MakerScene.gridY + MakerScene.gridH else { return nil }
        let c = Int(floor(p.x / MakerScene.cell + scroll.x)), r = Int(floor((p.y - MakerScene.gridY) / MakerScene.cell + scroll.y))
        return (0..<level.width).contains(c) && (0..<level.height).contains(r) ? (c, r) : nil
    }
    private func apply(at c: Int, _ r: Int, erase: Bool) {
        let tl = MakerTool.all[tool]
        let old = level
        change { l in
            if erase || tl.kind == nil && tl.tile == nil { l.erase(at: c, r) }
            else if let ch = tl.tile { l.setTile(c, r, ch) }
            else if let k = tl.kind { l.place(.init(type: k, at: [Double(c), Double(r)], props: tl.props)) }
        }
        if level == old, !erase, let k = tl.kind, k != "start", k != "goal" {
            if k == "goldenOrnament" && old.things.filter({ $0.type == "goldenOrnament" }).count >= MakerLevel.maxOrnaments { flash("3 golden ornaments at most") }
            else if old.things.count >= MakerLevel.maxThings || (k == "rope" && old.ropes.count >= MakerLevel.maxRopes) { flash("That's as many as a level can hold") }
        }
        if level != old {
            if tl.tile != nil, !erase, level.things == old.things, let map = try? TileMap(ascii: level.tiles.joined(separator: "\n")) { tiles.update(map: map, changed: [(c, r)]); drawBar() }
            else { rebuild() }
            router.audio?.play(.menuMove)
        }
    }

    override func tick(input: InputState, dt: Double) {
        t += dt
        if deleteArmed > 0 { deleteArmed = max(0, deleteArmed - dt); if deleteArmed == 0 { drawBar() } }
        if let typing = naming {           // typing a name: letters, Delete, Enter to keep, Esc to cancel
            var name = typing
            for ch in router.input.takeTyped() {
                if ch == "\u{8}" { if !name.isEmpty { name.removeLast() } } else { name = MakerLevel.cleanName(name + String(ch)) }
            }
            if router.input.confirmPressed || click != nil { naming = nil; let n = name; change { $0.name = n }; drawBar(); return }
            if input.pausePressed { naming = nil; drawBar(); return }
            if name != typing { naming = name; drawBar() }
            return
        }
        _ = router.input.takeTyped()
        if sizeAsk != nil {                     // the Size panel
            if input.pausePressed || router.input.confirmPressed { sizeAsk?.removeFromParent(); sizeAsk = nil; rebuild() } else { sizeClick(click) }
            return
        }
        if let ask = shareAsk {               // "Share this level?"
            let hit = { (p: CGPoint, c: CGPoint) in abs(c.x - p.x) < 105 && abs(c.y - p.y) < 27 }
            if router.input.confirmPressed || click.map({ hit(MakerScene.shareYes, $0) }) == true {
                ask.removeFromParent(); shareAsk = nil; router.audio?.play(.menuSelect); flash(router.share(level))
            } else if input.pausePressed || click.map({ hit(MakerScene.shareNo, $0) }) == true {
                ask.removeFromParent(); shareAsk = nil; router.audio?.play(.menuMove)
            }
            return
        }
        if router.input.takeUndo(), let prev = undo.popLast() { level = prev; router.makerShelf.save(level, slot: slot); clampScroll(); rebuild(); router.audio?.play(.menuMove) }
        if input.pausePressed { back(); return }
        if let c = click, c.y > MakerScene.gridY + MakerScene.gridH { button(at: c); return }
        if let c = click, c.y < MakerScene.gridY, let i = MakerTool.all.indices.first(where: { abs(c.x - paletteSpot($0).x) < 36 && abs(c.y - paletteSpot($0).y) < 31 }) {
            tool = i; router.audio?.play(.menuMove); drawPalette(); drawBar(); return
        }
        // Scrolling with the arrow keys.
        scrollWait -= dt
        if (input.moveX != 0 || input.moveY != 0) && scrollWait <= 0 {
            let maxX = CGFloat(max(0, level.width - MakerScene.cols)), maxY = CGFloat(max(0, level.height - MakerScene.rows))
            scroll = CGPoint(x: min(maxX, max(0, scroll.x + CGFloat(input.moveX.sign == .minus ? -1 : (input.moveX > 0 ? 1 : 0)) * 2)),
                             y: min(maxY, max(0, scroll.y + CGFloat(input.moveY.sign == .minus ? -1 : (input.moveY > 0 ? 1 : 0)))))
            scrollWait = 0.06; rebuild()
        }
        // Drawing on the grid: left button places (dragging paints tiles), right button erases.
        // Only a press that began on the grid draws, so dragging in from the palette or the buttons does nothing.
        let p = lastPointer ?? pointer
        let down = leftHeld || rightHeld || click != nil
        if down && !wasDown { pressOnGrid = p.flatMap { cell(at: $0) } != nil }
        if !down { pressOnGrid = false; lastCell = nil }
        wasDown = down
        if let p, let (c, r) = cell(at: p) {
            cursor.isHidden = false; cursor.position = CGPoint(x: (CGFloat(c) - scroll.x + 0.5) * MakerScene.cell, y: (CGFloat(r) - scroll.y + 0.5) * MakerScene.cell)
            let paints = MakerTool.all[tool].tile != nil || MakerTool.all[tool].kind == nil || rightHeld
            if down && pressOnGrid && (lastCell.map { $0 != (c, r) } ?? true) && (paints || lastCell == nil) {
                // A quick drag skips cells between frames: fill in the line between them.
                let from = lastCell ?? (c, r), n = max(abs(c - from.0), abs(r - from.1))
                for i in (n == 0 ? 0 : 1)...n {
                    let k = n == 0 ? 0 : Double(i) / Double(n)
                    apply(at: from.0 + Int((Double(c - from.0) * k).rounded()), from.1 + Int((Double(r - from.1) * k).rounded()), erase: rightHeld)
                }
                lastCell = (c, r)
            }
        } else { cursor.isHidden = true }
    }

    private func button(at c: CGPoint) {
        guard let b = MakerScene.buttons.first(where: { abs(c.x - $0.x) < $0.w / 2 && abs(c.y - 690) < 24 }) else { return }
        router.audio?.play(.menuSelect)
        switch b.id {
        case "back": back()
        case "name": naming = level.name; _ = router.input.takeTyped(); drawBar()
        case "look": change { $0.theme = MakerLevel.looks[((MakerLevel.looks.firstIndex(of: $0.theme) ?? 0) + 1) % MakerLevel.looks.count] }; backgroundColor = Theme.named(level.theme).skyTop; rebuild()
        case "music": change { $0.music = MakerLevel.tunes[((MakerLevel.tunes.firstIndex(of: $0.music) ?? 0) + 1) % MakerLevel.tunes.count] }; router.audio?.playMusic(level.music); drawBar()
        case "size": showSize()
        case "undo": if let prev = undo.popLast() { level = prev; router.makerShelf.save(level, slot: slot); clampScroll(); rebuild() }
        case "play":
            if let p = level.problems(forSharing: false).first {
                let say: [MakerProblem: String] = [.noStart: "Put a Start somewhere first", .noGoal: "Put a Finish somewhere first",
                                                   .badName: "Give the level a name first (press its name)", .tooMany: "There are too many things in it", .tooBig: "The level is the wrong size"]
                flash(say[p] ?? "This level can't be played yet"); return
            }
            router.goMakerPlay(MakerPlay(level: level, slot: slot))
        case "share":
            let p = level.problems(forSharing: true)
            if p.contains(.noStart) || p.contains(.noGoal) { flash("Put a Start and a Finish in first") }
            else if p.contains(.badName) { flash("Give the level a name first (press its name)") }
            else if p.contains(.notBeaten) { flash("Beat your level once from the Start, then share it") }
            else if !p.isEmpty { flash("This level is too big to share") }
            else { askShare() }
        case "delete":
            if deleteArmed > 0 { router.makerShelf.save(nil, slot: slot); router.goMakerMap() } else { deleteArmed = 3; drawBar() }
        default: break
        }
    }
    /// The Size panel: grow or shrink one side at a time. Shrinking never cuts anything off: it's refused instead.
    private var sizeAsk: SKNode?
    private static let sizeButtons: [(id: String, text: String, at: CGPoint)] = [
        ("wider", "Wider", CGPoint(x: 470, y: 400)), ("narrower", "Narrower", CGPoint(x: 810, y: 400)),
        ("taller", "Taller", CGPoint(x: 470, y: 320)), ("shorter", "Shorter", CGPoint(x: 810, y: 320)), ("done", "Done", CGPoint(x: 640, y: 225)),
    ]
    private func showSize() {
        sizeAsk?.removeFromParent()
        let n = SKNode(); n.zPosition = 50
        let dim = SKSpriteNode(color: SKColor(white: 0, alpha: 0.55), size: CGSize(width: 1280, height: 720)); dim.anchorPoint = .zero; n.addChild(dim)
        let card = UIArt.panel(CGSize(width: 700, height: 420)); card.position = CGPoint(x: 640, y: 360); n.addChild(card)
        let t = UIArt.label("Size: \(level.width) wide, \(level.height) tall", size: 32, color: Palette.gold); t.position = CGPoint(x: 640, y: 480); n.addChild(t)
        for b in MakerScene.sizeButtons {
            let k = UIArt.button(b.text, size: CGSize(width: b.id == "done" ? 180 : 230, height: 54), fontSize: 24, color: b.id == "done" ? Palette.holly : Palette.navy)
            k.position = b.at; n.addChild(k)
        }
        addChild(n); sizeAsk = n
    }
    private func sizeClick(_ c: CGPoint?) {
        guard let c, let b = MakerScene.sizeButtons.first(where: { abs(c.x - $0.at.x) < 115 && abs(c.y - $0.at.y) < 27 }) else { return }
        router.audio?.play(.menuSelect)
        var (w, h) = (level.width, level.height)
        switch b.id {
        case "wider": w = min(MakerLevel.maxWidth, w + 20)
        case "narrower": w = max(MakerLevel.minWidth, w - 20)
        case "taller": h = min(MakerLevel.maxHeight, h + 2)
        case "shorter": h = max(MakerLevel.minHeight, h - 2)
        default: sizeAsk?.removeFromParent(); sizeAsk = nil; rebuild(); return
        }
        guard (w, h) != (level.width, level.height) else { flash("It can't go any \(b.id == "wider" || b.id == "taller" ? "bigger" : "smaller") that way", y: 268); return }
        var l = level
        if l.resize(width: w, height: h) { change { $0 = l }; clampScroll(); rebuild(); showSize() }
        else { flash("Something is in the way at the edge. Clear it first!", y: 268) }
    }
    private func clampScroll() {
        scroll = CGPoint(x: min(scroll.x, CGFloat(max(0, level.width - MakerScene.cols))), y: min(scroll.y, CGFloat(max(0, level.height - MakerScene.rows))))
    }
    private func askShare() {
        let n = SKNode(); n.zPosition = 50
        let dim = SKSpriteNode(color: SKColor(white: 0, alpha: 0.55), size: CGSize(width: 1280, height: 720)); dim.anchorPoint = .zero; n.addChild(dim)
        let card = UIArt.panel(CGSize(width: 760, height: 420)); card.position = CGPoint(x: 640, y: 370); n.addChild(card)
        for (i, (text, size, color)) in [("Share \u{201C}\(level.name)\u{201D}", CGFloat(34), Palette.gold),
                                          ("Your browser will open GitHub with your level ready to send.", 21, Palette.scarfWhite),
                                          ("You need a GitHub account for this. Ask a grown-up first!", 21, Palette.scarfWhite),
                                          ("A person checks every level before it goes in the hub.", 21, Palette.scarfWhite),
                                          ("Never write your real name or where you live.", 21, Palette.mint)].enumerated() {
            let l = UIArt.label(text, size: size, color: color); l.position = CGPoint(x: 640, y: 510 - CGFloat(i) * 46 - (i > 0 ? 14 : 0)); n.addChild(l)
        }
        let yes = UIArt.button("Open GitHub", size: CGSize(width: 210, height: 54), fontSize: 24, color: Palette.holly); yes.position = MakerScene.shareYes; n.addChild(yes)
        let no = UIArt.button("Cancel", size: CGSize(width: 180, height: 54), fontSize: 24, color: Palette.navy); no.position = MakerScene.shareNo; n.addChild(no)
        addChild(n); shareAsk = n
    }
    func flash(_ text: String, y: CGFloat = 400) {
        let m = UIArt.label(text, size: 26, color: Palette.gold); m.position = CGPoint(x: 640, y: y); m.zPosition = 60; addChild(m)
        m.run(.sequence([.wait(forDuration: 2.2), .fadeOut(withDuration: 0.3), .removeFromParent()]))
    }
    private func back() { router.audio?.play(.menuSelect); router.goMakerMap() }
}
