import SpriteKit

/// What to test: a level, where to start in it, and whether Pom can be hurt.
struct TestRun {
    var level = "w1-1"
    var checkpoint: Int?          // nil = the beginning
    var invincible = false
}

/// The tester's own screen: play any level from any checkpoint without unlocking it. Nothing is saved.
final class TestPanelScene: GameScene {
    private var ids: [String] = []
    private var names: [String] = []
    private var checkpoints: [Int] = []
    private var list: MenuNode!
    private var settled = false

    override func didMove(to view: SKView) {
        backgroundColor = Palette.nightSky
        addMenuBackdrop(to: self, theme: "toyworks")
        let p = UIArt.panel(CGSize(width: 940, height: 560)); p.position = CGPoint(x: 640, y: 370); p.zPosition = 10; addChild(p)
        let title = UIArt.label("Admin Panel", size: 56, color: Palette.gold); title.position = CGPoint(x: 640, y: 580); title.zPosition = 11; addChild(title)
        for (n, w) in (router.manifest?.worlds ?? []).enumerated() { for (i, l) in w.levels.enumerated() {
            guard let d = try? LevelLoader.load(id: l.id, dir: router.resources) else { continue }
            ids.append(l.id); names.append("\(w.isTutorial ? "School " : (n == 2 ? "Tree " : (n == 3 ? "North " : "")))\(i + 1). \(d.data.name)"); checkpoints.append(d.data.checkpoints.count)
        } }
        list = MenuNode(items: rows(), fontSize: 36, spacing: 70)
        list.position = CGPoint(x: 640, y: 490); list.zPosition = 11; list.audio = router.audio; addChild(list)
        let hint = UIArt.label("← → change    Enter or click to choose    Runs from here never change your progress", size: 22)
        hint.position = CGPoint(x: 640, y: 135); hint.zPosition = 11; addChild(hint)
        router.audio?.playMusic("map")
    }

    private var index: Int { ids.firstIndex(of: router.testChoice.level) ?? 0 }

    private func rows() -> [String] {
        let c = router.testChoice
        let start = c.checkpoint.map { "Checkpoint \($0 + 1) of \(checkpoints[index])" } ?? "Beginning"
        return ["◀ \(names.isEmpty ? "" : names[index]) ▶", "Start: ◀ \(start) ▶", "Invincible: \(c.invincible ? "On" : "Off")", "Play", "Back to Title"]
    }

    private func change(_ row: Int, by d: Int) {
        switch row {
        case 0: router.testChoice.level = ids[(index + d + ids.count) % ids.count]; router.testChoice.checkpoint = nil
        case 1:
            let n = checkpoints[index] + 1, now = (router.testChoice.checkpoint ?? -1) + 1, next = (now + d + n) % n
            router.testChoice.checkpoint = next == 0 ? nil : next - 1
        default: router.testChoice.invincible.toggle()
        }
        router.audio?.play(.menuMove)
        for (i, t) in rows().enumerated() where list.items[i] != t { list.setItem(i, t) }
    }

    override func tick(input: InputState, dt: Double) {
        guard !ids.isEmpty else { router.goTitle(); return }
        let h = list.handle(input, dt: dt)
        defer { settled = true }
        guard settled else { return }        // a direction still held from the last screen changes nothing
        if router.input.backPressed { router.goTitle(); return }
        let clicked = list.mouse(pointer: pointer, click: click, from: self)
        if let c = clicked, c.row < 3 { change(c.row, by: c.side); return }
        if h != 0 && list.selected < 3 { change(list.selected, by: h); return }
        guard router.input.confirmPressed || input.jumpPressed || clicked != nil else { return }
        switch list.selected {
        case 0...2: change(list.selected, by: 1)
        case 3: router.audio?.play(.menuSelect); router.goTestRun(router.testChoice)
        default: router.audio?.play(.menuSelect); router.goTitle()
        }
    }
}
