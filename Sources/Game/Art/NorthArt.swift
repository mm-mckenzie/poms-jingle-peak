import SpriteKit

/// World 3, the road north: sea ice, tundra creatures, aurora light, Santa's workshop and the sky.
/// Original designs in the same thick-outline cartoon style.
enum NorthArt {
    static let tc = TextureCache.shared
    static let auroraColors = [SKColor(hex: 0x5CF2B0), SKColor(hex: 0xFF7FD1), SKColor(hex: 0x7FB8FF)]
    static let gloomGrey = SKColor(hex: 0x5E3E7A)

    // ── the frozen sea ──
    static func floe(_ w: CGFloat) -> SKTexture {
        tc.texture("n.floe\(Int(w))", size: CGSize(width: w + 8, height: 44)) { c in
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 6, y: 30)); p.addLine(to: CGPoint(x: 12, y: 40)); p.addLine(to: CGPoint(x: w - 4, y: 40))
            p.addLine(to: CGPoint(x: w + 2, y: 30)); p.addLine(to: CGPoint(x: w - 8, y: 6)); p.addLine(to: CGPoint(x: 16, y: 4)); p.closeSubpath()
            c.fillStroke(p, fill: SKColor(hex: 0xBFE6F7))
            c.roundRect(CGRect(x: 12, y: 28, width: w - 16, height: 10), 5, fill: Palette.snowWhite, width: 0)
            c.line(CGPoint(x: w * 0.3, y: 20), CGPoint(x: w * 0.42, y: 12), color: SKColor(hex: 0x8FC7E2), width: 3)
            c.line(CGPoint(x: w * 0.7, y: 22), CGPoint(x: w * 0.62, y: 14), color: SKColor(hex: 0x8FC7E2), width: 3)
        }
    }
    static func seal(up: Bool) -> SKTexture {
        tc.texture("n.seal\(up)", size: CGSize(width: 80, height: 64)) { c in
            c.ellipse(CGRect(x: 4, y: 2, width: 72, height: 16), fill: SKColor(hex: 0x1C4E7A))          // the hole
            guard up else { c.ellipse(CGRect(x: 26, y: 6, width: 28, height: 8), fill: SKColor(hex: 0x86A9C9), width: 0); return }
            c.roundRect(CGRect(x: 18, y: 8, width: 44, height: 50), 22, fill: SKColor(hex: 0x9AA7B8))
            c.ellipse(CGRect(x: 24, y: 8, width: 32, height: 26), fill: SKColor(hex: 0xD9E0E8), width: 0)
            for x in [32.0, 48] { c.circle(CGPoint(x: x, y: 44), 4.5, fill: Palette.coal, width: 0); c.circle(CGPoint(x: x + 1.5, y: 45.5), 1.5, fill: .white, width: 0) }
            c.ellipse(CGRect(x: 34, y: 32, width: 12, height: 8), fill: Palette.coal, width: 0)
            for s in [-1.0, 1.0] { c.line(CGPoint(x: 40 + 6 * s, y: 34), CGPoint(x: 40 + 18 * s, y: 36), color: Palette.outline, width: 2) }
            c.poly([CGPoint(x: 18, y: 22), CGPoint(x: 6, y: 14), CGPoint(x: 20, y: 12)], fill: SKColor(hex: 0x7E8C9F), width: 2.5)
            c.poly([CGPoint(x: 62, y: 22), CGPoint(x: 74, y: 14), CGPoint(x: 60, y: 12)], fill: SKColor(hex: 0x7E8C9F), width: 2.5)
        }
    }

    // ── the tundra ──
    static func hare(frame: Int) -> SKTexture {   // facing right
        tc.texture("n.hare\(frame)", size: CGSize(width: 70, height: 64)) { c in
            let leap = frame == 1
            c.ellipse(CGRect(x: 8, y: leap ? 14 : 6, width: 44, height: 30), fill: Palette.snowWhite)
            c.circle(CGPoint(x: 10, y: leap ? 30 : 22), 7, fill: Palette.scarfWhite, width: 2.5)
            c.ellipse(CGRect(x: leap ? 2 : 10, y: leap ? 6 : 2, width: 26, height: 10), fill: Palette.snowWhite, width: 2.5)     // back foot
            c.circle(CGPoint(x: 52, y: leap ? 40 : 34), 14, fill: Palette.snowWhite)
            for (dx, r) in [(-4.0, 0.25), (4.0, -0.1)] {
                let ear = CGMutablePath(); let base = CGPoint(x: 50 + dx, y: (leap ? 50 : 44))
                ear.addEllipse(in: CGRect(x: -6, y: 0, width: 12, height: 30), transform: CGAffineTransform(translationX: base.x, y: base.y).rotated(by: r))
                c.fillStroke(ear, fill: Palette.snowWhite, width: 2.5)
            }
            EnemyArt.angryEyes(c, 56, leap ? 42 : 36, spacing: 10)
            c.circle(CGPoint(x: 66, y: leap ? 36 : 30), 3, fill: SKColor(hex: 0xFF9CB4), width: 1.5)
        }
    }
    static func gustStreak() -> SKTexture {
        tc.texture("n.streak", size: CGSize(width: 60, height: 8)) { c in c.roundRect(CGRect(x: 2, y: 2, width: 56, height: 4), 2, fill: .white, width: 0) }
    }

    // ── the aurora ──
    static func bridge(_ w: CGFloat, color: Int) -> SKTexture {
        tc.texture("n.bridge\(Int(w)).\(color)", size: CGSize(width: w + 8, height: 34)) { c in
            let col = auroraColors[color % 3]
            c.roundRect(CGRect(x: 2, y: 4, width: w + 4, height: 26), 13, fill: col.withAlphaComponent(0.35), stroke: col, width: 3)
            c.roundRect(CGRect(x: 8, y: 14, width: w - 8, height: 8), 4, fill: SKColor.white.withAlphaComponent(0.85), width: 0)
            for x in stride(from: 20.0, to: Double(w), by: 40) { c.circle(CGPoint(x: x, y: 18), 3, fill: .white, width: 0) }
        }
    }

    // ── the workshop ──
    static func pressHead() -> SKTexture {
        tc.texture("n.press", size: CGSize(width: 108, height: 72)) { c in
            c.roundRect(CGRect(x: 4, y: 4, width: 100, height: 46), 6, fill: Palette.candyRed)
            c.setFillColor(Palette.gold.cgColor); for x in stride(from: 14.0, to: 100, by: 22) { c.fill(CGRect(x: x, y: 8, width: 8, height: 38)) }
            c.roundRect(CGRect(x: 2, y: 2, width: 104, height: 12), 4, fill: SKColor(hex: 0x5A4A6A))
            c.roundRect(CGRect(x: 30, y: 48, width: 48, height: 20), 5, fill: SKColor(hex: 0x8A8FA6))
        }
    }
    static func lever(pulled: Bool) -> SKTexture {
        tc.texture("n.lever\(pulled)", size: CGSize(width: 64, height: 80)) { c in
            let tip = pulled ? CGPoint(x: 52, y: 52) : CGPoint(x: 12, y: 62)
            c.line(CGPoint(x: 32, y: 18), tip, color: Palette.outline, width: 11)
            c.line(CGPoint(x: 32, y: 18), tip, color: SKColor(hex: 0x9AA0B8), width: 6)
            c.circle(tip, 10, fill: pulled ? Palette.holly : Palette.candyRed)
            c.roundRect(CGRect(x: 10, y: 2, width: 44, height: 20), 6, fill: SKColor(hex: 0x6B4E3A))
        }
    }
    static func soldier(frame: Int) -> SKTexture {   // facing right
        tc.texture("n.soldier\(frame)", size: CGSize(width: 64, height: 88)) { c in
            let step: CGFloat = frame == 0 ? 4 : -4
            c.roundRect(CGRect(x: 20 + step, y: 2, width: 11, height: 26), 4, fill: Palette.navy)
            c.roundRect(CGRect(x: 33 - step, y: 2, width: 11, height: 26), 4, fill: Palette.navy)
            c.roundRect(CGRect(x: 16, y: 24, width: 32, height: 30), 6, fill: Palette.candyRed)
            c.line(CGPoint(x: 18, y: 50), CGPoint(x: 46, y: 28), color: Palette.scarfWhite, width: 4)
            c.circle(CGPoint(x: 32, y: 62), 11, fill: SKColor(hex: 0xF6C6A8))
            c.circle(CGPoint(x: 36, y: 64), 2.5, fill: Palette.coal, width: 0)
            c.circle(CGPoint(x: 38, y: 58), 3, fill: SKColor(hex: 0xFF9C8A), width: 0)
            c.roundRect(CGRect(x: 21, y: 68, width: 22, height: 18), 5, fill: Palette.coal)           // tall hat
            c.roundRect(CGRect(x: 18, y: 66, width: 28, height: 6), 3, fill: Palette.gold, width: 2)
            c.line(CGPoint(x: 50, y: 22), CGPoint(x: 50, y: 70), color: Palette.outline, width: 5)       // wooden rifle-less pole with a flag
            c.poly([CGPoint(x: 51, y: 70), CGPoint(x: 62, y: 66), CGPoint(x: 51, y: 61)], fill: Palette.gold, width: 2)
        }
    }
    static func tapeBug(frame: Int) -> SKTexture {
        tc.texture("n.tape\(frame)", size: CGSize(width: 64, height: 46)) { c in
            for i in 0..<3 { let x = 18 + CGFloat(i) * 14, k: CGFloat = (i + frame) % 2 == 0 ? 4 : -4
                c.line(CGPoint(x: x, y: 12), CGPoint(x: x + k, y: 2), color: Palette.outline, width: 3) }
            c.circle(CGPoint(x: 32, y: 24), 19, fill: SKColor(hex: 0xE8D9A8))
            c.circle(CGPoint(x: 32, y: 24), 8, fill: SKColor(hex: 0x8A7A55))
            c.poly([CGPoint(x: 48, y: 16), CGPoint(x: 62, y: 10), CGPoint(x: 60, y: 18)], fill: SKColor(hex: 0xF2E8C4, alpha: 0.9), width: 2)
            EnemyArt.angryEyes(c, 34, 34, spacing: 12)
        }
    }
    static func paperChute() -> SKTexture {
        tc.texture("n.chute", size: CGSize(width: 90, height: 96)) { c in
            c.roundRect(CGRect(x: 8, y: 4, width: 74, height: 84), 10, fill: SKColor(hex: 0x7A4A2E))
            c.roundRect(CGRect(x: 18, y: 6, width: 54, height: 52), 26, fill: SKColor(hex: 0x2A1A14))
            c.roundRect(CGRect(x: 4, y: 74, width: 82, height: 18), 6, fill: Palette.gold)
        }
    }
    static func paperRoll(_ v: Int) -> SKTexture {
        tc.texture("n.roll\(v % 3)", size: CGSize(width: 60, height: 60)) { c in
            let col = [Palette.candyRed, Palette.holly, SKColor(hex: 0x4D6BD8)][v % 3]
            c.circle(CGPoint(x: 30, y: 30), 27, fill: col)
            let p = CGMutablePath(); var r: CGFloat = 22; var a: CGFloat = 0
            p.move(to: CGPoint(x: 30 + r, y: 30))
            while r > 4 { a += 0.3; r -= 0.45; p.addLine(to: CGPoint(x: 30 + cos(a) * r, y: 30 + sin(a) * r)) }
            c.addPath(p); c.setStrokeColor(Palette.gold.cgColor); c.setLineWidth(3); c.strokePath()
        }
    }
    static func ribbonSeat(_ w: CGFloat) -> SKTexture {
        tc.texture("n.ribbon\(Int(w))", size: CGSize(width: w + 20, height: 90)) { c in
            c.roundRect(CGRect(x: 6, y: 4, width: w + 8, height: 18), 8, fill: Palette.candyRed)
            c.setFillColor(Palette.gold.cgColor); for x in stride(from: 14.0, to: Double(w), by: 20) { c.fill(CGRect(x: x, y: 7, width: 6, height: 12)) }
            let mid = (w + 20) / 2
            c.line(CGPoint(x: 14, y: 20), CGPoint(x: mid, y: 70), color: Palette.gold, width: 3)
            c.line(CGPoint(x: w + 6, y: 20), CGPoint(x: mid, y: 70), color: Palette.gold, width: 3)
            c.poly([CGPoint(x: mid, y: 72), CGPoint(x: mid - 22, y: 86), CGPoint(x: mid - 22, y: 62)], fill: Palette.candyRed, width: 2.5)   // bow
            c.poly([CGPoint(x: mid, y: 72), CGPoint(x: mid + 22, y: 86), CGPoint(x: mid + 22, y: 62)], fill: Palette.candyRed, width: 2.5)
            c.circle(CGPoint(x: mid, y: 72), 6, fill: Palette.gold, width: 2)
        }
    }

    // ── the sky ──
    static func gloomCloud() -> SKTexture {
        tc.texture("n.gcloud", size: CGSize(width: 150, height: 104)) { c in
            for (x, y, r) in [(40.0, 40.0, 30.0), (75, 56, 38), (110, 42, 30), (75, 30, 30)] { c.circle(CGPoint(x: x, y: y), r, fill: TreeArt.gloom) }
            for (x, y, r) in [(40.0, 40.0, 26.0), (75, 56, 34), (110, 42, 26), (75, 30, 26)] { c.circle(CGPoint(x: x, y: y), r, fill: TreeArt.gloom, width: 0) }
            EnemyArt.angryEyes(c, 75, 50, spacing: 26)
            c.line(CGPoint(x: 64, y: 32), CGPoint(x: 86, y: 32), color: Palette.outline, width: 3)
        }
    }
    static func plane() -> SKSpriteNode {   // facing right, Pom sits in the cockpit
        tc.sprite("n.plane", size: CGSize(width: 190, height: 90), anchor: CGPoint(x: 0.5, y: 0.3)) { c in
            c.poly([CGPoint(x: 12, y: 40), CGPoint(x: 4, y: 74), CGPoint(x: 30, y: 74), CGPoint(x: 44, y: 44)], fill: Palette.candyRed)     // tail
            c.roundRect(CGRect(x: 14, y: 18, width: 150, height: 40), 20, fill: Palette.candyRed)                                       // body
            c.roundRect(CGRect(x: 40, y: 22, width: 90, height: 10), 5, fill: Palette.scarfWhite, width: 0)
            c.roundRect(CGRect(x: 54, y: 4, width: 70, height: 16), 7, fill: SKColor(hex: 0xC02A3A))                                     // wing
            c.circle(CGPoint(x: 168, y: 38), 12, fill: Palette.gold)
            c.roundRect(CGRect(x: 172, y: 6, width: 8, height: 64), 4, fill: SKColor(hex: 0xBFC6D9))                                      // propeller
            c.roundRect(CGRect(x: 60, y: 54, width: 50, height: 8), 4, fill: SKColor(hex: 0x7A2A2A))                                     // cockpit rim
        }
    }
    /// A hoop of fairy lights in the sky: a checkpoint for the plane. Fly through anywhere on its line.
    static func hoop(lit: Bool) -> SKTexture {
        tc.texture("n.hoop\(lit)", size: CGSize(width: 110, height: 200)) { c in
            c.ellipse(CGRect(x: 16, y: 10, width: 78, height: 180), fill: .clear, stroke: Palette.outline, width: 14)
            c.ellipse(CGRect(x: 16, y: 10, width: 78, height: 180), fill: .clear, stroke: lit ? Palette.gold : Palette.navy, width: 8)
            for i in 0..<10 {
                let a = Double(i) / 10 * 2 * .pi
                c.circle(CGPoint(x: 55 + cos(a) * 39, y: 100 + sin(a) * 90), 6, fill: lit ? [Palette.candyRed, Palette.gold, Palette.mint][i % 3] : SKColor(hex: 0x5A6480), width: 2)
            }
        }
    }
    static func boots() -> SKSpriteNode {
        tc.sprite("n.boots", size: CGSize(width: 70, height: 26), anchor: CGPoint(x: 0.5, y: 0)) { c in
            for x in [8.0, 38] {
                c.roundRect(CGRect(x: x, y: 2, width: 26, height: 18), 8, fill: Palette.berry)
                c.circle(CGPoint(x: x + 13, y: 20), 4, fill: Palette.gold, width: 2)
            }
        }
    }

    // ── Santa's fight ──
    static func gloomPresent(returned: Bool) -> SKTexture {
        tc.texture("n.gpresent\(returned)", size: CGSize(width: 56, height: 56)) { c in
            c.roundRect(CGRect(x: 4, y: 4, width: 48, height: 40), 5, fill: returned ? Palette.gold : gloomGrey)
            c.roundRect(CGRect(x: 2, y: 36, width: 52, height: 12), 4, fill: returned ? Palette.candyRed : TreeArt.gloomDark)
            c.roundRect(CGRect(x: 23, y: 4, width: 10, height: 44), 3, fill: returned ? Palette.candyRed : SKColor(hex: 0x9A8AB0), width: 2)
            c.poly([CGPoint(x: 28, y: 48), CGPoint(x: 14, y: 56), CGPoint(x: 16, y: 44)], fill: returned ? Palette.candyRed : SKColor(hex: 0x9A8AB0), width: 2)
            c.poly([CGPoint(x: 28, y: 48), CGPoint(x: 42, y: 56), CGPoint(x: 40, y: 44)], fill: returned ? Palette.candyRed : SKColor(hex: 0x9A8AB0), width: 2)
        }
    }
    static func shockwave() -> SKTexture {
        tc.texture("n.wave", size: CGSize(width: 70, height: 52)) { c in
            let p = CGMutablePath(); p.move(to: CGPoint(x: 4, y: 4))
            p.addQuadCurve(to: CGPoint(x: 66, y: 4), control: CGPoint(x: 34, y: 96)); p.addQuadCurve(to: CGPoint(x: 4, y: 4), control: CGPoint(x: 34, y: 40))
            c.fillStroke(p, fill: TreeArt.gloomGlow)
        }
    }
}
