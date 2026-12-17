// Ported from Sources/Game/Art/swift.
import { Color } from '../engine/color.js';
import { CGPath, CGGradient } from '../engine/cg.js';
import { tc } from '../engine/texture.js';
import { P, S, R, V, rnd, range, CGAffineTransform } from '../engine/geom.js';
import { Node, SpriteNode, LabelNode, ShapeNode, EmitterNode, sprite, ViewExtent } from '../engine/nodes.js';
import { A } from '../engine/actions.js';
import { Palette, hex, hash2 } from './Palette.js';
import { Tile } from '../../core/TileMap.js';
import { Tuning } from '../../core/Tuning.js';

const { sin, cos, tan, abs, min, max, floor, ceil, sqrt, atan2, pow, hypot } = Math;


/// Code-configured snowfall. Layer 0 = far (small, slow), layer 1 = near (big, fast).
export class Snow {
    static flakeTexture() {
        return tc.texture("flake", { size: S(16, 16) }, ((c) => {
            c.glow(P(8, 8), 8, { color: Color.WHITE, alpha: 1.0 })
            c.setFillColor(Color.WHITE); c.fillEllipse(R(4, 4, 8, 8))
        }))
    }

    static emitter(intensity, layer, { size } = {}) {
        let e = new EmitterNode()
        e.particleTexture = Snow.flakeTexture()
        let near = layer === 1
        e.particleBirthRate = ((near ? 26 : 55) * max(0.15, intensity))
        e.particleLifetime = near ? 7 : 12
        e.particlePositionRange = V(size.width * 1.6, 0)
        e.userData = { snowTop: size.height + 20 }      // past the top of the screen, however tall it is (GameView.refit)
        e.position = P(size.width / 2, size.height + 20 + ViewExtent.top)
        e.emissionAngle = -Math.PI / 2
        e.emissionAngleRange = 0.5
        e.particleSpeed = near ? 150 : 60
        e.particleSpeedRange = near ? 60 : 30
        e.xAcceleration = (-12 - 25 * intensity)
        e.yAcceleration = -8
        e.particleScale = near ? 0.9 : 0.4
        e.particleScaleRange = near ? 0.5 : 0.25
        e.particleAlpha = near ? 0.95 : 0.7
        e.particleAlphaRange = 0.2
        e.particleRotationSpeed = 1
        e.particleColorBlendFactor = 0
        e.zPosition = near ? 900 : -5
        e.name = `snow${layer}`
        e.advanceSimulationTime(12)
        return e
    }

    /// Two layers of snow covering a camera-space (screen) rectangle.
    static layers(intensity, { size } = {}) {
        let n = new Node()
        n.addChild(Snow.emitter(intensity, 0, { size: size }))
        n.addChild(Snow.emitter(intensity, 1, { size: size }))
        return n
    }

    static setIntensity(node, intensity) {
        for (const e of node.children) { if (!(e instanceof EmitterNode)) continue
            let near = e.name === "snow1"
            e.particleBirthRate = ((near ? 26 : 55) * max(0.15, intensity))
            e.xAcceleration = (-12 - 25 * intensity)
        }
    }
}
