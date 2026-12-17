// Ported from Sources/Game/Art/BackdropArt.swift.
import { Color } from '../engine/color.js';
import { CGPath, CGGradient } from '../engine/cg.js';
import { tc } from '../engine/texture.js';
import { P, S, R, V, rnd, range, CGAffineTransform } from '../engine/geom.js';
import { Node, SpriteNode, LabelNode, ShapeNode, EmitterNode, sprite } from '../engine/nodes.js';
import { A } from '../engine/actions.js';
import { Palette, hex, hash2 } from './Palette.js';
import { Tile } from '../../core/TileMap.js';
import { Tuning } from '../../core/Tuning.js';
import { TreeArt } from './TreeArt.js';

const { sin, cos, tan, abs, min, max, floor, ceil, sqrt, atan2, pow, hypot } = Math;


/// Parallax background: a fixed sky plus three tiling layers. They tile sideways, or upwards in the climbing world.
export class Backdrop extends Node {
    static w = 1280
    static h = 720

    constructor(theme) {
        super()
        this.factors = [0.1, 0.3, 0.6]; this.layers = []
        this.scrolls = theme.id !== "treetop" && theme.id !== "crooked"; this.upward = TreeArt.themes.includes(theme.id)      // the one-screen boss arena: its branches frame the view
        const sky = tc.sprite(`sky.${theme.id}`, { size: S(Backdrop.w, Backdrop.h), anchor: P(0, 0) }, (c) => Backdrop.drawSky(c, theme))
        sky.position = P(-Backdrop.w / 2, -Backdrop.h / 2)
        sky.zPosition = -100
        this.addChild(sky)
        // Past the Mac's 16:9 picture (a browser window of any shape): the sky carries on, mirrored at its sides so
        // its colours and ribbons join up, plain above and below.
        for (const side of [-1, 1]) {
            const m = new SpriteNode({ texture: sky.texture, size: S(Backdrop.w, Backdrop.h), anchor: P(0, 0) })
            m.xScale = -1; m.position = P(side < 0 ? -Backdrop.w / 2 : Backdrop.w * 1.5, -Backdrop.h / 2); m.zPosition = -100
            this.addChild(m)
        }
        for (const [color, y] of [[theme.skyTop, Backdrop.h / 2], [theme.skyBottom, -Backdrop.h / 2 - Backdrop.h * 2]]) {
            const band = sprite({ color, size: S(Backdrop.w * 3, Backdrop.h * 2) }); band.anchorPoint = P(0, 0)
            band.position = P(-Backdrop.w * 1.5, y); band.zPosition = -100
            this.addChild(band)
        }
        for (let i = 0; i < 3; i++) {
            const layer = new Node(); layer.zPosition = -90 + i * 10
            const tex = tc.texture(`bg.${theme.id}.${i}`, { size: S(Backdrop.w, Backdrop.h) }, (c) => {
                if (TreeArt.themes.includes(theme.id)) TreeArt.layer(c, theme, i); else Backdrop.drawLayer(c, theme, i)
            })
            // Two copies cover the Mac's picture as it scrolls; the extra ones cover a wider (or taller) browser window.
            for (let k = -1; k < 3; k++) for (const col of this.upward ? [-1, 0, 1] : [0]) {
                const s = sprite(tex, { size: S(Backdrop.w, Backdrop.h) })
                s.anchorPoint = P(0, 0)
                s.position = this.upward ? P(col * Backdrop.w, k * Backdrop.h) : P(k * Backdrop.w, 0)
                layer.addChild(s)
            }
            if (this.upward) layer.alpha = [1, 1, 0.55][i]      // boughs behind must never pass for boughs to stand on
            this.addChild(layer); this.layers.push(layer)
        }
    }

    /// Called with the camera center; backdrop is a child of the camera.
    scroll(p) {
        this.layers.forEach((l, i) => {
            const f = this.scrolls ? this.factors[i] : 0
            if (this.upward) {
                let off = (p.y * f) % Backdrop.h; if (off < 0) off += Backdrop.h
                l.position = P(-Backdrop.w / 2, -Backdrop.h / 2 - off); return
            }
            let off = (p.x * f) % Backdrop.w
            if (off < 0) off += Backdrop.w
            l.position = P(-Backdrop.w / 2 - off, -Backdrop.h / 2 - min(120, max(-60, (p.y - 360) * f * 0.25)))
        })
    }

