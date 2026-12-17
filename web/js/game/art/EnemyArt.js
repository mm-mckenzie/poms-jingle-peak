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
import { TreeArt } from './TreeArt.js';
import { PowerText } from './Powers.js';

const { sin, cos, tan, abs, min, max, floor, ceil, sqrt, atan2, pow, hypot } = Math;


/// Original enemy and object designs, drawn in the thick-outline cartoon style.
export class EnemyArt {
        static angryEyes(c, cx, cy, spacing = 14) {
        for (const s of [-1.0, 1.0]) {
            let x = cx + (s) * spacing / 2
            c.circle(P(x, cy), 5, { fill: Color.WHITE, width: 2.5 })
            c.circle(P(x + 1, cy - 1), 2.5, { fill: Palette.coal, width: 0 })
            c.line(P(x - 6 * (s), cy + 9), P(x + 4 * (s), cy + 5), { color: Palette.outline, width: 3 })
        }
    }

    static grumpyGift(frame) {
        return tc.texture(`en.gift${frame}`, { size: S(72, 72) }, ((c) => {
            let footY = frame === 0 ? 4 : 7
            c.ellipse(R(14, footY, 16, 10), { fill: Palette.coal, width: 2 })
            c.ellipse(R(42, 11 - footY, 16, 10), { fill: Palette.coal, width: 2 })
            c.roundRect(R(8, 10, 56, 46), 6, { fill: Palette.candyRed })
            c.setFillColor(Palette.gold); c.fill(R(32, 12, 8, 42))
            c.roundRect(R(5, 44, 62, 14), 4, { fill: Palette.candyRed })
            c.setFillColor(Palette.gold); c.fill(R(32, 46, 8, 10))
            c.ellipse(R(18, 56, 18, 12), { fill: Palette.gold, width: 3 })
            c.ellipse(R(36, 56, 18, 12), { fill: Palette.gold, width: 3 })
            EnemyArt.angryEyes(c, 36, 32, 24)
            c.line(P(28, 18), P(44, 18), { color: Palette.outline, width: 3 })
        }))
    }
    static hollyHedgehog(frame) {
        return tc.texture(`en.hedge${frame}`, { size: S(76, 62) }, ((c) => {
            // holly-leaf spikes
            for (let i = 0; i < 7; i++) {
                let a = Math.PI * (0.15 + 0.7 * (i) / 6)
                let cx = 38 - cos(a) * 26, cy = 22 + sin(a) * 22
                c.poly([P(cx - 7, cy), P(cx + cos(a) * -18, cy + sin(a) * 18), P(cx + 7, cy)], { fill: Palette.holly, width: 3 })
            }
            c.ellipse(R(10, 6, 56, 40), { fill: hex(0x8A5A3A) })
            c.ellipse(R(40, 8, 30, 26), { fill: hex(0xE8C39A) })
            c.circle(P(68, 20), 6, { fill: Palette.berry, width: 2.5 })
            c.circle(P(52, 26), 4, { fill: Palette.coal, width: 0 })
            c.line(P(46, 33), P(56, 30), { color: Palette.outline, width: 3 })
            let fy = frame === 0 ? 2 : 4
            c.ellipse(R(18, fy, 12, 8), { fill: hex(0x5A3A26), width: 2 })
            c.ellipse(R(44, 6 - fy, 12, 8), { fill: hex(0x5A3A26), width: 2 })
        }))
    }
    static jingleBat(frame) {
        return tc.texture(`en.bat${frame}`, { size: S(96, 64) }, ((c) => {
            let up = frame === 0
            for (const s of [-1.0, 1.0]) {
                let sx = (s)
                let p = new CGPath()
                p.move(P(48 + sx * 10, 34))
                p.addLine(P(48 + sx * 44, up ? 56 : 18))
                p.addLine(P(48 + sx * 34, up ? 40 : 14))
                p.addLine(P(48 + sx * 26, up ? 46 : 8))
                p.addLine(P(48 + sx * 16, 26))
                p.close()
                c.fillStroke(p, { fill: Palette.navy })
            }
            // golden bell body
            let b = new CGPath()
            b.move(P(32, 14)); b.addLine(P(64, 14))
            b.addCurve(P(48, 52), P(62, 34), P(60, 52))
            b.addCurve(P(32, 14), P(36, 52), P(34, 34))
            c.fillStroke(b, { fill: Palette.gold })
            c.circle(P(48, 11), 5, { fill: Palette.gold, width: 2.5 })
            c.poly([P(38, 48), P(42, 60), P(45, 50)], { fill: Palette.navy, width: 2 })
            c.poly([P(58, 48), P(54, 60), P(51, 50)], { fill: Palette.navy, width: 2 })
            EnemyArt.angryEyes(c, 48, 32, 12)
        }))
    }
    static fruitcake(small) {
        let s = small ? S(40, 34) : S(72, 62)
        return tc.texture(small ? "en.crumb" : "en.cake", { size: s }, ((c) => {
            let k = s.width / 72
            c.ellipse(R(4 * k, 3 * k, 64 * k, 50 * k), { fill: Palette.cake })
            // icing drip
            let p = new CGPath()
            p.move(P(10 * k, 38 * k))
            p.addQuadCurve(P(62 * k, 38 * k), P(36 * k, 62 * k))
            p.addLine(P(54 * k, 30 * k))
            p.addQuadCurve(P(44 * k, 32 * k), P(49 * k, 22 * k))
            p.addLine(P(24 * k, 32 * k))
            p.addQuadCurve(P(14 * k, 30 * k), P(18 * k, 22 * k))
            p.close()
            c.fillStroke(p, { fill: Palette.icing, width: 3 * k + 1 })
            for (const [i, col] of [Palette.candyRed, Palette.holly, Palette.gold, Palette.candyRed].entries()) {
                c.roundRect(R((14 + (i) * 12) * k, (12 + (i % 2) * 6) * k, 7 * k, 6 * k), 2, { fill: col, width: 1.5 })
            }
            c.circle(P(36 * k, 56 * k), 5 * k, { fill: Palette.berry, width: 2 })
            EnemyArt.angryEyes(c, 36 * k, 34 * k, 18 * k)
        }))
    }
    static snowball() {
        return tc.texture("en.snowball", { size: S(104, 104) }, ((c) => {
            c.circle(P(52, 52), 46, { fill: Palette.snowWhite })
            c.setFillColor(Palette.snowShadow)
            c.fillEllipse(R(26, 16, 40, 16)); c.fillEllipse(R(60, 50, 20, 12))
            c.circle(P(40, 70), 6, { fill: Palette.snowShadow, width: 0 })
        }))
    }
    static icicle() {
        return tc.texture("en.icicle", { size: S(36, 68) }, ((c) => {
            c.poly([P(4, 66), P(32, 66), P(18, 2)], { fill: hex(0xBDE7FA), width: 3 })
            c.line(P(14, 60), P(17, 16), { color: Color.WHITE, width: 2.5 })
        }))
    }
    static avalancheFront() {
        return tc.texture("en.avalanche", { size: S(260, 720) }, ((c) => {
            let p = new CGPath()
            p.move(P(0, 0))
            for (let y = 0; y <= 720; y += 60) {
                p.addLine(P(170 + 50 * sin((y) / 70), (y)))
            }
            p.addLine(P(0, 720)); p.close()
            c.fillStroke(p, { fill: Palette.snowWhite, width: 6 })
            for (let i = 0; i < 14; i++) {
                let y = (i) * 52 + 20, x = 120 + 45 * sin(y / 70)
                c.circle(P(x, y), (18 + hash2(i, 3) * 14), { fill: Palette.snowShadow, width: 0 })
            }
            // tumbling presents
            for (let i = 0; i < 5; i++) {
                let y = (60 + i * 140), x = (150 + 40 * sin((i)))
                let col = [Palette.candyRed, Palette.holly, Palette.gold][i % 3]
                c.saveGState(); c.translateBy(x, y); c.rotate((i) * 0.6)
                c.roundRect(R(-20, -18, 40, 36), 4, { fill: col })
                c.setFillColor(Palette.scarfWhite); c.fill(R(-4, -16, 8, 32))
                c.restoreGState()
            }
        }))
    }
    static peppermint() {
        return tc.texture("pk.mint", { size: S(36, 36) }, ((c) => {
            c.circle(P(18, 18), 14, { fill: Palette.scarfWhite, width: 3 })
            c.setFillColor(Palette.candyRed)
            for (let k = 0; k < 4; k++) {
                let a = (k) * Math.PI / 2
                c.move(P(18, 18))
                c.addArc(P(18, 18), 12, a, a + Math.PI / 4, false)
                c.closePath()
            }
            c.fillPath()
            c.circle(P(18, 18), 14, { fill: Color.CLEAR, width: 3 })
        }))
    }
    static ornament() {
        return tc.texture("pk.ornament", { size: S(56, 64) }, ((c) => {
            c.glow(P(28, 26), 28, { color: Palette.gold, alpha: 0.7 })
            c.circle(P(28, 26), 19, { fill: Palette.gold })
            c.setStrokeColor(hex(0xD99A1E)); c.setLineWidth(3)
            c.move(P(11, 30)); c.addQuadCurve(P(45, 30), P(28, 20)); c.strokePath()
            c.roundRect(R(21, 44, 14, 9), 2, { fill: Palette.candyRed, width: 2.5 })
            c.setFillColor(Color.WHITE.withAlpha(0.8)); c.fillEllipse(R(16, 30, 8, 10))
            // star sparkle
            c.poly([P(46, 58), P(49, 52), P(55, 50), P(49, 48), P(46, 42), P(43, 48), P(37, 50), P(43, 52)], { fill: Color.WHITE, width: 0 })
        }))
    }
    /// Power-ups float in a glowing bubble showing the thing itself (wrapped boxes are enemies or scenery).
    static powerGift(power) {
        return tc.texture(`pk.power.${power}`, { size: S(130, 130) }, ((c) => {
            let scarf = power === 'gustScarf', col = PowerText.color(power)
            c.glow(P(65, 65), 65, { color: col, alpha: 0.8 })
            c.circle(P(65, 65), 50, { fill: Palette.navy.withAlpha(0.75), width: 5 })
            c.setStrokeColor(col); c.setLineWidth(5); c.strokeEllipse(R(18, 18, 94, 94))
            if (power === 'stickyMittens') { TreeArt.mittens(c) } else if (scarf) {
                let p = new CGPath()               // a striped scarf blowing in the wind
                p.move(P(28, 66)); p.addCurve(P(102, 76), P(50, 98), P(78, 52))
                p.addLine(P(100, 54)); p.addCurve(P(30, 46), P(78, 32), P(52, 76)); p.close()
                c.fillStroke(p, { fill: Palette.pomRed, width: 4 })
                for (const [x, y] of [[40.0, 60.0], [56, 64], [72, 54], [88, 50]]) { c.roundRect(R(x, y, 6, 14), 2, { fill: Palette.scarfWhite, width: 0 }) }
                c.setStrokeColor(Color.WHITE); c.setLineWidth(4); c.setLineCap('round')
                for (const [x, y, w] of [[36.0, 92.0, 34.0], [50, 30, 34]]) { c.move(P(x, y)); c.addLine(P(x + w, y)); c.strokePath() }
            } else {
                c.poly([P(34, 62), P(34, 78), P(14, 70)], { fill: Palette.gold, width: 3 })      // flame
                c.roundRect(R(32, 60, 22, 20), 6, { fill: Palette.dusk, width: 4 })
                c.roundRect(R(36, 50, 60, 13), 6, { fill: Palette.candyRed, width: 4 })
                let r = new CGPath(); r.move(P(34, 40)); r.addLine(P(88, 40)); r.addQuadCurve(P(102, 56), P(104, 40))
                c.addPath(r); c.setStrokeColor(Palette.gold); c.setLineWidth(6); c.setLineCap('round'); c.strokePath()
            }
        }))
    }
    static checkpoint(lit) {
        return tc.texture(`pk.check${lit}`, { size: S(64, 140) }, ((c) => {
            if (lit) { c.glow(P(32, 112), 34, { color: Palette.windowGlow, alpha: 0.8 }) }
            c.roundRect(R(28, 2, 8, 100), 3, { fill: Palette.candyRed, width: 3 })
            c.setFillColor(Palette.scarfWhite)
            for (let y = 10.0; y < 96; y += 16) { c.fill(R(30, y, 4, 7)) }
            c.roundRect(R(18, 98, 28, 30), 6, { fill: lit ? Palette.windowGlow : Palette.dusk })
            c.poly([P(14, 128), P(50, 128), P(32, 138)], { fill: Palette.holly, width: 3 })
        }))
    }
    /// Candy-cane post with a "!" board — warns of a pit ahead.
    static sign() {
        return tc.texture("pk.sign", { size: S(64, 110) }, ((c) => {
            c.roundRect(R(28, 2, 8, 70), 3, { fill: Palette.candyRed, width: 3 })
            c.setFillColor(Palette.scarfWhite)
            for (let y = 10.0; y < 66; y += 16) { c.fill(R(30, y, 4, 7)) }
            c.poly([P(32, 106), P(60, 62), P(4, 62)], { fill: Palette.gold, width: 4 })
            c.roundRect(R(29, 78, 6, 16), 2, { fill: Palette.outline, width: 0 })
            c.circle(P(32, 70), 3.5, { fill: Palette.outline, width: 0 })
        }))
    }
    /// The star on top of the giant tree: dull gold until Old Drift is cheered up, then shining.
    static treeStar(lit) {
        return tc.texture(`pk.treestar${lit}`, { size: S(140, 140) }, ((c) => {
            let cx = 70, cy = 70
            if (lit) { c.glow(P(cx, cy), 66, { color: Palette.gold, alpha: 0.95 }) }
            let pts = []
            for (let i = 0; i < 10; i++) {
                let a = (i) * Math.PI / 5 + Math.PI / 2, r = i % 2 === 0 ? 44 : 19
                pts.push(P(cx + cos(a) * r, cy + sin(a) * r))
            }
            c.poly(pts, { fill: lit ? Palette.gold : hex(0x8C7A4E), width: 4 })
            if (lit) { c.circle(P(cx - 8, cy + 10), 5, { fill: Color.WHITE, width: 0 }) }
        }))
    }
    static goal() {
        return tc.texture("pk.goal", { size: S(140, 200) }, ((c) => {
            // delivery chimney with wreath and a glowing star
            c.glow(P(70, 180), 30, { color: Palette.gold, alpha: 0.9 })
            c.roundRect(R(28, 2, 84, 140), 6, { fill: hex(0xB5523B) })
            c.setStrokeColor(Palette.outline.withAlpha(0.4)); c.setLineWidth(2)
            for (let y = 20.0; y < 140; y += 20) { c.move(P(30, y)); c.addLine(P(110, y)) }
            c.strokePath()
            c.roundRect(R(18, 138, 104, 22), 6, { fill: Palette.snowWhite })
            c.circle(P(70, 80), 26, { fill: Palette.holly })
            c.circle(P(70, 80), 12, { fill: hex(0xB5523B), width: 4 })
            for (let k = 0; k < 3; k++) { c.circle(P(60 + (k) * 10, 60), 4, { fill: Palette.berry, width: 1.5 }) }
            c.poly([P(70, 196), P(75, 184), P(88, 182), P(78, 174), P(82, 162), P(70, 169), P(58, 162), P(62, 174), P(52, 182), P(65, 184)], { fill: Palette.gold, width: 3 })
        }))
    }

