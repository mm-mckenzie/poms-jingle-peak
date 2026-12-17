// Ported from Sources/Game/Art/TileArt.swift.
import { Color } from '../engine/color.js';
import { CG, CGPath } from '../engine/cg.js';
import { makeCanvas, Texture } from '../engine/texture.js';
import { P, R } from '../engine/geom.js';
import { Node, SpriteNode, ViewExtent } from '../engine/nodes.js';
import { Palette, hex, hash2 } from './Palette.js';
import { TreeArt } from './TreeArt.js';
import { Tile, isSolid } from '../../core/TileMap.js';
import { Tuning } from '../../core/Tuning.js';
const { sin, cos, min, max, floor } = Math;

/// How sharp the drawn tiles are (pixels per point). Set from the screen's own sharpness, at most 2× as on the Mac.
export const TileQuality = {
    scale: 2,
    /// The sharpness to draw tiles at for a screen scale: a multiple of 1/8, so every tile edge (64 points) and chunk
    /// margin (24 points) lands on a whole pixel. Edges between pixels left faint lines between neighbouring tiles.
    fit(screenScale) { return Math.max(1, Math.min(2, Math.round(screenScale * 8) / 8)) },
};

/// Renders the tile map in 16×16-tile chunks. Only chunks near the camera exist: the ones coming up are drawn a few a
/// frame ahead of time and the ones left behind are dropped, so long levels stay light.
export class TileLayer extends Node {
    static chunk = 16
    static margin = 24
    static get span() { return TileLayer.chunk * Tuning.tile }

    constructor(map, theme) {
        super()
        this.map = map.copy(); this.theme = theme
        this.chunks = new Map(); this.queue = []
    }
    key(cx, cy) { return cx * 1000 + cy }

    /// Make sure everything near the camera is (or soon will be) drawn.
    stream(camera) {
        const s = TileLayer.span, rows = floor((this.map.height + TileLayer.chunk - 1) / TileLayer.chunk)
        const cols = floor((this.map.width + TileLayer.chunk - 1) / TileLayer.chunk)
        const range = ahead => { const lo = max(0, floor((camera.x - ahead) / s)), hi = min(cols - 1, floor((camera.x + ahead) / s)); return [lo, max(lo, hi)] }
        // Climbing levels are tall: only the rows around the camera matter.
        const rowRange = ahead => { const lo = min(rows - 1, max(0, floor((camera.y - ahead) / s))), hi = min(rows - 1, floor((camera.y + ahead) / s)); return [lo, max(lo, hi)] }
        const inR = (v, [a, b]) => v >= a && v <= b
        const ex = ViewExtent.x, ey = ViewExtent.top      // a wider or taller screen shows more of the level
        const visible = range(720 + ex), near = range(1700 + ex), keep = range(2600 + ex)
        const visibleRows = rowRange(440 + ey), nearRows = rowRange(1200 + ey), keepRows = rowRange(2000 + ey)
        this.queue = []
        for (let cx = near[0]; cx <= near[1]; cx++) for (let cy = nearRows[0]; cy <= nearRows[1]; cy++) {
            const k = this.key(cx, cy)
            if (this.chunks.has(k)) continue
            if (inR(cx, visible) && inR(cy, visibleRows)) this.place(k, TileLayer.draw(this.map, this.theme, cx, cy), cx, cy)
            else this.queue.push([k, cx, cy, Math.abs(cx * s - camera.x)])
        }
        // a couple of the ones coming up each frame, nearest first
        this.queue.sort((a, b) => a[3] - b[3])
        for (const [k, cx, cy] of this.queue.slice(0, 2)) this.place(k, TileLayer.draw(this.map, this.theme, cx, cy), cx, cy)
        for (const [k, n] of [...this.chunks]) if (!inR(floor(k / 1000), keep) || !inR(k % 1000, keepRows)) { n.removeFromParent(); this.chunks.delete(k) }
    }

    /// Redraw around tiles that changed (smashed ice walls).
    update(newMap, cells) {
        const dirty = new Set()
        for (const [c, r] of cells) {
            this.map.set(c, r, newMap.tile(c, r))
            for (let dc = -1; dc <= 1; dc++) for (let dr = -1; dr <= 1; dr++) if (c + dc >= 0 && r + dr >= 0) dirty.add(this.key(floor((c + dc) / TileLayer.chunk), floor((r + dr) / TileLayer.chunk)))
        }
        for (const k of dirty) if (this.chunks.has(k)) this.place(k, TileLayer.draw(this.map, this.theme, floor(k / 1000), k % 1000), floor(k / 1000), k % 1000)
    }

