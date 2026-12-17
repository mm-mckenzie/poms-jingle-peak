// Ported from Sources/Game/Art/swift.
import { Color } from '../engine/color.js';
import { CGPath, CGGradient } from '../engine/cg.js';
import { tc } from '../engine/texture.js';
import { P, S, R, V, rnd, range, CGAffineTransform } from '../engine/geom.js';
import { Node, SpriteNode, LabelNode, ShapeNode, EmitterNode, sprite } from '../engine/nodes.js';
import { A } from '../engine/actions.js';
import { Palette, hex, hash2 } from './Palette.js';
import { Tile } from '../../core/TileMap.js';
import { Tuning } from '../../core/Tuning.js';
import { EnemyArt } from './EnemyArt.js';
import { Backdrop } from './BackdropArt.js';

const { sin, cos, tan, abs, min, max, floor, ceil, sqrt, atan2, pow, hypot } = Math;


/// Everything World 2 adds to look at: the tree's own toys and creatures, the crooked star, and the view up the trunk.
export class TreeArt {
    static gloom = hex(0x6B3FA0)
    static gloomDark = hex(0x3A2163)
    static gloomGlow = hex(0xC58BFF)
    /// The themes of the climb, bottom to top (the boss has its own, "crooked").
    static themes = ["boughs", "candles", "hollow", "lights", "frost", "crown"]
    static bulbs = [Palette.candyRed, Palette.gold, Palette.ice, Palette.mint]

    static starPoints(c, r, inner = 0.45, turn = 0) {
        return range(0, 10).map(((i) => { let a = (i) * Math.PI / 5 + Math.PI / 2 + turn, q = i % 2 === 0 ? r : r * inner; return P(c.x + cos(a) * q, c.y + sin(a) * q) }))
    }

    // MARK: Platforms
    /// Half a glass ball with a golden rim to stand on; the rim is the top 28 points.
    static bauble(w, v) {
        return tc.texture(`tree.bauble${Math.trunc(w)}.${v % 4}`, { size: S(w + 10, 120) }, ((c) => {
            let col = TreeArt.bulbs[v % 4], r = R(14, 6, w - 18, 190)
            c.saveGState(); c.clip(R(0, 0, w + 10, 102))
            c.ellipse(r, { fill: col, width: 5 })
            c.setFillColor(Color.WHITE.withAlpha(0.6)); c.fillEllipse(R(r.minX + r.width * 0.16, 44, r.width * 0.12, 34))
            c.setStrokeColor(Color.WHITE.withAlpha(0.5)); c.setLineWidth(4)
            c.move(P(r.minX + 12, 70)); for (let k = 1; k <= 8; k++) { c.addLine(P(r.minX + 12 + (k) * (r.width - 24) / 8, k % 2 === 0 ? 70 : 54)) }; c.strokePath()
            c.restoreGState()
            c.roundRect(R(5, 90, w, 26), 10, { fill: Palette.gold })
            c.setFillColor(Color.WHITE.withAlpha(0.7)); c.fill(R(16, 106, w - 24, 4))
        }))
    }
    /// The sprig a bauble's string is tied to.
    static sprig() {
        return tc.texture("tree.sprig", { size: S(110, 60) }, ((c) => {
            c.poly([P(4, 34), P(55, 56), P(106, 34), P(92, 32), P(86, 18), P(70, 28), P(55, 10), P(40, 28), P(24, 18), P(18, 32)], { fill: Palette.pine })
            c.roundRect(R(22, 42, 66, 12), 6, { fill: Palette.snowWhite, width: 3 }); c.circle(P(55, 22), 8, { fill: Palette.gold, width: 3 })
        }))
    }
    static lantern(w) {
        return tc.texture(`tree.lantern${Math.trunc(w)}`, { size: S(w + 70, 160) }, ((c) => {
            let x = 35
            c.glow(P(x + w / 2, 78), min(78, w / 2 + 34), { color: hex(0xFFA24D), alpha: 0.8 })
            let p = new CGPath(); p.move(P(x + 12, 130))
            p.addQuadCurve(P(x + w * 0.26, 24), P(x - 12, 60)); p.addLine(P(x + w * 0.74, 24))
            p.addQuadCurve(P(x + w - 12, 130), P(x + w + 12, 60)); p.close()
            c.fillStroke(p, { fill: hex(0xFF8B4A), width: 5 })
            c.saveGState(); c.addPath(p); c.clip(); c.glow(P(x + w / 2, 46), 80, { color: hex(0xFFF0A8), alpha: 1 })
            for (let k = 1; k < 4; k++) { c.line(P(x, 24 + (k) * 27), P(x + w, 24 + (k) * 27), { color: hex(0xC8502A, 0.6), width: 3 }) }
            c.restoreGState()
            c.roundRect(R(x + w * 0.28, 12, w * 0.44, 14), 5, { fill: Palette.candyRed })
            c.roundRect(R(x, 128, w, 26), 10, { fill: Palette.candyRed })
            c.setFillColor(Palette.gold); c.fill(R(x + 12, 138, w - 24, 5))
        }))
    }
    /// A row of fairy bulbs on a wire. Group 0 warm, group 1 cool.
    static fairy(w, group, lit) {
        return tc.texture(`tree.fairy${Math.trunc(w)}.${group}.${lit}`, { size: S(w + 40, 70) }, ((c) => {
            let col = group === 0 ? Palette.gold : hex(0x6FE3FF), n = max(2, Math.trunc(w / 40)), r = R(20, 24, w, 24)
            if (lit) { for (let i = 0; i < n; i++) { c.glow(P(20 + ((i) + 0.5) * w / (n), 34), 32, { color: col, alpha: 0.7 }) } }
            c.setLineDash(0, lit ? [] : [8, 8])
            c.roundRect(r, 11, { fill: lit ? col.withAlpha(0.55) : col.withAlpha(0.06), stroke: lit ? Palette.outline : col.withAlpha(0.6), width: lit ? 4 : 2.5 })
            c.setLineDash(0, [])
            for (let i = 0; i < n; i++) { c.circle(P(20 + ((i) + 0.5) * w / (n), 35), 12, { fill: lit ? hex(0xFFFBE0) : Palette.navy, stroke: lit ? Palette.outline : col.withAlpha(0.6), width: 3 }) }
        }))
    }