    static drawSky(c, t) {
        let g = new CGGradient([t.skyBottom, t.skyTop], [0, 1])
        c.drawLinearGradient(g, P(0, 0), P(0, Backdrop.h), [])
        // stars
        for (let i = 0; i < 90; i++) {
            let x = (hash2(i, 1) * (Backdrop.w)), y = (0.35 + hash2(i, 2) * 0.65) * Backdrop.h
            let r = (0.8 + hash2(i, 3) * 1.6)
            c.setFillColor(Color.WHITE.withAlpha((0.4 + hash2(i, 4) * 0.6)))
            c.fillEllipse(R(x, y, r * 2, r * 2))
        }
        switch (t.id) {
        case "village": case "ridge": case "woods": case "toyworks": {
            c.glow(P(1010, 590), 110, { color: hex(0xFFF3C4), alpha: 0.35 })
            c.circle(P(1010, 590), 44, { fill: hex(0xFFF6D8), width: 0 })
            c.circle(P(995, 600), 8, { fill: hex(0xEFE2B8), width: 0 })
          break; }
        case "treetop": case "summit": case "crown": case "frost": {
            // aurora ribbons
            for (const [i, col] of [Palette.mint, hex(0x8C7CF0)].entries()) {
                let p = new CGPath()
                p.move(P(0, 470 + (i) * 70))
                for (let x = 0; x <= Backdrop.w; x += 40) {
                    p.addLine(P(x, 470 + (i) * 70 + 40 * sin(x / 160 + (i))))
                }
                c.addPath(p); c.setStrokeColor(col.withAlpha(0.35)); c.setLineWidth(46); c.strokePath()
            }
          break; }
        case "boughs": case "candles": case "lights": { break
          break; }
        default: {
            for (let i = 0; i < 14; i++) {
                let x = (hash2(i, 9) * (Backdrop.w)), y = (hash2(i, 8) * (Backdrop.h))
                c.glow(P(x, y), 60, { color: hash2(i, 5) > 0.5 ? Palette.mint : hex(0xFF9AD5), alpha: 0.25 })
            }
        
  break; }}
    }

    /// Periodic silhouette across the full width so the layer tiles seamlessly.
    static ridgePath(base, amp, waves, phase, o = 0) {
        let p = new CGPath()
        p.move(P(-o, 0))
        for (let x = -o; x <= Backdrop.w + o; x += 8) {
            let y = base
            for (const [i, k] of waves.entries()) { y += amp / (i + 1) * sin(2 * Math.PI * k * x / Backdrop.w + phase * (i + 1)) }
            p.addLine(P(x, y))
        }
        p.addLine(P(Backdrop.w + o, 0)); p.close()
        return p
    }

    static drawLayer(c, t, i) {
        switch (i) {
        case 0: {
            // Far mountains with snowy tops.
            let p = Backdrop.ridgePath(300, 110, [2, 5, 9], 0.7)
            c.addPath(p); c.setFillColor(t.far); c.fillPath()
            c.saveGState(); c.addPath(p); c.clip()
            c.addPath(Backdrop.ridgePath(380, 110, [2, 5, 9], 0.7))
            c.setFillColor(Color.WHITE.withAlpha(0.25)); c.fillPath()
            c.restoreGState()
          break; }
        case 1: {
            Backdrop.drawMid(c, t)
          break; }
        default: {
            let p = Backdrop.ridgePath(110, 40, [3, 7], 2.1)
            c.addPath(p); c.setFillColor(t.near.withAlpha(["village", "ridge", "woods", "summit"].includes(t.id) ? 0.9 : 0.7)); c.fillPath()
            // Outline the ridge line only (the path's sides would show as a seam where the layer repeats).
            c.saveGState(); c.clip(R(0, 4, Backdrop.w, Backdrop.h))
            c.addPath(Backdrop.ridgePath(110, 40, [3, 7], 2.1, 40)); c.setStrokeColor(Palette.outline.withAlpha(0.25)); c.setLineWidth(3); c.strokePath(); c.restoreGState()
        
  break; }}
    }

