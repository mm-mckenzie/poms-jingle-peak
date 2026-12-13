import SpriteKit

/// Everything World 2 adds to look at: the tree's own toys and creatures, the crooked star, and the view up the trunk.
enum TreeArt {
    static let tc = TextureCache.shared
    static let gloom = SKColor(hex: 0x6B3FA0), gloomDark = SKColor(hex: 0x3A2163), gloomGlow = SKColor(hex: 0xC58BFF)
    /// The themes of the climb, bottom to top (the boss has its own, "crooked").
    static let themes: Set<String> = ["boughs", "candles", "hollow", "lights", "frost", "crown"]
    private static let bulbs = [Palette.candyRed, Palette.gold, Palette.ice, Palette.mint]

    static func starPoints(_ c: CGPoint, _ r: CGFloat, inner: CGFloat = 0.45, turn: CGFloat = 0) -> [CGPoint] {
        (0..<10).map { i in let a = CGFloat(i) * .pi / 5 + .pi / 2 + turn, q = i % 2 == 0 ? r : r * inner; return CGPoint(x: c.x + cos(a) * q, y: c.y + sin(a) * q) }
    }

    // MARK: Platforms
    /// Half a glass ball with a golden rim to stand on; the rim is the top 28 points.
    static func bauble(_ w: CGFloat, _ v: Int) -> SKTexture {
        tc.texture("tree.bauble\(Int(w)).\(v % 4)", size: CGSize(width: w + 10, height: 120)) { c in
            let col = bulbs[v % 4], r = CGRect(x: 14, y: 6, width: w - 18, height: 190)
            c.saveGState(); c.clip(to: CGRect(x: 0, y: 0, width: w + 10, height: 102))
            c.ellipse(r, fill: col, width: 5)
            c.setFillColor(SKColor.white.withAlphaComponent(0.6).cgColor); c.fillEllipse(in: CGRect(x: r.minX + r.width * 0.16, y: 44, width: r.width * 0.12, height: 34))
            c.setStrokeColor(SKColor.white.withAlphaComponent(0.5).cgColor); c.setLineWidth(4)
            c.move(to: CGPoint(x: r.minX + 12, y: 70)); for k in 1...8 { c.addLine(to: CGPoint(x: r.minX + 12 + CGFloat(k) * (r.width - 24) / 8, y: k % 2 == 0 ? 70 : 54)) }; c.strokePath()
            c.restoreGState()
            c.roundRect(CGRect(x: 5, y: 90, width: w, height: 26), 10, fill: Palette.gold)
            c.setFillColor(SKColor.white.withAlphaComponent(0.7).cgColor); c.fill(CGRect(x: 16, y: 106, width: w - 24, height: 4))
        }
    }
    /// The sprig a bauble's string is tied to.
    static func sprig() -> SKTexture {
        tc.texture("tree.sprig", size: CGSize(width: 110, height: 60)) { c in
            c.poly([CGPoint(x: 4, y: 34), CGPoint(x: 55, y: 56), CGPoint(x: 106, y: 34), CGPoint(x: 92, y: 32), CGPoint(x: 86, y: 18), CGPoint(x: 70, y: 28), CGPoint(x: 55, y: 10), CGPoint(x: 40, y: 28), CGPoint(x: 24, y: 18), CGPoint(x: 18, y: 32)], fill: Palette.pine)
            c.roundRect(CGRect(x: 22, y: 42, width: 66, height: 12), 6, fill: Palette.snowWhite, width: 3); c.circle(CGPoint(x: 55, y: 22), 8, fill: Palette.gold, width: 3)
        }
    }
    static func lantern(_ w: CGFloat) -> SKTexture {
        tc.texture("tree.lantern\(Int(w))", size: CGSize(width: w + 70, height: 160)) { c in
            let x: CGFloat = 35
            c.glow(CGPoint(x: x + w / 2, y: 78), min(78, w / 2 + 34), color: SKColor(hex: 0xFFA24D), alpha: 0.8)
            let p = CGMutablePath(); p.move(to: CGPoint(x: x + 12, y: 130))
            p.addQuadCurve(to: CGPoint(x: x + w * 0.26, y: 24), control: CGPoint(x: x - 12, y: 60)); p.addLine(to: CGPoint(x: x + w * 0.74, y: 24))
            p.addQuadCurve(to: CGPoint(x: x + w - 12, y: 130), control: CGPoint(x: x + w + 12, y: 60)); p.closeSubpath()
            c.fillStroke(p, fill: SKColor(hex: 0xFF8B4A), width: 5)
            c.saveGState(); c.addPath(p); c.clip(); c.glow(CGPoint(x: x + w / 2, y: 46), 80, color: SKColor(hex: 0xFFF0A8), alpha: 1)
            for k in 1..<4 { c.line(CGPoint(x: x, y: 24 + CGFloat(k) * 27), CGPoint(x: x + w, y: 24 + CGFloat(k) * 27), color: SKColor(hex: 0xC8502A, alpha: 0.6), width: 3) }
            c.restoreGState()
            c.roundRect(CGRect(x: x + w * 0.28, y: 12, width: w * 0.44, height: 14), 5, fill: Palette.candyRed)
            c.roundRect(CGRect(x: x, y: 128, width: w, height: 26), 10, fill: Palette.candyRed)
            c.setFillColor(Palette.gold.cgColor); c.fill(CGRect(x: x + 12, y: 138, width: w - 24, height: 5))
        }
    }
    /// A row of fairy bulbs on a wire. Group 0 warm, group 1 cool.
    static func fairy(_ w: CGFloat, group: Int, lit: Bool) -> SKTexture {
        tc.texture("tree.fairy\(Int(w)).\(group).\(lit)", size: CGSize(width: w + 40, height: 70)) { c in
            let col = group == 0 ? Palette.gold : SKColor(hex: 0x6FE3FF), n = max(2, Int(w / 40)), r = CGRect(x: 20, y: 24, width: w, height: 24)
            if lit { for i in 0..<n { c.glow(CGPoint(x: 20 + (CGFloat(i) + 0.5) * w / CGFloat(n), y: 34), 32, color: col, alpha: 0.7) } }
            c.setLineDash(phase: 0, lengths: lit ? [] : [8, 8])
            c.roundRect(r, 11, fill: lit ? col.withAlphaComponent(0.55) : col.withAlphaComponent(0.06), stroke: lit ? Palette.outline : col.withAlphaComponent(0.6), width: lit ? 4 : 2.5)
            c.setLineDash(phase: 0, lengths: [])
            for i in 0..<n { c.circle(CGPoint(x: 20 + (CGFloat(i) + 0.5) * w / CGFloat(n), y: 35), 12, fill: lit ? SKColor(hex: 0xFFFBE0) : Palette.navy, stroke: lit ? Palette.outline : col.withAlphaComponent(0.6), width: 3) }
        }
    }

