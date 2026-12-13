import SpriteKit

/// The big update popup on the title screen and the map. It covers nearly the whole screen, and nothing behind it reacts.
/// Three uses: an update is on its way, it is ready, or the game has just been updated.
final class UpdateCard: SKNode {
    enum Kind: Equatable { case updated, getting(String), ready(String) }
    private weak var router: SceneRouter!
    private var shown: Kind?
    private let content = SKNode()
    private var buttons: [(id: String, area: CGRect)] = []
    private var bar: SKNode?
    private var t = 0.0
    /// "Update now" was pressed before the download finished.
    private var eager = false
    private static let size = CGSize(width: 1160, height: 640)

    /// What there is to say, if anything. An update is only announced once per start.
    static func wanted(_ r: SceneRouter) -> Kind? {
        if r.justUpdated { return .updated }
        guard !r.updateAnnounced, r.save.data.settings.autoUpdate else { return nil }
        if let f = r.options.showUpdate { return f == "ready" ? .ready("9.9") : .getting("9.9") }
        switch r.updater.state {
        case .downloading(let v): return .getting(v)
        case .ready(let v): return .ready(v)
        default: return nil
        }
    }

    init(router: SceneRouter) {
        self.router = router
        super.init()
        position = CGPoint(x: 640, y: 360); zPosition = 600; isHidden = true
        let dim = SKSpriteNode(color: Palette.outline.withAlphaComponent(0.75), size: CGSize(width: 1280, height: 720)); addChild(dim)
        content.zPosition = 1; addChild(content)
    }
    required init?(coder: NSCoder) { fatalError() }

    private func build(_ k: Kind) {
        let first = shown == nil
        shown = k; isHidden = false; buttons = []; bar = nil; content.removeAllChildren()
        content.addChild(UIArt.panel(UpdateCard.size))
        func label(_ s: String, _ size: CGFloat, _ y: CGFloat, _ color: SKColor = .white) { let l = UIArt.label(s, size: size, color: color); l.position.y = y; l.zPosition = 1; content.addChild(l) }
        func button(_ id: String, _ text: String, x: CGFloat, w: CGFloat, color: SKColor) {
            let b = UIArt.button(text, size: CGSize(width: w, height: 78), fontSize: 33, color: color); b.position = CGPoint(x: x, y: -238); b.zPosition = 1; content.addChild(b)
            buttons.append((id, CGRect(x: x - w / 2, y: -277, width: w, height: 78)))
        }
        let pad = router.input.hasController
        switch k {
        case .updated:
            label("Pom's Jingle Peak was updated!", 58, 232, Palette.gold)
            label("You now have \(WhatsNew.name). Your progress is safe.", 32, 160)
            for (i, text) in WhatsNew.lines.enumerated() {
                let y = 72 - CGFloat(i) * 88
                let dot = UIArt.label("★", size: 34, color: Palette.gold); dot.position = CGPoint(x: -505, y: y); dot.zPosition = 1; content.addChild(dot)
                let l = UIArt.paragraph(text, size: 31, width: 930); l.horizontalAlignmentMode = .left; l.position = CGPoint(x: -465, y: y); l.zPosition = 1; content.addChild(l)
            }
            button("ok", "Let's play!", x: 0, w: 340, color: Palette.pine)
        case .getting(let v), .ready(let v):
            let ready = k == .ready(v)
            label("A new update is here!", 70, 205, Palette.gold)
            label("Version \(v)", 44, 122)
            let g = PropArt.present(1); g.setScale(2.3); g.anchorPoint = CGPoint(x: 0.5, y: 0.5); g.position = CGPoint(x: 0, y: 10); g.zPosition = 1; content.addChild(g); bar = g
            label(ready ? "It's ready! The game closes and opens again by itself." : (eager ? "Nearly there! The game will restart by itself." : "Getting it ready now. This only takes a moment."), 31, -108)
            label("If you choose Later, it's put in when you quit. Your progress is always safe.", 25, -156, Palette.ice)
            if eager { button("wait", "Updating…", x: -190, w: 350, color: Palette.dusk) } else { button("now", pad ? "Update now (Ⓐ)" : "Update now (Enter)", x: -190, w: 400, color: Palette.pine) }
            button("later", pad ? "Later (Menu)" : "Later (Esc)", x: 250, w: 300, color: Palette.navy)
        }
        if first { content.setScale(0.7); content.run(.sequence([.scale(to: 1.04, duration: 0.14), .scale(to: 1, duration: 0.1)])); router.audio?.play(.ornament) }
    }

    /// True while the popup is up (so the screen behind it should do nothing).
    func tick(confirm: Bool, back: Bool, click: CGPoint?, dt: Double) -> Bool {
        guard let want = UpdateCard.wanted(router) else { isHidden = true; shown = nil; return false }
        if want != shown { build(want) }
        t += dt
        bar?.position.y = 10 + abs(CGFloat(sin(t * 3))) * 16
        if eager, case .ready = want { router.updater.install(relaunch: true); return true }
        let hit = click.flatMap { c in buttons.first { $0.area.contains(CGPoint(x: c.x - position.x, y: c.y - position.y)) }?.id }
        guard t > 0.4, confirm || back || hit != nil else { return true }        // a key still held from before doesn't count
        if want == .updated {
            guard confirm || back || hit == "ok" else { return true }
            router.justUpdated = false; router.save.data.greetedVersion = WhatsNew.version; router.save.save()
        } else if hit == "later" || back {
            router.updateAnnounced = true; eager = false
        } else if confirm || hit == "now" {
            if !eager { eager = true; build(want) }
        } else { return true }
        router.audio?.play(.menuSelect)
        t = 0
        return true
    }
}