    // MARK: Candles
    static candle(v) {
        return tc.texture(`tree.candle${v % 3}`, { size: S(64, 84) }, ((c) => {
            let h = [58.0, 46, 66][v % 3], col = [Palette.candyRed, Palette.scarfWhite, Palette.holly][v % 3]
            c.ellipse(R(4, 2, 56, 16), { fill: Palette.gold })
            c.roundRect(R(15, 10, 34, h), 8, { fill: col })
            let drip = v % 3 === 1 ? Palette.windowGlow : Palette.scarfWhite
            c.roundRect(R(13, h - 2, 38, 13), 6, { fill: drip, width: 3 }); c.roundRect(R(20, h - 16, 8, 20), 4, { fill: drip, width: 0 })
            c.line(P(32, h + 8), P(32, h + 16), { color: Palette.outline, width: 4 })
        }))
    }
    static candleTops = [72, 60, 80]
    static flame() {
        return tc.texture("tree.flame", { size: S(90, 100) }, ((c) => {
            c.glow(P(45, 42), 44, { color: Palette.windowGlow, alpha: 0.9 })
            for (const [s, col] of [[1.0, hex(0xFF8A2B)], [0.58, hex(0xFFF1A0)]]) {
                let p = new CGPath(); p.move(P(45, 22 + 62 * s))
                p.addQuadCurve(P(45, 20), P(45 + 38 * s, 20 + 10 * s)); p.addQuadCurve(P(45, 22 + 62 * s), P(45 - 38 * s, 20 + 10 * s)); p.close()
                c.fillStroke(p, { fill: col, width: s === 1 ? 3.5 : 0 })
            }
        }))
    }