    // MARK: Candles
    static func candle(_ v: Int) -> SKTexture {
        tc.texture("tree.candle\(v % 3)", size: CGSize(width: 64, height: 84)) { c in
            let h = [58.0, 46, 66][v % 3], col = [Palette.candyRed, Palette.scarfWhite, Palette.holly][v % 3]
            c.ellipse(CGRect(x: 4, y: 2, width: 56, height: 16), fill: Palette.gold)
            c.roundRect(CGRect(x: 15, y: 10, width: 34, height: h), 8, fill: col)
            let drip = v % 3 == 1 ? Palette.windowGlow : Palette.scarfWhite
            c.roundRect(CGRect(x: 13, y: h - 2, width: 38, height: 13), 6, fill: drip, width: 3); c.roundRect(CGRect(x: 20, y: h - 16, width: 8, height: 20), 4, fill: drip, width: 0)
            c.line(CGPoint(x: 32, y: h + 8), CGPoint(x: 32, y: h + 16), color: Palette.outline, width: 4)
        }
    }
    static let candleTops: [CGFloat] = [72, 60, 80]
    static func flame() -> SKTexture {
        tc.texture("tree.flame", size: CGSize(width: 90, height: 100)) { c in
            c.glow(CGPoint(x: 45, y: 42), 44, color: Palette.windowGlow, alpha: 0.9)
            for (s, col) in [(1.0, SKColor(hex: 0xFF8A2B)), (0.58, SKColor(hex: 0xFFF1A0))] {
                let p = CGMutablePath(); p.move(to: CGPoint(x: 45, y: 22 + 62 * s))
                p.addQuadCurve(to: CGPoint(x: 45, y: 20), control: CGPoint(x: 45 + 38 * s, y: 20 + 10 * s)); p.addQuadCurve(to: CGPoint(x: 45, y: 22 + 62 * s), control: CGPoint(x: 45 - 38 * s, y: 20 + 10 * s)); p.closeSubpath()
                c.fillStroke(p, fill: col, width: s == 1 ? 3.5 : 0)
            }
        }
    }