    static drawMid(c, t) {
        switch (t.id) {
        case "village": {
            // Row of gingerbread houses with glowing windows and string lights.
            let x = 20
            let i = 0
            while (x < Backdrop.w - 60) {
                let hw = (110 + hash2(i, 1) * 70), hh = (90 + hash2(i, 2) * 70)
                if (x + hw + 14 > Backdrop.w) { break }         // never cut a house at the tiling seam
                let body = R(x, 120, hw, hh)
                c.roundRect(body, 6, { fill: Palette.gingerbread.withAlpha(0.95), stroke: Palette.outline.withAlpha(0.6), width: 3 })
                c.poly([P(x - 12, 120 + hh), P(x + hw / 2, 120 + hh + 60), P(x + hw + 12, 120 + hh)], { fill: Palette.snowWhite, stroke: Palette.outline.withAlpha(0.6), width: 3 })
                for (let wx = x + 18; wx < x + hw - 30; wx += 44) {
                    c.glow(P(wx + 12, 120 + hh * 0.55), 34, { color: Palette.windowGlow, alpha: 0.5 })
                    c.roundRect(R(wx, 120 + hh * 0.42, 24, 26), 4, { fill: Palette.windowGlow, stroke: Palette.outline.withAlpha(0.6), width: 2.5 })
                }
                // icing zigzag
                c.setStrokeColor(Palette.icing); c.setLineWidth(3)
                c.move(P(x + 4, 120 + hh - 8))
                for (let k = x + 4; k < x + hw - 4; k += 10) { c.addLine(P(k + 5, 120 + hh - 14)); c.addLine(P(k + 10, 120 + hh - 8)) }
                c.strokePath()
                // string lights along the roof
                for (let k = 0; k < 6; k++) {
                    let lx = x - 6 + (k) * (hw + 12) / 5
                    let ly = 120 + hh + (k <= 2 ? (k) : (5 - k)) * 20 - 6
                    let col = [Palette.candyRed, Palette.gold, Palette.holly, Palette.ice][k % 4]
                    c.glow(P(lx, ly), 9, { color: col, alpha: 0.8 })
                    c.circle(P(lx, ly), 3.5, { fill: col, width: 0 })
                }
                x += hw + (40 + hash2(i, 3) * 60); i += 1
            }
            c.setFillColor(t.near); c.fill(R(0, 0, Backdrop.w, 124))
          break; }
        case "caverns": {
            for (let i = 0; i < 9; i++) {
                let x = (i) * Backdrop.w / 9 + (hash2(i, 1) * 60)
                let hh = (200 + hash2(i, 2) * 260)
                let col = hash2(i, 3) > 0.5 ? Palette.mint : hex(0xFF9AD5)
                c.glow(P(x + 30, hh * 0.6), 120, { color: col, alpha: 0.25 })
                c.poly([P(x, 0), P(x + 22, hh), P(x + 48, hh * 0.85), P(x + 64, 0)], { fill: col.withAlpha(0.55), stroke: Palette.outline.withAlpha(0.4), width: 3 })
                // stalactite
                c.poly([P(x + 70, Backdrop.h), P(x + 90, Backdrop.h - (120 + hash2(i, 5) * 140)), P(x + 110, Backdrop.h)], { fill: t.mid, stroke: Palette.outline.withAlpha(0.4), width: 3 })
            }
          break; }
        case "woods": {
            // A forest of giant candy canes between dark pines.
            for (let i = 0; i < 11; i++) {
                let x = (i) * Backdrop.w / 11 + 20 + (hash2(i, 1) * 40)
                if (i % 2 === 0) {
                    for (const wrap of [-Backdrop.w, 0, Backdrop.w]) { if (!(x + wrap > -90 && x + wrap < Backdrop.w + 90)) continue; Backdrop.drawPine(c, x + wrap, 118, (1.1 + hash2(i, 2) * 0.8), true, i, { color: t.mid }) }
                    continue
                }
                let hh = (200 + hash2(i, 3) * 150), r = 30
                let p = new CGPath()
                p.move(P(x, 100)); p.addLine(P(x, 100 + hh))
                p.addArc(P(x + r, 100 + hh), r, Math.PI, 0, true)
                p.addLine(P(x + 2 * r, 80 + hh))
                for (const [col, lw, dash] of [[Palette.outline.withAlpha(0.5), 28.0, false], [hex(0xCFE3DC), 22.0, false], [hex(0xB0485A), 22.0, true]]) {
                    c.saveGState(); c.setLineCap('butt')
                    if (dash) { c.setLineDash(0, [20, 22]) }
                    c.addPath(p); c.setStrokeColor(col); c.setLineWidth(lw); c.strokePath(); c.restoreGState()
                }
            }
            c.setFillColor(t.near.withAlpha(0.8)); c.fill(R(0, 0, Backdrop.w, 124))
          break; }
        case "toyworks": {
            // Workshop wall: turning cogs, warm windows and shelves of toys.
            for (let i = 0; i < 6; i++) {
                let x = (i) * Backdrop.w / 6 + 100, y = (300 + hash2(i, 1) * 180), r = (46 + hash2(i, 2) * 34)
                for (let k = 0; k < 10; k++) {
                    let a = (k) * Math.PI / 5
                    c.circle(P(x + cos(a) * r, y + sin(a) * r), r * 0.2, { fill: t.mid, stroke: Palette.outline.withAlpha(0.4), width: 3 })
                }
                c.circle(P(x, y), r, { fill: t.mid, stroke: Palette.outline.withAlpha(0.4), width: 3 })
                c.circle(P(x, y), r * 0.35, { fill: t.far, stroke: Palette.outline.withAlpha(0.4), width: 3 })
            }
            for (let i = 0; i < 5; i++) {
                let x = (i) * Backdrop.w / 5 + 40
                c.glow(P(x + 40, 220), 90, { color: Palette.windowGlow, alpha: 0.35 })
                c.roundRect(R(x, 180, 80, 84), 10, { fill: Palette.windowGlow.withAlpha(0.85), stroke: Palette.outline.withAlpha(0.6), width: 4 })
                c.line(P(x + 40, 182), P(x + 40, 262), { color: Palette.outline.withAlpha(0.6), width: 4 })
                c.line(P(x + 2, 222), P(x + 78, 222), { color: Palette.outline.withAlpha(0.6), width: 4 })
                for (let k = 0; k < 3; k++) {                // toy blocks on the shelf beside the window
                    let col = [Palette.holly, Palette.gold, hex(0x5B7BE0)][(i + k) % 3].withAlpha(0.8)
                    c.roundRect(R(x + 104 + (k) * 38, 172, 32, 32), 5, { fill: col, stroke: Palette.outline.withAlpha(0.5), width: 3 })
                }
                c.fill(R(x + 96, 164, 124, 8))
            }
          break; }
        case "ridge": case "summit": {
            for (let i = 0; i < 16; i++) {
                let x = (i) * Backdrop.w / 16 + (hash2(i, 1) * 40)
                let s = (0.7 + hash2(i, 2) * 0.6)
                for (const wrap of [-Backdrop.w, 0, Backdrop.w]) { if (!(x + wrap > -60 && x + wrap < Backdrop.w + 60)) continue; Backdrop.drawPine(c, x + wrap, 120, s, true, i, { color: t.mid }) }
            }
            c.setFillColor(t.near.withAlpha(0.8)); c.fill(R(0, 0, Backdrop.w, 124))
          break; }
        default: {
            // Giant tree branches with baubles.
            for (let i = 0; i < 5; i++) {
                let y = (140 + i * 110)
                let fromLeft = i % 2 === 0
                let p = new CGPath()
                let x0 = fromLeft ? -20 : Backdrop.w + 20, x1 = fromLeft ? Backdrop.w * 0.55 : Backdrop.w * 0.45
                p.move(P(x0, y + 30)); p.addLine(P(x1, y)); p.addLine(P(x0, y - 40)); p.close()
                c.fillStroke(p, { fill: t.mid, stroke: Palette.outline.withAlpha(0.4), width: 3 })
                for (let k = 0; k < 4; k++) {
                    let bx = x0 + (x1 - x0) * (0.25 + (k) * 0.2), by = y - 24
                    let col = [Palette.candyRed, Palette.gold, Palette.ice, Palette.mint][(i + k) % 4]
                    c.line(P(bx, y - 6), P(bx, by + 10), { color: Palette.gold, width: 2 })
                    c.circle(P(bx, by), 10, { fill: col, stroke: Palette.outline.withAlpha(0.5), width: 2 })
                }
            }
        
  break; }}
    }

