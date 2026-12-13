import SpriteKit

/// Parallax background: a fixed sky plus three tiling layers. They tile sideways, or upwards in the climbing world.
final class Backdrop: SKNode {
    static let w: CGFloat = 1280, h: CGFloat = 720
    let factors: [CGFloat] = [0.1, 0.3, 0.6]
    var layers: [SKNode] = []
    let scrolls: Bool, upward: Bool

    init(theme: Theme) {
        scrolls = theme.id != "treetop" && theme.id != "crooked"; upward = TreeArt.themes.contains(theme.id)      // the one-screen boss arena: its branches frame the view
        super.init()
        let sky = TextureCache.shared.sprite("sky.\(theme.id)", size: CGSize(width: Backdrop.w, height: Backdrop.h), anchor: .zero) { c in
            Backdrop.drawSky(c, theme)
        }
        sky.position = CGPoint(x: -Backdrop.w / 2, y: -Backdrop.h / 2)
        sky.zPosition = -100
        addChild(sky)
        for i in 0..<3 {
            let layer = SKNode(); layer.zPosition = CGFloat(-90 + i * 10)
            let tex = TextureCache.shared.texture("bg.\(theme.id).\(i)", size: CGSize(width: Backdrop.w, height: Backdrop.h)) { c in
                if TreeArt.themes.contains(theme.id) { TreeArt.layer(c, theme, i) } else { Backdrop.drawLayer(c, theme, i) }
            }
            for k in 0..<2 {
                let s = SKSpriteNode(texture: tex, size: CGSize(width: Backdrop.w, height: Backdrop.h))
                s.anchorPoint = .zero
                s.position = upward ? CGPoint(x: 0, y: CGFloat(k) * Backdrop.h) : CGPoint(x: CGFloat(k) * Backdrop.w, y: 0)
                layer.addChild(s)
            }
            if upward { layer.alpha = [1, 1, 0.55][i] }      // boughs behind must never pass for boughs to stand on
            addChild(layer); layers.append(layer)
        }
    }
    required init?(coder: NSCoder) { fatalError() }

    /// Called with the camera center; backdrop is a child of the camera.
    func scroll(camera p: CGPoint) {
        for (i, l) in layers.enumerated() {
            let f = scrolls ? factors[i] : 0
            if upward {
                var off = (p.y * f).truncatingRemainder(dividingBy: Backdrop.h); if off < 0 { off += Backdrop.h }
                l.position = CGPoint(x: -Backdrop.w / 2, y: -Backdrop.h / 2 - off); continue
            }
            var off = (p.x * f).truncatingRemainder(dividingBy: Backdrop.w)
            if off < 0 { off += Backdrop.w }
            l.position = CGPoint(x: -Backdrop.w / 2 - off, y: -Backdrop.h / 2 - min(120, max(-60, (p.y - 360) * f * 0.25)))
        }
    }

    static func drawSky(_ c: CGContext, _ t: Theme) {
        let cs = CGColorSpaceCreateDeviceRGB()
        let g = CGGradient(colorsSpace: cs, colors: [t.skyBottom.cgColor, t.skyTop.cgColor] as CFArray, locations: [0, 1])!
        c.drawLinearGradient(g, start: CGPoint(x: 0, y: 0), end: CGPoint(x: 0, y: h), options: [])
        // stars
        for i in 0..<90 {
            let x = CGFloat(hash2(i, 1) * Double(w)), y = CGFloat(0.35 + hash2(i, 2) * 0.65) * h
            let r = CGFloat(0.8 + hash2(i, 3) * 1.6)
            c.setFillColor(SKColor.white.withAlphaComponent(CGFloat(0.4 + hash2(i, 4) * 0.6)).cgColor)
            c.fillEllipse(in: CGRect(x: x, y: y, width: r * 2, height: r * 2))
        }
        switch t.id {
        case "village", "ridge", "woods", "toyworks":
            c.glow(CGPoint(x: 1010, y: 590), 110, color: SKColor(hex: 0xFFF3C4), alpha: 0.35)
            c.circle(CGPoint(x: 1010, y: 590), 44, fill: SKColor(hex: 0xFFF6D8), width: 0)
            c.circle(CGPoint(x: 995, y: 600), 8, fill: SKColor(hex: 0xEFE2B8), width: 0)
        case "treetop", "summit", "crown", "frost":
            // aurora ribbons
            for (i, col) in [Palette.mint, SKColor(hex: 0x8C7CF0)].enumerated() {
                let p = CGMutablePath()
                p.move(to: CGPoint(x: 0, y: 470 + CGFloat(i) * 70))
                for x in stride(from: 0, through: w, by: 40) {
                    p.addLine(to: CGPoint(x: x, y: 470 + CGFloat(i) * 70 + 40 * sin(x / 160 + CGFloat(i))))
                }
                c.addPath(p); c.setStrokeColor(col.withAlphaComponent(0.35).cgColor); c.setLineWidth(46); c.strokePath()
            }
        case "boughs", "candles", "lights": break
        default:
            for i in 0..<14 {
                let x = CGFloat(hash2(i, 9) * Double(w)), y = CGFloat(hash2(i, 8) * Double(h))
                c.glow(CGPoint(x: x, y: y), 60, color: hash2(i, 5) > 0.5 ? Palette.mint : SKColor(hex: 0xFF9AD5), alpha: 0.25)
            }
        }
    }

