import SpriteKit

/// The popup on the map when a new world has brought new lessons to Snowman School. Each lesson is announced once.
final class LessonCard: SKNode {
    enum Answer { case none, busy, show(String) }
    private weak var router: SceneRouter!
    private let content = SKNode()
    private var lessons: [String] = []
    private var buttons: [(id: String, area: CGRect)] = []
    private let nan = StoryArt.nutmeg()
    private var t = 0.0

    init(router: SceneRouter) {
        self.router = router
        super.init()
        position = CGPoint(x: 640, y: 360); zPosition = 590; isHidden = true        // under the update popup
        addChild(SKSpriteNode(color: Palette.outline.withAlphaComponent(0.75), size: CGSize(width: 1280, height: 720)))
        content.zPosition = 1; addChild(content)
    }
    required init?(coder: NSCoder) { fatalError() }

    private func build(_ m: WorldManifest) {
        isHidden = false; t = 0; buttons = []; content.removeAllChildren()
        content.addChild(UIArt.panel(CGSize(width: 1000, height: 520)))
        func label(_ s: String, _ size: CGFloat, _ y: CGFloat, _ color: SKColor = .white, x: CGFloat = 0) { let l = UIArt.label(s, size: size, color: color); l.position = CGPoint(x: x, y: y); l.zPosition = 1; content.addChild(l) }
        func button(_ id: String, _ text: String, x: CGFloat, w: CGFloat, color: SKColor) {
            let b = UIArt.button(text, size: CGSize(width: w, height: 74), fontSize: 31, color: color); b.position = CGPoint(x: x, y: -178); b.zPosition = 1; content.addChild(b)
            buttons.append((id, CGRect(x: x - w / 2, y: -215, width: w, height: 74)))
        }
        let levels = m.worlds.flatMap(\.levels).filter { lessons.contains($0.id) }
        let world = levels.last.flatMap { l in m.worlds.first { $0.id == l.world }?.name } ?? ""
        let names = levels.map { l in (try? LevelLoader.load(id: l.id, dir: router.resources))?.data.name ?? l.id }
        label(levels.count == 1 ? "New lesson unlocked!" : "New lessons unlocked!", 58, 180, Palette.gold)
        nan.removeFromParent(); nan.position = CGPoint(x: -350, y: -100); nan.zPosition = 1; content.addChild(nan)
        label("\(world) is open, so there's", 32, 100, x: 110)
        label("something new at Snowman School:", 32, 56, x: 110)
        label(names.joined(separator: ", "), 46, -12, Palette.mint, x: 110)
        label("It's optional. You can take it any time.", 27, -80, Palette.ice, x: 110)
        let pad = router.input.hasController
        button("show", pad ? "Show me (Ⓐ)" : "Show me (Enter)", x: -170, w: 360, color: Palette.pine)
        button("later", pad ? "Later (Menu)" : "Later (Esc)", x: 220, w: 290, color: Palette.navy)
        content.setScale(0.7); content.run(.sequence([.scale(to: 1.04, duration: 0.14), .scale(to: 1, duration: 0.1)])); router.audio?.play(.powerGet)
    }

    /// `.none`: nothing to say, the map carries on. `.show`: the player wants to see this lesson.
    func tick(confirm: Bool, back: Bool, click: CGPoint?, dt: Double) -> Answer {
        if isHidden {
            guard let m = router.manifest else { return .none }
            lessons = router.save.newLessons(m)
            if lessons.isEmpty { return .none }
            build(m)
        }
        t += dt
        let hit = click.flatMap { c in buttons.first { $0.area.contains(CGPoint(x: c.x - position.x, y: c.y - position.y)) }?.id }
        guard t > 0.6, confirm || back || hit != nil else { return .busy }         // a key still held from before doesn't count
        router.save.announced(lessons: lessons); isHidden = true; router.audio?.play(.menuSelect)
        return hit == "show" || hit == nil && confirm ? .show(lessons[0]) : .busy
    }
}