    /// Old Drift: a big puffy storm cloud with a pouty face and bushy cloud eyebrows.
    static oldDrift(mood) {
        return tc.texture(`boss.drift${mood}`, { size: S(240, 190) }, ((c) => {
            let body = mood === 3 ? hex(0xD9E4F7) : [Palette.cloud, hex(0x9EB0D2), hex(0xB6C3DE)][min(mood, 2)]
            let puffs = [[60, 70, 46], [110, 92, 58], [170, 78, 48], [200, 56, 34], [36, 48, 32], [120, 48, 52]]
            for (const [x, y, r] of puffs) { c.circle(P(x, y), r + 3, { fill: Palette.outline, width: 0 }) }
            for (const [x, y, r] of puffs) { c.circle(P(x, y), r, { fill: body, width: 0 }) }
            c.setFillColor(Palette.cloudDark.withAlpha(0.35))
            c.fillEllipse(R(40, 14, 160, 34))
            // little cloud arms
            c.circle(P(18, 90), 16, { fill: body }); c.circle(P(222, 90), 16, { fill: body })
            // eyebrows
            let browY = mood === 3 ? 132 : 126
            for (const s of [-1.0, 1.0]) {
                let x = 120 + (s) * 32
                let tilt = mood === 3 ? -6 : 8
                c.ellipse(R(x - 20, browY - 8 + (s) * 0, 40, 18), { fill: Palette.snowWhite })
                c.line(P(x - 16, browY + (s < 0 ? -tilt : tilt) * 0.5), P(x + 16, browY - (s < 0 ? -tilt : tilt) * 0.5), { color: Palette.outline.withAlpha(0.4), width: 2 })
            }
            // eyes
            for (const s of [-1.0, 1.0]) {
                let x = 120 + (s) * 30
                c.ellipse(R(x - 11, 96, 22, 24), { fill: Color.WHITE, width: 3 })
                c.circle(P(x + 2, 104), 6, { fill: Palette.coal, width: 0 })
            }
            // mouth: pout, or smile when happy
            if (mood === 3) {
                let m = new CGPath(); m.move(P(100, 78)); m.addQuadCurve(P(140, 78), P(120, 56))
                c.addPath(m); c.setStrokeColor(Palette.outline); c.setLineWidth(5); c.strokePath()
                c.setFillColor(hex(0xFFB3B3, 0.8))
                c.fillEllipse(R(70, 76, 22, 12)); c.fillEllipse(R(148, 76, 22, 12))
            } else {
                let m = new CGPath(); m.move(P(104, 70)); m.addQuadCurve(P(136, 70), P(120, 86))
                c.addPath(m); c.setStrokeColor(Palette.outline); c.setLineWidth(5); c.strokePath()
                c.ellipse(R(116, 62, 10, 8), { fill: hex(0x6B88C9), width: 2 })
            }
        }))
    }