    // MARK: Creatures
    static func squirrel(aiming: Bool) -> SKTexture {        // facing right
        tc.texture("tree.squirrel\(aiming)", size: CGSize(width: 100, height: 100)) { c in
            let fur = SKColor(hex: 0xC56A35), pale = SKColor(hex: 0xF6D9B8)
            let tail = CGMutablePath(); tail.move(to: CGPoint(x: 36, y: 8)); tail.addCurve(to: CGPoint(x: 22, y: 84), control1: CGPoint(x: -14, y: 14), control2: CGPoint(x: -6, y: 84))
            tail.addCurve(to: CGPoint(x: 42, y: 34), control1: CGPoint(x: 52, y: 84), control2: CGPoint(x: 26, y: 56)); tail.closeSubpath()
            c.fillStroke(tail, fill: fur); c.saveGState(); c.addPath(tail); c.clip(); c.ellipse(CGRect(x: 6, y: 62, width: 34, height: 24), fill: pale, width: 0); c.restoreGState()
            c.ellipse(CGRect(x: 30, y: 4, width: 40, height: 48), fill: fur); c.ellipse(CGRect(x: 44, y: 8, width: 22, height: 34), fill: pale, width: 0)
            c.ellipse(CGRect(x: 34, y: 0, width: 24, height: 11), fill: fur, width: 3); c.ellipse(CGRect(x: 56, y: 0, width: 18, height: 10), fill: fur, width: 3)
            for x in [44.0, 62] { c.poly([CGPoint(x: x, y: 74), CGPoint(x: x + 10, y: 74), CGPoint(x: x + 5, y: 90)], fill: fur, width: 3) }
            c.circle(CGPoint(x: 57, y: 60), 20, fill: fur); c.ellipse(CGRect(x: 58, y: 46, width: 20, height: 14), fill: pale, width: 0)
            c.circle(CGPoint(x: 76, y: 58), 3.5, fill: Palette.outline, width: 0)
            EnemyArt.angryEyes(c, 61, 65, spacing: 11)
            c.poly([CGPoint(x: 42, y: 78), CGPoint(x: 72, y: 78), CGPoint(x: 50, y: 97)], fill: Palette.holly, width: 3); c.circle(CGPoint(x: 49, y: 96), 4, fill: Palette.snowWhite, width: 2)      // elf hat
            let hand = CGPoint(x: 82, y: aiming ? 70 : 28)
            c.line(CGPoint(x: 62, y: 34), hand, color: Palette.outline, width: 11); c.line(CGPoint(x: 62, y: 34), hand, color: fur, width: 6)
            cone(c, CGPoint(x: hand.x, y: hand.y + 8), 0.8)
        }
    }
    private static func cone(_ c: CGContext, _ p: CGPoint, _ s: CGFloat) {
        let w = 13 * s, h = 18 * s
        c.ellipse(CGRect(x: p.x - w, y: p.y - h, width: 2 * w, height: 2 * h), fill: Palette.wood, width: 3)
        for k in 0..<3 { let y = p.y - h * 0.5 + CGFloat(k) * h * 0.5; c.move(to: CGPoint(x: p.x - w * 0.7, y: y + 3)); c.addLine(to: CGPoint(x: p.x, y: y - 3)); c.addLine(to: CGPoint(x: p.x + w * 0.7, y: y + 3)) }
        c.setStrokeColor(SKColor(hex: 0xC99562).cgColor); c.setLineWidth(2.5); c.strokePath()
    }
    static func pinecone() -> SKTexture { tc.texture("tree.cone", size: CGSize(width: 44, height: 52)) { c in cone(c, CGPoint(x: 22, y: 26), 1.25) } }