    static drawPine(c, x, y, s, lights, seed, { color } = {}) {
        c.setFillColor(Palette.wood); c.fill(R(x - 6 * s, y, 12 * s, 22 * s))
        for (let k = 0; k < 3; k++) {
            let by = y + 18 * s + (k) * 34 * s, bw = (70 - (k) * 16) * s
            c.poly([P(x - bw / 2, by), P(x + bw / 2, by), P(x, by + 52 * s)], { fill: color, stroke: Palette.outline.withAlpha(0.5), width: 2.5 })
            c.setFillColor(Palette.snowWhite.withAlpha(0.85))
            c.fillEllipse(R(x - bw * 0.3, by + 30 * s, bw * 0.6, 8 * s))
        }
        if (lights) {
            for (let k = 0; k < 5; k++) {
                let lx = x + (hash2(seed, k) - 0.5) * 40 * s, ly = y + (30 + hash2(k, seed) * 70) * s
                let col = [Palette.candyRed, Palette.gold, Palette.ice][k % 3]
                c.glow(P(lx, ly), 7 * s, { color: col, alpha: 0.9 })
                c.circle(P(lx, ly), 2.5 * s, { fill: col, width: 0 })
            }
        }
        c.glow(P(x, y + 122 * s), 10 * s, { color: Palette.gold, alpha: 0.9 })
    }
}