    static windStreak() {
        return tc.texture("fx.wind", { size: S(12, 60) }, ((c) => {
            c.setFillColor(Color.WHITE.withAlpha(0.6))
            c.fill(R(4, 2, 4, 56))
        }))
    }

    static marshmallow() {
        return tc.texture("pk.marsh", { size: S(96, 60) }, ((c) => {
            c.roundRect(R(6, 4, 84, 46), 20, { fill: hex(0xFFE3EC) })
            c.ellipse(R(12, 32, 72, 20), { fill: Color.WHITE, width: 3 })
            c.circle(P(38, 20), 3.5, { fill: Palette.outline, width: 0 }); c.circle(P(58, 20), 3.5, { fill: Palette.outline, width: 0 })
            let m = new CGPath(); m.move(P(43, 16)); m.addQuadCurve(P(53, 16), P(48, 10))
            c.addPath(m); c.setStrokeColor(Palette.outline); c.setLineWidth(3); c.strokePath()
            c.setFillColor(hex(0xFF9DB8, 0.8)); c.fillEllipse(R(24, 11, 11, 7)); c.fillEllipse(R(61, 11, 11, 7))
        }))
    }
    static cocoa() {
        return tc.texture("pk.cocoa", { size: S(64, 68) }, ((c) => {
            c.glow(P(30, 32), 32, { color: Palette.candyRed, alpha: 0.5 })
            c.ellipse(R(40, 14, 20, 24), { fill: Color.CLEAR, width: 5 })
            c.roundRect(R(12, 6, 36, 38), 8, { fill: Palette.candyRed })
            c.ellipse(R(12, 36, 36, 14), { fill: Palette.cake, width: 3 })
            c.circle(P(24, 45), 6, { fill: Color.WHITE, width: 2 }); c.circle(P(35, 45), 6, { fill: Color.WHITE, width: 2 })
            let h = new CGPath()
            h.move(P(30, 13)); h.addCurve(P(30, 28), P(14, 22), P(22, 34))
            h.addCurve(P(30, 13), P(38, 34), P(46, 22))
            c.addPath(h); c.setFillColor(Palette.scarfWhite); c.fillPath()
        }))
    }
    /// Wooden toy soldier with a candy launcher arm.
    static nutcracker(windUp) {
        return tc.texture(`en.nut${windUp}`, { size: S(84, 108) }, ((c) => {
            for (const x of [28.0, 46]) { c.roundRect(R(x, 3, 14, 24), 3, { fill: Palette.coal, width: 3 }) }
            c.roundRect(R(22, 22, 42, 36), 6, { fill: hex(0x3F62C9) })
            c.line(P(43, 24), P(43, 54), { color: Palette.gold, width: 4 })
            for (const y of [30.0, 40, 50]) { c.circle(P(43, y), 3, { fill: Palette.gold, width: 1.5 }) }
            let arm = windUp ? P(72, 80) : P(76, 38)
            c.line(P(62, 48), arm, { color: Palette.outline, width: 14 }); c.line(P(62, 48), arm, { color: hex(0x3F62C9), width: 8 })
            c.circle(arm, 7, { fill: windUp ? Palette.candyRed : hex(0xF0C9A0), width: 3 })
            c.roundRect(R(24, 54, 38, 28), 6, { fill: hex(0xF0C9A0) })
            c.roundRect(R(32, 54, 24, windUp ? 5 : 11), 2, { fill: Color.WHITE, width: 2.5 })   // the jaw
            EnemyArt.angryEyes(c, 44, 72, 18)
            c.roundRect(R(26, 80, 34, 22), 5, { fill: Palette.candyRed })
            c.line(P(28, 84), P(58, 84), { color: Palette.gold, width: 4 })
        }))
    }
    static candyShot() {
        return tc.texture("en.candy", { size: S(36, 36) }, ((c) => {
            c.circle(P(18, 18), 14, { fill: Palette.mint })
            c.setStrokeColor(Color.WHITE); c.setLineWidth(4)
            c.addArc(P(18, 18), 7, 0, 4.4, false); c.strokePath()
        }))
    }
    static crumble() {
        return tc.texture("pk.crumble", { size: S(70, 34) }, ((c) => {
            c.roundRect(R(4, 6, 62, 24), 8, { fill: Palette.gingerbread })
            c.setStrokeColor(Palette.icing); c.setLineWidth(3.5)
            c.move(P(10, 24)); for (let k = 0; k < 5; k++) { c.addLine(P(16 + (k) * 11, k % 2 === 0 ? 18 : 25)) }; c.strokePath()
            c.line(P(30, 8), P(36, 16), { color: Palette.outline.withAlpha(0.6), width: 2.5 })
            c.line(P(48, 28), P(44, 18), { color: Palette.outline.withAlpha(0.6), width: 2.5 })
        }))
    }
    static dizzyStars() {
        return tc.texture("fx.dizzy", { size: S(150, 50) }, ((c) => {
            for (const [x, y] of [[24.0, 18.0], [75, 32], [126, 18]]) {
                let pts = []
                for (let i = 0; i < 10; i++) { let a = (i) * Math.PI / 5 + Math.PI / 2, r = i % 2 === 0 ? 15 : 6.5; pts.push(P((x) + cos(a) * r, (y) + sin(a) * r)) }
                c.poly(pts, { fill: Palette.gold, width: 2.5 })
            }
        }))
    }

