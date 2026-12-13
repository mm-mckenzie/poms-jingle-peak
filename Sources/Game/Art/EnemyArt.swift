import SpriteKit

/// Original enemy and object designs, drawn in the thick-outline cartoon style.
enum EnemyArt {
    static let tc = TextureCache.shared

    static func angryEyes(_ c: CGContext, _ cx: CGFloat, _ cy: CGFloat, spacing: CGFloat = 14) {
        for s in [-1.0, 1.0] {
            let x = cx + CGFloat(s) * spacing / 2
            c.circle(CGPoint(x: x, y: cy), 5, fill: .white, width: 2.5)
            c.circle(CGPoint(x: x + 1, y: cy - 1), 2.5, fill: Palette.coal, width: 0)
            c.line(CGPoint(x: x - 6 * CGFloat(s), y: cy + 9), CGPoint(x: x + 4 * CGFloat(s), y: cy + 5), color: Palette.outline, width: 3)
        }
    }

    static func grumpyGift(frame: Int) -> SKTexture {
        tc.texture("en.gift\(frame)", size: CGSize(width: 72, height: 72)) { c in
            let footY: CGFloat = frame == 0 ? 4 : 7
            c.ellipse(CGRect(x: 14, y: footY, width: 16, height: 10), fill: Palette.coal, width: 2)
            c.ellipse(CGRect(x: 42, y: 11 - footY, width: 16, height: 10), fill: Palette.coal, width: 2)
            c.roundRect(CGRect(x: 8, y: 10, width: 56, height: 46), 6, fill: Palette.candyRed)
            c.setFillColor(Palette.gold.cgColor); c.fill(CGRect(x: 32, y: 12, width: 8, height: 42))
            c.roundRect(CGRect(x: 5, y: 44, width: 62, height: 14), 4, fill: Palette.candyRed)
            c.setFillColor(Palette.gold.cgColor); c.fill(CGRect(x: 32, y: 46, width: 8, height: 10))
            c.ellipse(CGRect(x: 18, y: 56, width: 18, height: 12), fill: Palette.gold, width: 3)
            c.ellipse(CGRect(x: 36, y: 56, width: 18, height: 12), fill: Palette.gold, width: 3)
            angryEyes(c, 36, 32, spacing: 24)
            c.line(CGPoint(x: 28, y: 18), CGPoint(x: 44, y: 18), color: Palette.outline, width: 3)
        }
    }
    static func hollyHedgehog(frame: Int) -> SKTexture {
        tc.texture("en.hedge\(frame)", size: CGSize(width: 76, height: 62)) { c in
            // holly-leaf spikes
            for i in 0..<7 {
                let a = CGFloat.pi * (0.15 + 0.7 * CGFloat(i) / 6)
                let cx = 38 - cos(a) * 26, cy = 22 + sin(a) * 22
                c.poly([CGPoint(x: cx - 7, y: cy), CGPoint(x: cx + cos(a) * -18, y: cy + sin(a) * 18), CGPoint(x: cx + 7, y: cy)], fill: Palette.holly, width: 3)
            }
            c.ellipse(CGRect(x: 10, y: 6, width: 56, height: 40), fill: SKColor(hex: 0x8A5A3A))
            c.ellipse(CGRect(x: 40, y: 8, width: 30, height: 26), fill: SKColor(hex: 0xE8C39A))
            c.circle(CGPoint(x: 68, y: 20), 6, fill: Palette.berry, width: 2.5)
            c.circle(CGPoint(x: 52, y: 26), 4, fill: Palette.coal, width: 0)
            c.line(CGPoint(x: 46, y: 33), CGPoint(x: 56, y: 30), color: Palette.outline, width: 3)
            let fy: CGFloat = frame == 0 ? 2 : 4
            c.ellipse(CGRect(x: 18, y: fy, width: 12, height: 8), fill: SKColor(hex: 0x5A3A26), width: 2)
            c.ellipse(CGRect(x: 44, y: 6 - fy, width: 12, height: 8), fill: SKColor(hex: 0x5A3A26), width: 2)
        }
    }
    static func jingleBat(frame: Int) -> SKTexture {
        tc.texture("en.bat\(frame)", size: CGSize(width: 96, height: 64)) { c in
            let up = frame == 0
            for s in [-1.0, 1.0] {
                let sx = CGFloat(s)
                let p = CGMutablePath()
                p.move(to: CGPoint(x: 48 + sx * 10, y: 34))
                p.addLine(to: CGPoint(x: 48 + sx * 44, y: up ? 56 : 18))
                p.addLine(to: CGPoint(x: 48 + sx * 34, y: up ? 40 : 14))
                p.addLine(to: CGPoint(x: 48 + sx * 26, y: up ? 46 : 8))
                p.addLine(to: CGPoint(x: 48 + sx * 16, y: 26))
                p.closeSubpath()
                c.fillStroke(p, fill: Palette.navy)
            }
            // golden bell body
            let b = CGMutablePath()
            b.move(to: CGPoint(x: 32, y: 14)); b.addLine(to: CGPoint(x: 64, y: 14))
            b.addCurve(to: CGPoint(x: 48, y: 52), control1: CGPoint(x: 62, y: 34), control2: CGPoint(x: 60, y: 52))
            b.addCurve(to: CGPoint(x: 32, y: 14), control1: CGPoint(x: 36, y: 52), control2: CGPoint(x: 34, y: 34))
            c.fillStroke(b, fill: Palette.gold)
            c.circle(CGPoint(x: 48, y: 11), 5, fill: Palette.gold, width: 2.5)
            c.poly([CGPoint(x: 38, y: 48), CGPoint(x: 42, y: 60), CGPoint(x: 45, y: 50)], fill: Palette.navy, width: 2)
            c.poly([CGPoint(x: 58, y: 48), CGPoint(x: 54, y: 60), CGPoint(x: 51, y: 50)], fill: Palette.navy, width: 2)
            angryEyes(c, 48, 32, spacing: 12)
        }
    }
    static func fruitcake(small: Bool) -> SKTexture {
        let s = small ? CGSize(width: 40, height: 34) : CGSize(width: 72, height: 62)
        return tc.texture(small ? "en.crumb" : "en.cake", size: s) { c in
            let k = s.width / 72
            c.ellipse(CGRect(x: 4 * k, y: 3 * k, width: 64 * k, height: 50 * k), fill: Palette.cake)
            // icing drip
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 10 * k, y: 38 * k))
            p.addQuadCurve(to: CGPoint(x: 62 * k, y: 38 * k), control: CGPoint(x: 36 * k, y: 62 * k))
            p.addLine(to: CGPoint(x: 54 * k, y: 30 * k))
            p.addQuadCurve(to: CGPoint(x: 44 * k, y: 32 * k), control: CGPoint(x: 49 * k, y: 22 * k))
            p.addLine(to: CGPoint(x: 24 * k, y: 32 * k))
            p.addQuadCurve(to: CGPoint(x: 14 * k, y: 30 * k), control: CGPoint(x: 18 * k, y: 22 * k))
            p.closeSubpath()
            c.fillStroke(p, fill: Palette.icing, width: 3 * k + 1)
            for (i, col) in [Palette.candyRed, Palette.holly, Palette.gold, Palette.candyRed].enumerated() {
                c.roundRect(CGRect(x: (14 + CGFloat(i) * 12) * k, y: (12 + CGFloat(i % 2) * 6) * k, width: 7 * k, height: 6 * k), 2, fill: col, width: 1.5)
            }
            c.circle(CGPoint(x: 36 * k, y: 56 * k), 5 * k, fill: Palette.berry, width: 2)
            angryEyes(c, 36 * k, 34 * k, spacing: 18 * k)
        }
    }
    static func snowball() -> SKTexture {
        tc.texture("en.snowball", size: CGSize(width: 104, height: 104)) { c in
            c.circle(CGPoint(x: 52, y: 52), 46, fill: Palette.snowWhite)
            c.setFillColor(Palette.snowShadow.cgColor)
            c.fillEllipse(in: CGRect(x: 26, y: 16, width: 40, height: 16)); c.fillEllipse(in: CGRect(x: 60, y: 50, width: 20, height: 12))
            c.circle(CGPoint(x: 40, y: 70), 6, fill: Palette.snowShadow, width: 0)
        }
    }
    static func icicle() -> SKTexture {
        tc.texture("en.icicle", size: CGSize(width: 36, height: 68)) { c in
            c.poly([CGPoint(x: 4, y: 66), CGPoint(x: 32, y: 66), CGPoint(x: 18, y: 2)], fill: SKColor(hex: 0xBDE7FA), width: 3)
            c.line(CGPoint(x: 14, y: 60), CGPoint(x: 17, y: 16), color: .white, width: 2.5)
        }
    }
    static func avalancheFront() -> SKTexture {
        tc.texture("en.avalanche", size: CGSize(width: 260, height: 720)) { c in
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 0, y: 0))
            for y in stride(from: 0, through: 720, by: 60) {
                p.addLine(to: CGPoint(x: 170 + 50 * sin(CGFloat(y) / 70), y: CGFloat(y)))
            }
            p.addLine(to: CGPoint(x: 0, y: 720)); p.closeSubpath()
            c.fillStroke(p, fill: Palette.snowWhite, width: 6)
            for i in 0..<14 {
                let y = CGFloat(i) * 52 + 20, x = 120 + 45 * sin(y / 70)
                c.circle(CGPoint(x: x, y: y), CGFloat(18 + hash2(i, 3) * 14), fill: Palette.snowShadow, width: 0)
            }
            // tumbling presents
            for i in 0..<5 {
                let y = CGFloat(60 + i * 140), x = CGFloat(150 + 40 * sin(Double(i)))
                let col = [Palette.candyRed, Palette.holly, Palette.gold][i % 3]
                c.saveGState(); c.translateBy(x: x, y: y); c.rotate(by: CGFloat(i) * 0.6)
                c.roundRect(CGRect(x: -20, y: -18, width: 40, height: 36), 4, fill: col)
                c.setFillColor(Palette.scarfWhite.cgColor); c.fill(CGRect(x: -4, y: -16, width: 8, height: 32))
                c.restoreGState()
            }
        }
    }
    static func peppermint() -> SKTexture {
        tc.texture("pk.mint", size: CGSize(width: 36, height: 36)) { c in
            c.circle(CGPoint(x: 18, y: 18), 14, fill: Palette.scarfWhite, width: 3)
            c.setFillColor(Palette.candyRed.cgColor)
            for k in 0..<4 {
                let a = CGFloat(k) * .pi / 2
                c.move(to: CGPoint(x: 18, y: 18))
                c.addArc(center: CGPoint(x: 18, y: 18), radius: 12, startAngle: a, endAngle: a + .pi / 4, clockwise: false)
                c.closePath()
            }
            c.fillPath()
            c.circle(CGPoint(x: 18, y: 18), 14, fill: .clear, width: 3)
        }
    }
    static func ornament() -> SKTexture {
        tc.texture("pk.ornament", size: CGSize(width: 56, height: 64)) { c in
            c.glow(CGPoint(x: 28, y: 26), 28, color: Palette.gold, alpha: 0.7)
            c.circle(CGPoint(x: 28, y: 26), 19, fill: Palette.gold)
            c.setStrokeColor(SKColor(hex: 0xD99A1E).cgColor); c.setLineWidth(3)
            c.move(to: CGPoint(x: 11, y: 30)); c.addQuadCurve(to: CGPoint(x: 45, y: 30), control: CGPoint(x: 28, y: 20)); c.strokePath()
            c.roundRect(CGRect(x: 21, y: 44, width: 14, height: 9), 2, fill: Palette.candyRed, width: 2.5)
            c.setFillColor(SKColor.white.withAlphaComponent(0.8).cgColor); c.fillEllipse(in: CGRect(x: 16, y: 30, width: 8, height: 10))
            // star sparkle
            c.poly([CGPoint(x: 46, y: 58), CGPoint(x: 49, y: 52), CGPoint(x: 55, y: 50), CGPoint(x: 49, y: 48), CGPoint(x: 46, y: 42), CGPoint(x: 43, y: 48), CGPoint(x: 37, y: 50), CGPoint(x: 43, y: 52)], fill: .white, width: 0)
        }
    }
    /// Power-ups float in a glowing bubble showing the thing itself (wrapped boxes are enemies or scenery).
    static func powerGift(_ power: PowerKind) -> SKTexture {
        tc.texture("pk.power.\(power.rawValue)", size: CGSize(width: 130, height: 130)) { c in
            let scarf = power == .gustScarf, col = Prompt.color(power)
            c.glow(CGPoint(x: 65, y: 65), 65, color: col, alpha: 0.8)
            c.circle(CGPoint(x: 65, y: 65), 50, fill: Palette.navy.withAlphaComponent(0.75), width: 5)
            c.setStrokeColor(col.cgColor); c.setLineWidth(5); c.strokeEllipse(in: CGRect(x: 18, y: 18, width: 94, height: 94))
            if power == .stickyMittens { TreeArt.mittens(c) } else if scarf {
                let p = CGMutablePath()               // a striped scarf blowing in the wind
                p.move(to: CGPoint(x: 28, y: 66)); p.addCurve(to: CGPoint(x: 102, y: 76), control1: CGPoint(x: 50, y: 98), control2: CGPoint(x: 78, y: 52))
                p.addLine(to: CGPoint(x: 100, y: 54)); p.addCurve(to: CGPoint(x: 30, y: 46), control1: CGPoint(x: 78, y: 32), control2: CGPoint(x: 52, y: 76)); p.closeSubpath()
                c.fillStroke(p, fill: Palette.pomRed, width: 4)
                for (x, y) in [(40.0, 60.0), (56, 64), (72, 54), (88, 50)] { c.roundRect(CGRect(x: x, y: y, width: 6, height: 14), 2, fill: Palette.scarfWhite, width: 0) }
                c.setStrokeColor(SKColor.white.cgColor); c.setLineWidth(4); c.setLineCap(.round)
                for (x, y, w) in [(36.0, 92.0, 34.0), (50, 30, 34)] { c.move(to: CGPoint(x: x, y: y)); c.addLine(to: CGPoint(x: x + w, y: y)); c.strokePath() }
            } else {
                c.poly([CGPoint(x: 34, y: 62), CGPoint(x: 34, y: 78), CGPoint(x: 14, y: 70)], fill: Palette.gold, width: 3)      // flame
                c.roundRect(CGRect(x: 32, y: 60, width: 22, height: 20), 6, fill: Palette.dusk, width: 4)
                c.roundRect(CGRect(x: 36, y: 50, width: 60, height: 13), 6, fill: Palette.candyRed, width: 4)
                let r = CGMutablePath(); r.move(to: CGPoint(x: 34, y: 40)); r.addLine(to: CGPoint(x: 88, y: 40)); r.addQuadCurve(to: CGPoint(x: 102, y: 56), control: CGPoint(x: 104, y: 40))
                c.addPath(r); c.setStrokeColor(Palette.gold.cgColor); c.setLineWidth(6); c.setLineCap(.round); c.strokePath()
            }
        }
    }
    static func checkpoint(lit: Bool) -> SKTexture {
        tc.texture("pk.check\(lit)", size: CGSize(width: 64, height: 140)) { c in
            if lit { c.glow(CGPoint(x: 32, y: 112), 34, color: Palette.windowGlow, alpha: 0.8) }
            c.roundRect(CGRect(x: 28, y: 2, width: 8, height: 100), 3, fill: Palette.candyRed, width: 3)
            c.setFillColor(Palette.scarfWhite.cgColor)
            for y in stride(from: 10.0, to: 96, by: 16) { c.fill(CGRect(x: 30, y: y, width: 4, height: 7)) }
            c.roundRect(CGRect(x: 18, y: 98, width: 28, height: 30), 6, fill: lit ? Palette.windowGlow : Palette.dusk)
            c.poly([CGPoint(x: 14, y: 128), CGPoint(x: 50, y: 128), CGPoint(x: 32, y: 138)], fill: Palette.holly, width: 3)
        }
    }
    /// Candy-cane post with a "!" board — warns of a pit ahead.
    static func sign() -> SKTexture {
        tc.texture("pk.sign", size: CGSize(width: 64, height: 110)) { c in
            c.roundRect(CGRect(x: 28, y: 2, width: 8, height: 70), 3, fill: Palette.candyRed, width: 3)
            c.setFillColor(Palette.scarfWhite.cgColor)
            for y in stride(from: 10.0, to: 66, by: 16) { c.fill(CGRect(x: 30, y: y, width: 4, height: 7)) }
            c.poly([CGPoint(x: 32, y: 106), CGPoint(x: 60, y: 62), CGPoint(x: 4, y: 62)], fill: Palette.gold, width: 4)
            c.roundRect(CGRect(x: 29, y: 78, width: 6, height: 16), 2, fill: Palette.outline, width: 0)
            c.circle(CGPoint(x: 32, y: 70), 3.5, fill: Palette.outline, width: 0)
        }
    }
    /// The star on top of the giant tree: dull gold until Old Drift is cheered up, then shining.
    static func treeStar(lit: Bool) -> SKTexture {
        tc.texture("pk.treestar\(lit)", size: CGSize(width: 140, height: 140)) { c in
            let cx: CGFloat = 70, cy: CGFloat = 70
            if lit { c.glow(CGPoint(x: cx, y: cy), 66, color: Palette.gold, alpha: 0.95) }
            var pts: [CGPoint] = []
            for i in 0..<10 {
                let a = CGFloat(i) * .pi / 5 + .pi / 2, r: CGFloat = i % 2 == 0 ? 44 : 19
                pts.append(CGPoint(x: cx + cos(a) * r, y: cy + sin(a) * r))
            }
            c.poly(pts, fill: lit ? Palette.gold : SKColor(hex: 0x8C7A4E), width: 4)
            if lit { c.circle(CGPoint(x: cx - 8, y: cy + 10), 5, fill: .white, width: 0) }
        }
    }
    static func goal() -> SKTexture {
        tc.texture("pk.goal", size: CGSize(width: 140, height: 200)) { c in
            // delivery chimney with wreath and a glowing star
            c.glow(CGPoint(x: 70, y: 180), 30, color: Palette.gold, alpha: 0.9)
            c.roundRect(CGRect(x: 28, y: 2, width: 84, height: 140), 6, fill: SKColor(hex: 0xB5523B))
            c.setStrokeColor(Palette.outline.withAlphaComponent(0.4).cgColor); c.setLineWidth(2)
            for y in stride(from: 20.0, to: 140, by: 20) { c.move(to: CGPoint(x: 30, y: y)); c.addLine(to: CGPoint(x: 110, y: y)) }
            c.strokePath()
            c.roundRect(CGRect(x: 18, y: 138, width: 104, height: 22), 6, fill: Palette.snowWhite)
            c.circle(CGPoint(x: 70, y: 80), 26, fill: Palette.holly)
            c.circle(CGPoint(x: 70, y: 80), 12, fill: SKColor(hex: 0xB5523B), width: 4)
            for k in 0..<3 { c.circle(CGPoint(x: 60 + CGFloat(k) * 10, y: 60), 4, fill: Palette.berry, width: 1.5) }
            c.poly([CGPoint(x: 70, y: 196), CGPoint(x: 75, y: 184), CGPoint(x: 88, y: 182), CGPoint(x: 78, y: 174), CGPoint(x: 82, y: 162), CGPoint(x: 70, y: 169), CGPoint(x: 58, y: 162), CGPoint(x: 62, y: 174), CGPoint(x: 52, y: 182), CGPoint(x: 65, y: 184)], fill: Palette.gold, width: 3)
        }
    }

    /// Old Drift: a big puffy storm cloud with a pouty face and bushy cloud eyebrows.
    static func oldDrift(mood: Int) -> SKTexture {
        tc.texture("boss.drift\(mood)", size: CGSize(width: 240, height: 190)) { c in
            let body = mood == 3 ? SKColor(hex: 0xD9E4F7) : [Palette.cloud, SKColor(hex: 0x9EB0D2), SKColor(hex: 0xB6C3DE)][min(mood, 2)]
            let puffs: [(CGFloat, CGFloat, CGFloat)] = [(60, 70, 46), (110, 92, 58), (170, 78, 48), (200, 56, 34), (36, 48, 32), (120, 48, 52)]
            for (x, y, r) in puffs { c.circle(CGPoint(x: x, y: y), r + 3, fill: Palette.outline, width: 0) }
            for (x, y, r) in puffs { c.circle(CGPoint(x: x, y: y), r, fill: body, width: 0) }
            c.setFillColor(Palette.cloudDark.withAlphaComponent(0.35).cgColor)
            c.fillEllipse(in: CGRect(x: 40, y: 14, width: 160, height: 34))
            // little cloud arms
            c.circle(CGPoint(x: 18, y: 90), 16, fill: body); c.circle(CGPoint(x: 222, y: 90), 16, fill: body)
            // eyebrows
            let browY: CGFloat = mood == 3 ? 132 : 126
            for s in [-1.0, 1.0] {
                let x = 120 + CGFloat(s) * 32
                let tilt: CGFloat = mood == 3 ? -6 : 8
                c.ellipse(CGRect(x: x - 20, y: browY - 8 + CGFloat(s) * 0, width: 40, height: 18), fill: Palette.snowWhite)
                c.line(CGPoint(x: x - 16, y: browY + (s < 0 ? -tilt : tilt) * 0.5), CGPoint(x: x + 16, y: browY - (s < 0 ? -tilt : tilt) * 0.5), color: Palette.outline.withAlphaComponent(0.4), width: 2)
            }
            // eyes
            for s in [-1.0, 1.0] {
                let x = 120 + CGFloat(s) * 30
                c.ellipse(CGRect(x: x - 11, y: 96, width: 22, height: 24), fill: .white, width: 3)
                c.circle(CGPoint(x: x + 2, y: 104), 6, fill: Palette.coal, width: 0)
            }
            // mouth: pout, or smile when happy
            if mood == 3 {
                let m = CGMutablePath(); m.move(to: CGPoint(x: 100, y: 78)); m.addQuadCurve(to: CGPoint(x: 140, y: 78), control: CGPoint(x: 120, y: 56))
                c.addPath(m); c.setStrokeColor(Palette.outline.cgColor); c.setLineWidth(5); c.strokePath()
                c.setFillColor(SKColor(hex: 0xFFB3B3, alpha: 0.8).cgColor)
                c.fillEllipse(in: CGRect(x: 70, y: 76, width: 22, height: 12)); c.fillEllipse(in: CGRect(x: 148, y: 76, width: 22, height: 12))
            } else {
                let m = CGMutablePath(); m.move(to: CGPoint(x: 104, y: 70)); m.addQuadCurve(to: CGPoint(x: 136, y: 70), control: CGPoint(x: 120, y: 86))
                c.addPath(m); c.setStrokeColor(Palette.outline.cgColor); c.setLineWidth(5); c.strokePath()
                c.ellipse(CGRect(x: 116, y: 62, width: 10, height: 8), fill: SKColor(hex: 0x6B88C9), width: 2)
            }
        }
    }

    static func windStreak() -> SKTexture {
        tc.texture("fx.wind", size: CGSize(width: 12, height: 60)) { c in
            c.setFillColor(SKColor.white.withAlphaComponent(0.6).cgColor)
            c.fill(CGRect(x: 4, y: 2, width: 4, height: 56))
        }
    }

    static func marshmallow() -> SKTexture {
        tc.texture("pk.marsh", size: CGSize(width: 96, height: 60)) { c in
            c.roundRect(CGRect(x: 6, y: 4, width: 84, height: 46), 20, fill: SKColor(hex: 0xFFE3EC))
            c.ellipse(CGRect(x: 12, y: 32, width: 72, height: 20), fill: .white, width: 3)
            c.circle(CGPoint(x: 38, y: 20), 3.5, fill: Palette.outline, width: 0); c.circle(CGPoint(x: 58, y: 20), 3.5, fill: Palette.outline, width: 0)
            let m = CGMutablePath(); m.move(to: CGPoint(x: 43, y: 16)); m.addQuadCurve(to: CGPoint(x: 53, y: 16), control: CGPoint(x: 48, y: 10))
            c.addPath(m); c.setStrokeColor(Palette.outline.cgColor); c.setLineWidth(3); c.strokePath()
            c.setFillColor(SKColor(hex: 0xFF9DB8, alpha: 0.8).cgColor); c.fillEllipse(in: CGRect(x: 24, y: 11, width: 11, height: 7)); c.fillEllipse(in: CGRect(x: 61, y: 11, width: 11, height: 7))
        }
    }
    static func cocoa() -> SKTexture {
        tc.texture("pk.cocoa", size: CGSize(width: 64, height: 68)) { c in
            c.glow(CGPoint(x: 30, y: 32), 32, color: Palette.candyRed, alpha: 0.5)
            c.ellipse(CGRect(x: 40, y: 14, width: 20, height: 24), fill: .clear, width: 5)
            c.roundRect(CGRect(x: 12, y: 6, width: 36, height: 38), 8, fill: Palette.candyRed)
            c.ellipse(CGRect(x: 12, y: 36, width: 36, height: 14), fill: Palette.cake, width: 3)
            c.circle(CGPoint(x: 24, y: 45), 6, fill: .white, width: 2); c.circle(CGPoint(x: 35, y: 45), 6, fill: .white, width: 2)
            let h = CGMutablePath()
            h.move(to: CGPoint(x: 30, y: 13)); h.addCurve(to: CGPoint(x: 30, y: 28), control1: CGPoint(x: 14, y: 22), control2: CGPoint(x: 22, y: 34))
            h.addCurve(to: CGPoint(x: 30, y: 13), control1: CGPoint(x: 38, y: 34), control2: CGPoint(x: 46, y: 22))
            c.addPath(h); c.setFillColor(Palette.scarfWhite.cgColor); c.fillPath()
        }
    }
    /// Wooden toy soldier with a candy launcher arm.
    static func nutcracker(windUp: Bool) -> SKTexture {
        tc.texture("en.nut\(windUp)", size: CGSize(width: 84, height: 108)) { c in
            for x in [28.0, 46] { c.roundRect(CGRect(x: x, y: 3, width: 14, height: 24), 3, fill: Palette.coal, width: 3) }
            c.roundRect(CGRect(x: 22, y: 22, width: 42, height: 36), 6, fill: SKColor(hex: 0x3F62C9))
            c.line(CGPoint(x: 43, y: 24), CGPoint(x: 43, y: 54), color: Palette.gold, width: 4)
            for y in [30.0, 40, 50] { c.circle(CGPoint(x: 43, y: y), 3, fill: Palette.gold, width: 1.5) }
            let arm = windUp ? CGPoint(x: 72, y: 80) : CGPoint(x: 76, y: 38)
            c.line(CGPoint(x: 62, y: 48), arm, color: Palette.outline, width: 14); c.line(CGPoint(x: 62, y: 48), arm, color: SKColor(hex: 0x3F62C9), width: 8)
            c.circle(arm, 7, fill: windUp ? Palette.candyRed : SKColor(hex: 0xF0C9A0), width: 3)
            c.roundRect(CGRect(x: 24, y: 54, width: 38, height: 28), 6, fill: SKColor(hex: 0xF0C9A0))
            c.roundRect(CGRect(x: 32, y: 54, width: 24, height: windUp ? 5 : 11), 2, fill: .white, width: 2.5)   // the jaw
            angryEyes(c, 44, 72, spacing: 18)
            c.roundRect(CGRect(x: 26, y: 80, width: 34, height: 22), 5, fill: Palette.candyRed)
            c.line(CGPoint(x: 28, y: 84), CGPoint(x: 58, y: 84), color: Palette.gold, width: 4)
        }
    }
    static func candyShot() -> SKTexture {
        tc.texture("en.candy", size: CGSize(width: 36, height: 36)) { c in
            c.circle(CGPoint(x: 18, y: 18), 14, fill: Palette.mint)
            c.setStrokeColor(SKColor.white.cgColor); c.setLineWidth(4)
            c.addArc(center: CGPoint(x: 18, y: 18), radius: 7, startAngle: 0, endAngle: 4.4, clockwise: false); c.strokePath()
        }
    }
    static func crumble() -> SKTexture {
        tc.texture("pk.crumble", size: CGSize(width: 70, height: 34)) { c in
            c.roundRect(CGRect(x: 4, y: 6, width: 62, height: 24), 8, fill: Palette.gingerbread)
            c.setStrokeColor(Palette.icing.cgColor); c.setLineWidth(3.5)
            c.move(to: CGPoint(x: 10, y: 24)); for k in 0..<5 { c.addLine(to: CGPoint(x: 16 + CGFloat(k) * 11, y: k % 2 == 0 ? 18 : 25)) }; c.strokePath()
            c.line(CGPoint(x: 30, y: 8), CGPoint(x: 36, y: 16), color: Palette.outline.withAlphaComponent(0.6), width: 2.5)
            c.line(CGPoint(x: 48, y: 28), CGPoint(x: 44, y: 18), color: Palette.outline.withAlphaComponent(0.6), width: 2.5)
        }
    }
    static func dizzyStars() -> SKTexture {
        tc.texture("fx.dizzy", size: CGSize(width: 150, height: 50)) { c in
            for (x, y) in [(24.0, 18.0), (75, 32), (126, 18)] {
                var pts: [CGPoint] = []
                for i in 0..<10 { let a = CGFloat(i) * .pi / 5 + .pi / 2, r: CGFloat = i % 2 == 0 ? 15 : 6.5; pts.append(CGPoint(x: CGFloat(x) + cos(a) * r, y: CGFloat(y) + sin(a) * r)) }
                c.poly(pts, fill: Palette.gold, width: 2.5)
            }
        }
    }

    // ── 1.1 Patch 2 ──
    static func gondola(_ w: CGFloat) -> SKTexture {
        tc.texture("pk.gondola\(Int(w))", size: CGSize(width: w + 12, height: 120)) { c in
            let W = w + 12
            c.line(CGPoint(x: 18, y: 34), CGPoint(x: W / 2, y: 112), color: Palette.outline, width: 6); c.line(CGPoint(x: W - 18, y: 34), CGPoint(x: W / 2, y: 112), color: Palette.outline, width: 6)
            c.line(CGPoint(x: 18, y: 34), CGPoint(x: W / 2, y: 112), color: Palette.gold, width: 2.5); c.line(CGPoint(x: W - 18, y: 34), CGPoint(x: W / 2, y: 112), color: Palette.gold, width: 2.5)
            c.circle(CGPoint(x: W / 2, y: 111), 7, fill: Palette.candyRed, width: 3)
            c.roundRect(CGRect(x: 4, y: 4, width: W - 8, height: 30), 10, fill: Palette.candyRed)
            c.setFillColor(Palette.snowWhite.cgColor); c.fill(CGRect(x: 10, y: 25, width: W - 20, height: 7))
            var x: CGFloat = 24; while x < W - 14 { c.circle(CGPoint(x: x, y: 14), 4.5, fill: Palette.gold, width: 2); x += 32 }
        }
    }
    static func twinkle(_ w: CGFloat, group: Int, lit: Bool) -> SKTexture {
        tc.texture("pk.twinkle\(Int(w))\(group)\(lit)", size: CGSize(width: w + 8, height: 40)) { c in
            let col = group == 0 ? Palette.candyRed : SKColor(hex: 0x4F86E8)
            let r = CGRect(x: 4, y: 6, width: w, height: 28)
            if lit {
                c.roundRect(r, 8, fill: col)
                c.setFillColor(SKColor.white.withAlphaComponent(0.85).cgColor)
                var x: CGFloat = 30; var i = 0
                while x < w - 10 { c.fillEllipse(in: CGRect(x: x, y: 13, width: 11, height: 8)); c.fill(CGRect(x: x + 9, y: 16, width: 2.5, height: 13)); x += 44; i += 1 }
            } else {
                c.setLineDash(phase: 0, lengths: [9, 9]); c.roundRect(r, 8, fill: col.withAlphaComponent(0.12), stroke: col.withAlphaComponent(0.7), width: 3)
            }
        }
    }
    static func star(_ w: CGFloat) -> SKTexture {
        tc.texture("pk.star\(Int(w))", size: CGSize(width: w + 90, height: 110)) { c in
            let W = w + 90
            c.glow(CGPoint(x: W / 2, y: 55), W / 2, color: Palette.gold, alpha: 0.35)
            for (dx, r) in [(CGFloat(0), CGFloat(40)), (w * 0.36, 24), (-w * 0.36, 24)] {
                var pts: [CGPoint] = []
                for i in 0..<10 { let a = CGFloat(i) * .pi / 5 + .pi / 2, k = i % 2 == 0 ? r : r * 0.5; pts.append(CGPoint(x: W / 2 + dx + cos(a) * k, y: 48 + sin(a) * k)) }
                c.poly(pts, fill: Palette.gold)
            }
            c.roundRect(CGRect(x: 45, y: 54, width: w, height: 22), 11, fill: SKColor(hex: 0xFFE9A8))
            c.circle(CGPoint(x: W / 2 - 9, y: 42), 3.5, fill: Palette.outline, width: 0); c.circle(CGPoint(x: W / 2 + 9, y: 42), 3.5, fill: Palette.outline, width: 0)
        }
    }
    static func train(_ w: CGFloat) -> SKTexture {
        tc.texture("pk.train\(Int(w))", size: CGSize(width: w + 96, height: 120)) { c in
            for x in stride(from: CGFloat(26), to: w, by: 40) { c.circle(CGPoint(x: x, y: 15), 12, fill: Palette.gold) }
            c.roundRect(CGRect(x: 6, y: 18, width: w, height: 34), 6, fill: Palette.holly)
            c.setFillColor(Palette.snowWhite.cgColor); c.fill(CGRect(x: 12, y: 43, width: w - 12, height: 6))
            // engine out in front
            c.circle(CGPoint(x: w + 28, y: 15), 12, fill: Palette.gold); c.circle(CGPoint(x: w + 62, y: 15), 12, fill: Palette.gold)
            c.roundRect(CGRect(x: w + 8, y: 18, width: 74, height: 30), 8, fill: Palette.candyRed)
            c.roundRect(CGRect(x: w + 54, y: 44, width: 16, height: 26), 3, fill: Palette.navy)
            c.circle(CGPoint(x: w + 80, y: 32), 7, fill: Palette.windowGlow, width: 3)
        }
    }
    static func popper() -> SKTexture {       // points right; rotated to its aim
        tc.texture("pk.popper", size: CGSize(width: 130, height: 90)) { c in
            c.poly([CGPoint(x: 16, y: 34), CGPoint(x: 16, y: 56), CGPoint(x: 112, y: 80), CGPoint(x: 112, y: 10)], fill: Palette.candyRed)
            c.poly([CGPoint(x: 44, y: 27), CGPoint(x: 44, y: 63), CGPoint(x: 64, y: 68), CGPoint(x: 64, y: 22)], fill: Palette.scarfWhite, width: 2)
            c.poly([CGPoint(x: 82, y: 17.5), CGPoint(x: 82, y: 72.5), CGPoint(x: 98, y: 76.5), CGPoint(x: 98, y: 13.5)], fill: Palette.gold, width: 2)
            c.ellipse(CGRect(x: 102, y: 9, width: 20, height: 72), fill: Palette.coal)
            c.circle(CGPoint(x: 14, y: 45), 11, fill: Palette.gold)
        }
    }
    static func bell(rung: Bool) -> SKTexture {
        tc.texture("pk.bell\(rung)", size: CGSize(width: 90, height: 116)) { c in
            c.roundRect(CGRect(x: 8, y: 2, width: 8, height: 108), 3, fill: Palette.wood, width: 3); c.roundRect(CGRect(x: 74, y: 2, width: 8, height: 108), 3, fill: Palette.wood, width: 3)
            c.roundRect(CGRect(x: 4, y: 98, width: 82, height: 12), 4, fill: Palette.wood, width: 3)
            if rung { c.glow(CGPoint(x: 45, y: 60), 45, color: Palette.gold, alpha: 0.7) }
            let col = rung ? Palette.gold : SKColor(hex: 0x9AA3B8)
            let p = CGMutablePath(); p.move(to: CGPoint(x: 20, y: 38))
            p.addCurve(to: CGPoint(x: 45, y: 94), control1: CGPoint(x: 32, y: 50), control2: CGPoint(x: 22, y: 92)); p.addCurve(to: CGPoint(x: 70, y: 38), control1: CGPoint(x: 68, y: 92), control2: CGPoint(x: 58, y: 50)); p.closeSubpath()
            c.circle(CGPoint(x: 45, y: 34), 8, fill: col); c.fillStroke(p, fill: col)
            c.poly([CGPoint(x: 45, y: 94), CGPoint(x: 28, y: 104), CGPoint(x: 28, y: 84)], fill: Palette.candyRed, width: 2.5); c.poly([CGPoint(x: 45, y: 94), CGPoint(x: 62, y: 104), CGPoint(x: 62, y: 84)], fill: Palette.candyRed, width: 2.5)
        }
    }
    /// Nan's practice snow cannon, pointing left.
    static func snowLauncher() -> SKTexture {
        TextureCache.shared.texture("e.snowLauncher", size: CGSize(width: 150, height: 130)) { c in
            c.roundRect(CGRect(x: 52, y: 12, width: 86, height: 40), 10, fill: Palette.wood)
            c.poly([CGPoint(x: 10, y: 28), CGPoint(x: 10, y: 108), CGPoint(x: 70, y: 96), CGPoint(x: 70, y: 40)], fill: Palette.ice)
            c.roundRect(CGRect(x: 60, y: 34, width: 76, height: 72), 26, fill: Palette.candyRed)
            c.roundRect(CGRect(x: 92, y: 36, width: 14, height: 68), 4, fill: Palette.scarfWhite, width: 3)
            c.roundRect(CGRect(x: 3, y: 22, width: 18, height: 92), 8, fill: Palette.scarfWhite)
            for x in [70.0, 120] { c.circle(CGPoint(x: x, y: 18), 15, fill: Palette.gold); c.circle(CGPoint(x: x, y: 18), 5, fill: Palette.wood, width: 2) }
            c.circle(CGPoint(x: 98, y: 112), 13, fill: Palette.snowWhite)
        }
    }
    static func gate(_ h: Int) -> SKTexture {
        let H = CGFloat(h) * 64
        return tc.texture("pk.gate\(h)", size: CGSize(width: 72, height: H)) { c in
            for x in [8.0, 28, 48] {
                let r = CGRect(x: x, y: 2, width: 16, height: H - 4)
                c.saveGState(); c.addPath(CGPath(roundedRect: r, cornerWidth: 7, cornerHeight: 7, transform: nil)); c.clip()
                c.setFillColor(Palette.scarfWhite.cgColor); c.fill(r); c.setFillColor(Palette.candyRed.cgColor)
                var y: CGFloat = -20; while y < H { c.move(to: CGPoint(x: x, y: y)); c.addLine(to: CGPoint(x: x + 16, y: y + 12)); c.addLine(to: CGPoint(x: x + 16, y: y + 24)); c.addLine(to: CGPoint(x: x, y: y + 12)); c.closePath(); y += 26 }
                c.fillPath(); c.restoreGState()
                c.roundRect(r, 7, fill: .clear, width: 3.5)
            }
            for y in [H * 0.2, H * 0.8] { c.roundRect(CGRect(x: 3, y: y - 8, width: 66, height: 16), 5, fill: Palette.gold, width: 3.5) }
        }
    }
    static func penguin(frame: Int) -> SKTexture {   // facing right, on its belly
        tc.texture("en.penguin\(frame)", size: CGSize(width: 92, height: 64)) { c in
            c.poly([CGPoint(x: 14, y: 22), CGPoint(x: 2, y: frame == 0 ? 34 : 14), CGPoint(x: 4, y: 12)], fill: Palette.carrot, width: 3)
            c.ellipse(CGRect(x: 8, y: 6, width: 64, height: 36), fill: Palette.navy)
            c.ellipse(CGRect(x: 16, y: 5, width: 52, height: 20), fill: Palette.scarfWhite, width: 2.5)
            c.poly([CGPoint(x: 30, y: 34), CGPoint(x: 12, y: frame == 0 ? 56 : 44), CGPoint(x: 42, y: 36)], fill: Palette.navy, width: 3)
            c.circle(CGPoint(x: 66, y: 36), 17, fill: Palette.navy); c.ellipse(CGRect(x: 60, y: 24, width: 20, height: 22), fill: Palette.scarfWhite, width: 0)
            c.circle(CGPoint(x: 71, y: 39), 3.2, fill: Palette.outline, width: 0)
            c.line(CGPoint(x: 64, y: 47), CGPoint(x: 75, y: 43), color: Palette.outline, width: 3)
            c.poly([CGPoint(x: 78, y: 36), CGPoint(x: 90, y: 31), CGPoint(x: 78, y: 28)], fill: Palette.carrot, width: 2.5)
            c.poly([CGPoint(x: 54, y: 48), CGPoint(x: 78, y: 50), CGPoint(x: 60, y: 62)], fill: Palette.candyRed, width: 2.5); c.circle(CGPoint(x: 59, y: 61), 4, fill: .white, width: 2)
        }
    }
}
