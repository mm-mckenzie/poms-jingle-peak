import SpriteKit

/// Pom the snowman: three snowballs, red pom-pom beanie, red-and-white striped scarf,
/// stick arms with red mittens, carrot nose, coal eyes and buttons. Faces right by default.
enum PomArt {
    static let tc = TextureCache.shared

    static func bottomBall() -> SKSpriteNode {
        tc.sprite("pom.bottom", size: CGSize(width: 64, height: 56)) { c in
            c.ellipse(CGRect(x: 4, y: 4, width: 56, height: 48), fill: Palette.snowWhite)
            c.setFillColor(Palette.snowShadow.cgColor)
            c.fillEllipse(in: CGRect(x: 12, y: 8, width: 40, height: 10))
        }
    }
    static func middleBall() -> SKSpriteNode {
        tc.sprite("pom.middle", size: CGSize(width: 50, height: 44)) { c in
            c.ellipse(CGRect(x: 4, y: 4, width: 42, height: 36), fill: Palette.snowWhite)
            for y in [14.0, 26.0] { c.circle(CGPoint(x: 27, y: y), 3.5, fill: Palette.coal, width: 0) }
        }
    }
    static func head() -> SKSpriteNode {
        tc.sprite("pom.head", size: CGSize(width: 44, height: 40)) { c in
            c.ellipse(CGRect(x: 4, y: 4, width: 36, height: 32), fill: Palette.snowWhite)
            // smile: coal dots
            for (i, x) in [16.0, 21, 26, 31].enumerated() {
                c.circle(CGPoint(x: x, y: 12 + (i == 1 || i == 2 ? -1.5 : 0)), 1.8, fill: Palette.coal, width: 0)
            }
            // rosy cheek
            c.setFillColor(SKColor(hex: 0xFFB3B3, alpha: 0.7).cgColor)
            c.fillEllipse(in: CGRect(x: 30, y: 13, width: 7, height: 5))
        }
    }
    static func eyes(closed: Bool) -> SKSpriteNode {
        tc.sprite(closed ? "pom.eyesC" : "pom.eyes", size: CGSize(width: 24, height: 12)) { c in
            for x in [6.0, 17.0] {
                if closed { c.line(CGPoint(x: x - 3, y: 5), CGPoint(x: x + 3, y: 5), color: Palette.coal, width: 2.5) }
                else {
                    c.circle(CGPoint(x: x, y: 6), 3.5, fill: Palette.coal, width: 0)
                    c.circle(CGPoint(x: x + 1, y: 7.5), 1.2, fill: .white, width: 0)
                }
            }
        }
    }
    static func nose() -> SKSpriteNode {
        tc.sprite("pom.nose", size: CGSize(width: 26, height: 14), anchor: CGPoint(x: 0.1, y: 0.5)) { c in
            c.poly([CGPoint(x: 3, y: 3), CGPoint(x: 3, y: 11), CGPoint(x: 23, y: 6)], fill: Palette.carrot, width: 2.5)
            c.line(CGPoint(x: 9, y: 5), CGPoint(x: 11, y: 7), color: SKColor(hex: 0xC85F12), width: 1.5)
        }
    }
    static func beanie() -> SKSpriteNode {
        tc.sprite("pom.beanie", size: CGSize(width: 48, height: 40), anchor: CGPoint(x: 0.5, y: 0.1)) { c in
            let dome = CGMutablePath()
            dome.move(to: CGPoint(x: 6, y: 8))
            dome.addCurve(to: CGPoint(x: 42, y: 8), control1: CGPoint(x: 8, y: 32), control2: CGPoint(x: 40, y: 32))
            dome.closeSubpath()
            c.fillStroke(dome, fill: Palette.pomRed)
            c.roundRect(CGRect(x: 4, y: 3, width: 40, height: 9), 4, fill: Palette.scarfWhite)
            c.circle(CGPoint(x: 26, y: 30), 7, fill: Palette.scarfWhite)
        }
    }
    static func scarfWrap() -> SKSpriteNode {
        tc.sprite("pom.scarf", size: CGSize(width: 50, height: 18)) { c in
            c.roundRect(CGRect(x: 3, y: 3, width: 44, height: 12), 6, fill: Palette.pomRed)
            c.setFillColor(Palette.scarfWhite.cgColor)
            for x in stride(from: 9.0, to: 44, by: 10) { c.fill(CGRect(x: x, y: 5, width: 4, height: 8)) }
        }
    }
    static func scarfTail() -> SKSpriteNode {
        tc.sprite("pom.scarfTail", size: CGSize(width: 16, height: 34), anchor: CGPoint(x: 0.5, y: 0.95)) { c in
            c.roundRect(CGRect(x: 3, y: 3, width: 10, height: 29), 4, fill: Palette.pomRed)
            c.setFillColor(Palette.scarfWhite.cgColor)
            for y in stride(from: 8.0, to: 30, by: 8) { c.fill(CGRect(x: 5, y: y, width: 6, height: 3)) }
        }
    }
    static func arm() -> SKSpriteNode {
        tc.sprite("pom.arm", size: CGSize(width: 34, height: 18), anchor: CGPoint(x: 0.05, y: 0.5)) { c in
            c.line(CGPoint(x: 2, y: 9), CGPoint(x: 22, y: 9), color: Palette.wood, width: 4)
            c.line(CGPoint(x: 14, y: 9), CGPoint(x: 18, y: 14), color: Palette.wood, width: 3)
            c.ellipse(CGRect(x: 20, y: 3, width: 12, height: 12), fill: Palette.pomRed, width: 2.5)
            c.ellipse(CGRect(x: 24, y: 11, width: 5, height: 5), fill: Palette.pomRed, width: 2)
        }
    }
    static func rolledBall() -> SKSpriteNode {
        tc.sprite("pom.roll", size: CGSize(width: 64, height: 64)) { c in
            c.circle(CGPoint(x: 32, y: 32), 27, fill: Palette.snowWhite)
            c.setFillColor(Palette.snowShadow.cgColor)
            c.fillEllipse(in: CGRect(x: 16, y: 12, width: 22, height: 10))
            c.roundRect(CGRect(x: 10, y: 34, width: 44, height: 9), 4, fill: Palette.pomRed, width: 2.5)
            c.circle(CGPoint(x: 44, y: 22), 5, fill: Palette.carrot, width: 2)
            c.circle(CGPoint(x: 22, y: 50), 5, fill: Palette.scarfWhite, width: 2)
        }
    }
    static func sled() -> SKSpriteNode {
        tc.sprite("pom.sled", size: CGSize(width: 104, height: 40), anchor: CGPoint(x: 0.5, y: 0.15)) { c in
            // runner
            let r = CGMutablePath()
            r.move(to: CGPoint(x: 8, y: 8)); r.addLine(to: CGPoint(x: 86, y: 8))
            r.addCurve(to: CGPoint(x: 98, y: 22), control1: CGPoint(x: 96, y: 8), control2: CGPoint(x: 100, y: 14))
            c.addPath(r); c.setStrokeColor(Palette.gold.cgColor); c.setLineWidth(5); c.strokePath()
            c.roundRect(CGRect(x: 10, y: 14, width: 80, height: 14), 6, fill: Palette.candyRed)
            c.setFillColor(Palette.scarfWhite.cgColor)
            for x in stride(from: 18.0, to: 88, by: 14) { c.fill(CGRect(x: x, y: 16, width: 5, height: 10)) }
            // rocket
            c.roundRect(CGRect(x: 2, y: 22, width: 22, height: 12), 5, fill: Palette.dusk)
            c.circle(CGPoint(x: 92, y: 26), 4, fill: Palette.gold, width: 2)
        }
    }
    static func whipArc() -> SKSpriteNode {
        tc.sprite("pom.whip", size: CGSize(width: 84, height: 60), anchor: CGPoint(x: 0.05, y: 0.5)) { c in
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 4, y: 30))
            p.addQuadCurve(to: CGPoint(x: 80, y: 30), control: CGPoint(x: 44, y: 62))
            c.addPath(p); c.setStrokeColor(Palette.outline.cgColor); c.setLineWidth(14); c.strokePath()
            c.addPath(p); c.setStrokeColor(Palette.pomRed.cgColor); c.setLineWidth(9); c.strokePath()
            c.setLineDash(phase: 0, lengths: [5, 9])
            c.addPath(p); c.setStrokeColor(Palette.scarfWhite.cgColor); c.setLineWidth(9); c.strokePath()
            c.setLineDash(phase: 0, lengths: [])
            c.glow(CGPoint(x: 78, y: 30), 14, color: .white, alpha: 0.8)
        }
    }
    static func glideScarf() -> SKSpriteNode {
        tc.sprite("pom.glide", size: CGSize(width: 120, height: 40), anchor: CGPoint(x: 0.5, y: 0.2)) { c in
            let p = CGMutablePath()
            p.move(to: CGPoint(x: 6, y: 12))
            p.addCurve(to: CGPoint(x: 114, y: 12), control1: CGPoint(x: 30, y: 40), control2: CGPoint(x: 90, y: 40))
            p.addCurve(to: CGPoint(x: 6, y: 12), control1: CGPoint(x: 90, y: 24), control2: CGPoint(x: 30, y: 24))
            c.fillStroke(p, fill: Palette.pomRed)
            c.setFillColor(Palette.scarfWhite.cgColor)
            for x in stride(from: 24.0, to: 100, by: 16) { c.fill(CGRect(x: x, y: 22, width: 5, height: 8)) }
        }
    }
    static func chunk() -> SKTexture {
        tc.texture("pom.chunk", size: CGSize(width: 14, height: 14)) { c in c.circle(CGPoint(x: 7, y: 7), 5, fill: Palette.snowWhite, width: 2) }
    }
    static func footprint() -> SKTexture {
        tc.texture("pom.foot", size: CGSize(width: 18, height: 8)) { c in
            c.setFillColor(Palette.snowShadow.withAlphaComponent(0.9).cgColor); c.fillEllipse(in: CGRect(x: 1, y: 1, width: 16, height: 6))
        }
    }
    static func puff() -> SKTexture {
        tc.texture("pom.puff", size: CGSize(width: 16, height: 16)) { c in c.glow(CGPoint(x: 8, y: 8), 8, color: .white, alpha: 0.9) }
    }
}

