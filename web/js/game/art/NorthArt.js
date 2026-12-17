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
import { TreeArt } from './TreeArt.js';

const { sin, cos, tan, abs, min, max, floor, ceil, sqrt, atan2, pow, hypot } = Math;


/// World 3, the road north: sea ice, tundra creatures, aurora light, Santa's workshop and the sky.
/// Original designs in the same thick-outline cartoon style.
export class NorthArt {
        static auroraColors = [hex(0x5CF2B0), hex(0xFF7FD1), hex(0x7FB8FF)]
    static gloomGrey = hex(0x5E3E7A)

    // ── the frozen sea ──
    static floe(w) {
        return tc.texture(`n.floe${Math.trunc(w)}`, { size: S(w + 8, 44) }, ((c) => {
            let p = new CGPath()
            p.move(P(6, 30)); p.addLine(P(12, 40)); p.addLine(P(w - 4, 40))
            p.addLine(P(w + 2, 30)); p.addLine(P(w - 8, 6)); p.addLine(P(16, 4)); p.close()
            c.fillStroke(p, { fill: hex(0xBFE6F7) })
            c.roundRect(R(12, 28, w - 16, 10), 5, { fill: Palette.snowWhite, width: 0 })
            c.line(P(w * 0.3, 20), P(w * 0.42, 12), { color: hex(0x8FC7E2), width: 3 })
            c.line(P(w * 0.7, 22), P(w * 0.62, 14), { color: hex(0x8FC7E2), width: 3 })
        }))
    }
    static seal(up) {
        return tc.texture(`n.seal${up}`, { size: S(80, 64) }, ((c) => {
            c.ellipse(R(4, 2, 72, 16), { fill: hex(0x1C4E7A) })          // the hole
            if (!(up)) { c.ellipse(R(26, 6, 28, 8), { fill: hex(0x86A9C9), width: 0 }); return }
            c.roundRect(R(18, 8, 44, 50), 22, { fill: hex(0x9AA7B8) })
            c.ellipse(R(24, 8, 32, 26), { fill: hex(0xD9E0E8), width: 0 })
            for (const x of [32.0, 48]) { c.circle(P(x, 44), 4.5, { fill: Palette.coal, width: 0 }); c.circle(P(x + 1.5, 45.5), 1.5, { fill: Color.WHITE, width: 0 }) }
            c.ellipse(R(34, 32, 12, 8), { fill: Palette.coal, width: 0 })
            for (const s of [-1.0, 1.0]) { c.line(P(40 + 6 * s, 34), P(40 + 18 * s, 36), { color: Palette.outline, width: 2 }) }
            c.poly([P(18, 22), P(6, 14), P(20, 12)], { fill: hex(0x7E8C9F), width: 2.5 })
            c.poly([P(62, 22), P(74, 14), P(60, 12)], { fill: hex(0x7E8C9F), width: 2.5 })
        }))
    }

    // ── the tundra ──
    static hare(frame) {   // facing right
        return tc.texture(`n.hare${frame}`, { size: S(70, 64) }, ((c) => {
            let leap = frame === 1
            c.ellipse(R(8, leap ? 14 : 6, 44, 30), { fill: Palette.snowWhite })
            c.circle(P(10, leap ? 30 : 22), 7, { fill: Palette.scarfWhite, width: 2.5 })
            c.ellipse(R(leap ? 2 : 10, leap ? 6 : 2, 26, 10), { fill: Palette.snowWhite, width: 2.5 })     // back foot
            c.circle(P(52, leap ? 40 : 34), 14, { fill: Palette.snowWhite })
            for (const [dx, r] of [[-4.0, 0.25], [4.0, -0.1]]) {
                let ear = new CGPath(); let base = P(50 + dx, (leap ? 50 : 44))
                ear.addEllipse(R(-6, 0, 12, 30), CGAffineTransform(base.x, base.y).rotated(r))
                c.fillStroke(ear, { fill: Palette.snowWhite, width: 2.5 })
            }
            EnemyArt.angryEyes(c, 56, leap ? 42 : 36, 10)
            c.circle(P(66, leap ? 36 : 30), 3, { fill: hex(0xFF9CB4), width: 1.5 })
        }))
    }
    static gustStreak() {
        return tc.texture("n.streak", { size: S(60, 8) }, ((c) => c.roundRect(R(2, 2, 56, 4), 2, { fill: Color.WHITE, width: 0 })))
    }

    // ── the aurora ──
    static bridge(w, { color } = {}) {
        return tc.texture(`n.bridge${Math.trunc(w)}.${color}`, { size: S(w + 8, 34) }, ((c) => {
            let col = NorthArt.auroraColors[color % 3]
            c.roundRect(R(2, 4, w + 4, 26), 13, { fill: col.withAlpha(0.35), stroke: col, width: 3 })
            c.roundRect(R(8, 14, w - 8, 8), 4, { fill: Color.WHITE.withAlpha(0.85), width: 0 })
            for (let x = 20.0; x < (w); x += 40) { c.circle(P(x, 18), 3, { fill: Color.WHITE, width: 0 }) }
        }))
    }

