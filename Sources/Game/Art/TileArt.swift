import SpriteKit

/// Renders the tile map in 16×16-tile chunks. Only chunks near the camera exist: the ones coming up are
/// drawn ahead of time on a background queue and the ones left behind are dropped, so long levels stay light.
final class TileLayer: SKNode {
    static let chunk = 16
    static let margin: CGFloat = 24
    private(set) var map: TileMap
    let theme: Theme
    private var chunks: [Int: SKNode] = [:]
    private var pending: [Int: Int] = [:]      // chunk key → version being drawn
    private var version = 0
    private let queue = DispatchQueue(label: "poms.tiles", qos: .userInitiated)
    private static var span: CGFloat { CGFloat(chunk) * CGFloat(Tuning.tile) }

    init(map: TileMap, theme: Theme) {
        self.map = map; self.theme = theme
        super.init()
    }
    required init?(coder: NSCoder) { fatalError() }

    private func key(_ cx: Int, _ cy: Int) -> Int { cx * 1000 + cy }

    /// Make sure everything near the camera is (or soon will be) drawn.
    func stream(camera: CGPoint) {
        let s = TileLayer.span, rows = (map.height + TileLayer.chunk - 1) / TileLayer.chunk
        let cols = (map.width + TileLayer.chunk - 1) / TileLayer.chunk
        func range(_ ahead: CGFloat) -> ClosedRange<Int> {
            let lo = max(0, Int(floor((camera.x - ahead) / s))), hi = min(cols - 1, Int(floor((camera.x + ahead) / s)))
            return lo...max(lo, hi)
        }
        // Climbing levels are tall: only the rows around the camera matter.
        func rowRange(_ ahead: CGFloat) -> ClosedRange<Int> {
            let lo = min(rows - 1, max(0, Int(floor((camera.y - ahead) / s)))), hi = min(rows - 1, Int(floor((camera.y + ahead) / s)))
            return lo...max(lo, hi)
        }
        let visible = range(720), near = range(2200), keep = range(3300)
        let visibleRows = rowRange(440), keepRows = rowRange(3000)
        for cx in near { for cy in rowRange(1800) {
            let k = key(cx, cy)
            guard chunks[k] == nil else { continue }
            if visible.contains(cx) && visibleRows.contains(cy) { place(k, image: TileLayer.draw(map, theme, cx, cy), cx, cy) }
            else if pending[k] == nil {
                version += 1; let v = version; pending[k] = v
                let map = self.map, theme = self.theme
                queue.async { [weak self] in
                    let img = TileLayer.draw(map, theme, cx, cy)
                    DispatchQueue.main.async {
                        guard let self, self.pending[k] == v else { return }
                        if self.chunks[k] == nil { self.place(k, image: img, cx, cy) }
                    }
                }
            }
        } }
        for (k, n) in chunks where !keep.contains(k / 1000) || !keepRows.contains(k % 1000) { n.removeFromParent(); chunks[k] = nil }
    }

    /// Redraw around tiles that changed (smashed ice walls).
    func update(map newMap: TileMap, changed cells: [(Int, Int)]) {
        var dirty = Set<Int>()
        for (c, r) in cells {
            map.set(c, r, newMap.tile(c, r))
            for dc in -1...1 { for dr in -1...1 where c + dc >= 0 && r + dr >= 0 { dirty.insert(key((c + dc) / TileLayer.chunk, (r + dr) / TileLayer.chunk)) } }
        }
        for k in dirty {
            pending[k] = nil                    // anything in flight shows the old tiles
            if chunks[k] != nil { place(k, image: TileLayer.draw(map, theme, k / 1000, k % 1000), k / 1000, k % 1000) }
        }
    }

    private func place(_ k: Int, image: CGImage?, _ cx: Int, _ cy: Int) {
        pending[k] = nil
        chunks[k]?.removeFromParent()
        guard let image else { chunks[k] = SKNode(); return }   // an all-empty chunk: remember there's nothing to draw
        let size = TileLayer.span + 2 * TileLayer.margin
        let tex = SKTexture(cgImage: image); tex.filteringMode = .linear
        let s = SKSpriteNode(texture: tex, size: CGSize(width: size, height: size))
        s.anchorPoint = .zero
        s.position = CGPoint(x: CGFloat(cx) * TileLayer.span - TileLayer.margin, y: CGFloat(cy) * TileLayer.span - TileLayer.margin)
        addChild(s); chunks[k] = s
    }

    /// Thread-safe: touches only its arguments.
    private static func draw(_ map: TileMap, _ theme: Theme, _ cx: Int, _ cy: Int) -> CGImage? {
        let n = chunk, t = CGFloat(Tuning.tile), m = margin, c0 = cx * n, r0 = cy * n
        var any = false
        for c in c0..<min(map.width, c0 + n) { for r in r0..<(r0 + n) where map.tile(c, r) != .empty { any = true } }
        guard any else { return nil }
        let px = Int((CGFloat(n) * t + 2 * m) * 2)
        let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
                            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.scaleBy(x: 2, y: 2); ctx.setLineJoin(.round); ctx.setLineCap(.round)
        ctx.translateBy(x: m - CGFloat(c0) * t, y: m - CGFloat(r0) * t)
        let painter = TilePainter(map: map, theme: theme)
        for pass in 0..<2 {                     // fills first, then caps and outlines on top
            for c in (c0 - 1)...(c0 + n) { for r in (r0 - 1)...(r0 + n) {
                guard c >= 0, c < map.width, r >= 0, r < map.height else { continue }
                painter.drawTile(ctx, c, r, pass: pass)
            } }
        }
        return ctx.makeImage()
    }
}