/// Animated Pom built from parts; position = bottom-center of his hitbox.
final class PomNode: SKNode {
    let rig = SKNode()          // squash/stretch, anchored at feet
    let facingNode = SKNode()   // mirrors for facing
    let bottom = PomArt.bottomBall(), middle = PomArt.middleBall(), head = PomArt.head()
    let eyes = PomArt.eyes(closed: false), eyesClosed = PomArt.eyes(closed: true)
    let nose = PomArt.nose(), beanie = PomArt.beanie(), scarf = PomArt.scarfWrap()
    let tail1 = PomArt.scarfTail(), tail2 = PomArt.scarfTail()
    let armBack = PomArt.arm(), armFront = PomArt.arm()
    let ball = PomArt.rolledBall(), sled = PomArt.sled(), whip = PomArt.whipArc(), glide = PomArt.glideScarf()
    let plane = NorthArt.plane(), boots = NorthArt.boots()
    weak var effectsLayer: SKNode?
    var t = 0.0, blinkTimer = 3.0, stepTimer = 0.0, puffTimer = 2.0
    var squash = 1.0

    override init() {
        super.init()
        addChild(rig); rig.addChild(facingNode)
        bottom.position = CGPoint(x: 0, y: 26)
        middle.position = CGPoint(x: 0, y: 62)
        head.position = CGPoint(x: 0, y: 92)
        eyes.position = CGPoint(x: 5, y: 98); eyesClosed.position = eyes.position
        nose.position = CGPoint(x: 10, y: 92)
        beanie.position = CGPoint(x: -1, y: 100)
        scarf.position = CGPoint(x: 0, y: 77)
        tail1.position = CGPoint(x: -14, y: 78); tail2.position = CGPoint(x: -8, y: 76)
        armBack.position = CGPoint(x: -14, y: 64); armBack.xScale = -1; armBack.zRotation = -0.3
        armFront.position = CGPoint(x: 12, y: 62); armFront.zRotation = -0.25
        whip.position = CGPoint(x: 12, y: 70)
        glide.position = CGPoint(x: 0, y: 118)
        sled.position = CGPoint(x: 6, y: -4)
        ball.position = CGPoint(x: 0, y: 28)
        plane.position = CGPoint(x: 0, y: 24); boots.position = CGPoint(x: 0, y: -2)
        let order: [SKNode] = [sled, armBack, tail2, tail1, bottom, boots, middle, head, eyes, eyesClosed, nose, scarf, beanie, armFront, whip, glide, plane]
        for (i, n) in order.enumerated() { n.zPosition = CGFloat(i); facingNode.addChild(n) }
        rig.addChild(ball)
        eyesClosed.isHidden = true; ball.isHidden = true; sled.isHidden = true; whip.isHidden = true; glide.isHidden = true; plane.isHidden = true; boots.isHidden = true
    }
    required init?(coder: NSCoder) { fatalError() }