    // ── the workshop ──
    static pressHead() {
        return tc.texture("n.press", { size: S(108, 72) }, ((c) => {
            c.roundRect(R(4, 4, 100, 46), 6, { fill: Palette.candyRed })
            c.setFillColor(Palette.gold); for (let x = 14.0; x < 100; x += 22) { c.fill(R(x, 8, 8, 38)) }
            c.roundRect(R(2, 2, 104, 12), 4, { fill: hex(0x5A4A6A) })
            c.roundRect(R(30, 48, 48, 20), 5, { fill: hex(0x8A8FA6) })
        }))
    }
    static lever(pulled) {
        return tc.texture(`n.lever${pulled}`, { size: S(64, 80) }, ((c) => {
            let tip = pulled ? P(52, 52) : P(12, 62)
            c.line(P(32, 18), tip, { color: Palette.outline, width: 11 })
            c.line(P(32, 18), tip, { color: hex(0x9AA0B8), width: 6 })
            c.circle(tip, 10, { fill: pulled ? Palette.holly : Palette.candyRed })
            c.roundRect(R(10, 2, 44, 20), 6, { fill: hex(0x6B4E3A) })
        }))
    }
    static soldier(frame) {   // facing right
        return tc.texture(`n.soldier${frame}`, { size: S(64, 88) }, ((c) => {
            let step = frame === 0 ? 4 : -4
            c.roundRect(R(20 + step, 2, 11, 26), 4, { fill: Palette.navy })
            c.roundRect(R(33 - step, 2, 11, 26), 4, { fill: Palette.navy })
            c.roundRect(R(16, 24, 32, 30), 6, { fill: Palette.candyRed })
            c.line(P(18, 50), P(46, 28), { color: Palette.scarfWhite, width: 4 })
            c.circle(P(32, 62), 11, { fill: hex(0xF6C6A8) })
            c.circle(P(36, 64), 2.5, { fill: Palette.coal, width: 0 })
            c.circle(P(38, 58), 3, { fill: hex(0xFF9C8A), width: 0 })
            c.roundRect(R(21, 68, 22, 18), 5, { fill: Palette.coal })           // tall hat
            c.roundRect(R(18, 66, 28, 6), 3, { fill: Palette.gold, width: 2 })
            c.line(P(50, 22), P(50, 70), { color: Palette.outline, width: 5 })       // wooden rifle-less pole with a flag
            c.poly([P(51, 70), P(62, 66), P(51, 61)], { fill: Palette.gold, width: 2 })
        }))
    }
    static tapeBug(frame) {
        return tc.texture(`n.tape${frame}`, { size: S(64, 46) }, ((c) => {
            for (let i = 0; i < 3; i++) { let x = 18 + (i) * 14, k = (i + frame) % 2 === 0 ? 4 : -4
                c.line(P(x, 12), P(x + k, 2), { color: Palette.outline, width: 3 }) }
            c.circle(P(32, 24), 19, { fill: hex(0xE8D9A8) })
            c.circle(P(32, 24), 8, { fill: hex(0x8A7A55) })
            c.poly([P(48, 16), P(62, 10), P(60, 18)], { fill: hex(0xF2E8C4, 0.9), width: 2 })
            EnemyArt.angryEyes(c, 34, 34, 12)
        }))
    }
    static paperChute() {
        return tc.texture("n.chute", { size: S(90, 96) }, ((c) => {
            c.roundRect(R(8, 4, 74, 84), 10, { fill: hex(0x7A4A2E) })
            c.roundRect(R(18, 6, 54, 52), 26, { fill: hex(0x2A1A14) })
            c.roundRect(R(4, 74, 82, 18), 6, { fill: Palette.gold })
        }))
    }
    static paperRoll(v) {
        return tc.texture(`n.roll${v % 3}`, { size: S(60, 60) }, ((c) => {
            let col = [Palette.candyRed, Palette.holly, hex(0x4D6BD8)][v % 3]
            c.circle(P(30, 30), 27, { fill: col })
            let p = new CGPath(); let r = 22; let a = 0
            p.move(P(30 + r, 30))
            while (r > 4) { a += 0.3; r -= 0.45; p.addLine(P(30 + cos(a) * r, 30 + sin(a) * r)) }
            c.addPath(p); c.setStrokeColor(Palette.gold); c.setLineWidth(3); c.strokePath()
        }))
    }
    static ribbonSeat(w) {
        return tc.texture(`n.ribbon${Math.trunc(w)}`, { size: S(w + 20, 90) }, ((c) => {
            c.roundRect(R(6, 4, w + 8, 18), 8, { fill: Palette.candyRed })
            c.setFillColor(Palette.gold); for (let x = 14.0; x < (w); x += 20) { c.fill(R(x, 7, 6, 12)) }
            let mid = (w + 20) / 2
            c.line(P(14, 20), P(mid, 70), { color: Palette.gold, width: 3 })
            c.line(P(w + 6, 20), P(mid, 70), { color: Palette.gold, width: 3 })
            c.poly([P(mid, 72), P(mid - 22, 86), P(mid - 22, 62)], { fill: Palette.candyRed, width: 2.5 })   // bow
            c.poly([P(mid, 72), P(mid + 22, 86), P(mid + 22, 62)], { fill: Palette.candyRed, width: 2.5 })
            c.circle(P(mid, 72), 6, { fill: Palette.gold, width: 2 })
        }))
    }