    // MARK: Creatures
    static squirrel(aiming) {        // facing right
        return tc.texture(`tree.squirrel${aiming}`, { size: S(100, 100) }, ((c) => {
            let fur = hex(0xC56A35), pale = hex(0xF6D9B8)
            let tail = new CGPath(); tail.move(P(36, 8)); tail.addCurve(P(22, 84), P(-14, 14), P(-6, 84))
            tail.addCurve(P(42, 34), P(52, 84), P(26, 56)); tail.close()
            c.fillStroke(tail, { fill: fur }); c.saveGState(); c.addPath(tail); c.clip(); c.ellipse(R(6, 62, 34, 24), { fill: pale, width: 0 }); c.restoreGState()
            c.ellipse(R(30, 4, 40, 48), { fill: fur }); c.ellipse(R(44, 8, 22, 34), { fill: pale, width: 0 })
            c.ellipse(R(34, 0, 24, 11), { fill: fur, width: 3 }); c.ellipse(R(56, 0, 18, 10), { fill: fur, width: 3 })
            for (const x of [44.0, 62]) { c.poly([P(x, 74), P(x + 10, 74), P(x + 5, 90)], { fill: fur, width: 3 }) }
            c.circle(P(57, 60), 20, { fill: fur }); c.ellipse(R(58, 46, 20, 14), { fill: pale, width: 0 })
            c.circle(P(76, 58), 3.5, { fill: Palette.outline, width: 0 })
            EnemyArt.angryEyes(c, 61, 65, 11)
            c.poly([P(42, 78), P(72, 78), P(50, 97)], { fill: Palette.holly, width: 3 }); c.circle(P(49, 96), 4, { fill: Palette.snowWhite, width: 2 })      // elf hat
            let hand = P(82, aiming ? 70 : 28)
            c.line(P(62, 34), hand, { color: Palette.outline, width: 11 }); c.line(P(62, 34), hand, { color: fur, width: 6 })
            TreeArt.cone(c, P(hand.x, hand.y + 8), 0.8)
        }))
    }
    static cone(c, p, s) {
        let w = 13 * s, h = 18 * s
        c.ellipse(R(p.x - w, p.y - h, 2 * w, 2 * h), { fill: Palette.wood, width: 3 })
        for (let k = 0; k < 3; k++) { let y = p.y - h * 0.5 + (k) * h * 0.5; c.move(P(p.x - w * 0.7, y + 3)); c.addLine(P(p.x, y - 3)); c.addLine(P(p.x + w * 0.7, y + 3)) }
        c.setStrokeColor(hex(0xC99562)); c.setLineWidth(2.5); c.strokePath()
    }
    static pinecone() { return tc.texture("tree.cone", { size: S(44, 52) }, ((c) => TreeArt.cone(c, P(22, 26), 1.25))) }

    static tangle(lit) {
        return tc.texture(`tree.tangle${lit}`, { size: S(110, 110) }, ((c) => {
            let m = P(55, 55)
            if (lit) { c.glow(m, 55, { color: Palette.gold, alpha: 0.9 }) }
            c.circle(m, 29, { fill: hex(0x1E5C3B) })
            c.saveGState(); c.addEllipse(R(26, 26, 58, 58)); c.clip()
            for (let k = 0; k < 7; k++) { let a = (k) * 0.9, d = (k - 3) * 8; c.move(P(55 + cos(a) * 40 - sin(a) * d, 55 + sin(a) * 40 + cos(a) * d)); c.addLine(P(55 - cos(a) * 40 - sin(a) * d, 55 - sin(a) * 40 + cos(a) * d)) }
            c.setStrokeColor(hex(0x43A36B)); c.setLineWidth(4); c.strokePath(); c.restoreGState()
            for (let k = 0; k < 7; k++) { let a = (k) * 2 * Math.PI / 7 + 0.4, q = P(55 + cos(a) * 28, 55 + sin(a) * 28); if (lit) { c.glow(q, 16, { color: TreeArt.bulbs[k % 4], alpha: 1 }) }; c.circle(q, 7.5, { fill: lit ? TreeArt.bulbs[k % 4] : hex(0x4A4660), width: 3 }) }
            EnemyArt.angryEyes(c, 55, 56, 18)
        }))
    }
    static gloomling() {
        return tc.texture("tree.gloomling", { size: S(90, 90) }, ((c) => {
            c.glow(P(45, 46), 45, { color: TreeArt.gloomGlow, alpha: 0.6 })
            let p = new CGPath(); p.move(P(18, 18)); p.addCurve(P(72, 18), P(14, 92), P(76, 92))
            for (const [i, x] of [63.0, 54, 45, 36, 27, 18].entries()) { p.addLine(P(x, i % 2 === 0 ? 29 : 18)) }
            p.close(); c.fillStroke(p, { fill: TreeArt.gloom })
            for (const x of [37.0, 57]) { c.ellipse(R(x - 7, 43, 14, 18), { fill: hex(0xF4E6FF), width: 0 }); c.circle(P(x + 2, 50), 4, { fill: Palette.outline, width: 0 }) }
            c.move(P(40, 37)); c.addQuadCurve(P(54, 37), P(47, 43)); c.setStrokeColor(Palette.outline); c.setLineWidth(3); c.strokePath()
        }))
    }