    func sync(_ pom: Pom, events: [PomEvent], dt: Double) {
        t += dt
        let b = pom.body.box
        position = CGPoint(x: b.center.x, y: b.minY)
        facingNode.xScale = CGFloat(pom.facing)
        let rolling = pom.isRolling
        let swinging: Bool = { if case .swinging = pom.state { return true }; return false }()
        let climbing: Bool = { if case .climbing = pom.state { return true }; return false }()
        facingNode.isHidden = rolling
        ball.isHidden = !rolling
        if rolling { ball.zRotation -= CGFloat(pom.body.vel.x / 28 * dt) }

        for e in events {
            switch e {
            case .landed: squash = 0.72
            case .jumped, .doubleJumped, .wallJumped, .bounced: squash = 1.25
            case .hurt: burstChunks()
            default: break
            }
        }
        squash += (1 - squash) * min(1, 12 * dt)
        rig.yScale = CGFloat(squash); rig.xScale = CGFloat(1 / squash)

        // Run bob / idle breathing
        let speed = abs(pom.body.vel.x)
        let grounded = pom.body.onGround
        if grounded && speed > 40 {
            let ph = t * (8 + speed / 60)
            middle.position.y = 62 + CGFloat(sin(ph) * 2)
            head.position.y = 92 + CGFloat(sin(ph + 0.6) * 3)
            armFront.zRotation = CGFloat(-0.25 + sin(ph) * 0.5)
            armBack.zRotation = CGFloat(-0.3 - sin(ph) * 0.5)
        } else {
            middle.position.y = 62 + CGFloat(sin(t * 2) * 1)
            head.position.y = 92 + CGFloat(sin(t * 2 + 0.4) * 1.5)
            armFront.zRotation = climbing || swinging ? 1.6 : -0.25 + CGFloat(sin(t * 2) * 0.08)
            armBack.zRotation = climbing || swinging ? -1.6 : -0.3
        }
        for m in [armFront, armBack] { m.color = Palette.holly; m.colorBlendFactor = pom.power == .stickyMittens ? 0.7 : 0; m.setScale(pom.power == .stickyMittens ? 1.3 : 1) }
        if pom.clinging != 0 {                  // both mittens flat against the wall
            facingNode.xScale = CGFloat(pom.clinging); armFront.zRotation = 0.5; armBack.zRotation = 0.2
            sparkle(at: CGPoint(x: b.center.x + pom.clinging * 24, y: b.minY + 66), color: Palette.mint)
        }
        eyes.position.y = head.position.y + 3; eyesClosed.position.y = eyes.position.y
        nose.position.y = head.position.y - 3; beanie.position.y = head.position.y + 12
        scarf.position.y = head.position.y - 15
        // Scarf tails flutter with speed.
        let flutter = CGFloat(min(1.4, speed / 400 + (grounded ? 0 : 0.6)))
        tail1.zRotation = -flutter + CGFloat(sin(t * 14) * 0.15)
        tail2.zRotation = -flutter * 0.8 + CGFloat(sin(t * 12 + 1) * 0.2)
        tail1.position.y = scarf.position.y + 1; tail2.position.y = scarf.position.y - 1

        // Blink
        blinkTimer -= dt
        if blinkTimer < 0 { blinkTimer = Double.random(in: 3...5) }
        let blinking = blinkTimer < 0.12 || pom.state == .dead
        eyes.isHidden = blinking; eyesClosed.isHidden = !blinking

        whip.isHidden = pom.whipTimer <= 0
        if !whip.isHidden { whip.xScale = CGFloat(0.6 + (1 - pom.whipTimer / Tuning.whipTime) * 0.5) }
        glide.isHidden = !(pom.power == .gustScarf && pom.gliding)
        if !glide.isHidden { glide.zRotation = CGFloat(sin(t * 6) * 0.06) }
        plane.isHidden = pom.plane == nil
        if !plane.isHidden { plane.zRotation = CGFloat(max(-0.25, min(0.25, pom.body.vel.y / 1600))); facingNode.xScale = 1 }
        boots.isHidden = pom.power != .jingleBoots
        if pom.stomping { sparkle(at: CGPoint(x: b.center.x, y: b.minY + 4), color: Palette.berry) }
        sled.isHidden = pom.power != .rocketSled
        if !sled.isHidden { sparkle(at: CGPoint(x: b.center.x - pom.facing * 50, y: b.minY + 14), color: Palette.gold) }
        alpha = pom.invuln > 0 ? (Int(t * 16) % 2 == 0 ? 0.35 : 1) : 1

        // Footprints and breath puffs
        stepTimer -= dt
        if grounded && speed > 60 && stepTimer <= 0 && pom.body.groundTile != .ice && !rolling && pom.power != .rocketSled {
            stepTimer = 0.18
            dropFootprint(CGPoint(x: b.center.x, y: b.minY + 2))
        }
        puffTimer -= dt
        if grounded && speed < 20 && puffTimer <= 0 && pom.isAlive {
            puffTimer = 2.4
            breathPuff(CGPoint(x: b.center.x + pom.facing * 26, y: b.minY + 92))
        }
    }