    static func tangle(lit: Bool) -> SKTexture {
        tc.texture("tree.tangle\(lit)", size: CGSize(width: 110, height: 110)) { c in
            let m = CGPoint(x: 55, y: 55)
            if lit { c.glow(m, 55, color: Palette.gold, alpha: 0.9) }
            c.circle(m, 29, fill: SKColor(hex: 0x1E5C3B))
            c.saveGState(); c.addEllipse(in: CGRect(x: 26, y: 26, width: 58, height: 58)); c.clip()
            for k in 0..<7 { let a = CGFloat(k) * 0.9, d = CGFloat(k - 3) * 8; c.move(to: CGPoint(x: 55 + cos(a) * 40 - sin(a) * d, y: 55 + sin(a) * 40 + cos(a) * d)); c.addLine(to: CGPoint(x: 55 - cos(a) * 40 - sin(a) * d, y: 55 - sin(a) * 40 + cos(a) * d)) }
            c.setStrokeColor(SKColor(hex: 0x43A36B).cgColor); c.setLineWidth(4); c.strokePath(); c.restoreGState()
            for k in 0..<7 { let a = CGFloat(k) * 2 * .pi / 7 + 0.4, q = CGPoint(x: 55 + cos(a) * 28, y: 55 + sin(a) * 28); if lit { c.glow(q, 16, color: bulbs[k % 4], alpha: 1) }; c.circle(q, 7.5, fill: lit ? bulbs[k % 4] : SKColor(hex: 0x4A4660), width: 3) }
            EnemyArt.angryEyes(c, 55, 56, spacing: 18)
        }
    }
    static func gloomling() -> SKTexture {
        tc.texture("tree.gloomling", size: CGSize(width: 90, height: 90)) { c in
            c.glow(CGPoint(x: 45, y: 46), 45, color: gloomGlow, alpha: 0.6)
            let p = CGMutablePath(); p.move(to: CGPoint(x: 18, y: 18)); p.addCurve(to: CGPoint(x: 72, y: 18), control1: CGPoint(x: 14, y: 92), control2: CGPoint(x: 76, y: 92))
            for (i, x) in [63.0, 54, 45, 36, 27, 18].enumerated() { p.addLine(to: CGPoint(x: x, y: i % 2 == 0 ? 29 : 18)) }
            p.closeSubpath(); c.fillStroke(p, fill: gloom)
            for x in [37.0, 57] { c.ellipse(CGRect(x: x - 7, y: 43, width: 14, height: 18), fill: SKColor(hex: 0xF4E6FF), width: 0); c.circle(CGPoint(x: x + 2, y: 50), 4, fill: Palette.outline, width: 0) }
            c.move(to: CGPoint(x: 40, y: 37)); c.addQuadCurve(to: CGPoint(x: 54, y: 37), control: CGPoint(x: 47, y: 43)); c.setStrokeColor(Palette.outline.cgColor); c.setLineWidth(3); c.strokePath()
        }
    }

