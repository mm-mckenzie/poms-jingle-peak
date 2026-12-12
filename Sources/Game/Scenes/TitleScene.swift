import SpriteKit

final class TitleScene: GameScene {
    let pom = PomNode()
    var pomState = Pom(at: Vec2(x: 640, y: 96))
    var prompt: SKNode!
    var corner: CornerButtons!
    var t = 0.0

    override func didMove(to view: SKView) {
        backgroundColor = Palette.nightSky
        addMenuBackdrop(to: self, theme: "village")
        let logo = UIArt.label("Pom's Jingle Peak", size: 96, color: Palette.scarfWhite)
        logo.position = CGPoint(x: size.width / 2, y: size.height * 0.72); logo.zPosition = 10
        addChild(logo)
        let sub = UIArt.label("A Christmas Eve Adventure", size: 34, color: Palette.gold)
        sub.position = CGPoint(x: size.width / 2, y: size.height * 0.60); sub.zPosition = 10
        addChild(sub)
        let fx = SKNode(); fx.zPosition = 20; addChild(fx)
        pom.effectsLayer = fx; pom.setScale(1.8); pom.zPosition = 20
        addChild(pom)
        prompt = UIArt.label("Press Enter or Ⓐ to start, or click", size: 36)
        prompt.position = CGPoint(x: size.width / 2, y: 96); prompt.zPosition = 30
        addChild(prompt)
        pomState.body.onGround = true
        corner = CornerButtons(router: router, autoUpdateSwitch: true); addChild(corner)
        router.audio?.playMusic("title")
    }

    override func tick(input: InputState, dt: Double) {
        t += dt
        pom.sync(pomState, events: [], dt: dt)
        pom.position = CGPoint(x: 1060, y: 150)
        // Pulse by size: fading an outlined label lets its dark outline show through the letters.
        prompt.setScale(CGFloat(1 + 0.04 * sin(t * 3)))
        if corner.tick(click: click) { return }
        if anyConfirm(input) {
            router.audio?.play(.menuSelect)
            if router.save.data.seenIntro { router.goMap() } else { router.show(IntroScene(router: router)) }
        }
    }
}

final class IntroScene: GameScene {
    static let text = "It's Christmas Eve on Jingle Peak! Pom is carrying the village's presents to the top of the mountain… but grumpy Old Drift has blown up a blizzard. Bring Christmas to the summit!"

    override func didMove(to view: SKView) {
        backgroundColor = Palette.nightSky
        addMenuBackdrop(to: self, theme: "ridge")
        let p = UIArt.panel(CGSize(width: 900, height: 420)); p.position = CGPoint(x: 640, y: 380); p.zPosition = 10; addChild(p)
        let tx = UIArt.paragraph(IntroScene.text, size: 34, width: 780); tx.position = CGPoint(x: 640, y: 400); tx.zPosition = 11; addChild(tx)
        let go = UIArt.label("Enter, Ⓐ or click", size: 30, color: Palette.gold); go.position = CGPoint(x: 640, y: 210); go.zPosition = 11; addChild(go)
        let drift = SKSpriteNode(texture: EnemyArt.oldDrift(mood: 0), size: CGSize(width: 180, height: 142)); drift.position = CGPoint(x: 1090, y: 600); drift.zPosition = 12
        drift.run(.repeatForever(.sequence([.moveBy(x: -20, y: 8, duration: 1.4), .moveBy(x: 20, y: -8, duration: 1.4)])))
        addChild(drift)
    }
    override func tick(input: InputState, dt: Double) {
        if anyConfirm(input) {
            router.save.data.seenIntro = true; router.save.save()
            router.audio?.play(.menuSelect)
            router.goMap()
        }
    }
}