    func dropFootprint(_ p: CGPoint) {
        guard let layer = effectsLayer else { return }
        let f = SKSpriteNode(texture: PomArt.footprint(), size: CGSize(width: 18, height: 8))
        f.position = p; f.zPosition = -1
        layer.addChild(f)
        f.run(.sequence([.wait(forDuration: 2.4), .fadeOut(withDuration: 0.6), .removeFromParent()]))
    }
    func breathPuff(_ p: CGPoint) {
        guard let layer = effectsLayer else { return }
        let s = SKSpriteNode(texture: PomArt.puff(), size: CGSize(width: 14, height: 14))
        s.position = p; s.alpha = 0.8; s.zPosition = 50
        layer.addChild(s)
        s.run(.sequence([.group([.moveBy(x: 10, y: 22, duration: 1.2), .scale(to: 2.2, duration: 1.2), .fadeOut(withDuration: 1.2)]), .removeFromParent()]))
    }
    func burstChunks() {
        guard let layer = effectsLayer else { return }
        for _ in 0..<8 {
            let s = SKSpriteNode(texture: PomArt.chunk(), size: CGSize(width: 12, height: 12))
            s.position = CGPoint(x: position.x, y: position.y + 60); s.zPosition = 60
            layer.addChild(s)
            let dx = CGFloat.random(in: -90...90), dy = CGFloat.random(in: 40...140)
            s.run(.sequence([.group([.moveBy(x: dx, y: dy, duration: 0.45), .fadeOut(withDuration: 0.5)]), .removeFromParent()]))
        }
    }
    var sparkTimer = 0.0
    func sparkle(at p: CGPoint, color: SKColor) {
        guard let layer = effectsLayer else { return }
        sparkTimer -= 1.0 / 60
        guard sparkTimer <= 0 else { return }
        sparkTimer = 0.03
        let s = SKSpriteNode(texture: PomArt.puff(), size: CGSize(width: 12, height: 12))
        s.color = color; s.colorBlendFactor = 1; s.position = p; s.zPosition = 40
        layer.addChild(s)
        s.run(.sequence([.group([.moveBy(x: CGFloat.random(in: -40...(-10)), y: CGFloat.random(in: -6...14), duration: 0.35), .fadeOut(withDuration: 0.35)]), .removeFromParent()]))
    }
}