    // ── the sky ──
    static gloomCloud() {
        return tc.texture("n.gcloud", { size: S(150, 104) }, ((c) => {
            for (const [x, y, r] of [[40.0, 40.0, 30.0], [75, 56, 38], [110, 42, 30], [75, 30, 30]]) { c.circle(P(x, y), r, { fill: TreeArt.gloom }) }
            for (const [x, y, r] of [[40.0, 40.0, 26.0], [75, 56, 34], [110, 42, 26], [75, 30, 26]]) { c.circle(P(x, y), r, { fill: TreeArt.gloom, width: 0 }) }
            EnemyArt.angryEyes(c, 75, 50, 26)
            c.line(P(64, 32), P(86, 32), { color: Palette.outline, width: 3 })
        }))
    }
    static plane() {   // facing right, Pom sits in the cockpit
        return tc.sprite("n.plane", { size: S(190, 90), anchor: P(0.5, 0.3) }, ((c) => {
            c.poly([P(12, 40), P(4, 74), P(30, 74), P(44, 44)], { fill: Palette.candyRed })     // tail
            c.roundRect(R(14, 18, 150, 40), 20, { fill: Palette.candyRed })                                       // body
            c.roundRect(R(40, 22, 90, 10), 5, { fill: Palette.scarfWhite, width: 0 })
            c.roundRect(R(54, 4, 70, 16), 7, { fill: hex(0xC02A3A) })                                     // wing
            c.circle(P(168, 38), 12, { fill: Palette.gold })
            c.roundRect(R(172, 6, 8, 64), 4, { fill: hex(0xBFC6D9) })                                      // propeller
            c.roundRect(R(60, 54, 50, 8), 4, { fill: hex(0x7A2A2A) })                                     // cockpit rim
        }))
    }
    /// A hoop of fairy lights in the sky: a checkpoint for the plane. Fly through anywhere on its line.
    static hoop(lit) {
        return tc.texture(`n.hoop${lit}`, { size: S(110, 200) }, ((c) => {
            c.ellipse(R(16, 10, 78, 180), { fill: Color.CLEAR, stroke: Palette.outline, width: 14 })
            c.ellipse(R(16, 10, 78, 180), { fill: Color.CLEAR, stroke: lit ? Palette.gold : Palette.navy, width: 8 })
            for (let i = 0; i < 10; i++) {
                let a = (i) / 10 * 2 * Math.PI
                c.circle(P(55 + cos(a) * 39, 100 + sin(a) * 90), 6, { fill: lit ? [Palette.candyRed, Palette.gold, Palette.mint][i % 3] : hex(0x5A6480), width: 2 })
            }
        }))
    }
    static boots() {
        return tc.sprite("n.boots", { size: S(70, 26), anchor: P(0.5, 0) }, ((c) => {
            for (const x of [8.0, 38]) {
                c.roundRect(R(x, 2, 26, 18), 8, { fill: Palette.berry })
                c.circle(P(x + 13, 20), 4, { fill: Palette.gold, width: 2 })
            }
        }))
    }

    // ── Santa's fight ──
    static gloomPresent(returned) {
        return tc.texture(`n.gpresent${returned}`, { size: S(56, 56) }, ((c) => {
            c.roundRect(R(4, 4, 48, 40), 5, { fill: returned ? Palette.gold : NorthArt.gloomGrey })
            c.roundRect(R(2, 36, 52, 12), 4, { fill: returned ? Palette.candyRed : TreeArt.gloomDark })
            c.roundRect(R(23, 4, 10, 44), 3, { fill: returned ? Palette.candyRed : hex(0x9A8AB0), width: 2 })
            c.poly([P(28, 48), P(14, 56), P(16, 44)], { fill: returned ? Palette.candyRed : hex(0x9A8AB0), width: 2 })
            c.poly([P(28, 48), P(42, 56), P(40, 44)], { fill: returned ? Palette.candyRed : hex(0x9A8AB0), width: 2 })
        }))
    }
    static shockwave() {
        return tc.texture("n.wave", { size: S(70, 52) }, ((c) => {
            let p = new CGPath(); p.move(P(4, 4))
            p.addQuadCurve(P(66, 4), P(34, 96)); p.addQuadCurve(P(4, 4), P(34, 40))
            c.fillStroke(p, { fill: TreeArt.gloomGlow })
        }))
    }
}