    // MARK: The star
    /// `healed` of its five points shine gold again; the rest are dark with TreeArt.gloom.
    static star(healed) {
        return tc.texture(`tree.star${healed}`, { size: S(220, 220) }, ((c) => {
            let m = P(110, 106), well = healed >= 5
            c.glow(m, 108, { color: well ? Palette.gold : TreeArt.gloomGlow, alpha: well ? 1 : 0.7 })
            let pts = TreeArt.starPoints(m, 82, 0.5, well ? 0 : 0.16)
            c.poly(pts, { fill: TreeArt.gloom, width: 10 })
            for (let i = 0; i < 5; i++) {
                let tip = pts[i * 2], a = pts[(i * 2 + 9) % 10], b = pts[i * 2 + 1], gold = i < healed
                for (const [q, col] of [[a, gold ? Palette.gold : TreeArt.gloom], [b, gold ? hex(0xE9A52A) : TreeArt.gloomDark]]) { c.poly([tip, q, m], { fill: col, width: 0 }) }
            }
            c.circle(m, 37, { fill: well ? Palette.gold : hex(0x7F55B5), width: 0 })
            if (!well) {      // cracks, fewer as it heals
                for (let k = healed; k < 5; k++) { let a = (k) * 1.25 + 0.5; c.move(P(m.x + cos(a) * 30, m.y + sin(a) * 30)); for (let j = 1; j <= 3; j++) { let r = 30 + (j) * 13, w = a + (j % 2 === 0 ? 0.14 : -0.12); c.addLine(P(m.x + cos(w) * r, m.y + sin(w) * r)) } }
                c.setStrokeColor(hex(0xE9D2FF)); c.setLineWidth(3.5); c.strokePath()
            }
            for (const x of [-14.0, 14]) {
                c.ellipse(R(m.x + x - 7, m.y - 2, 14, 18), { fill: Palette.outline, width: 0 }); c.circle(P(m.x + x + 2, m.y + 11), 3, { fill: Color.WHITE, width: 0 })
                if (!well) { c.line(P(m.x + x * 1.9, m.y + 18), P(m.x + x * 0.6, m.y + 25), { color: Palette.outline, width: 4 }) }    // worried brows
            }
            if (!well) { c.circle(P(m.x + 17, m.y - 11), 4, { fill: Palette.ice, width: 0 }) }
            c.move(P(m.x - 11, m.y - 16)); c.addQuadCurve(P(m.x + 11, m.y - 16), P(m.x, m.y + (well ? -28 : -5)))
            c.setStrokeColor(Palette.outline); c.setLineWidth(4); c.strokePath()
        }))
    }
    /// Pom's striped scarf, wrapped round the star's middle like a bandage.
    static bandage() {
        return tc.texture("tree.bandage", { size: S(150, 70) }, ((c) => {
            c.roundRect(R(14, 36, 122, 22), 10, { fill: Palette.pomRed }); c.roundRect(R(96, 4, 20, 44), 6, { fill: Palette.pomRed })
            c.setFillColor(Palette.scarfWhite); for (let x = 26.0; x < 128; x += 20) { c.fill(R(x, 39, 8, 16)) }; for (const y of [10.0, 24]) { c.fill(R(99, y, 14, 6)) }
        }))
    }
    static bulb(lit) {
        return tc.texture(`tree.bulb${lit}`, { size: S(130, 140) }, ((c) => {
            let m = P(65, 66)
            if (lit) { c.glow(m, 64, { color: Palette.gold, alpha: 1 }) }
            c.ellipse(R(37, 28, 56, 72), { fill: lit ? hex(0xFFE27A) : hex(0x4B4370) })
            c.ellipse(R(47, 62, 12, 24), { fill: Color.WHITE.withAlpha(lit ? 0.9 : 0.3), width: 0 })
            c.roundRect(R(47, 14, 36, 20), 5, { fill: Palette.gold })
            if (!lit) { c.setLineDash(0, [9, 8]); c.setStrokeColor(Palette.gold.withAlpha(0.85)); c.setLineWidth(3.5); c.strokeEllipse(R(27, 17, 76, 94)) }
        }))
    }
    static shard() {
        return tc.texture("tree.shard", { size: S(70, 50) }, ((c) => {      // points right
            c.glow(P(36, 25), 30, { color: TreeArt.gloomGlow, alpha: 0.9 })
            c.poly([P(64, 25), P(34, 38), P(10, 25), P(34, 12)], { fill: hex(0x9B62DC) }); c.poly([P(58, 25), P(34, 33), P(20, 25)], { fill: hex(0xE3C4FF), width: 0 })
        }))
    }

