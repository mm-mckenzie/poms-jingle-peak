import SpriteKit

final class TitleScene: GameScene {
    let pom = PomNode()
    var pomState = Pom(at: Vec2(x: 640, y: 120))
    override func didMove(to view: SKView) {
        backgroundColor = Palette.nightSky
        let title = SKLabelNode(text: "Pom's Jingle Peak")
        title.fontName = "Avenir-Black"
        title.fontSize = 84
        title.position = CGPoint(x: size.width / 2, y: size.height * 0.62)
        addChild(title)
        let fx = SKNode(); addChild(fx)
        pom.effectsLayer = fx
        pom.setScale(2)
        addChild(pom)
        addChild(Snow.layers(intensity: 1, size: size))
        pomState.body.onGround = true
        router.audio?.playMusic("title")
    }
    override func tick(input: InputState, dt: Double) {
        pom.sync(pomState, events: [], dt: dt)
        pom.position = CGPoint(x: 640, y: 120)
    }
}
