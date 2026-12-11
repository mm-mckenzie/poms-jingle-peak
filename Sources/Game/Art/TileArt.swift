import SpriteKit

/// Renders the tile map in 16×16-tile chunks, each one texture. Breakables can be removed.
final class TileLayer: SKNode {
    static let chunk = 16
    static let margin: CGFloat = 24
    private(set) var map: TileMap
    let theme: Theme
    private var chunks: [Int: SKSpriteNode] = [:]
    private var version = 0

    init(map: TileMap, theme: Theme) {
        self.map = map; self.theme = theme
        super.init()
        let cw = (map.width + TileLayer.chunk - 1) / TileLayer.chunk
        let ch = (map.height + TileLayer.chunk - 1) / TileLayer.chunk
        for cx in 0..<cw { for cy in 0..<ch { render(cx, cy) } }
    }
    required init?(coder: NSCoder) { fatalError() }

    func key(_ cx: Int, _ cy: Int) -> Int { cx * 1000 + cy }

    func update(map newMap: TileMap, changed cells: [(Int, Int)]) {
        map = newMap
        var dirty = Set<Int>()
        for (c, r) in cells {
            for dc in -1...1 { for dr in -1...1 {
                let cc = c + dc, rr = r + dr
                guard cc >= 0, rr >= 0 else { continue }
                dirty.insert(key(cc / TileLayer.chunk, rr / TileLayer.chunk))
            } }
        }
        for k in dirty { render(k / 1000, k % 1000) }
    }

    private func render(_ cx: Int, _ cy: Int) {
        chunks[key(cx, cy)]?.removeFromParent()
        version += 1
        let n = TileLayer.chunk, t = CGFloat(Tuning.tile), m = TileLayer.margin
        let size = CGSize(width: CGFloat(n) * t + 2 * m, height: CGFloat(n) * t + 2 * m)
        let c0 = cx * n, r0 = cy * n
        var any = false
        for c in c0..<(c0 + n) { for r in r0..<(r0 + n) where map.tile(c, r) != .empty && c < map.width { any = true } }
        guard any else { return }
        let tex = TextureCache.shared.texture("chunk.\(theme.id).\(cx).\(cy).\(version)", size: size) { ctx in
            ctx.translateBy(x: m - CGFloat(c0) * t, y: m - CGFloat(r0) * t)
            // Pass 1: fills, pass 2: caps and outlines on top.
            for pass in 0..<2 {
                for c in (c0 - 1)...(c0 + n) {
                    for r in (r0 - 1)...(r0 + n) {
                        guard c >= 0, c < map.width, r >= 0, r < map.height else { continue }
                        drawTile(ctx, c, r, pass: pass)
                    }
                }
            }
        }
        let s = SKSpriteNode(texture: tex, size: size)
        s.anchorPoint = .zero
        s.position = CGPoint(x: CGFloat(c0) * t - m, y: CGFloat(r0) * t - m)
        addChild(s)
        chunks[key(cx, cy)] = s
    }