    // MARK: Goal and power-up
    /// The big switch that turns on this part of the tree.
    static goal() {
        return tc.texture("tree.goal", { size: S(140, 200) }, ((c) => {
            c.glow(P(70, 138), 62, { color: Palette.gold, alpha: 0.9 })
            c.roundRect(R(22, 2, 96, 78), 12, { fill: Palette.holly }); c.setFillColor(Palette.candyRed); c.fill(R(60, 5, 20, 72)); c.fill(R(25, 32, 90, 16))
            c.ellipse(R(40, 94, 60, 80), { fill: hex(0xFFE27A) }); c.ellipse(R(51, 130, 13, 28), { fill: Color.WHITE, width: 0 })
            c.roundRect(R(50, 76, 40, 24), 6, { fill: Palette.gold })
            c.poly(TreeArt.starPoints(P(70, 184), 15), { fill: Palette.gold, width: 3 })
        }))
    }
    static mittens(c) {
        for (const [x, flip] of [[44.0, 1.0], [86.0, -1.0]]) {
            c.saveGState(); c.translateBy(x, 64); c.scaleBy(flip, 1); c.rotate(0.16)
            c.ellipse(R(6, -8, 16, 24), { fill: Palette.holly }); c.roundRect(R(-15, -14, 28, 42), 13, { fill: Palette.holly })
            c.setFillColor(Palette.holly); c.fill(R(6, -4, 8, 14)); c.roundRect(R(-17, -28, 32, 15), 6, { fill: Palette.scarfWhite }); c.restoreGState()
        }
        for (const [x, y] of [[40.0, 78.0], [90, 78], [65, 34]]) { c.ellipse(R(x - 4, y - 7, 8, 13), { fill: hex(0xFFB84D), width: 2 }) }      // marmalade
    }