    /// Periodic silhouette across the full width so the layer tiles seamlessly.
    static func ridgePath(base: CGFloat, amp: CGFloat, waves: [CGFloat], phase: CGFloat, overhang o: CGFloat = 0) -> CGMutablePath {
        let p = CGMutablePath()
        p.move(to: CGPoint(x: -o, y: 0))
        for x in stride(from: -o, through: w + o, by: 8) {
            var y = base
            for (i, k) in waves.enumerated() { y += amp / CGFloat(i + 1) * sin(2 * .pi * k * x / w + phase * CGFloat(i + 1)) }
            p.addLine(to: CGPoint(x: x, y: y))
        }
        p.addLine(to: CGPoint(x: w + o, y: 0)); p.closeSubpath()
        return p
    }

    static func drawLayer(_ c: CGContext, _ t: Theme, _ i: Int) {
        switch i {
        case 0:
            // Far mountains with snowy tops.
            let p = ridgePath(base: 300, amp: 110, waves: [2, 5, 9], phase: 0.7)
            c.addPath(p); c.setFillColor(t.far.cgColor); c.fillPath()
            c.saveGState(); c.addPath(p); c.clip()
            c.addPath(ridgePath(base: 380, amp: 110, waves: [2, 5, 9], phase: 0.7))
            c.setFillColor(SKColor.white.withAlphaComponent(0.25).cgColor); c.fillPath()
            c.restoreGState()
        case 1:
            drawMid(c, t)
        default:
            let p = ridgePath(base: 110, amp: 40, waves: [3, 7], phase: 2.1)
            c.addPath(p); c.setFillColor(t.near.withAlphaComponent(["village", "ridge", "woods", "summit"].contains(t.id) ? 0.9 : 0.7).cgColor); c.fillPath()
            // Outline the ridge line only (the path's sides would show as a seam where the layer repeats).
            c.saveGState(); c.clip(to: CGRect(x: 0, y: 4, width: w, height: h))
            c.addPath(ridgePath(base: 110, amp: 40, waves: [3, 7], phase: 2.1, overhang: 40)); c.setStrokeColor(Palette.outline.withAlphaComponent(0.25).cgColor); c.setLineWidth(3); c.strokePath(); c.restoreGState()
        }
    }

