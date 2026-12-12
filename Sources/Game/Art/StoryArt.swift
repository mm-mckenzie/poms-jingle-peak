import SpriteKit

/// Art that only appears in cutscenes.
enum StoryArt {
    /// Nan Nutmeg, the gingerbread baker: icing bun, round glasses, apron and shawl. Faces right.
    static func nutmeg() -> SKSpriteNode {
        TextureCache.shared.sprite("story.nutmeg", size: CGSize(width: 150, height: 200), anchor: CGPoint(x: 0.5, y: 0)) { c in
            let dough = Palette.gingerbread
            for x in [56.0, 94] { c.roundRect(CGRect(x: x - 14, y: 3, width: 28, height: 34), 12, fill: dough) }
            c.roundRect(CGRect(x: 10, y: 62, width: 42, height: 24), 12, fill: dough)          // arms
            c.roundRect(CGRect(x: 98, y: 62, width: 42, height: 24), 12, fill: dough)
            c.roundRect(CGRect(x: 36, y: 22, width: 78, height: 86), 30, fill: dough)
            c.roundRect(CGRect(x: 46, y: 22, width: 58, height: 52), 12, fill: Palette.scarfWhite, width: 3)   // apron
            c.poly([CGPoint(x: 75, y: 44), CGPoint(x: 64, y: 55), CGPoint(x: 69, y: 62), CGPoint(x: 75, y: 57), CGPoint(x: 81, y: 62), CGPoint(x: 86, y: 55)], fill: Palette.candyRed, width: 2)
            c.poly([CGPoint(x: 34, y: 100), CGPoint(x: 116, y: 100), CGPoint(x: 75, y: 70)], fill: Palette.holly)     // shawl
            c.circle(CGPoint(x: 75, y: 178), 17, fill: Palette.snowWhite)                       // bun
            c.circle(CGPoint(x: 75, y: 130), 42, fill: dough)
            let hair = CGMutablePath()
            hair.move(to: CGPoint(x: 35, y: 138)); hair.addQuadCurve(to: CGPoint(x: 115, y: 138), control: CGPoint(x: 75, y: 208))
            for x in stride(from: 105.0, through: 35, by: -10) { hair.addQuadCurve(to: CGPoint(x: x, y: 142), control: CGPoint(x: x + 5, y: 160)) }
            hair.closeSubpath(); c.fillStroke(hair, fill: Palette.snowWhite)
            for x in [66.0, 96] {                                                               // glasses
                c.circle(CGPoint(x: x, y: 128), 12, fill: SKColor.white.withAlphaComponent(0.85), stroke: Palette.gold, width: 3)
                c.circle(CGPoint(x: x + 2, y: 128), 4.5, fill: Palette.coal, width: 0)
            }
            c.line(CGPoint(x: 78, y: 129), CGPoint(x: 84, y: 129), color: Palette.gold, width: 3)
            for x in [52.0, 108] { c.circle(CGPoint(x: x, y: 112), 6, fill: SKColor(hex: 0xFF9C8A, alpha: 0.7), width: 0) }
            let smile = CGMutablePath(); smile.move(to: CGPoint(x: 69, y: 109)); smile.addQuadCurve(to: CGPoint(x: 93, y: 109), control: CGPoint(x: 81, y: 95))
            c.addPath(smile); c.setStrokeColor(Palette.outline.cgColor); c.setLineWidth(4); c.strokePath()
        }
    }
    /// The great tree far away on its mountain.
    static func farPeak() -> SKSpriteNode {
        TextureCache.shared.sprite("story.peak", size: CGSize(width: 420, height: 330), anchor: CGPoint(x: 0.5, y: 0)) { c in
            c.poly([CGPoint(x: 4, y: 0), CGPoint(x: 210, y: 240), CGPoint(x: 416, y: 0)], fill: SKColor(hex: 0x4D5C96))
            c.poly([CGPoint(x: 150, y: 170), CGPoint(x: 210, y: 240), CGPoint(x: 270, y: 170), CGPoint(x: 244, y: 182), CGPoint(x: 226, y: 160), CGPoint(x: 206, y: 184), CGPoint(x: 182, y: 162)], fill: Palette.snowWhite)
            for k in 0..<3 { let y = 226 + CGFloat(k) * 18, w = 30 - CGFloat(k) * 8; c.poly([CGPoint(x: 210 - w, y: y), CGPoint(x: 210 + w, y: y), CGPoint(x: 210, y: y + 34)], fill: Palette.pine, width: 3) }
        }
    }
    static func snowGround() -> SKSpriteNode {
        TextureCache.shared.sprite("story.ground", size: CGSize(width: 1340, height: 260), anchor: CGPoint(x: 0.5, y: 0)) { c in
            let p = CGMutablePath(); p.move(to: CGPoint(x: -10, y: -10)); p.addLine(to: CGPoint(x: -10, y: 236))
            p.addCurve(to: CGPoint(x: 1350, y: 236), control1: CGPoint(x: 420, y: 262), control2: CGPoint(x: 900, y: 226)); p.addLine(to: CGPoint(x: 1350, y: -10)); p.closeSubpath()
            c.fillStroke(p, fill: Palette.snowWhite, width: 5)
        }
    }
}