    // MARK: The view up the trunk: three layers that repeat every screen height
    static layer(c, t, i) {
        let w = Backdrop.w, h = Backdrop.h
        let inside = t.id === "hollow", faint = Palette.outline.withAlpha(0.35)
        /// Draws once for each place a thing shows when the layer repeats.
        function wrap(body) { for (const dy of [-h, 0, h]) { c.saveGState(); c.translateBy(0, dy); body(); c.restoreGState() } }
        /// A drooping fir bough reaching in from one side.
        function bough(y, left, length, thick, seed, lights, { color } = {}) {
            let d = left ? 1 : -1, x0 = left ? -30 : w + 30
            let p = new CGPath(); p.move(P(x0, y + thick))
            p.addQuadCurve(P(x0 + d * length, y - thick * 0.9), P(x0 + d * length * 0.6, y + thick * 0.8))
            let n = max(4, Math.trunc(length / 46))
            for (let k = 0; k <= n; k++) { let f = 1 - (k) / (n), x = x0 + d * length * f, b = y - thick * (0.9 * f * f + 0.15); p.addLine(P(x + d * 8, b - thick * 0.75)); p.addLine(P(x - d * 20, b - thick * 0.1)) }
            p.close(); c.fillStroke(p, { fill: color, stroke: faint, width: 3 })
            let snow = new CGPath(); snow.move(P(x0, y + thick)); snow.addQuadCurve(P(x0 + d * length * 0.9, y - thick * 0.5), P(x0 + d * length * 0.58, y + thick * 0.84))
            c.addPath(snow); c.setStrokeColor(Palette.snowWhite.withAlpha(t.id === "frost" ? 0.75 : 0.4)); c.setLineWidth(t.id === "frost" ? 12 : 7); c.strokePath()
            if (!(lights)) { return }
            for (let k = 1; k <= 4; k++) { let f = (k) * 0.21, q = P(x0 + d * length * f, y - thick * (0.9 * f * f + 0.75)), col = TreeArt.bulbs[(k + seed) % 4]; c.glow(q, 22, { color: col, alpha: 0.7 }); c.circle(q, 7, { fill: col, stroke: faint, width: 2 }) }
        }
        switch (i) {
        case 0: {
            if (inside) { for (let k = 0; k < 26; k++) { let x = (k) * 52 + (hash2(k, 3) * 30); c.line(P(x, 0), P(x, h), { color: t.far.withAlpha(0.6), width: (8 + hash2(k, 4) * 20) }) } }
            else { wrap(() => { for (let k = 0; k < 6; k++) { bough((k) * 120 + 40, k % 2 === 0, (420 + hash2(k, 1) * 220), 46, k, false, { color: t.far }) } }) }
          break; }
        case 1: {
            let m = w / 2, half = inside ? 520 : 150
            if (inside) {          // the curved inner walls of the trunk, with knotholes looking out at the night
                for (const s of [-1.0, 1.0]) { let x = m + s * half; c.setFillColor(t.mid); c.fill(R(s < 0 ? 0 : x, 0, w - half - m, h)); c.line(P(x, -5), P(x, h + 5), { color: faint, width: 6 }) }
            } else { c.setFillColor(t.mid); c.fill(R(m - half, 0, 2 * half, h)); for (const s of [-1.0, 1.0]) { c.line(P(m + s * half, -5), P(m + s * half, h + 5), { color: faint, width: 5 }) } }
            wrap(() => { for (let k = 0; k < 22; k++) {     // bark
                let side = inside ? (k % 2 === 0 ? hash2(k, 1) * (w / 2 - half) : w - hash2(k, 1) * (w / 2 - half)) : m - half + 14 + hash2(k, 1) * (2 * half - 28), y = hash2(k, 2) * h
                c.line(P(side, y), P(side + 4, y + 60 + hash2(k, 5) * 60), { color: Palette.outline.withAlpha(0.22), width: 6 })
            } })
            let holes = inside ? [[60, 210], [w - 66, 520]] : [[m - 40, 180], [m + 54, 530]]
            for (const [x, y] of holes) {
                c.glow(P(x, y), 90, { color: inside ? Palette.ice : t.glow, alpha: 0.5 })
                c.ellipse(R(x - 30, y - 40, 60, 80), { fill: inside ? hex(0x2B3F78) : t.glow.withAlpha(0.85), stroke: Palette.outline.withAlpha(0.6), width: 5 })
                if (inside) { for (let k = 0; k < 4; k++) { c.circle(P(x - 14 + hash2(k, 7) * 28, y - 22 + hash2(k, 8) * 44), 2.5, { fill: Color.WHITE, width: 0 }) } }
                else { c.line(P(x, y - 40), P(x, y + 40), { color: Palette.outline.withAlpha(0.6), width: 4 }); c.line(P(x - 30, y), P(x + 30, y), { color: Palette.outline.withAlpha(0.6), width: 4 }) }     // somebody's window
            }
          break; }
        default: {
            if (inside) {
                for (let k = 0; k < 5; k++) { let x = (hash2(k, 11)) * w, y = (hash2(k, 12)) * (h - 160) + 80; c.glow(P(x, y), 60, { color: t.glow, alpha: 0.35 }); c.circle(P(x, y), 5, { fill: t.glow, width: 0 }) }     // glow-worms
            } else {
                wrap(() => { for (let k = 0; k < 4; k++) { bough((k) * 180 + 100, k % 2 === 1, (260 + hash2(k, 21) * 150), 54, k, t.id !== "frost", { color: t.near }) } })
                if (t.id === "candles") { wrap(() => { for (let k = 0; k < 4; k++) { let left = k % 2 === 1, q = P(left ? 120 : w - 120, (k) * 180 + 156); c.glow(P(q.x, q.y + 40), 60, { color: Palette.windowGlow, alpha: 0.7 }); c.roundRect(R(q.x - 8, q.y - 10, 16, 40), 4, { fill: Palette.scarfWhite.withAlpha(0.9), stroke: faint, width: 2 }); c.ellipse(R(q.x - 6, q.y + 30, 12, 22), { fill: Palette.windowGlow, width: 0 }) } }) }
            }
        
  break; }}
    }