    // MARK: The star
    /// `healed` of its five points shine gold again; the rest are dark with gloom.
    static func star(healed: Int) -> SKTexture {
        tc.texture("tree.star\(healed)", size: CGSize(width: 220, height: 220)) { c in
            let m = CGPoint(x: 110, y: 106), well = healed >= 5
            c.glow(m, 108, color: well ? Palette.gold : gloomGlow, alpha: well ? 1 : 0.7)
            let pts = starPoints(m, 82, inner: 0.5, turn: well ? 0 : 0.16)
            c.poly(pts, fill: gloom, width: 10)
            for i in 0..<5 {
                let tip = pts[i * 2], a = pts[(i * 2 + 9) % 10], b = pts[i * 2 + 1], gold = i < healed
                for (q, col) in [(a, gold ? Palette.gold : gloom), (b, gold ? SKColor(hex: 0xE9A52A) : gloomDark)] { c.poly([tip, q, m], fill: col, width: 0) }
            }
            c.circle(m, 37, fill: well ? Palette.gold : SKColor(hex: 0x7F55B5), width: 0)
            if !well {      // cracks, fewer as it heals
                for k in healed..<5 { let a = CGFloat(k) * 1.25 + 0.5; c.move(to: CGPoint(x: m.x + cos(a) * 30, y: m.y + sin(a) * 30)); for j in 1...3 { let r = 30 + CGFloat(j) * 13, w = a + (j % 2 == 0 ? 0.14 : -0.12); c.addLine(to: CGPoint(x: m.x + cos(w) * r, y: m.y + sin(w) * r)) } }
                c.setStrokeColor(SKColor(hex: 0xE9D2FF).cgColor); c.setLineWidth(3.5); c.strokePath()
            }
            for x in [-14.0, 14] {
                c.ellipse(CGRect(x: m.x + x - 7, y: m.y - 2, width: 14, height: 18), fill: Palette.outline, width: 0); c.circle(CGPoint(x: m.x + x + 2, y: m.y + 11), 3, fill: .white, width: 0)
                if !well { c.line(CGPoint(x: m.x + x * 1.9, y: m.y + 18), CGPoint(x: m.x + x * 0.6, y: m.y + 25), color: Palette.outline, width: 4) }    // worried brows
            }
            if !well { c.circle(CGPoint(x: m.x + 17, y: m.y - 11), 4, fill: Palette.ice, width: 0) }
            c.move(to: CGPoint(x: m.x - 11, y: m.y - 16)); c.addQuadCurve(to: CGPoint(x: m.x + 11, y: m.y - 16), control: CGPoint(x: m.x, y: m.y + (well ? -28 : -5)))
            c.setStrokeColor(Palette.outline.cgColor); c.setLineWidth(4); c.strokePath()
        }
    }
    /// Pom's striped scarf, wrapped round the star's middle like a bandage.
    static func bandage() -> SKTexture {
        tc.texture("tree.bandage", size: CGSize(width: 150, height: 70)) { c in
            c.roundRect(CGRect(x: 14, y: 36, width: 122, height: 22), 10, fill: Palette.pomRed); c.roundRect(CGRect(x: 96, y: 4, width: 20, height: 44), 6, fill: Palette.pomRed)
            c.setFillColor(Palette.scarfWhite.cgColor); for x in stride(from: 26.0, to: 128, by: 20) { c.fill(CGRect(x: x, y: 39, width: 8, height: 16)) }; for y in [10.0, 24] { c.fill(CGRect(x: 99, y: y, width: 14, height: 6)) }
        }
    }
    static func bulb(lit: Bool) -> SKTexture {
        tc.texture("tree.bulb\(lit)", size: CGSize(width: 130, height: 140)) { c in
            let m = CGPoint(x: 65, y: 66)
            if lit { c.glow(m, 64, color: Palette.gold, alpha: 1) }
            c.ellipse(CGRect(x: 37, y: 28, width: 56, height: 72), fill: lit ? SKColor(hex: 0xFFE27A) : SKColor(hex: 0x4B4370))
            c.ellipse(CGRect(x: 47, y: 62, width: 12, height: 24), fill: SKColor.white.withAlphaComponent(lit ? 0.9 : 0.3), width: 0)
            c.roundRect(CGRect(x: 47, y: 14, width: 36, height: 20), 5, fill: Palette.gold)
            if !lit { c.setLineDash(phase: 0, lengths: [9, 8]); c.setStrokeColor(Palette.gold.withAlphaComponent(0.85).cgColor); c.setLineWidth(3.5); c.strokeEllipse(in: CGRect(x: 27, y: 17, width: 76, height: 94)) }
        }
    }
    static func shard() -> SKTexture {
        tc.texture("tree.shard", size: CGSize(width: 70, height: 50)) { c in      // points right
            c.glow(CGPoint(x: 36, y: 25), 30, color: gloomGlow, alpha: 0.9)
            c.poly([CGPoint(x: 64, y: 25), CGPoint(x: 34, y: 38), CGPoint(x: 10, y: 25), CGPoint(x: 34, y: 12)], fill: SKColor(hex: 0x9B62DC)); c.poly([CGPoint(x: 58, y: 25), CGPoint(x: 34, y: 33), CGPoint(x: 20, y: 25)], fill: SKColor(hex: 0xE3C4FF), width: 0)
        }
    }

