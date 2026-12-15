import SpriteKit

/// The one place the game tells the player what to do right now: a panel under the top row of the screen
/// with a title, a line of help and (for power-ups) a bar that empties as the power runs out.
final class Prompt: SKNode {
    private var shownKey = ""
    private let content = SKNode()
    private var bar: SKSpriteNode?
    private var until: Double?
    private static let barWidth: CGFloat = 300

    override init() {
        super.init()
        addChild(content); position = CGPoint(x: 0, y: 232); isHidden = true
    }
    required init?(coder: NSCoder) { fatalError() }

    private func show(_ key: String, title: String, help: String, color: SKColor, hasBar: Bool) {
        isHidden = false
        guard key != shownKey else { return }
        shownKey = key
        content.removeAllChildren(); bar = nil
        let w = max(360, CGFloat(max(title.count * 20, help.count * 13)) + 70), h: CGFloat = help.isEmpty ? 60 : (hasBar ? 104 : 88)
        let size = CGSize(width: (w / 20).rounded() * 20, height: h)
        content.addChild(TextureCache.shared.sprite("ui.prompt.\(Int(size.width))x\(Int(h)).\(color.description)", size: size) { c in
            c.roundRect(CGRect(x: 4, y: 4, width: size.width - 8, height: h - 8), 22, fill: Palette.navy.withAlphaComponent(0.88), stroke: color, width: 5)
        })
        let t = UIArt.label(title, size: 32, color: color); t.position.y = help.isEmpty ? 0 : h / 2 - 28; t.zPosition = 1; content.addChild(t)
        if !help.isEmpty { let l = UIArt.label(help, size: 22); l.position.y = h / 2 - 60; l.zPosition = 1; content.addChild(l) }
        if hasBar {
            let back = SKSpriteNode(color: Palette.outline, size: CGSize(width: Prompt.barWidth + 6, height: 12)); back.position.y = -h / 2 + 18; back.zPosition = 1; content.addChild(back)
            let b = SKSpriteNode(color: color, size: CGSize(width: Prompt.barWidth, height: 7)); b.anchorPoint.x = 0; b.position = CGPoint(x: -Prompt.barWidth / 2, y: -h / 2 + 18); b.zPosition = 2; content.addChild(b); bar = b
        }
        content.setScale(0.6); content.run(.sequence([.scale(to: 1.08, duration: 0.12), .scale(to: 1, duration: 0.1)]))
    }

    static func name(_ p: PowerKind) -> String { [.gustScarf: "Gust Scarf", .rocketSled: "Rocket Sled", .stickyMittens: "Sticky Mittens", .jingleBoots: "Jingle Boots"][p]! }
    static func color(_ p: PowerKind) -> SKColor { [.gustScarf: Palette.ice, .rocketSled: Palette.gold, .stickyMittens: Palette.mint, .jingleBoots: Palette.berry][p]! }
    static func help(_ p: PowerKind) -> String {
        [.gustScarf: "Jump again in mid-air, then hold Jump to glide", .rocketSled: "It drives itself! Just jump the gaps", .stickyMittens: "Hold toward a wall to cling, then Jump to spring off", .jingleBoots: "Press Down in mid-air to stomp through frozen blocks"][p]!
    }
    /// What the post at the end of the stretch says, and the banner as the power goes.
    static func ends(_ p: PowerKind) -> String { [.gustScarf: "Scarf ends here", .rocketSled: "Sled stops here", .stickyMittens: "Mittens end here", .jingleBoots: "Boots end here"][p]! }
    private static func over(_ p: PowerKind) -> String { [.gustScarf: "The scarf's wind is used up", .rocketSled: "End of the sled ride", .stickyMittens: "The mittens have lost their stick", .jingleBoots: "The boots have lost their jingle"][p]! }

    func powerEnded(_ p: PowerKind, at t: Double) {
        show("end.\(p.rawValue)", title: Prompt.over(p), help: "", color: .white, hasBar: false)
        until = t + 2
    }

