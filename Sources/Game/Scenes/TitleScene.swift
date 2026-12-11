import SpriteKit

final class TitleScene: GameScene {
    override func didMove(to view: SKView) {
        backgroundColor = SKColor(red: 0.11, green: 0.16, blue: 0.36, alpha: 1)
        let title = SKLabelNode(text: "Pom's Jingle Peak")
        title.fontName = "Avenir-Black"
        title.fontSize = 84
        title.position = CGPoint(x: size.width / 2, y: size.height * 0.62)
        addChild(title)
    }
}