    place(k, image, cx, cy) {
        this.chunks.get(k)?.removeFromParent()
        if (!image) { const n = new Node(); this.chunks.set(k, n); return }   // an all-empty chunk: remember there's nothing to draw
        const size = TileLayer.span + 2 * TileLayer.margin
        const s = new SpriteNode({ texture: new Texture(image), size: { width: size, height: size }, anchor: { x: 0, y: 0 } })
        s.position = P(cx * TileLayer.span - TileLayer.margin, cy * TileLayer.span - TileLayer.margin)
        this.addChild(s); this.chunks.set(k, s)
    }

    static draw(map, theme, cx, cy) {
        const n = TileLayer.chunk, t = Tuning.tile, m = TileLayer.margin, c0 = cx * n, r0 = cy * n
        let any = false
        for (let c = c0; c < min(map.width, c0 + n) && !any; c++) for (let r = r0; r < r0 + n; r++) if (map.tile(c, r) !== Tile.empty) { any = true; break }
        if (!any) return null
        const scale = TileQuality.scale
        const pts = n * t + 2 * m, px = Math.ceil(pts * scale)
        const canvas = makeCanvas(px, px)
        const ctx = new CG(canvas, pts, pts, scale)
        ctx.translateBy(m - c0 * t, m - r0 * t)
        const painter = new TilePainter(map, theme)
        for (let pass = 0; pass < 2; pass++) {                     // fills first, then caps and outlines on top
            for (let c = c0 - 1; c <= c0 + n; c++) for (let r = r0 - 1; r <= r0 + n; r++) {
                if (c < 0 || c >= map.width || r < 0 || r >= map.height) continue
                painter.drawTile(ctx, c, r, pass)
            }
        }
        return canvas
    }
}

/// Draws single tiles.
export class TilePainter {
    constructor(map, theme) { this.map = map; this.theme = theme }

