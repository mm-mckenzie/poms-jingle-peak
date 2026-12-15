import SpriteKit

/// Pause mainMenu: Resume, Restart Level, Controls, Settings, Quit to Map.
final class PauseOverlay: SKNode {
    weak var level: LevelScene?
    var mainMenu: MenuNode
    var mode = 0  // 0 main, 1 controls, 2 settings
    var sub: SKNode?
    let panel = UIArt.panel(CGSize(width: 860, height: 560))

    init(scene: LevelScene) {
        level = scene
        mainMenu = MenuNode(items: ["Resume", "Back to Checkpoint", "Restart Level", "Controls", "Settings", scene.maker != nil ? "Back to Maker" : (scene.test == nil ? "Quit to Map" : "Quit to Admin Panel")])
        super.init()
        let dim = SKSpriteNode(color: SKColor.black.withAlphaComponent(0.55), size: CGSize(width: 1400, height: 800)); addChild(dim)
        addChild(panel)
        let title = UIArt.label("Paused", size: 56, color: Palette.gold); title.position = CGPoint(x: 0, y: 210); title.name = "title"; addChild(title)
        mainMenu.position = CGPoint(x: 0, y: 110); mainMenu.audio = scene.router.audio
        addChild(mainMenu)
        panel.zPosition = 1; title.zPosition = 2; mainMenu.zPosition = 2
        zPosition = 2000
    }
    required init?(coder: NSCoder) { fatalError() }

    func tick(input: InputState, confirm: Bool, back: Bool) {
        guard let level else { return }
        let router = level.router!
        switch mode {
        case 0:
            mainMenu.handle(input, dt: 1.0 / 60)
            let clicked = mainMenu.mouse(pointer: level.pointer, click: level.click, from: level)
            if confirm || input.jumpPressed || clicked != nil {
                router.audio?.play(.menuSelect)
                switch mainMenu.selected {
                case 0: level.setPaused(false)
                case 1: level.setPaused(false); level.session.giveUp()
                case 2: if let m = level.maker { router.goMakerPlay(m) } else if let t = level.test { router.goTestRun(t, intro: false) } else { router.goLevel(level.levelId) }
                case 3: showControls()
                case 4: showSettings()
                default: if let m = level.maker { router.finishMakerPlay(m, finished: false) } else if level.test != nil { router.goTestPanel() } else { router.goMap() }
                }
            }
        case 1:
            if back || level.anyConfirm(input) { closeSub() }
        default:
            guard let s = sub as? MenuNode else { return }
            var h = s.handle(input, dt: 1.0 / 60)
            let clicked = s.mouse(pointer: level.pointer, click: level.click, from: level)
            if let c = clicked, c.row < 2 { h = c.side }        // click left/right half of a volume row
            let confirm = confirm || (clicked?.row ?? 0) >= 2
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
                case 3: router.save.data.settings.autoUpdate.toggle()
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
        return ["Music  ◀ \(Int((s.music * 100).rounded()))% ▶", "Sound  ◀ \(Int((s.sfx * 100).rounded()))% ▶", "Full Screen: \(fs ? "On" : "Off")", "Auto Update: \(s.autoUpdate ? "On" : "Off")", "Back"]
    }

    func showSettings() {
        mode = 2; mainMenu.isHidden = true
        let m = MenuNode(items: settingsItems(), fontSize: 36, spacing: 70)
        m.position = CGPoint(x: 0, y: 100); m.audio = level?.router.audio
        m.zPosition = 2; addChild(m); sub = m
    }
    func refreshSettings() {
        guard let m = sub as? MenuNode else { return }
        for (i, t) in settingsItems().enumerated() where m.items[i] != t { m.setItem(i, t) }
    }

    func showControls() {
        mode = 1; mainMenu.isHidden = true
        let n = SKNode()
        let rows = [("Move", "Arrows / WASD", "Stick / D-pad"), ("Jump", "Space / Z / W / ↑", "Ⓐ"), ("Ropes", "Hold W / ↑ to climb", "Stick up"), ("Jump off rope", "Space, or ← → + W / ↑", "Ⓐ"), ("Snowball Roll", "X / Shift / S / ↓", "Ⓧ"),
                    ("Scarf Whip", "C", "Ⓑ"), ("Pause", "Esc / P", "Menu"), ("Drop through", "Down + Jump", "Down + Ⓐ")]
        for (i, r) in rows.enumerated() {
            let y = CGFloat(136 - i * 43)
            for (j, text) in [r.0, r.1, r.2].enumerated() {
                let l = SKLabelNode(fontNamed: j == 0 ? "Avenir-Black" : "Avenir-Heavy")
                l.text = text; l.fontSize = 28; l.fontColor = j == 0 ? Palette.gold : .white
                l.horizontalAlignmentMode = .left; l.position = CGPoint(x: [-380, -130, 190][j], y: y)
                n.addChild(l)
            }
        }
        let back = UIArt.label("Enter, Ⓐ or click to go back", size: 26); back.position = CGPoint(x: 0, y: -210); n.addChild(back)
        n.zPosition = 2; addChild(n); sub = n
    }

    func closeSub() { sub?.removeFromParent(); sub = nil; mode = 0; mainMenu.isHidden = false }
}
