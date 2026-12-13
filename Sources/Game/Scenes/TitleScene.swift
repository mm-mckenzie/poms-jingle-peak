import SpriteKit

final class TitleScene: GameScene {
    let pom = PomNode()
    var pomState = Pom(at: Vec2(x: 640, y: 96))
    var prompt: SKNode!
    var corner: CornerButtons!
    var card: UpdateCard!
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
        card = UpdateCard(router: router); addChild(card)
        _ = card.tick(confirm: false, back: false, click: nil, dt: 0)      // there from the very first picture
        router.audio?.playMusic("title")
    }

    override func tick(input: InputState, dt: Double) {
        t += dt
        pom.sync(pomState, events: [], dt: dt)
        pom.position = CGPoint(x: 1060, y: 150)
        // Pulse by size: fading an outlined label lets its dark outline show through the letters.
        prompt.setScale(CGFloat(1 + 0.04 * sin(t * 3)))
        if card.tick(confirm: router.input.confirmPressed || router.input.letterAPressed || input.jumpPressed, back: input.pausePressed, click: click, dt: dt) { return }
        if corner.tick(click: click) { return }
        if anyConfirm(input) {
            router.audio?.play(.menuSelect)
            router.goMap()
        }
    }
}
