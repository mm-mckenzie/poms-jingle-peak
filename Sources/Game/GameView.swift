import AppKit
import SpriteKit

/// The SpriteKit view hosting every scene.
final class GameView: SKView {
    override var acceptsFirstResponder: Bool { true }
    override init(frame: NSRect) {
        super.init(frame: frame)
        ignoresSiblingOrder = true
        preferredFramesPerSecond = 120
        autoresizingMask = [.width, .height]
    }
    required init?(coder: NSCoder) { fatalError() }
    // Keys are handled by InputManager's event monitor; swallow them here to avoid beeps.
    override func keyDown(with event: NSEvent) {}
    override func keyUp(with event: NSEvent) {}
}

/// Base class for every scene: logical 1280×720, fed input once per frame.
class GameScene: SKScene {
    weak var router: SceneRouter!
    private var lastTime: TimeInterval?

    init(router: SceneRouter) {
        self.router = router
        super.init(size: CGSize(width: 1280, height: 720))
        scaleMode = .aspectFit
        anchorPoint = .zero
    }
    required init?(coder: NSCoder) { fatalError() }

    override func update(_ currentTime: TimeInterval) {
        let dt = lastTime.map { currentTime - $0 } ?? (1.0 / 60)
        lastTime = currentTime
        let input = router.input.poll()
        tick(input: input, dt: min(max(dt, 0), 0.25))
        router.frameRendered()
    }

    /// Override in subclasses.
    func tick(input: InputState, dt: Double) {}
}