    func sync(_ s: LevelSession, t: Double, pad: Bool, lesson: Lesson? = nil) {
        if let p = s.pom.power {
            until = nil
            show("power.\(p.rawValue)", title: Prompt.name(p), help: Prompt.help(p), color: Prompt.color(p), hasBar: true)
            bar?.xScale = CGFloat(max(0.01, 1 - (s.powerProgress ?? 0)))
            return
        }
        if let d = s.actors.first(where: { $0 is OldDrift }) as? OldDrift, let h = d.hint, s.pom.isAlive {
            position.y = 112                    // below Old Drift, so it never hides him
            switch h {
            case .returnSnowball: show("boss.ball", title: "Hit the snowball back at him!", help: pad ? "Whip it with Ⓑ as it reaches you, or jump on it" : "Whip it with C as it reaches you, or jump on it", color: Palette.ice, hasBar: false)
            case .dodgeFlop: show("boss.flop", title: "Belly-flop! Run from the red spot", help: "", color: Palette.candyRed, hasBar: false)
            case .bonk: show("boss.bonk", title: "He's dizzy: jump on him!", help: "", color: Palette.gold, hasBar: false)
            case .dodgeIcicles: show("boss.ice", title: "Icicles! Keep moving", help: "", color: .white, hasBar: false)
            }
            return
        }
        if let d = s.actors.first(where: { $0 is CrookedStar }) as? CrookedStar, s.pom.isAlive, !d.isBeaten {
            position = CGPoint(x: -400, y: 232)      // beside the star, not over it
            switch d.phase {
            case .tell(.beam, _), .tell(.beams, _): show("star.beam", title: "Beam! Off the line", help: "", color: TreeArt.gloomGlow, hasBar: false)
            case .tell: show("star.shard", title: "Shards! Whip them", help: "", color: .white, hasBar: false)
            case .healing: show("star.heal.\(d.hits)", title: "It's healing! \(d.hits) of 5", help: "", color: Palette.gold, hasBar: false)
            case _ where d.bulbs.isEmpty: isHidden = true; shownKey = ""
            default: show("star.left.\(d.left)", title: d.left == 1 ? "Light the last bulb" : (d.left == 2 ? "Light both bulbs" : "Light all \(d.left) bulbs"), help: "", color: Palette.gold, hasBar: false)
            }
            return
        }
        if s.actors.contains(where: { $0.kind == "gloomTide" && ($0 as? Slush)?.active == true }) { show("gloom", title: "The gloom is rising! Climb!", help: "", color: TreeArt.gloomGlow, hasBar: false); return }
        if let u = until, t < u { return }
        until = nil
        if let l = lesson, !s.completed { show("lesson.\(l.title).\(pad)", title: l.title, help: Lesson.fill(l.hint, pad: pad), color: Palette.gold, hasBar: false); return }
        isHidden = true; shownKey = ""
    }
}

/// Marks drawn over the boss arena: where the next snowball comes from, where he'll land, what to hit.
final class BossCues: SKNode {
    private let spot = SKShapeNode(ellipseOf: CGSize(width: 230, height: 34))
    private let side = UIArt.label("➜", size: 90, color: Palette.ice)
    private let pointer = UIArt.label("▼", size: 54, color: Palette.gold)
    private var iceSpots: [SKShapeNode] = [], lines: [SKSpriteNode] = [], marks: [SKNode] = []

    override init() {
        super.init()
        spot.fillColor = Palette.candyRed.withAlphaComponent(0.55); spot.strokeColor = Palette.candyRed; spot.lineWidth = 5
        for _ in 0..<3 { let e = SKShapeNode(ellipseOf: CGSize(width: 56, height: 16)); e.fillColor = Palette.ice.withAlphaComponent(0.6); e.strokeColor = .white; e.lineWidth = 3; iceSpots.append(e) }
        for n in [spot, side, pointer] + iceSpots { n.isHidden = true; addChild(n) }
        zPosition = 45
    }
    required init?(coder: NSCoder) { fatalError() }

    /// The star's fight: a line where each beam will come down, and an arrow over every bulb that's still dark.
    func sync(_ s: LevelSession, _ d: CrookedStar, t: Double) {
        while lines.count < 3 { let n = SKSpriteNode(color: TreeArt.gloomGlow, size: CGSize(width: 10, height: 900)); n.anchorPoint = CGPoint(x: 0.5, y: 0); lines.append(n); addChild(n) }
        while marks.count < 5 { let n = UIArt.label("▼", size: 40, color: Palette.gold); marks.append(n); addChild(n) }
        var locked = false
        if case .tell(_, let left) = d.phase { locked = left <= CrookedStar.lockTime }
        for (i, n) in lines.enumerated() {
            n.isHidden = i >= d.aims.count; guard i < d.aims.count else { continue }
            n.position = CGPoint(x: d.aims[i], y: Tuning.tile); n.size.width = locked ? 88 : 10; n.alpha = locked ? (Int(t * 20) % 2 == 0 ? 0.5 : 0.25) : 0.7
        }
        let dark = d.bulbs.filter { !$0.lit && $0.alive }
        for (i, n) in marks.enumerated() { n.isHidden = i >= dark.count; if i < dark.count { n.position = CGPoint(x: dark[i].box.center.x, y: dark[i].box.maxY + 34 + abs(sin(t * 5)) * 10) } }
    }

