import SpriteKit

/// Festive decorations scattered on walkable surfaces (purely visual, deterministic).
enum PropArt {
    static let tc = TextureCache.shared

    static func candyCane() -> SKSpriteNode {
        tc.sprite("prop.cane", size: CGSize(width: 40, height: 84), anchor: CGPoint(x: 0.5, y: 0)) { c in
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 14, y: 4)); p.addLine(to: CGPoint(x: 14, y: 60))
            p.addArc(center: CGPoint(x: 24, y: 60), radius: 10, startAngle: .pi, endAngle: 0, clockwise: true)
            p.addLine(to: CGPoint(x: 34, y: 52))
            c.addPath(p); c.setStrokeColor(Palette.outline.cgColor); c.setLineWidth(13); c.strokePath()
            c.addPath(p); c.setStrokeColor(Palette.scarfWhite.cgColor); c.setLineWidth(8); c.strokePath()
            c.setLineDash(phase: 0, lengths: [6, 6])
            c.addPath(p); c.setStrokeColor(Palette.candyRed.cgColor); c.setLineWidth(8); c.strokePath()
        }
    }
    static func present(_ variant: Int) -> SKSpriteNode {
        let cols: [(SKColor, SKColor)] = [(Palette.candyRed, Palette.gold), (Palette.holly, Palette.candyRed), (SKColor(hex: 0x5B7BE0), Palette.scarfWhite)]
        let (box, ribbon) = cols[variant % 3]
        return tc.sprite("prop.present\(variant % 3)", size: CGSize(width: 44, height: 46), anchor: CGPoint(x: 0.5, y: 0)) { c in
            c.roundRect(CGRect(x: 4, y: 3, width: 36, height: 30), 4, fill: box)
            c.setFillColor(ribbon.cgColor); c.fill(CGRect(x: 19, y: 5, width: 6, height: 26))
            c.ellipse(CGRect(x: 10, y: 30, width: 12, height: 10), fill: ribbon, width: 2.5)
            c.ellipse(CGRect(x: 22, y: 30, width: 12, height: 10), fill: ribbon, width: 2.5)
        }
    }
    static func lamp() -> SKSpriteNode {
        tc.sprite("prop.lamp", size: CGSize(width: 60, height: 130), anchor: CGPoint(x: 0.5, y: 0)) { c in
            c.glow(CGPoint(x: 30, y: 104), 30, color: Palette.windowGlow, alpha: 0.6)
            c.roundRect(CGRect(x: 26, y: 2, width: 8, height: 92), 3, fill: Palette.navy, width: 3)
            c.roundRect(CGRect(x: 18, y: 92, width: 24, height: 26), 5, fill: Palette.windowGlow, width: 3)
            c.poly([CGPoint(x: 14, y: 118), CGPoint(x: 46, y: 118), CGPoint(x: 30, y: 128)], fill: Palette.navy, width: 3)
            c.ellipse(CGRect(x: 16, y: 54, width: 28, height: 14), fill: Palette.holly, width: 2.5)
            c.circle(CGPoint(x: 30, y: 58), 3, fill: Palette.berry, width: 0)
        }
    }
    static func pine() -> SKSpriteNode {
        tc.sprite("prop.pine", size: CGSize(width: 100, height: 150), anchor: CGPoint(x: 0.5, y: 0)) { c in
            Backdrop.drawPine(c, x: 50, y: 2, scale: 1.1, color: Palette.pine, lights: true, seed: 3)
        }
    }
    static func crystal(_ v: Int) -> SKSpriteNode {
        let col = v % 2 == 0 ? Palette.mint : SKColor(hex: 0xFF9AD5)
        return tc.sprite("prop.crystal\(v % 2)", size: CGSize(width: 70, height: 80), anchor: CGPoint(x: 0.5, y: 0)) { c in
            c.glow(CGPoint(x: 35, y: 34), 36, color: col, alpha: 0.5)
            c.poly([CGPoint(x: 20, y: 2), CGPoint(x: 26, y: 56), CGPoint(x: 34, y: 66), CGPoint(x: 40, y: 2)], fill: col)
            c.poly([CGPoint(x: 36, y: 2), CGPoint(x: 48, y: 40), CGPoint(x: 56, y: 2)], fill: col.withAlphaComponent(0.85))
            c.poly([CGPoint(x: 10, y: 2), CGPoint(x: 14, y: 30), CGPoint(x: 24, y: 2)], fill: col.withAlphaComponent(0.85))
        }
    }
    static func bauble(_ v: Int) -> SKSpriteNode {
        let col = [Palette.candyRed, Palette.gold, Palette.ice, Palette.mint][v % 4]
        return tc.sprite("prop.bauble\(v % 4)", size: CGSize(width: 40, height: 46), anchor: CGPoint(x: 0.5, y: 0)) { c in
            c.circle(CGPoint(x: 20, y: 18), 15, fill: col)
            c.roundRect(CGRect(x: 14, y: 32, width: 12, height: 8), 2, fill: Palette.gold, width: 2.5)
            c.setFillColor(SKColor.white.withAlphaComponent(0.7).cgColor); c.fillEllipse(in: CGRect(x: 11, y: 20, width: 7, height: 9))
        }
    }
    static func wreathSign() -> SKSpriteNode {
        tc.sprite("prop.wreath", size: CGSize(width: 56, height: 100), anchor: CGPoint(x: 0.5, y: 0)) { c in
            c.roundRect(CGRect(x: 24, y: 2, width: 8, height: 60), 3, fill: Palette.wood, width: 3)
            c.circle(CGPoint(x: 28, y: 70), 22, fill: Palette.holly)
            c.circle(CGPoint(x: 28, y: 70), 10, fill: .clear, width: 4)
            for k in 0..<3 { c.circle(CGPoint(x: 20 + CGFloat(k) * 8, y: 52), 3.5, fill: Palette.berry, width: 1.5) }
            c.poly([CGPoint(x: 20, y: 88), CGPoint(x: 36, y: 88), CGPoint(x: 28, y: 80)], fill: Palette.candyRed, width: 2)
        }
    }

    /// Decorates surfaces of the map for a theme. Skips the cells `avoid` names.
    static func decorate(map: TileMap, theme: Theme, avoid: (Int, Int) -> Bool) -> SKNode {
        let root = SKNode()
        for c in 1..<(map.width - 1) {
            for r in 1..<map.height where map.tile(c, r - 1).isSolid && map.tile(c, r) == .empty && map.tile(c, r + 1) == .empty {
                if avoid(c, r) { continue }
                let roll = hash2(c, r, 42)
                guard roll < 0.2 else { continue }
                let v = Int(hash2(c, r, 5) * 12)
                let node: SKSpriteNode
                switch theme.id {
                case "caverns": node = v % 3 == 0 ? present(v) : crystal(v)
                case "woods": node = [candyCane(), pine(), candyCane(), present(v), wreathSign()][v % 5]
                case "toyworks": node = [present(v), bauble(v), present(v + 1), lamp()][v % 4]
                case "ridge", "summit": node = [pine(), lamp(), present(v), candyCane()][v % 4]
                case "hollow": node = [crystal(0), present(v), lamp()][v % 3]
                case "boughs", "candles", "lights", "frost", "crown": node = [bauble(v), candyCane(), present(v), bauble(v + 1)][v % 4]
                case "treetop", "crooked": node = [bauble(v), present(v), bauble(v + 1)][v % 3]
                default: node = [candyCane(), present(v), lamp(), pine(), present(v + 1)][v % 5]
                }
                node.position = CGPoint(x: (Double(c) + 0.2 + hash2(c, r, 9) * 0.6) * Tuning.tile, y: Double(r) * Tuning.tile - 4)
                node.zPosition = -2
                if hash2(c, r, 11) > 0.5 { node.xScale = -1 }
                root.addChild(node)
            }
        }
        return root
    }
}
