import SpriteKit

/// Code-configured snowfall. Layer 0 = far (small, slow), layer 1 = near (big, fast).
enum Snow {
    static func flakeTexture() -> SKTexture {
        TextureCache.shared.texture("flake", size: CGSize(width: 16, height: 16)) { c in
            c.glow(CGPoint(x: 8, y: 8), 8, color: .white, alpha: 1.0)
            c.setFillColor(SKColor.white.cgColor); c.fillEllipse(in: CGRect(x: 4, y: 4, width: 8, height: 8))
        }
    }

    static func emitter(intensity: Double, size: CGSize, layer: Int) -> SKEmitterNode {
        let e = SKEmitterNode()
        e.particleTexture = flakeTexture()
        let near = layer == 1
        e.particleBirthRate = CGFloat((near ? 26 : 55) * max(0.15, intensity))
        e.particleLifetime = near ? 7 : 12
        e.particlePositionRange = CGVector(dx: size.width * 1.6, dy: 0)
        e.position = CGPoint(x: size.width / 2, y: size.height + 20)
        e.emissionAngle = -.pi / 2
        e.emissionAngleRange = 0.5
        e.particleSpeed = near ? 150 : 60
        e.particleSpeedRange = near ? 60 : 30
        e.xAcceleration = CGFloat(-12 - 25 * intensity)
        e.yAcceleration = -8
        e.particleScale = near ? 0.9 : 0.4
        e.particleScaleRange = near ? 0.5 : 0.25
        e.particleAlpha = near ? 0.95 : 0.7
        e.particleAlphaRange = 0.2
        e.particleRotationSpeed = 1
        e.particleColorBlendFactor = 0
        e.zPosition = near ? 900 : -5
        e.name = "snow\(layer)"
        e.advanceSimulationTime(12)
        return e
    }

    /// Two layers of snow covering a camera-space (screen) rectangle.
    static func layers(intensity: Double, size: CGSize) -> SKNode {
        let n = SKNode()
        n.addChild(emitter(intensity: intensity, size: size, layer: 0))
        n.addChild(emitter(intensity: intensity, size: size, layer: 1))
        return n
    }

    static func setIntensity(_ node: SKNode, _ intensity: Double) {
        for case let e as SKEmitterNode in node.children {
            let near = e.name == "snow1"
            e.particleBirthRate = CGFloat((near ? 26 : 55) * max(0.15, intensity))
            e.xAcceleration = CGFloat(-12 - 25 * intensity)
        }
    }
}