    static func drawMid(_ c: CGContext, _ t: Theme) {
        switch t.id {
        case "village":
            // Row of gingerbread houses with glowing windows and string lights.
            var x: CGFloat = 20
            var i = 0
            while x < w - 60 {
                let hw = CGFloat(110 + hash2(i, 1) * 70), hh = CGFloat(90 + hash2(i, 2) * 70)
                if x + hw + 14 > w { break }         // never cut a house at the tiling seam
                let body = CGRect(x: x, y: 120, width: hw, height: hh)
                c.roundRect(body, 6, fill: Palette.gingerbread.withAlphaComponent(0.95), stroke: Palette.outline.withAlphaComponent(0.6), width: 3)
                c.poly([CGPoint(x: x - 12, y: 120 + hh), CGPoint(x: x + hw / 2, y: 120 + hh + 60), CGPoint(x: x + hw + 12, y: 120 + hh)],
                       fill: Palette.snowWhite, stroke: Palette.outline.withAlphaComponent(0.6), width: 3)
                for wx in stride(from: x + 18, to: x + hw - 30, by: 44) {
                    c.glow(CGPoint(x: wx + 12, y: 120 + hh * 0.55), 34, color: Palette.windowGlow, alpha: 0.5)
                    c.roundRect(CGRect(x: wx, y: 120 + hh * 0.42, width: 24, height: 26), 4, fill: Palette.windowGlow, stroke: Palette.outline.withAlphaComponent(0.6), width: 2.5)
                }
                // icing zigzag
                c.setStrokeColor(Palette.icing.cgColor); c.setLineWidth(3)
                c.move(to: CGPoint(x: x + 4, y: 120 + hh - 8))
                for k in stride(from: x + 4, to: x + hw - 4, by: 10) { c.addLine(to: CGPoint(x: k + 5, y: 120 + hh - 14)); c.addLine(to: CGPoint(x: k + 10, y: 120 + hh - 8)) }
                c.strokePath()
                // string lights along the roof
                for k in 0..<6 {
                    let lx = x - 6 + CGFloat(k) * (hw + 12) / 5
                    let ly = 120 + hh + (k <= 2 ? CGFloat(k) : CGFloat(5 - k)) * 20 - 6
                    let col = [Palette.candyRed, Palette.gold, Palette.holly, Palette.ice][k % 4]
                    c.glow(CGPoint(x: lx, y: ly), 9, color: col, alpha: 0.8)
                    c.circle(CGPoint(x: lx, y: ly), 3.5, fill: col, width: 0)
                }
                x += hw + CGFloat(40 + hash2(i, 3) * 60); i += 1
            }
            c.setFillColor(t.near.cgColor); c.fill(CGRect(x: 0, y: 0, width: w, height: 124))
        case "caverns":
            for i in 0..<9 {
                let x = CGFloat(i) * w / 9 + CGFloat(hash2(i, 1) * 60)
                let hh = CGFloat(200 + hash2(i, 2) * 260)
                let col = hash2(i, 3) > 0.5 ? Palette.mint : SKColor(hex: 0xFF9AD5)
                c.glow(CGPoint(x: x + 30, y: hh * 0.6), 120, color: col, alpha: 0.25)
                c.poly([CGPoint(x: x, y: 0), CGPoint(x: x + 22, y: hh), CGPoint(x: x + 48, y: hh * 0.85), CGPoint(x: x + 64, y: 0)],
                       fill: col.withAlphaComponent(0.55), stroke: Palette.outline.withAlphaComponent(0.4), width: 3)
                // stalactite
                c.poly([CGPoint(x: x + 70, y: h), CGPoint(x: x + 90, y: h - CGFloat(120 + hash2(i, 5) * 140)), CGPoint(x: x + 110, y: h)],
                       fill: t.mid, stroke: Palette.outline.withAlphaComponent(0.4), width: 3)
            }
        case "woods":
            // A forest of giant candy canes between dark pines.
            for i in 0..<11 {
                let x = CGFloat(i) * w / 11 + 20 + CGFloat(hash2(i, 1) * 40)
                if i % 2 == 0 {
                    for wrap in [-w, 0, w] where x + wrap > -90 && x + wrap < w + 90 { drawPine(c, x: x + wrap, y: 118, scale: CGFloat(1.1 + hash2(i, 2) * 0.8), color: t.mid, lights: true, seed: i) }
                    continue
                }
                let hh = CGFloat(200 + hash2(i, 3) * 150), r: CGFloat = 30
                let p = CGMutablePath()
                p.move(to: CGPoint(x: x, y: 100)); p.addLine(to: CGPoint(x: x, y: 100 + hh))
                p.addArc(center: CGPoint(x: x + r, y: 100 + hh), radius: r, startAngle: .pi, endAngle: 0, clockwise: true)
                p.addLine(to: CGPoint(x: x + 2 * r, y: 80 + hh))
                for (col, lw, dash) in [(Palette.outline.withAlphaComponent(0.5), 28.0, false), (SKColor(hex: 0xCFE3DC), 22.0, false), (SKColor(hex: 0xB0485A), 22.0, true)] {
                    c.saveGState(); c.setLineCap(.butt)
                    if dash { c.setLineDash(phase: 0, lengths: [20, 22]) }
                    c.addPath(p); c.setStrokeColor(col.cgColor); c.setLineWidth(lw); c.strokePath(); c.restoreGState()
                }
            }
            c.setFillColor(t.near.withAlphaComponent(0.8).cgColor); c.fill(CGRect(x: 0, y: 0, width: w, height: 124))
        case "toyworks":
            // Workshop wall: turning cogs, warm windows and shelves of toys.
            for i in 0..<6 {
                let x = CGFloat(i) * w / 6 + 100, y = CGFloat(300 + hash2(i, 1) * 180), r = CGFloat(46 + hash2(i, 2) * 34)
                for k in 0..<10 {
                    let a = CGFloat(k) * .pi / 5
                    c.circle(CGPoint(x: x + cos(a) * r, y: y + sin(a) * r), r * 0.2, fill: t.mid, stroke: Palette.outline.withAlphaComponent(0.4), width: 3)
                }
                c.circle(CGPoint(x: x, y: y), r, fill: t.mid, stroke: Palette.outline.withAlphaComponent(0.4), width: 3)
                c.circle(CGPoint(x: x, y: y), r * 0.35, fill: t.far, stroke: Palette.outline.withAlphaComponent(0.4), width: 3)
            }
            for i in 0..<5 {
                let x = CGFloat(i) * w / 5 + 40
                c.glow(CGPoint(x: x + 40, y: 220), 90, color: Palette.windowGlow, alpha: 0.35)
                c.roundRect(CGRect(x: x, y: 180, width: 80, height: 84), 10, fill: Palette.windowGlow.withAlphaComponent(0.85), stroke: Palette.outline.withAlphaComponent(0.6), width: 4)
                c.line(CGPoint(x: x + 40, y: 182), CGPoint(x: x + 40, y: 262), color: Palette.outline.withAlphaComponent(0.6), width: 4)
                c.line(CGPoint(x: x + 2, y: 222), CGPoint(x: x + 78, y: 222), color: Palette.outline.withAlphaComponent(0.6), width: 4)
                for k in 0..<3 {                // toy blocks on the shelf beside the window
                    let col = [Palette.holly, Palette.gold, SKColor(hex: 0x5B7BE0)][(i + k) % 3].withAlphaComponent(0.8)
                    c.roundRect(CGRect(x: x + 104 + CGFloat(k) * 38, y: 172, width: 32, height: 32), 5, fill: col, stroke: Palette.outline.withAlphaComponent(0.5), width: 3)
                }
                c.fill(CGRect(x: x + 96, y: 164, width: 124, height: 8))
            }
        case "ridge", "summit":
            for i in 0..<16 {
                let x = CGFloat(i) * w / 16 + CGFloat(hash2(i, 1) * 40)
                let s = CGFloat(0.7 + hash2(i, 2) * 0.6)
                for wrap in [-w, 0, w] where x + wrap > -60 && x + wrap < w + 60 { drawPine(c, x: x + wrap, y: 120, scale: s, color: t.mid, lights: true, seed: i) }
            }
            c.setFillColor(t.near.withAlphaComponent(0.8).cgColor); c.fill(CGRect(x: 0, y: 0, width: w, height: 124))
        default:
            // Giant tree branches with baubles.
            for i in 0..<5 {
                let y = CGFloat(140 + i * 110)
                let fromLeft = i % 2 == 0
                let p = CGMutablePath()
                let x0: CGFloat = fromLeft ? -20 : w + 20, x1: CGFloat = fromLeft ? w * 0.55 : w * 0.45
                p.move(to: CGPoint(x: x0, y: y + 30)); p.addLine(to: CGPoint(x: x1, y: y)); p.addLine(to: CGPoint(x: x0, y: y - 40)); p.closeSubpath()
                c.fillStroke(p, fill: t.mid, stroke: Palette.outline.withAlphaComponent(0.4), width: 3)
                for k in 0..<4 {
                    let bx = x0 + (x1 - x0) * CGFloat(0.25 + Double(k) * 0.2), by = y - 24
                    let col = [Palette.candyRed, Palette.gold, Palette.ice, Palette.mint][(i + k) % 4]
                    c.line(CGPoint(x: bx, y: y - 6), CGPoint(x: bx, y: by + 10), color: Palette.gold, width: 2)
                    c.circle(CGPoint(x: bx, y: by), 10, fill: col, stroke: Palette.outline.withAlphaComponent(0.5), width: 2)
                }
            }
        }
    }