    // MARK: Goal and power-up
    /// The big switch that turns on this part of the tree.
    static func goal() -> SKTexture {
        tc.texture("tree.goal", size: CGSize(width: 140, height: 200)) { c in
            c.glow(CGPoint(x: 70, y: 138), 62, color: Palette.gold, alpha: 0.9)
            c.roundRect(CGRect(x: 22, y: 2, width: 96, height: 78), 12, fill: Palette.holly); c.setFillColor(Palette.candyRed.cgColor); c.fill(CGRect(x: 60, y: 5, width: 20, height: 72)); c.fill(CGRect(x: 25, y: 32, width: 90, height: 16))
            c.ellipse(CGRect(x: 40, y: 94, width: 60, height: 80), fill: SKColor(hex: 0xFFE27A)); c.ellipse(CGRect(x: 51, y: 130, width: 13, height: 28), fill: .white, width: 0)
            c.roundRect(CGRect(x: 50, y: 76, width: 40, height: 24), 6, fill: Palette.gold)
            c.poly(starPoints(CGPoint(x: 70, y: 184), 15), fill: Palette.gold, width: 3)
        }
    }
    static func mittens(_ c: CGContext) {
        for (x, flip) in [(44.0, 1.0), (86.0, -1.0)] {
            c.saveGState(); c.translateBy(x: x, y: 64); c.scaleBy(x: flip, y: 1); c.rotate(by: 0.16)
            c.ellipse(CGRect(x: 6, y: -8, width: 16, height: 24), fill: Palette.holly); c.roundRect(CGRect(x: -15, y: -14, width: 28, height: 42), 13, fill: Palette.holly)
            c.setFillColor(Palette.holly.cgColor); c.fill(CGRect(x: 6, y: -4, width: 8, height: 14)); c.roundRect(CGRect(x: -17, y: -28, width: 32, height: 15), 6, fill: Palette.scarfWhite); c.restoreGState()
        }
        for (x, y) in [(40.0, 78.0), (90, 78), (65, 34)] { c.ellipse(CGRect(x: x - 4, y: y - 7, width: 8, height: 13), fill: SKColor(hex: 0xFFB84D), width: 2) }      // marmalade
    }

