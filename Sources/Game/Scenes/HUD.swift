import SpriteKit

/// Hearts, peppermint count, ornament slots and active-power badge. Child of the camera.
final class HUD: SKNode {
    var hearts: [SKSpriteNode] = []
    var slots: [SKSpriteNode] = []
    let mintLabel = SKLabelNode(fontNamed: "Avenir-Black")
    let powerBadge = SKSpriteNode()
    var bossPips: [SKSpriteNode] = []
    /// Pause button position, in HUD (camera) coordinates.
    static let pauseButton = CGPoint(x: 0, y: 320)

    static func heartTex(full: Bool) -> SKTexture {
        TextureCache.shared.texture("hud.heart\(full)", size: CGSize(width: 48, height: 44)) { c in
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 24, y: 4))
            p.addCurve(to: CGPoint(x: 4, y: 28), control1: CGPoint(x: 12, y: 14), control2: CGPoint(x: 4, y: 20))
            p.addArc(center: CGPoint(x: 14, y: 30), radius: 10, startAngle: .pi, endAngle: 0, clockwise: true)
            p.addArc(center: CGPoint(x: 34, y: 30), radius: 10, startAngle: .pi, endAngle: 0, clockwise: true)
            p.addCurve(to: CGPoint(x: 24, y: 4), control1: CGPoint(x: 44, y: 20), control2: CGPoint(x: 36, y: 14))
            c.fillStroke(p, fill: full ? Palette.candyRed : Palette.dusk.withAlphaComponent(0.6))
            if full {
                c.setFillColor(Palette.snowWhite.cgColor)
                c.fillEllipse(in: CGRect(x: 6, y: 30, width: 18, height: 10)); c.fillEllipse(in: CGRect(x: 22, y: 32, width: 20, height: 9))
            }
        }
    }

    init(viewSize: CGSize) {
        super.init()
        let top = viewSize.height / 2 - 40, left = -viewSize.width / 2 + 40
        for i in 0..<Tuning.maxHearts {
            let h = SKSpriteNode(texture: HUD.heartTex(full: true), size: CGSize(width: 48, height: 44))
            h.position = CGPoint(x: left + CGFloat(i) * 54, y: top); addChild(h); hearts.append(h)
        }
        let mint = SKSpriteNode(texture: EnemyArt.peppermint(), size: CGSize(width: 40, height: 40))
        mint.position = CGPoint(x: left + 190, y: top); addChild(mint)
        mintLabel.fontSize = 34; mintLabel.horizontalAlignmentMode = .left; mintLabel.verticalAlignmentMode = .center
        mintLabel.position = CGPoint(x: left + 216, y: top - 2); addChild(mintLabel)
        let right = viewSize.width / 2 - 40
        for i in 0..<3 {
            let s = SKSpriteNode(texture: EnemyArt.ornament(), size: CGSize(width: 42, height: 48))
            s.position = CGPoint(x: right - CGFloat(2 - i) * 50, y: top); s.alpha = 0.25
            addChild(s); slots.append(s)
        }
        powerBadge.size = CGSize(width: 72, height: 72)
        powerBadge.position = CGPoint(x: right - 190, y: top - 4)
        addChild(powerBadge)
        let pause = TextureCache.shared.sprite("hud.pause", size: CGSize(width: 48, height: 48)) { c in
            c.circle(CGPoint(x: 24, y: 24), 20, fill: Palette.navy.withAlphaComponent(0.7), width: 3)
            for x in [16.0, 27] { c.roundRect(CGRect(x: x, y: 15, width: 6, height: 18), 2, fill: .white, width: 0) }
        }
        pause.position = HUD.pauseButton; pause.alpha = 0.95; addChild(pause)
        zPosition = 1000
    }
    required init?(coder: NSCoder) { fatalError() }

    /// Old Drift's health: one little storm cloud per hit he can still take.
    func syncBoss(_ d: OldDrift) {
        if bossPips.isEmpty {
            for i in 0..<OldDrift.maxHits {
                let p = SKSpriteNode(texture: EnemyArt.oldDrift(mood: 0), size: CGSize(width: 66, height: 52))
                p.position = CGPoint(x: (CGFloat(i) - CGFloat(OldDrift.maxHits - 1) / 2) * 72, y: -320); addChild(p); bossPips.append(p)
            }
        }
        for (i, p) in bossPips.enumerated() { p.alpha = i < OldDrift.maxHits - d.hits ? 1 : 0.2 }
    }

    func sync(_ s: LevelSession) {
        for (i, h) in hearts.enumerated() { h.texture = HUD.heartTex(full: i < s.pom.hearts) }
        mintLabel.text = "\(s.peppermints)"
        for (i, sl) in slots.enumerated() { sl.alpha = s.ornaments.contains(i) ? 1 : 0.25 }
        if let p = s.pom.power { powerBadge.texture = EnemyArt.powerGift(p); powerBadge.isHidden = false } else { powerBadge.isHidden = true }
    }
}