    func sync(_ s: LevelSession, _ d: OldDrift, t: Double) {
        let floor = CGFloat(Tuning.tile), width = CGFloat(s.map.pixelWidth)
        var landing = false, ballSoon = false
        switch d.phase {
        case .tell(.swoop, _), .swooping: landing = true
        case .tell(.snowball, _): ballSoon = true
        default: break
        }
        spot.isHidden = !landing; spot.position = CGPoint(x: CGFloat(d.target.x), y: floor + 6); spot.setScale(CGFloat(1 + 0.08 * sin(t * 18)))
        side.isHidden = !ballSoon
        side.position = CGPoint(x: (d.ballFromLeft ? 80 : width - 80) + CGFloat(sin(t * 14) * 12), y: floor + 60); side.zRotation = d.ballFromLeft ? 0 : .pi
        let ball = s.actors.first { $0.alive && ($0 as? GiantSnowball)?.returning == false }
        let hit: AABB? = d.isDizzy ? d.box : ball?.box
        pointer.isHidden = hit == nil
        if let b = hit { pointer.position = CGPoint(x: CGFloat(b.center.x), y: CGFloat(b.maxY) + (d.isDizzy ? 110 : 44) + CGFloat(abs(sin(t * 7)) * 16)) }
        let ice = s.actors.filter { $0.alive && $0.kind == "fallingIcicle" }
        for (i, e) in iceSpots.enumerated() { e.isHidden = i >= ice.count; if i < ice.count { e.position = CGPoint(x: CGFloat(ice[i].box.center.x), y: floor + 4) } }
    }
}

enum Guides {
    /// Signposts along the level's proven route.
    static func arrows(_ def: LevelDefinition) -> SKNode {
        let layer = SKNode(); layer.zPosition = 2
        let tex = TextureCache.shared.texture("ui.arrow", size: CGSize(width: 84, height: 84)) { c in
            c.glow(CGPoint(x: 42, y: 42), 42, color: Palette.gold, alpha: 0.5)
            c.circle(CGPoint(x: 42, y: 42), 29, fill: Palette.candyRed, width: 4)
            c.circle(CGPoint(x: 42, y: 42), 24, fill: Palette.navy, width: 0)
            c.poly([CGPoint(x: 62, y: 42), CGPoint(x: 42, y: 60), CGPoint(x: 42, y: 49), CGPoint(x: 24, y: 49), CGPoint(x: 24, y: 35), CGPoint(x: 42, y: 35), CGPoint(x: 42, y: 24)], fill: Palette.gold, width: 3)
        }
        for a in def.arrows {
            let n = SKSpriteNode(texture: tex, size: CGSize(width: 84, height: 84))
            n.position = CGPoint(x: (a[0] + 0.5) * Tuning.tile, y: (a[1] + 0.5) * Tuning.tile); n.zRotation = CGFloat(a[2]) * .pi / 4
            let d = CGVector(dx: cos(n.zRotation) * 8, dy: sin(n.zRotation) * 8)
            n.run(.repeatForever(.sequence([.move(by: d, duration: 0.5), .move(by: CGVector(dx: -d.dx, dy: -d.dy), duration: 0.5)])))
            layer.addChild(n)
        }
        return layer
    }

    /// A finish post where each power-up stretch ends, so losing the power is never a surprise.
    static func powerEnds(_ s: LevelSession) -> SKNode {
        let layer = SKNode(); layer.zPosition = 3
        for (i, sec) in s.def.data.sections.enumerated() {
            let p = s.sectionEnd(i)
            let post = TextureCache.shared.sprite("ui.powerend", size: CGSize(width: 40, height: 190), anchor: CGPoint(x: 0.5, y: 0)) { c in
                c.roundRect(CGRect(x: 14, y: 2, width: 12, height: 180), 5, fill: Palette.candyRed, width: 3)
                c.setFillColor(Palette.scarfWhite.cgColor)
                for y in stride(from: 12.0, to: 172, by: 24) { c.fill(CGRect(x: 16, y: y, width: 8, height: 11)) }
                c.circle(CGPoint(x: 20, y: 178), 9, fill: Palette.gold, width: 3)
            }
            post.position = CGPoint(x: p.x, y: p.y); layer.addChild(post)
            let l = UIArt.label(Prompt.ends(sec.lastPower(s.def.data)), size: 22, color: Palette.gold); l.position = CGPoint(x: p.x, y: p.y + 208); layer.addChild(l)
        }
        return layer
    }
}

private extension LevelData.Section {
    /// The last gift inside the stretch decides which power runs out here.
    func lastPower(_ d: LevelData) -> PowerKind { d.power(at: (d.climb ? endY ?? 0 : endX) - 0.5) ?? power }
}