    // MARK: The view up the trunk: three layers that repeat every screen height
    static func layer(_ c: CGContext, _ t: Theme, _ i: Int) {
        let w = Backdrop.w, h = Backdrop.h
        let inside = t.id == "hollow", faint = Palette.outline.withAlphaComponent(0.35)
        /// Draws once for each place a thing shows when the layer repeats.
        func wrap(_ body: () -> Void) { for dy in [-h, 0, h] { c.saveGState(); c.translateBy(x: 0, y: dy); body(); c.restoreGState() } }
        /// A drooping fir bough reaching in from one side.
        func bough(_ y: CGFloat, left: Bool, length: CGFloat, thick: CGFloat, color: SKColor, seed: Int, lights: Bool) {
            let d: CGFloat = left ? 1 : -1, x0: CGFloat = left ? -30 : w + 30
            let p = CGMutablePath(); p.move(to: CGPoint(x: x0, y: y + thick))
            p.addQuadCurve(to: CGPoint(x: x0 + d * length, y: y - thick * 0.9), control: CGPoint(x: x0 + d * length * 0.6, y: y + thick * 0.8))
            let n = max(4, Int(length / 46))
            for k in 0...n { let f = 1 - CGFloat(k) / CGFloat(n), x = x0 + d * length * f, b = y - thick * (0.9 * f * f + 0.15); p.addLine(to: CGPoint(x: x + d * 8, y: b - thick * 0.75)); p.addLine(to: CGPoint(x: x - d * 20, y: b - thick * 0.1)) }
            p.closeSubpath(); c.fillStroke(p, fill: color, stroke: faint, width: 3)
            let snow = CGMutablePath(); snow.move(to: CGPoint(x: x0, y: y + thick)); snow.addQuadCurve(to: CGPoint(x: x0 + d * length * 0.9, y: y - thick * 0.5), control: CGPoint(x: x0 + d * length * 0.58, y: y + thick * 0.84))
            c.addPath(snow); c.setStrokeColor(Palette.snowWhite.withAlphaComponent(t.id == "frost" ? 0.75 : 0.4).cgColor); c.setLineWidth(t.id == "frost" ? 12 : 7); c.strokePath()
            guard lights else { return }
            for k in 1...4 { let f = CGFloat(k) * 0.21, q = CGPoint(x: x0 + d * length * f, y: y - thick * (0.9 * f * f + 0.75)), col = bulbs[(k + seed) % 4]; c.glow(q, 22, color: col, alpha: 0.7); c.circle(q, 7, fill: col, stroke: faint, width: 2) }
        }
        switch i {
        case 0:
            if inside { for k in 0..<26 { let x = CGFloat(k) * 52 + CGFloat(hash2(k, 3) * 30); c.line(CGPoint(x: x, y: 0), CGPoint(x: x, y: h), color: t.far.withAlphaComponent(0.6), width: CGFloat(8 + hash2(k, 4) * 20)) } }
            else { wrap { for k in 0..<6 { bough(CGFloat(k) * 120 + 40, left: k % 2 == 0, length: CGFloat(420 + hash2(k, 1) * 220), thick: 46, color: t.far, seed: k, lights: false) } } }
        case 1:
            let m = w / 2, half: CGFloat = inside ? 520 : 150
            if inside {          // the curved inner walls of the trunk, with knotholes looking out at the night
                for s in [-1.0, 1.0] { let x = m + s * half; c.setFillColor(t.mid.cgColor); c.fill(CGRect(x: s < 0 ? 0 : x, y: 0, width: w - half - m, height: h)); c.line(CGPoint(x: x, y: -5), CGPoint(x: x, y: h + 5), color: faint, width: 6) }
            } else { c.setFillColor(t.mid.cgColor); c.fill(CGRect(x: m - half, y: 0, width: 2 * half, height: h)); for s in [-1.0, 1.0] { c.line(CGPoint(x: m + s * half, y: -5), CGPoint(x: m + s * half, y: h + 5), color: faint, width: 5) } }
            wrap { for k in 0..<22 {     // bark
                let side = inside ? (k % 2 == 0 ? hash2(k, 1) * (w / 2 - half) : w - hash2(k, 1) * (w / 2 - half)) : m - half + 14 + hash2(k, 1) * (2 * half - 28), y = hash2(k, 2) * h
                c.line(CGPoint(x: side, y: y), CGPoint(x: side + 4, y: y + 60 + hash2(k, 5) * 60), color: Palette.outline.withAlphaComponent(0.22), width: 6)
            } }
            let holes: [(CGFloat, CGFloat)] = inside ? [(60, 210), (w - 66, 520)] : [(m - 40, 180), (m + 54, 530)]
            for (x, y) in holes {
                c.glow(CGPoint(x: x, y: y), 90, color: inside ? Palette.ice : t.glow, alpha: 0.5)
                c.ellipse(CGRect(x: x - 30, y: y - 40, width: 60, height: 80), fill: inside ? SKColor(hex: 0x2B3F78) : t.glow.withAlphaComponent(0.85), stroke: Palette.outline.withAlphaComponent(0.6), width: 5)
                if inside { for k in 0..<4 { c.circle(CGPoint(x: x - 14 + hash2(k, 7) * 28, y: y - 22 + hash2(k, 8) * 44), 2.5, fill: .white, width: 0) } }
                else { c.line(CGPoint(x: x, y: y - 40), CGPoint(x: x, y: y + 40), color: Palette.outline.withAlphaComponent(0.6), width: 4); c.line(CGPoint(x: x - 30, y: y), CGPoint(x: x + 30, y: y), color: Palette.outline.withAlphaComponent(0.6), width: 4) }     // somebody's window
            }
        default:
            if inside {
                for k in 0..<5 { let x = CGFloat(hash2(k, 11)) * w, y = CGFloat(hash2(k, 12)) * (h - 160) + 80; c.glow(CGPoint(x: x, y: y), 60, color: t.glow, alpha: 0.35); c.circle(CGPoint(x: x, y: y), 5, fill: t.glow, width: 0) }     // glow-worms
            } else {
                wrap { for k in 0..<4 { bough(CGFloat(k) * 180 + 100, left: k % 2 == 1, length: CGFloat(260 + hash2(k, 21) * 150), thick: 54, color: t.near, seed: k, lights: t.id != "frost") } }
                if t.id == "candles" { wrap { for k in 0..<4 { let left = k % 2 == 1, q = CGPoint(x: left ? 120 : w - 120, y: CGFloat(k) * 180 + 156); c.glow(CGPoint(x: q.x, y: q.y + 40), 60, color: Palette.windowGlow, alpha: 0.7); c.roundRect(CGRect(x: q.x - 8, y: q.y - 10, width: 16, height: 40), 4, fill: Palette.scarfWhite.withAlphaComponent(0.9), stroke: faint, width: 2); c.ellipse(CGRect(x: q.x - 6, y: q.y + 30, width: 12, height: 22), fill: Palette.windowGlow, width: 0) } } }
            }
        }
    }