    drawTile(ctx, c, r, pass) {
        const t = Tuning.tile, theme = this.theme, map = this.map
        const rect = R(c * t, r * t, t, t)
        const tile = map.tile(c, r)
        const solidAt = (a, b) => isSolid(map.tile(a, b))
        const o = Palette.outline
        switch (tile) {
        case Tile.solid:
            if (pass === 0) {
                ctx.setFillColor(theme.ground); ctx.fill(rect)
                // texture specks / stripes
                switch (theme.id) {
                case "caverns": {
                    ctx.setFillColor(theme.groundDetail.withAlpha(0.55))
                    const p = new CGPath()
                    p.move(P(rect.minX, rect.minY + 20)); p.addLine(P(rect.minX + 20, rect.minY))
                    p.addLine(P(rect.minX + 40, rect.minY)); p.addLine(P(rect.minX, rect.minY + 40)); p.close()
                    p.move(P(rect.minX + 24, rect.maxY)); p.addLine(P(rect.maxX, rect.minY + 24))
                    p.addLine(P(rect.maxX, rect.minY + 44)); p.addLine(P(rect.minX + 44, rect.maxY)); p.close()
                    ctx.addPath(p); ctx.fillPath()
                    break }
                case "hollow":                          // wood grain
                    ctx.setStrokeColor(theme.groundDark.withAlpha(0.7)); ctx.setLineWidth(4)
                    for (let i = 0; i < 3; i++) { const y = rect.minY + 12 + i * 20; ctx.move(P(rect.minX, y)); ctx.addQuadCurve(P(rect.maxX, y), P(rect.midX, y + (hash2(c, r, i) > 0.5 ? 9 : -9))) }
                    ctx.strokePath()
                    break
                case "boughs": case "candles": case "lights": case "frost": case "crown": case "crooked":      // fir needles
                    for (let i = 0; i < 9; i++) {
                        const x = rect.minX + 4 + hash2(c, r, i) * 52, y = rect.minY + 4 + hash2(r, c, i + 20) * 46
                        ctx.line(P(x, y + 12), P(x + (i % 2 === 0 ? 8 : -8), y), { color: i % 3 === 0 ? theme.groundDetail.withAlpha(0.8) : theme.groundDark, width: 4 })
                    }
                    break
                case "treetop":
                    ctx.setFillColor(theme.groundDark)
                    for (let i = 0; i < 3; i++) ctx.fill(R(rect.minX, rect.minY + i * 21 + 8, t, 5))
                    break
                default:
                    ctx.setFillColor(theme.groundDark.withAlpha(0.5))
                    for (let i = 0; i < 3; i++) {
                        const hx = hash2(c, r, i), hy = hash2(r, c, i + 7)
                        ctx.fillEllipse(R(rect.minX + 8 + hx * 40, rect.minY + 8 + hy * 40, 10, 7))
                    }
                }
            } else {
                this.outlineEdges(ctx, rect, c, r, solidAt, o)
                if (r > 0 && !solidAt(c, r - 1) && (TreeArt.themes.includes(theme.id) || theme.id === "crooked") && theme.id !== "hollow") {      // needles hanging off the underside
                    for (let i = 0; i < 4; i++) { const x = rect.minX + i * 16; ctx.poly([P(x, rect.minY + 3), P(x + 16, rect.minY + 3), P(x + 8, rect.minY - 9 - hash2(c, r, i) * 9)], { fill: theme.ground, width: 3 }) }
                    ctx.setFillColor(theme.ground); ctx.fill(R(rect.minX, rect.minY + 1, t, 5))
                }
                if (!solidAt(c, r + 1) && map.tile(c, r + 1) !== Tile.spikes) this.snowCap(ctx, rect, c, r)
            }
            break
        case Tile.ice: case Tile.breakable:
            if (pass === 0) {
                ctx.setFillColor(tile === Tile.ice ? Palette.ice : Palette.ice.withAlpha(0.85)); ctx.fill(rect)
                ctx.setFillColor(Color.WHITE.withAlpha(0.55))
                ctx.fill(R(rect.minX + 8, rect.maxY - 16, 22, 6))
                ctx.fill(R(rect.minX + 8, rect.maxY - 28, 8, 8))
                ctx.setFillColor(Palette.iceDeep.withAlpha(0.4))
                ctx.fill(R(rect.minX, rect.minY, t, 10))
                if (tile === Tile.breakable) {
                    ctx.roundRect(rect.insetBy(3, 3), 8, { fill: Color.CLEAR, stroke: Palette.iceDeep, width: 3 })
                    ctx.line(P(rect.midX - 14, rect.maxY - 6), P(rect.midX + 2, rect.midY), { color: Palette.iceDeep, width: 3 })
                    ctx.line(P(rect.midX + 2, rect.midY), P(rect.midX - 6, rect.minY + 8), { color: Palette.iceDeep, width: 3 })
                    ctx.line(P(rect.midX + 2, rect.midY), P(rect.maxX - 8, rect.midY - 6), { color: Palette.iceDeep, width: 3 })
                }
            } else {
                this.outlineEdges(ctx, rect, c, r, solidAt, o)
            }
            break
        case Tile.frozen:                               // packed blue ice with a snowflake: stomp it
            if (pass === 0) {
                ctx.setFillColor(Palette.iceDeep.withAlpha(0.9)); ctx.fill(rect)
                ctx.setFillColor(Palette.ice); ctx.fill(rect.insetBy(6, 6))
                const m = P(rect.midX, rect.midY)
                for (let i = 0; i < 3; i++) {
                    const a = i * Math.PI / 3
                    ctx.line(P(m.x - cos(a) * 17, m.y - sin(a) * 17), P(m.x + cos(a) * 17, m.y + sin(a) * 17), { color: Color.WHITE, width: 4 })
                }
                ctx.setFillColor(Color.WHITE.withAlpha(0.6))
                ctx.fill(R(rect.minX + 9, rect.maxY - 15, 14, 5))
            } else {
                ctx.roundRect(rect.insetBy(2, 2), 6, { fill: Color.CLEAR, stroke: Palette.outline, width: 4 })
                if (!solidAt(c, r + 1)) this.snowCap(ctx, rect, c, r)
            }
            break
        case Tile.oneWay:
            if (pass === 1) {
                const bar = R(rect.minX - 1, rect.maxY - 20, t + 2, 18)
                ctx.saveGState()
                ctx.addPath(CGPath.roundedRect(bar, 8, 8)); ctx.clip()
                ctx.setFillColor(Palette.scarfWhite); ctx.fill(bar)
                ctx.setFillColor(Palette.candyRed)
                for (let i = -2; i < 5; i++) {
                    const x0 = rect.minX + i * 18
                    ctx.move(P(x0, bar.minY)); ctx.addLine(P(x0 + 9, bar.minY))
                    ctx.addLine(P(x0 + 27, bar.maxY)); ctx.addLine(P(x0 + 18, bar.maxY)); ctx.closePath()
                }
                ctx.fillPath(); ctx.restoreGState()
                const l = map.tile(c - 1, r) === Tile.oneWay, rgt = map.tile(c + 1, r) === Tile.oneWay
                ctx.setStrokeColor(o); ctx.setLineWidth(4)
                ctx.move(P(bar.minX, bar.maxY)); ctx.addLine(P(bar.maxX, bar.maxY))
                ctx.move(P(bar.minX, bar.minY)); ctx.addLine(P(bar.maxX, bar.minY))
                if (!l) { ctx.move(P(bar.minX + 1, bar.minY)); ctx.addLine(P(bar.minX + 1, bar.maxY)) }
                if (!rgt) { ctx.move(P(bar.maxX - 1, bar.minY)); ctx.addLine(P(bar.maxX - 1, bar.maxY)) }
                ctx.strokePath()
                // snow on top
                ctx.setFillColor(Palette.snowWhite)
                ctx.fillEllipse(R(rect.minX + 4 + hash2(c, r) * 10, bar.maxY - 3, 34, 9))
            }
            break
        case Tile.spikes:
            if (pass === 1) {
                for (let i = 0; i < 3; i++) {
                    const x0 = rect.minX + 4 + i * 19
                    const h = 30 + hash2(c, r, i) * 14
                    ctx.poly([P(x0, rect.minY + 2), P(x0 + 18, rect.minY + 2), P(x0 + 9, rect.minY + h)], { fill: hex(0xBDE7FA), width: 3 })
                    ctx.line(P(x0 + 7, rect.minY + 8), P(x0 + 9, rect.minY + h - 10), { color: Color.WHITE, width: 2 })
                }
            }
            break
        case Tile.beltRight: case Tile.beltLeft:
            this.drawBelt(ctx, rect, c, r, tile, pass, solidAt)
            break
        default:
            break
        }
    }