    static func drawPine(_ c: CGContext, x: CGFloat, y: CGFloat, scale s: CGFloat, color: SKColor, lights: Bool, seed: Int) {
        c.setFillColor(Palette.wood.cgColor); c.fill(CGRect(x: x - 6 * s, y: y, width: 12 * s, height: 22 * s))
        for k in 0..<3 {
            let by = y + 18 * s + CGFloat(k) * 34 * s, bw = (70 - CGFloat(k) * 16) * s
            c.poly([CGPoint(x: x - bw / 2, y: by), CGPoint(x: x + bw / 2, y: by), CGPoint(x: x, y: by + 52 * s)],
                   fill: color, stroke: Palette.outline.withAlphaComponent(0.5), width: 2.5)
            c.setFillColor(Palette.snowWhite.withAlphaComponent(0.85).cgColor)
            c.fillEllipse(in: CGRect(x: x - bw * 0.3, y: by + 30 * s, width: bw * 0.6, height: 8 * s))
        }
        if lights {
            for k in 0..<5 {
                let lx = x + CGFloat(hash2(seed, k) - 0.5) * 40 * s, ly = y + CGFloat(30 + hash2(k, seed) * 70) * s
                let col = [Palette.candyRed, Palette.gold, Palette.ice][k % 3]
                c.glow(CGPoint(x: lx, y: ly), 7 * s, color: col, alpha: 0.9)
                c.circle(CGPoint(x: lx, y: ly), 2.5 * s, fill: col, width: 0)
            }
        }
        c.glow(CGPoint(x: x, y: y + 122 * s), 10 * s, color: Palette.gold, alpha: 0.9)
    }
}
