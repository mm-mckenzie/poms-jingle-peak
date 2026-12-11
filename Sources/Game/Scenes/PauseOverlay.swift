import SpriteKit

/// Pause mainMenu: Resume, Restart Level, Controls, Settings, Quit to Map.
final class PauseOverlay: SKNode {
    weak var level: LevelScene?
    var mainMenu: MenuNode
    var mode = 0  // 0 main, 1 controls, 2 settings
    var sub: SKNode?
    let panel = UIArt.panel(CGSize(width: 760, height: 560))

    init(scene: LevelScene) {
        level = scene
        mainMenu = MenuNode(items: ["Resume", "Restart Level", "Controls", "Settings", "Quit to Map"])
        super.init()
        let dim = SKSpriteNode(color: SKColor.black.withAlphaComponent(0.55), size: CGSize(width: 1400, height: 800)); addChild(dim)
        addChild(panel)
        let title = UIArt.label("Paused", size: 56, color: Palette.gold); title.position = CGPoint(x: 0, y: 210); title.name = "title"; addChild(title)
        mainMenu.position = CGPoint(x: 0, y: 110); mainMenu.audio = scene.router.audio
        addChild(mainMenu)
        zPosition = 2000
    }
    required init?(coder: NSCoder) { fatalError() }

    func tick(input: InputState, confirm: Bool, back: Bool) {
        guard let level else { return }
        let router = level.router!
        switch mode {
        case 0:
            mainMenu.handle(input, dt: 1.0 / 60)
            if confirm || input.jumpPressed {
                router.audio?.play(.menuSelect)
                switch mainMenu.selected {
                case 0: level.setPaused(false)
                case 1: router.goLevel(level.levelId)
                case 2: showControls()
                case 3: showSettings()
                default: router.goMap()
                }
            }
        case 1:
            if confirm || back || input.jumpPressed { closeSub() }
        default:
            guard let s = sub as? MenuNode else { return }
            let h = s.handle(input, dt: 1.0 / 60)
            let settings = router.save.data.settings
            if h != 0 || confirm || input.jumpPressed {
                let step = h != 0 ? Double(h) * 0.1 : 0.1
                switch s.selected {
                case 0:
                    var v = (settings.music + step); if h == 0 && v > 1.001 { v = 0 }
                    router.save.data.settings.music = min(1, max(0, (v * 10).rounded() / 10))
                    router.audio?.musicVolume = Float(router.save.data.settings.music)
                case 1:
                    var v = (settings.sfx + step); if h == 0 && v > 1.001 { v = 0 }
                    router.save.data.settings.sfx = min(1, max(0, (v * 10).rounded() / 10))
                    router.audio?.sfxVolume = Float(router.save.data.settings.sfx)
                    router.audio?.play(.peppermint)
                case 2:
                    if h != 0 || confirm || input.jumpPressed { router.window.toggleFullScreen(nil) }
                default:
                    if confirm || input.jumpPressed { closeSub(); return }
                }
                router.save.save()
                refreshSettings()
            }
            if back { closeSub() }
        }
    }

    func settingsItems() -> [String] {
        guard let s = level?.router.save.data.settings else { return [] }
        let fs = level?.router.window.styleMask.contains(.fullScreen) ?? s.fullscreen
        return ["Music  ◀ \(Int((s.music * 100).rounded()))% ▶", "Sound  ◀ \(Int((s.sfx * 100).rounded()))% ▶", "Full Screen: \(fs ? "On" : "Off")", "Back"]
    }

    func showSettings() {
        mode = 2; mainMenu.isHidden = true
        let m = MenuNode(items: settingsItems(), fontSize: 36, spacing: 70)
        m.position = CGPoint(x: 0, y: 100); m.audio = level?.router.audio
        addChild(m); sub = m
    }
    func refreshSettings() {
        guard let m = sub as? MenuNode else { return }
        for (i, t) in settingsItems().enumerated() where m.items[i] != t { m.setItem(i, t) }
    }

    func showControls() {
        mode = 1; mainMenu.isHidden = true
        let n = SKNode()
        let rows = [("Move", "Arrows / WASD", "Stick / D-pad"), ("Jump", "Space / Z / W / ↑", "Ⓐ"), ("Snowball Roll", "X / Shift / S / ↓", "Ⓧ"),
                    ("Scarf Whip", "C", "Ⓑ"), ("Pause", "Esc / P", "Menu"), ("Drop through", "Down + Jump", "Down + Ⓐ")]
        for (i, r) in rows.enumerated() {
            let y = CGFloat(120 - i * 52)
            for (j, text) in [r.0, r.1, r.2].enumerated() {
                let l = SKLabelNode(fontNamed: j == 0 ? "Avenir-Black" : "Avenir-Heavy")
                l.text = text; l.fontSize = 28; l.fontColor = j == 0 ? Palette.gold : .white
                l.horizontalAlignmentMode = .left; l.position = CGPoint(x: -320 + CGFloat(j) * 230, y: y)
                n.addChild(l)
            }
        }
        let back = UIArt.label("Enter / Ⓐ to go back", size: 26); back.position = CGPoint(x: 0, y: -210); n.addChild(back)
        addChild(n); sub = n
    }

    func closeSub() { sub?.removeFromParent(); sub = nil; mode = 0; mainMenu.isHidden = false }
}