    /// The whole tree for the world map. The sections whose stages are done shine.
    static map(lit, healed) {
        let key = "TreeArt.map.tree." + lit.map((($0) => $0 ? "1" : "0")).join('') + `${healed}`
        return tc.sprite(key, { size: S(1280, 720), anchor: P(0, 0) }, ((c) => {
            let g = new CGPath(); g.move(P(-20, -10)); g.addLine(P(-20, 120)); g.addQuadCurve(P(1300, 120), P(640, 200)); g.addLine(P(1300, -10)); g.close()
            c.fillStroke(g, { fill: Palette.snowWhite, width: 6 })
            c.roundRect(R(590, 120, 100, 70), 8, { fill: Palette.wood })
            for (let k = 0; k < 6; k++) {        // six tiers, one for each climbing stage
                let y = 130 + (k) * 64, half = 350 - (k) * 52, on = k < lit.length && lit[k]
                let p = new CGPath(); p.move(P(640, y + 150)); p.addQuadCurve(P(640 + half, y), P(640 + half * 0.4, y + 46))
                for (let j = 0; j < 8; j++) { let x = 640 + half - (j + 1) * half / 4; p.addQuadCurve(P(x, y), P(x + half / 8, y - 24)) }
                p.addQuadCurve(P(640, y + 150), P(640 - half * 0.4, y + 46)); p.close()
                c.fillStroke(p, { fill: on ? hex(0x2B9457) : hex(0x1C4F45), width: 5 })
                for (let j = 0; j < 9; j++) { let f = (j) / 8 * 2 - 1, q = P(640 + f * (half - 34), y + 16 + (1 - f * f) * 20), col = TreeArt.bulbs[(j + k) % 4]; if (on) { c.glow(q, 24, { color: col, alpha: 1 }) }; c.circle(q, 7, { fill: on ? col : hex(0x3A3A5A), width: 2.5 }) }
            }
            let s = P(640, 606); c.glow(s, 70, { color: healed ? Palette.gold : TreeArt.gloomGlow, alpha: 0.9 }); c.poly(TreeArt.starPoints(s, 36, healed ? 0 : 0.2), { fill: healed ? Palette.gold : TreeArt.gloom, width: 5 })
        }))
    }
    /// The tree as it shoots up in the cutscene: tall enough to leave the screen.
    static tallTree() {
        return tc.sprite("tree.tall", { size: S(420, 900), anchor: P(0.5, 0) }, ((c) => {
            c.roundRect(R(180, 0, 60, 70), 6, { fill: Palette.wood })
            for (let k = 0; k < 9; k++) { let y = 40 + (k) * 88, half = 200 - (k) * 18; c.poly([P(210 - half, y), P(210 + half, y), P(210, y + 170)], { fill: hex(k % 2 === 0 ? 0x1C5A45 : 0x236B50), width: 5 }); for (let j = 0; j < 5; j++) { c.circle(P(210 - half + 24 + (j) * (half - 24) / 2, y + 14), 6, { fill: hex(0x3A3A5A), width: 2.5 }) } }
        }))
    }
}
