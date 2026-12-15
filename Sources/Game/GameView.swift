import AppKit
import SpriteKit

/// The SpriteKit view hosting every scene.
final class GameView: SKView {
    override var acceptsFirstResponder: Bool { true }
    override init(frame: NSRect) {
        super.init(frame: frame)
        // Draw siblings in the order they were added. With `true`, equal-depth nodes could be drawn in any
        // order, so a label's dark outline copies sometimes landed on top of its fill (text turned black).
        ignoresSiblingOrder = false
        preferredFramesPerSecond = 120
        autoresizingMask = [.width, .height]
    }
    required init?(coder: NSCoder) { fatalError() }
    // Keys are handled by InputManager's event monitor; swallow them here to avoid beeps.
    override func keyDown(with event: NSEvent) {}
    override func keyUp(with event: NSEvent) {}

    // Mouse → current scene, in scene coordinates.
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        for a in trackingAreas { removeTrackingArea(a) }
        addTrackingArea(NSTrackingArea(rect: .zero, options: [.mouseMoved, .activeInKeyWindow, .inVisibleRect], owner: self))
    }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    private func scenePoint(_ e: NSEvent) -> (GameScene, CGPoint)? {
        guard let s = scene as? GameScene else { return nil }
        return (s, convert(convert(e.locationInWindow, from: nil), to: s))
    }
    override func mouseMoved(with e: NSEvent) { if let (s, p) = scenePoint(e) { s.pointer = p; s.lastPointer = p } }
    override func mouseDown(with e: NSEvent) { if let (s, p) = scenePoint(e) { s.pointer = p; s.click = p; s.lastPointer = p; s.leftHeld = true } }
    override func mouseDragged(with e: NSEvent) { if let (s, p) = scenePoint(e) { s.pointer = p; s.lastPointer = p } }
    override func mouseUp(with e: NSEvent) { if let (s, _) = scenePoint(e) { s.leftHeld = false } }
    override func rightMouseDown(with e: NSEvent) { if let (s, p) = scenePoint(e) { s.pointer = p; s.lastPointer = p; s.rightHeld = true } }
    override func rightMouseDragged(with e: NSEvent) { if let (s, p) = scenePoint(e) { s.pointer = p; s.lastPointer = p } }
    override func rightMouseUp(with e: NSEvent) { if let (s, _) = scenePoint(e) { s.rightHeld = false } }
}

/// Base class for every scene: logical 1280×720, fed input once per frame.
class GameScene: SKScene {
    weak var router: SceneRouter!
    private var lastTime: TimeInterval?
    /// Where the mouse last moved to / clicked, in scene coordinates. Cleared after each tick.
    var pointer: CGPoint?
    var click: CGPoint?
    /// Mouse buttons held down, and where the mouse was last seen while dragging (kept between frames).
    var leftHeld = false, rightHeld = false
    var lastPointer: CGPoint?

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
        if let c = router.debugClick() { pointer = c; click = c }
        tick(input: input, dt: min(max(dt, 0), 0.25))
        pointer = nil; click = nil
        router.frameRendered()
    }

    /// "Press Enter or A" screens: Enter, Space, controller Ⓐ, the A key, or a click anywhere.
    func anyConfirm(_ input: InputState) -> Bool {
        router.input.confirmPressed || router.input.letterAPressed || input.jumpPressed || click != nil
    }

    /// Override in subclasses.
    func tick(input: InputState, dt: Double) {}
}
