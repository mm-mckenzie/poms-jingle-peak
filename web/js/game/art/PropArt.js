// Ported from Sources/Game/Art/swift.
import { Color } from '../engine/color.js';
import { CGPath, CGGradient } from '../engine/cg.js';
import { tc } from '../engine/texture.js';
import { P, S, R, V, rnd, range, CGAffineTransform } from '../engine/geom.js';
import { Node, SpriteNode, LabelNode, ShapeNode, EmitterNode, sprite } from '../engine/nodes.js';
import { A } from '../engine/actions.js';
import { Palette, hex, hash2 } from './Palette.js';
import { Tile, isSolid } from '../../core/TileMap.js';
import { Backdrop } from './BackdropArt.js';
import { Tuning } from '../../core/Tuning.js';

const { sin, cos, tan, abs, min, max, floor, ceil, sqrt, atan2, pow, hypot } = Math;


/// Festive decorations scattered on walkable surfaces (purely visual, deterministic).
export class PropArt {
        static candyCane() {
        return tc.sprite("prop.cane", { size: S(40, 84), anchor: P(0.5, 0) }, ((c) => {
            let p = new CGPath()
            p.move(P(14, 4)); p.addLine(P(14, 60))
            p.addArc(P(24, 60), 10, Math.PI, 0, true)
            p.addLine(P(34, 52))
            c.addPath(p); c.setStrokeColor(Palette.outline); c.setLineWidth(13); c.strokePath()
            c.addPath(p); c.setStrokeColor(Palette.scarfWhite); c.setLineWidth(8); c.strokePath()
            c.setLineDash(0, [6, 6])
            c.addPath(p); c.setStrokeColor(Palette.candyRed); c.setLineWidth(8); c.strokePath()
        }))
    }
    static present(variant) {
        let cols = [[Palette.candyRed, Palette.gold], [Palette.holly, Palette.candyRed], [hex(0x5B7BE0), Palette.scarfWhite]]
        let [box, ribbon] = cols[variant % 3]
        return tc.sprite(`prop.present${variant % 3}`, { size: S(44, 46), anchor: P(0.5, 0) }, ((c) => {
            c.roundRect(R(4, 3, 36, 30), 4, { fill: box })
            c.setFillColor(ribbon); c.fill(R(19, 5, 6, 26))
            c.ellipse(R(10, 30, 12, 10), { fill: ribbon, width: 2.5 })
            c.ellipse(R(22, 30, 12, 10), { fill: ribbon, width: 2.5 })
        }))
    }
    static lamp() {
        return tc.sprite("prop.lamp", { size: S(60, 130), anchor: P(0.5, 0) }, ((c) => {
            c.glow(P(30, 104), 30, { color: Palette.windowGlow, alpha: 0.6 })
            c.roundRect(R(26, 2, 8, 92), 3, { fill: Palette.navy, width: 3 })
            c.roundRect(R(18, 92, 24, 26), 5, { fill: Palette.windowGlow, width: 3 })
            c.poly([P(14, 118), P(46, 118), P(30, 128)], { fill: Palette.navy, width: 3 })
            c.ellipse(R(16, 54, 28, 14), { fill: Palette.holly, width: 2.5 })
            c.circle(P(30, 58), 3, { fill: Palette.berry, width: 0 })
        }))
    }
    static pine() {
        return tc.sprite("prop.pine", { size: S(100, 150), anchor: P(0.5, 0) }, ((c) => Backdrop.drawPine(c, 50, 2, 1.1, true, 3, { color: Palette.pine })))
    }
    static crystal(v) {
        let col = v % 2 === 0 ? Palette.mint : hex(0xFF9AD5)
        return tc.sprite(`prop.crystal${v % 2}`, { size: S(70, 80), anchor: P(0.5, 0) }, ((c) => {
            c.glow(P(35, 34), 36, { color: col, alpha: 0.5 })
            c.poly([P(20, 2), P(26, 56), P(34, 66), P(40, 2)], { fill: col })
            c.poly([P(36, 2), P(48, 40), P(56, 2)], { fill: col.withAlpha(0.85) })
            c.poly([P(10, 2), P(14, 30), P(24, 2)], { fill: col.withAlpha(0.85) })
        }))
    }
    static bauble(v) {
        let col = [Palette.candyRed, Palette.gold, Palette.ice, Palette.mint][v % 4]
        return tc.sprite(`prop.bauble${v % 4}`, { size: S(40, 46), anchor: P(0.5, 0) }, ((c) => {
            c.circle(P(20, 18), 15, { fill: col })
            c.roundRect(R(14, 32, 12, 8), 2, { fill: Palette.gold, width: 2.5 })
            c.setFillColor(Color.WHITE.withAlpha(0.7)); c.fillEllipse(R(11, 20, 7, 9))
        }))
    }
    static wreathSign() {
        return tc.sprite("prop.wreath", { size: S(56, 100), anchor: P(0.5, 0) }, ((c) => {
            c.roundRect(R(24, 2, 8, 60), 3, { fill: Palette.wood, width: 3 })
            c.circle(P(28, 70), 22, { fill: Palette.holly })
            c.circle(P(28, 70), 10, { fill: Color.CLEAR, width: 4 })
            for (let k = 0; k < 3; k++) { c.circle(P(20 + (k) * 8, 52), 3.5, { fill: Palette.berry, width: 1.5 }) }
            c.poly([P(20, 88), P(36, 88), P(28, 80)], { fill: Palette.candyRed, width: 2 })
        }))
    }

