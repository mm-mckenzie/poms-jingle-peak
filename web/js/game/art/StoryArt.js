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

const { sin, cos, tan, abs, min, max, floor, ceil, sqrt, atan2, pow, hypot } = Math;


/// Art that only appears in cutscenes.
export class StoryArt {
    /// Nan Nutmeg, the gingerbread baker: icing bun, round glasses, apron and shawl. Faces right.
    static nutmeg() {
        return tc.sprite("story.nutmeg", { size: S(150, 200), anchor: P(0.5, 0) }, ((c) => {
            let dough = Palette.gingerbread
            for (const x of [56.0, 94]) { c.roundRect(R(x - 14, 3, 28, 34), 12, { fill: dough }) }
            c.roundRect(R(10, 62, 42, 24), 12, { fill: dough })          // arms
            c.roundRect(R(98, 62, 42, 24), 12, { fill: dough })
            c.roundRect(R(36, 22, 78, 86), 30, { fill: dough })
            c.roundRect(R(46, 22, 58, 52), 12, { fill: Palette.scarfWhite, width: 3 })   // apron
            c.poly([P(75, 44), P(64, 55), P(69, 62), P(75, 57), P(81, 62), P(86, 55)], { fill: Palette.candyRed, width: 2 })
            c.poly([P(34, 100), P(116, 100), P(75, 70)], { fill: Palette.holly })     // shawl
            c.circle(P(75, 178), 17, { fill: Palette.snowWhite })                       // bun
            c.circle(P(75, 130), 42, { fill: dough })
            let hair = new CGPath()
            hair.move(P(35, 138)); hair.addQuadCurve(P(115, 138), P(75, 208))
            for (let x = 105.0; x >= 35; x += -10) { hair.addQuadCurve(P(x, 142), P(x + 5, 160)) }
            hair.close(); c.fillStroke(hair, { fill: Palette.snowWhite })
            for (const x of [66.0, 96]) {                                                               // glasses
                c.circle(P(x, 128), 12, { fill: Color.WHITE.withAlpha(0.85), stroke: Palette.gold, width: 3 })
                c.circle(P(x + 2, 128), 4.5, { fill: Palette.coal, width: 0 })
            }
            c.line(P(78, 129), P(84, 129), { color: Palette.gold, width: 3 })
            for (const x of [52.0, 108]) { c.circle(P(x, 112), 6, { fill: hex(0xFF9C8A, 0.7), width: 0 }) }
            let smile = new CGPath(); smile.move(P(69, 109)); smile.addQuadCurve(P(93, 109), P(81, 95))
            c.addPath(smile); c.setStrokeColor(Palette.outline); c.setLineWidth(4); c.strokePath()
        }))
    }
    /// Santa: round, red and jolly; or, while the gloom has him, grey-violet with dull grey eyes.
    static santa(gloomy) {
        return tc.sprite(`story.santa.${gloomy}`, { size: S(210, 270), anchor: P(0.5, 0) }, ((c) => {
            let coat = gloomy ? hex(0x5E3E7A) : Palette.candyRed, trim = gloomy ? hex(0xB9B2C6) : Palette.snowWhite
            let skin = hex(gloomy ? 0xC9B3B8 : 0xF6C6A8)
            for (const x of [72.0, 138]) { c.roundRect(R(x - 22, 2, 44, 30), 10, { fill: Palette.coal }) }       // boots
            c.roundRect(R(8, 70, 50, 34), 16, { fill: coat })                                         // arms
            c.roundRect(R(152, 70, 50, 34), 16, { fill: coat })
            for (const x of [16.0, 194]) { c.circle(P(x, 86), 15, { fill: Palette.coal }) }                               // mittens
            c.roundRect(R(34, 24, 142, 132), 60, { fill: coat })                                     // tummy
            c.roundRect(R(36, 24, 138, 16), 8, { fill: trim })
            c.roundRect(R(97, 24, 16, 128), 8, { fill: trim })
            c.roundRect(R(36, 74, 138, 18), 6, { fill: Palette.coal })                              // belt
            c.roundRect(R(89, 70, 32, 26), 5, { fill: gloomy ? hex(0x8C8296) : Palette.gold, width: 3 })
            c.circle(P(105, 178), 44, { fill: skin })                                                              // face
            let beard = new CGPath()
            beard.move(P(58, 182)); beard.addQuadCurve(P(105, 96), P(52, 110))
            beard.addQuadCurve(P(152, 182), P(158, 110))
            beard.addQuadCurve(P(58, 182), P(105, 150)); beard.close()
            c.fillStroke(beard, { fill: trim })
            c.roundRect(R(80, 156, 50, 16), 8, { fill: trim, width: 3 })                             // moustache
            c.circle(P(105, 172), 8, { fill: hex(gloomy ? 0xA08A95 : 0xE8857A) })                          // nose
            for (const x of [88.0, 122]) {
                if (gloomy) { c.roundRect(R(x - 8, 186, 16, 6), 3, { fill: hex(0x4A4A55), width: 0 }) }
                else { c.circle(P(x, 190), 5.5, { fill: Palette.coal, width: 0 }) }
            }
            if (!gloomy) { for (const x of [70.0, 140]) { c.circle(P(x, 170), 8, { fill: hex(0xFF9C8A, 0.7), width: 0 }) } }
            let hat = new CGPath()                                                                                         // hat, flopping right
            hat.move(P(60, 206)); hat.addQuadCurve(P(178, 236), P(110, 290))
            hat.addQuadCurve(P(150, 206), P(150, 240)); hat.close()
            c.fillStroke(hat, { fill: coat })
            c.roundRect(R(54, 198, 102, 22), 11, { fill: trim })
            c.circle(P(180, 232), 14, { fill: trim })
        }))
    }
    /// A letter in its envelope, sealed with a red blob.
    static letter() {
        return tc.sprite("story.letter", { size: S(90, 64), anchor: P(0.5, 0.5) }, ((c) => {
            c.roundRect(R(4, 4, 82, 56), 6, { fill: Palette.scarfWhite })
            c.poly([P(6, 58), P(45, 26), P(84, 58)], { fill: Palette.scarfWhite })
            c.circle(P(45, 28), 9, { fill: Palette.candyRed })
        }))
    }
    /// The great tree far away on its mountain.
    static farPeak() {
        return tc.sprite("story.peak", { size: S(420, 330), anchor: P(0.5, 0) }, ((c) => {
            c.poly([P(4, 0), P(210, 240), P(416, 0)], { fill: hex(0x4D5C96) })
            c.poly([P(150, 170), P(210, 240), P(270, 170), P(244, 182), P(226, 160), P(206, 184), P(182, 162)], { fill: Palette.snowWhite })
            for (let k = 0; k < 3; k++) { let y = 226 + (k) * 18, w = 30 - (k) * 8; c.poly([P(210 - w, y), P(210 + w, y), P(210, y + 34)], { fill: Palette.pine, width: 3 }) }
        }))
    }
    static snowGround() {
        return tc.sprite("story.ground", { size: S(1340, 260), anchor: P(0.5, 0) }, ((c) => {
            let p = new CGPath(); p.move(P(-10, -10)); p.addLine(P(-10, 236))
            p.addCurve(P(1350, 236), P(420, 262), P(900, 226)); p.addLine(P(1350, -10)); p.close()
            c.fillStroke(p, { fill: Palette.snowWhite, width: 5 })
        }))
    }
}