    private func drawTile(_ ctx: CGContext, _ c: Int, _ r: Int, pass: Int) {
        let t = CGFloat(Tuning.tile)
        let rect = CGRect(x: CGFloat(c) * t, y: CGFloat(r) * t, width: t, height: t)
        let tile = map.tile(c, r)
        let solidAt: (Int, Int) -> Bool = { self.map.tile($0, $1).isSolid }
        let o = Palette.outline.cgColor
        switch tile {
        case .solid:
            if pass == 0 {
                ctx.setFillColor(theme.ground.cgColor); ctx.fill(rect)
                // texture specks / stripes
                switch theme.id {
                case "caverns":
                    ctx.setFillColor(theme.groundDetail.withAlphaComponent(0.55).cgColor)
                    let p = CGMutablePath()
                    p.move(to: CGPoint(x: rect.minX, y: rect.minY + 20)); p.addLine(to: CGPoint(x: rect.minX + 20, y: rect.minY))
                    p.addLine(to: CGPoint(x: rect.minX + 40, y: rect.minY)); p.addLine(to: CGPoint(x: rect.minX, y: rect.minY + 40)); p.closeSubpath()
                    p.move(to: CGPoint(x: rect.minX + 24, y: rect.maxY)); p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + 24))
                    p.addLine(to: CGPoint(x: rect.maxX, y: rect.minY + 44)); p.addLine(to: CGPoint(x: rect.minX + 44, y: rect.maxY)); p.closeSubpath()
                    ctx.addPath(p); ctx.fillPath()
                case "treetop":
                    ctx.setFillColor(theme.groundDark.cgColor)
                    for i in 0..<3 { ctx.fill(CGRect(x: rect.minX, y: rect.minY + CGFloat(i) * 21 + 8, width: t, height: 5)) }
                default:
                    ctx.setFillColor(theme.groundDark.withAlphaComponent(0.5).cgColor)
                    for i in 0..<3 {
                        let hx = hash2(c, r, i), hy = hash2(r, c, i + 7)
                        ctx.fillEllipse(in: CGRect(x: rect.minX + 8 + hx * 40, y: rect.minY + 8 + hy * 40, width: 10, height: 7))
                    }
                }
            } else {
                outlineEdges(ctx, rect, c, r, solidAt, color: o)
                if !solidAt(c, r + 1) && map.tile(c, r + 1) != .spikes { snowCap(ctx, rect, c, r) }
            }
        case .ice, .breakable:
            if pass == 0 {
                ctx.setFillColor((tile == .ice ? Palette.ice : Palette.ice.withAlphaComponent(0.85)).cgColor); ctx.fill(rect)
                ctx.setFillColor(SKColor.white.withAlphaComponent(0.55).cgColor)
                ctx.fill(CGRect(x: rect.minX + 8, y: rect.maxY - 16, width: 22, height: 6))
                ctx.fill(CGRect(x: rect.minX + 8, y: rect.maxY - 28, width: 8, height: 8))
                ctx.setFillColor(Palette.iceDeep.withAlphaComponent(0.4).cgColor)
                ctx.fill(CGRect(x: rect.minX, y: rect.minY, width: t, height: 10))
                if tile == .breakable {
                    ctx.roundRect(rect.insetBy(dx: 3, dy: 3), 8, fill: .clear, stroke: Palette.iceDeep, width: 3)
                    ctx.line(CGPoint(x: rect.midX - 14, y: rect.maxY - 6), CGPoint(x: rect.midX + 2, y: rect.midY), color: Palette.iceDeep, width: 3)
                    ctx.line(CGPoint(x: rect.midX + 2, y: rect.midY), CGPoint(x: rect.midX - 6, y: rect.minY + 8), color: Palette.iceDeep, width: 3)
                    ctx.line(CGPoint(x: rect.midX + 2, y: rect.midY), CGPoint(x: rect.maxX - 8, y: rect.midY - 6), color: Palette.iceDeep, width: 3)
                }
            } else {
                outlineEdges(ctx, rect, c, r, solidAt, color: o)
            }
        case .oneWay:
            if pass == 1 {
                let bar = CGRect(x: rect.minX - 1, y: rect.maxY - 20, width: t + 2, height: 18)
                ctx.saveGState()
                ctx.addPath(CGPath(roundedRect: bar, cornerWidth: 8, cornerHeight: 8, transform: nil)); ctx.clip()
                ctx.setFillColor(Palette.scarfWhite.cgColor); ctx.fill(bar)
                ctx.setFillColor(Palette.candyRed.cgColor)
                for i in stride(from: -2, to: 5, by: 1) {
                    let x0 = rect.minX + CGFloat(i) * 18
                    ctx.move(to: CGPoint(x: x0, y: bar.minY)); ctx.addLine(to: CGPoint(x: x0 + 9, y: bar.minY))
                    ctx.addLine(to: CGPoint(x: x0 + 27, y: bar.maxY)); ctx.addLine(to: CGPoint(x: x0 + 18, y: bar.maxY)); ctx.closePath()
                }
                ctx.fillPath(); ctx.restoreGState()
                let l = map.tile(c - 1, r) == .oneWay, rgt = map.tile(c + 1, r) == .oneWay
                ctx.setStrokeColor(o); ctx.setLineWidth(4)
                ctx.move(to: CGPoint(x: bar.minX, y: bar.maxY)); ctx.addLine(to: CGPoint(x: bar.maxX, y: bar.maxY))
                ctx.move(to: CGPoint(x: bar.minX, y: bar.minY)); ctx.addLine(to: CGPoint(x: bar.maxX, y: bar.minY))
                if !l { ctx.move(to: CGPoint(x: bar.minX + 1, y: bar.minY)); ctx.addLine(to: CGPoint(x: bar.minX + 1, y: bar.maxY)) }
                if !rgt { ctx.move(to: CGPoint(x: bar.maxX - 1, y: bar.minY)); ctx.addLine(to: CGPoint(x: bar.maxX - 1, y: bar.maxY)) }
                ctx.strokePath()
                // snow on top
                ctx.setFillColor(Palette.snowWhite.cgColor)
                ctx.fillEllipse(in: CGRect(x: rect.minX + 4 + hash2(c, r) * 10, y: bar.maxY - 3, width: 34, height: 9))
            }
        case .spikes:
            if pass == 1 {
                for i in 0..<3 {
                    let x0 = rect.minX + 4 + CGFloat(i) * 19
                    let h = CGFloat(30 + hash2(c, r, i) * 14)
                    ctx.poly([CGPoint(x: x0, y: rect.minY + 2), CGPoint(x: x0 + 18, y: rect.minY + 2), CGPoint(x: x0 + 9, y: rect.minY + h)],
                             fill: SKColor(hex: 0xBDE7FA), width: 3)
                    ctx.line(CGPoint(x: x0 + 7, y: rect.minY + 8), CGPoint(x: x0 + 9, y: rect.minY + h - 10), color: .white, width: 2)
                }
            }
        case .empty:
            break
        }
    }

    private func outlineEdges(_ ctx: CGContext, _ rect: CGRect, _ c: Int, _ r: Int, _ solidAt: (Int, Int) -> Bool, color: CGColor) {
        ctx.setStrokeColor(color); ctx.setLineWidth(5)
        if !solidAt(c, r + 1) { ctx.move(to: CGPoint(x: rect.minX, y: rect.maxY)); ctx.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY)) }
        if !solidAt(c, r - 1) && r > 0 { ctx.move(to: CGPoint(x: rect.minX, y: rect.minY)); ctx.addLine(to: CGPoint(x: rect.maxX, y: rect.minY)) }
        if !solidAt(c - 1, r) && c > 0 { ctx.move(to: CGPoint(x: rect.minX, y: rect.minY)); ctx.addLine(to: CGPoint(x: rect.minX, y: rect.maxY)) }
        if !solidAt(c + 1, r) && c < map.width - 1 { ctx.move(to: CGPoint(x: rect.maxX, y: rect.minY)); ctx.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY)) }
        ctx.strokePath()
    }

    private func snowCap(_ ctx: CGContext, _ rect: CGRect, _ c: Int, _ r: Int) {
        let leftCap = map.tile(c - 1, r).isSolid && !map.tile(c - 1, r + 1).isSolid
        let rightCap = map.tile(c + 1, r).isSolid && !map.tile(c + 1, r + 1).isSolid
        let x0 = rect.minX - (leftCap ? 2 : 6), x1 = rect.maxX + (rightCap ? 2 : 6)
        let cap = CGMutablePath()
        cap.move(to: CGPoint(x: x0, y: rect.maxY - 12))
        cap.addLine(to: CGPoint(x: x0, y: rect.maxY + 6))
        cap.addQuadCurve(to: CGPoint(x: x1, y: rect.maxY + 6), control: CGPoint(x: (x0 + x1) / 2, y: rect.maxY + 14 + CGFloat(hash2(c, r) * 4)))
        cap.addLine(to: CGPoint(x: x1, y: rect.maxY - 12))
        // drips
        let d1 = rect.minX + 14 + CGFloat(hash2(c, r, 3) * 20)
        cap.addLine(to: CGPoint(x: d1 + 12, y: rect.maxY - 12))
        cap.addQuadCurve(to: CGPoint(x: d1, y: rect.maxY - 12), control: CGPoint(x: d1 + 6, y: rect.maxY - 28))
        cap.closeSubpath()
        ctx.addPath(cap); ctx.setFillColor(Palette.snowWhite.cgColor); ctx.fillPath()
        ctx.setFillColor(Palette.snowShadow.cgColor)
        ctx.fill(CGRect(x: x0 + 2, y: rect.maxY - 12, width: x1 - x0 - 4, height: 3))
        ctx.addPath(cap); ctx.setStrokeColor(Palette.outline.cgColor); ctx.setLineWidth(3.5); ctx.strokePath()
    }
}
