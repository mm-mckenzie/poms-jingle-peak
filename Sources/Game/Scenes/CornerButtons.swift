import SpriteKit

/// The small buttons around the edge of the title and map screens: a waiting update, the Auto Update switch,
/// and the way into the Admin Panel (on the tester's Mac, or once Santa has all 66 ornaments).
final class CornerButtons: SKNode {
    private weak var router: SceneRouter!
    private let hasSwitch: Bool
    private var shown: [(id: String, text: String, node: SKNode, area: CGRect)] = []

    init(router: SceneRouter, autoUpdateSwitch: Bool) {
        self.router = router; hasSwitch = autoUpdateSwitch
        super.init()
        zPosition = 40
        refresh()
    }
    required init?(coder: NSCoder) { fatalError() }

    private func wanted() -> [(id: String, text: String, at: CGPoint, w: CGFloat, color: SKColor)] {
        var out: [(id: String, text: String, at: CGPoint, w: CGFloat, color: SKColor)] = []
        switch router.updater.state {
        case .ready(let v): out.append(("install", "Update to \(v)", CGPoint(x: 1130, y: 675), 250, Palette.pine))
        case .manual(let v): out.append(("page", "Get version \(v)", CGPoint(x: 1130, y: 675), 250, Palette.pine))
        default: break
        }
        if hasSwitch { out.append(("switch", "Auto Update: \(router.save.data.settings.autoUpdate ? "On" : "Off")", CGPoint(x: 135, y: 675), 230, Palette.navy)) }
        if router.hasAdminPanel { out.append(("test", "Admin Panel", CGPoint(x: hasSwitch ? 135 : 110, y: 610), 180, Palette.navy)) }
        return out
    }

    private func refresh() {
        let w = wanted()
        guard w.map({ $0.id + $0.text }) != shown.map({ $0.id + $0.text }) else { return }
        shown.forEach { $0.node.removeFromParent() }
        shown = w.map {
            let n = UIArt.button($0.text, size: CGSize(width: $0.w, height: 48), fontSize: 22, color: $0.color)
            n.position = $0.at; addChild(n)
            return ($0.id, $0.text, n, CGRect(x: $0.at.x - $0.w / 2, y: $0.at.y - 24, width: $0.w, height: 48))
        }
    }

    /// True when the click was for one of these buttons.
    func tick(click: CGPoint?) -> Bool {
        refresh()
        guard let c = click, let hit = shown.first(where: { $0.area.contains(c) }) else { return false }
        router.audio?.play(.menuSelect)
        switch hit.id {
        case "install": router.updater.install(relaunch: true)
        case "page": router.updater.openDownloadPage()
        case "switch":
            router.save.data.settings.autoUpdate.toggle(); router.save.save()
            if router.save.data.settings.autoUpdate { router.updater.check() }
        default: router.goTestPanel()
        }
        refresh()
        return true
    }
}