/// Draws single tiles.
struct TilePainter {
    let map: TileMap
    let theme: Theme

    func drawTile(_ ctx: CGContext, _ c: Int, _ r: Int, pass: Int) {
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
                case "hollow":                          // wood grain
                    ctx.setStrokeColor(theme.groundDark.withAlphaComponent(0.7).cgColor); ctx.setLineWidth(4)
                    for i in 0..<3 { let y = rect.minY + 12 + CGFloat(i) * 20; ctx.move(to: CGPoint(x: rect.minX, y: y)); ctx.addQuadCurve(to: CGPoint(x: rect.maxX, y: y), control: CGPoint(x: rect.midX, y: y + (hash2(c, r, i) > 0.5 ? 9 : -9))) }
                    ctx.strokePath()
                case "boughs", "candles", "lights", "frost", "crown", "crooked":      // fir needles
                    for i in 0..<9 {
                        let x = rect.minX + 4 + hash2(c, r, i) * 52, y = rect.minY + 4 + hash2(r, c, i + 20) * 46
                        ctx.line(CGPoint(x: x, y: y + 12), CGPoint(x: x + (i % 2 == 0 ? 8 : -8), y: y), color: i % 3 == 0 ? theme.groundDetail.withAlphaComponent(0.8) : theme.groundDark, width: 4)
                    }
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
                if r > 0, !solidAt(c, r - 1), TreeArt.themes.contains(theme.id) || theme.id == "crooked", theme.id != "hollow" {      // needles hanging off the underside
                    for i in 0..<4 { let x = rect.minX + CGFloat(i) * 16; ctx.poly([CGPoint(x: x, y: rect.minY + 3), CGPoint(x: x + 16, y: rect.minY + 3), CGPoint(x: x + 8, y: rect.minY - 9 - hash2(c, r, i) * 9)], fill: theme.ground, width: 3) }
                    ctx.setFillColor(theme.ground.cgColor); ctx.fill(CGRect(x: rect.minX, y: rect.minY + 1, width: t, height: 5))
                }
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
        case .frozen:                               // packed blue ice with a snowflake: stomp it
            if pass == 0 {
                ctx.setFillColor(Palette.iceDeep.withAlphaComponent(0.9).cgColor); ctx.fill(rect)
                ctx.setFillColor(Palette.ice.cgColor); ctx.fill(rect.insetBy(dx: 6, dy: 6))
                let m = CGPoint(x: rect.midX, y: rect.midY)
                for i in 0..<3 {
                    let a = CGFloat(i) * .pi / 3
                    ctx.line(CGPoint(x: m.x - cos(a) * 17, y: m.y - sin(a) * 17), CGPoint(x: m.x + cos(a) * 17, y: m.y + sin(a) * 17), color: .white, width: 4)
                }
                ctx.setFillColor(SKColor.white.withAlphaComponent(0.6).cgColor)
                ctx.fill(CGRect(x: rect.minX + 9, y: rect.maxY - 15, width: 14, height: 5))
            } else {
                ctx.roundRect(rect.insetBy(dx: 2, dy: 2), 6, fill: .clear, stroke: Palette.outline, width: 4)
                if !solidAt(c, r + 1) { snowCap(ctx, rect, c, r) }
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
        case .beltRight, .beltLeft:
            drawBelt(ctx, rect, c, r, tile, pass: pass, solidAt)
        case .empty:
            break
        }
    }

    /// Toy-factory conveyor: dark rubber with chevrons pointing the way it runs.
    private func drawBelt(_ ctx: CGContext, _ rect: CGRect, _ c: Int, _ r: Int, _ tile: Tile, pass: Int, _ solidAt: (Int, Int) -> Bool) {
        if pass == 0 {
            ctx.setFillColor(theme.ground.cgColor); ctx.fill(rect)
            ctx.setFillColor(SKColor(hex: 0x3A3550).cgColor); ctx.fill(CGRect(x: rect.minX, y: rect.maxY - 34, width: rect.width, height: 34))
            for i in 0..<2 {
                let x = rect.minX + 18 + CGFloat(i) * 32, d: CGFloat = tile == .beltRight ? 8 : -8
                ctx.move(to: CGPoint(x: x - d / 2, y: rect.maxY - 7)); ctx.addLine(to: CGPoint(x: x + d, y: rect.maxY - 17)); ctx.addLine(to: CGPoint(x: x - d / 2, y: rect.maxY - 27))
                ctx.setStrokeColor(Palette.gold.cgColor); ctx.setLineWidth(5); ctx.strokePath()
            }
        } else {
            outlineEdges(ctx, rect, c, r, solidAt, color: Palette.outline.cgColor)
            ctx.line(CGPoint(x: rect.minX, y: rect.maxY - 34), CGPoint(x: rect.maxX, y: rect.maxY - 34), color: Palette.outline, width: 4)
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