    /// The whole tree for the world map. The sections whose stages are done shine.
    static func map(lit: [Bool], healed: Bool) -> SKSpriteNode {
        let key = "map.tree." + lit.map { $0 ? "1" : "0" }.joined() + "\(healed)"
        return tc.sprite(key, size: CGSize(width: 1280, height: 720), anchor: .zero) { c in
            let g = CGMutablePath(); g.move(to: CGPoint(x: -20, y: -10)); g.addLine(to: CGPoint(x: -20, y: 120)); g.addQuadCurve(to: CGPoint(x: 1300, y: 120), control: CGPoint(x: 640, y: 200)); g.addLine(to: CGPoint(x: 1300, y: -10)); g.closeSubpath()
            c.fillStroke(g, fill: Palette.snowWhite, width: 6)
            c.roundRect(CGRect(x: 590, y: 120, width: 100, height: 70), 8, fill: Palette.wood)
            for k in 0..<6 {        // six tiers, one for each climbing stage
                let y = 130 + CGFloat(k) * 64, half = 350 - CGFloat(k) * 52, on = lit.indices.contains(k) && lit[k]
                let p = CGMutablePath(); p.move(to: CGPoint(x: 640, y: y + 150)); p.addQuadCurve(to: CGPoint(x: 640 + half, y: y), control: CGPoint(x: 640 + half * 0.4, y: y + 46))
                for j in 0..<8 { let x = 640 + half - CGFloat(j + 1) * half / 4; p.addQuadCurve(to: CGPoint(x: x, y: y), control: CGPoint(x: x + half / 8, y: y - 24)) }
                p.addQuadCurve(to: CGPoint(x: 640, y: y + 150), control: CGPoint(x: 640 - half * 0.4, y: y + 46)); p.closeSubpath()
                c.fillStroke(p, fill: on ? SKColor(hex: 0x2B9457) : SKColor(hex: 0x1C4F45), width: 5)
                for j in 0..<9 { let f = CGFloat(j) / 8 * 2 - 1, q = CGPoint(x: 640 + f * (half - 34), y: y + 16 + (1 - f * f) * 20), col = bulbs[(j + k) % 4]; if on { c.glow(q, 24, color: col, alpha: 1) }; c.circle(q, 7, fill: on ? col : SKColor(hex: 0x3A3A5A), width: 2.5) }
            }
            let s = CGPoint(x: 640, y: 606); c.glow(s, 70, color: healed ? Palette.gold : gloomGlow, alpha: 0.9); c.poly(starPoints(s, 36, turn: healed ? 0 : 0.2), fill: healed ? Palette.gold : gloom, width: 5)
        }
    }
    /// The tree as it shoots up in the cutscene: tall enough to leave the screen.
    static func tallTree() -> SKSpriteNode {
        tc.sprite("tree.tall", size: CGSize(width: 420, height: 900), anchor: CGPoint(x: 0.5, y: 0)) { c in
            c.roundRect(CGRect(x: 180, y: 0, width: 60, height: 70), 6, fill: Palette.wood)
            for k in 0..<9 { let y = 40 + CGFloat(k) * 88, half = 200 - CGFloat(k) * 18; c.poly([CGPoint(x: 210 - half, y: y), CGPoint(x: 210 + half, y: y), CGPoint(x: 210, y: y + 170)], fill: SKColor(hex: k % 2 == 0 ? 0x1C5A45 : 0x236B50), width: 5); for j in 0..<5 { c.circle(CGPoint(x: 210 - half + 24 + CGFloat(j) * (half - 24) / 2, y: y + 14), 6, fill: SKColor(hex: 0x3A3A5A), width: 2.5) } }
        }
    }
}