    /// Decorates surfaces of the map for a theme. Skips the cells `avoid` names.
    static decorate(map, theme, avoid) {
        let root = new Node()
        for (let c = 1; c < (map.width - 1); c++) {
            for (let r = 1; r < map.height; r++) { if (!(isSolid(map.tile(c, r - 1)) && map.tile(c, r) === Tile.empty && map.tile(c, r + 1) === Tile.empty)) continue;
                if (avoid(c, r)) { continue }
                let roll = hash2(c, r, 42)
                if (!(roll < 0.2)) { continue }
                let v = Math.trunc(hash2(c, r, 5) * 12)
                let node
                switch (theme.id) {
                case "caverns": node = v % 3 === 0 ? PropArt.present(v) : PropArt.crystal(v)
                  break;
                case "woods": node = [PropArt.candyCane(), PropArt.pine(), PropArt.candyCane(), PropArt.present(v), PropArt.wreathSign()][v % 5]
                  break;
                case "toyworks": node = [PropArt.present(v), PropArt.bauble(v), PropArt.present(v + 1), PropArt.lamp()][v % 4]
                  break;
                case "ridge": case "summit": node = [PropArt.pine(), PropArt.lamp(), PropArt.present(v), PropArt.candyCane()][v % 4]
                  break;
                case "hollow": node = [PropArt.crystal(0), PropArt.present(v), PropArt.lamp()][v % 3]
                  break;
                case "boughs": case "candles": case "lights": case "frost": case "crown": node = [PropArt.bauble(v), PropArt.candyCane(), PropArt.present(v), PropArt.bauble(v + 1)][v % 4]
                  break;
                case "treetop": case "crooked": node = [PropArt.bauble(v), PropArt.present(v), PropArt.bauble(v + 1)][v % 3]
                  break;
                default: node = [PropArt.candyCane(), PropArt.present(v), PropArt.lamp(), PropArt.pine(), PropArt.present(v + 1)][v % 5]
                
  break;}
                node.position = P(((c) + 0.2 + hash2(c, r, 9) * 0.6) * Tuning.tile, (r) * Tuning.tile - 4)
                node.zPosition = -2
                if (hash2(c, r, 11) > 0.5) { node.xScale = -1 }
                root.addChild(node)
            }
        }
        return root
    }
}