    /// Toy-factory conveyor: dark rubber with chevrons pointing the way it runs.
    drawBelt(ctx, rect, c, r, tile, pass, solidAt) {
        if (pass === 0) {
            ctx.setFillColor(this.theme.ground); ctx.fill(rect)
            ctx.setFillColor(hex(0x3A3550)); ctx.fill(R(rect.minX, rect.maxY - 34, rect.width, 34))
            for (let i = 0; i < 2; i++) {
                const x = rect.minX + 18 + i * 32, d = tile === Tile.beltRight ? 8 : -8
                ctx.move(P(x - d / 2, rect.maxY - 7)); ctx.addLine(P(x + d, rect.maxY - 17)); ctx.addLine(P(x - d / 2, rect.maxY - 27))
                ctx.setStrokeColor(Palette.gold); ctx.setLineWidth(5); ctx.strokePath()
            }
        } else {
            this.outlineEdges(ctx, rect, c, r, solidAt, Palette.outline)
            ctx.line(P(rect.minX, rect.maxY - 34), P(rect.maxX, rect.maxY - 34), { color: Palette.outline, width: 4 })
        }
    }

    outlineEdges(ctx, rect, c, r, solidAt, color) {
        ctx.setStrokeColor(color); ctx.setLineWidth(5)
        if (!solidAt(c, r + 1)) { ctx.move(P(rect.minX, rect.maxY)); ctx.addLine(P(rect.maxX, rect.maxY)) }
        if (!solidAt(c, r - 1) && r > 0) { ctx.move(P(rect.minX, rect.minY)); ctx.addLine(P(rect.maxX, rect.minY)) }
        if (!solidAt(c - 1, r) && c > 0) { ctx.move(P(rect.minX, rect.minY)); ctx.addLine(P(rect.minX, rect.maxY)) }
        if (!solidAt(c + 1, r) && c < this.map.width - 1) { ctx.move(P(rect.maxX, rect.minY)); ctx.addLine(P(rect.maxX, rect.maxY)) }
        ctx.strokePath()
    }

    snowCap(ctx, rect, c, r) {
        const map = this.map
        const leftCap = isSolid(map.tile(c - 1, r)) && !isSolid(map.tile(c - 1, r + 1))
        const rightCap = isSolid(map.tile(c + 1, r)) && !isSolid(map.tile(c + 1, r + 1))
        const x0 = rect.minX - (leftCap ? 2 : 6), x1 = rect.maxX + (rightCap ? 2 : 6)
        const cap = new CGPath()
        cap.move(P(x0, rect.maxY - 12))
        cap.addLine(P(x0, rect.maxY + 6))
        cap.addQuadCurve(P(x1, rect.maxY + 6), P((x0 + x1) / 2, rect.maxY + 14 + hash2(c, r) * 4))
        cap.addLine(P(x1, rect.maxY - 12))
        // drips
        const d1 = rect.minX + 14 + hash2(c, r, 3) * 20
        cap.addLine(P(d1 + 12, rect.maxY - 12))
        cap.addQuadCurve(P(d1, rect.maxY - 12), P(d1 + 6, rect.maxY - 28))
        cap.close()
        ctx.addPath(cap); ctx.setFillColor(Palette.snowWhite); ctx.fillPath()
        ctx.setFillColor(Palette.snowShadow)
        ctx.fill(R(x0 + 2, rect.maxY - 12, x1 - x0 - 4, 3))
        ctx.addPath(cap); ctx.setStrokeColor(Palette.outline); ctx.setLineWidth(3.5); ctx.strokePath()
    }
}