    // ── 1.1 Patch 2 ──
    static gondola(w) {
        return tc.texture(`pk.gondola${Math.trunc(w)}`, { size: S(w + 12, 120) }, ((c) => {
            let W = w + 12
            c.line(P(18, 34), P(W / 2, 112), { color: Palette.outline, width: 6 }); c.line(P(W - 18, 34), P(W / 2, 112), { color: Palette.outline, width: 6 })
            c.line(P(18, 34), P(W / 2, 112), { color: Palette.gold, width: 2.5 }); c.line(P(W - 18, 34), P(W / 2, 112), { color: Palette.gold, width: 2.5 })
            c.circle(P(W / 2, 111), 7, { fill: Palette.candyRed, width: 3 })
            c.roundRect(R(4, 4, W - 8, 30), 10, { fill: Palette.candyRed })
            c.setFillColor(Palette.snowWhite); c.fill(R(10, 25, W - 20, 7))
            let x = 24; while (x < W - 14) { c.circle(P(x, 14), 4.5, { fill: Palette.gold, width: 2 }); x += 32 }
        }))
    }
    static twinkle(w, group, lit) {
        return tc.texture(`pk.twinkle${Math.trunc(w)}${group}${lit}`, { size: S(w + 8, 40) }, ((c) => {
            let col = group === 0 ? Palette.candyRed : hex(0x4F86E8)
            let r = R(4, 6, w, 28)
            if (lit) {
                c.roundRect(r, 8, { fill: col })
                c.setFillColor(Color.WHITE.withAlpha(0.85))
                let x = 30; let i = 0
                while (x < w - 10) { c.fillEllipse(R(x, 13, 11, 8)); c.fill(R(x + 9, 16, 2.5, 13)); x += 44; i += 1 }
            } else {
                c.setLineDash(0, [9, 9]); c.roundRect(r, 8, { fill: col.withAlpha(0.12), stroke: col.withAlpha(0.7), width: 3 })
            }
        }))
    }
    static star(w) {
        return tc.texture(`pk.star${Math.trunc(w)}`, { size: S(w + 90, 110) }, ((c) => {
            let W = w + 90
            c.glow(P(W / 2, 55), W / 2, { color: Palette.gold, alpha: 0.35 })
            for (const [dx, r] of [[(0), (40)], [w * 0.36, 24], [-w * 0.36, 24]]) {
                let pts = []
                for (let i = 0; i < 10; i++) { let a = (i) * Math.PI / 5 + Math.PI / 2, k = i % 2 === 0 ? r : r * 0.5; pts.push(P(W / 2 + dx + cos(a) * k, 48 + sin(a) * k)) }
                c.poly(pts, { fill: Palette.gold })
            }
            c.roundRect(R(45, 54, w, 22), 11, { fill: hex(0xFFE9A8) })
            c.circle(P(W / 2 - 9, 42), 3.5, { fill: Palette.outline, width: 0 }); c.circle(P(W / 2 + 9, 42), 3.5, { fill: Palette.outline, width: 0 })
        }))
    }
    static train(w) {
        return tc.texture(`pk.train${Math.trunc(w)}`, { size: S(w + 96, 120) }, ((c) => {
            for (let x = (26); x < w; x += 40) { c.circle(P(x, 15), 12, { fill: Palette.gold }) }
            c.roundRect(R(6, 18, w, 34), 6, { fill: Palette.holly })
            c.setFillColor(Palette.snowWhite); c.fill(R(12, 43, w - 12, 6))
            // engine out in front
            c.circle(P(w + 28, 15), 12, { fill: Palette.gold }); c.circle(P(w + 62, 15), 12, { fill: Palette.gold })
            c.roundRect(R(w + 8, 18, 74, 30), 8, { fill: Palette.candyRed })
            c.roundRect(R(w + 54, 44, 16, 26), 3, { fill: Palette.navy })
            c.circle(P(w + 80, 32), 7, { fill: Palette.windowGlow, width: 3 })
        }))
    }
    static popper() {       // points right; rotated to its aim
        return tc.texture("pk.popper", { size: S(130, 90) }, ((c) => {
            c.poly([P(16, 34), P(16, 56), P(112, 80), P(112, 10)], { fill: Palette.candyRed })
            c.poly([P(44, 27), P(44, 63), P(64, 68), P(64, 22)], { fill: Palette.scarfWhite, width: 2 })
            c.poly([P(82, 17.5), P(82, 72.5), P(98, 76.5), P(98, 13.5)], { fill: Palette.gold, width: 2 })
            c.ellipse(R(102, 9, 20, 72), { fill: Palette.coal })
            c.circle(P(14, 45), 11, { fill: Palette.gold })
        }))
    }
    static bell(rung) {
        return tc.texture(`pk.bell${rung}`, { size: S(90, 116) }, ((c) => {
            c.roundRect(R(8, 2, 8, 108), 3, { fill: Palette.wood, width: 3 }); c.roundRect(R(74, 2, 8, 108), 3, { fill: Palette.wood, width: 3 })
            c.roundRect(R(4, 98, 82, 12), 4, { fill: Palette.wood, width: 3 })
            if (rung) { c.glow(P(45, 60), 45, { color: Palette.gold, alpha: 0.7 }) }
            let col = rung ? Palette.gold : hex(0x9AA3B8)
            let p = new CGPath(); p.move(P(20, 38))
            p.addCurve(P(45, 94), P(32, 50), P(22, 92)); p.addCurve(P(70, 38), P(68, 92), P(58, 50)); p.close()
            c.circle(P(45, 34), 8, { fill: col }); c.fillStroke(p, { fill: col })
            c.poly([P(45, 94), P(28, 104), P(28, 84)], { fill: Palette.candyRed, width: 2.5 }); c.poly([P(45, 94), P(62, 104), P(62, 84)], { fill: Palette.candyRed, width: 2.5 })
        }))
    }
    /// Nan's practice snow cannon, pointing left.
    static snowLauncher() {
        return tc.texture("e.snowLauncher", { size: S(150, 130) }, ((c) => {
            c.roundRect(R(52, 12, 86, 40), 10, { fill: Palette.wood })
            c.poly([P(10, 28), P(10, 108), P(70, 96), P(70, 40)], { fill: Palette.ice })
            c.roundRect(R(60, 34, 76, 72), 26, { fill: Palette.candyRed })
            c.roundRect(R(92, 36, 14, 68), 4, { fill: Palette.scarfWhite, width: 3 })
            c.roundRect(R(3, 22, 18, 92), 8, { fill: Palette.scarfWhite })
            for (const x of [70.0, 120]) { c.circle(P(x, 18), 15, { fill: Palette.gold }); c.circle(P(x, 18), 5, { fill: Palette.wood, width: 2 }) }
            c.circle(P(98, 112), 13, { fill: Palette.snowWhite })
        }))
    }
    static gate(h) {
        let H = (h) * 64
        return tc.texture(`pk.gate${h}`, { size: S(72, H) }, ((c) => {
            for (const x of [8.0, 28, 48]) {
                let r = R(x, 2, 16, H - 4)
                c.saveGState(); c.addPath(CGPath.roundedRect(r, 7, 7)); c.clip()
                c.setFillColor(Palette.scarfWhite); c.fill(r); c.setFillColor(Palette.candyRed)
                let y = -20; while (y < H) { c.move(P(x, y)); c.addLine(P(x + 16, y + 12)); c.addLine(P(x + 16, y + 24)); c.addLine(P(x, y + 12)); c.closePath(); y += 26 }
                c.fillPath(); c.restoreGState()
                c.roundRect(r, 7, { fill: Color.CLEAR, width: 3.5 })
            }
            for (const y of [H * 0.2, H * 0.8]) { c.roundRect(R(3, y - 8, 66, 16), 5, { fill: Palette.gold, width: 3.5 }) }
        }))
    }
    static penguin(frame) {   // facing right, on its belly
        return tc.texture(`en.penguin${frame}`, { size: S(92, 64) }, ((c) => {
            c.poly([P(14, 22), P(2, frame === 0 ? 34 : 14), P(4, 12)], { fill: Palette.carrot, width: 3 })
            c.ellipse(R(8, 6, 64, 36), { fill: Palette.navy })
            c.ellipse(R(16, 5, 52, 20), { fill: Palette.scarfWhite, width: 2.5 })
            c.poly([P(30, 34), P(12, frame === 0 ? 56 : 44), P(42, 36)], { fill: Palette.navy, width: 3 })
            c.circle(P(66, 36), 17, { fill: Palette.navy }); c.ellipse(R(60, 24, 20, 22), { fill: Palette.scarfWhite, width: 0 })
            c.circle(P(71, 39), 3.2, { fill: Palette.outline, width: 0 })
            c.line(P(64, 47), P(75, 43), { color: Palette.outline, width: 3 })
            c.poly([P(78, 36), P(90, 31), P(78, 28)], { fill: Palette.carrot, width: 2.5 })
            c.poly([P(54, 48), P(78, 50), P(60, 62)], { fill: Palette.candyRed, width: 2.5 }); c.circle(P(59, 61), 4, { fill: Color.WHITE, width: 2 })
        }))
    }
}
