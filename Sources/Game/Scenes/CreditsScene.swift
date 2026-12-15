import SpriteKit

/// The credits roll up the screen after Santa is freed. The first time they play to the end;
/// after that, Enter / Ⓐ / Esc / a click skips them.
final class CreditsScene: GameScene {
    private let then: () -> Void
    private let skippable: Bool
    private let roll = SKNode()
    private var t = 0.0, finished = false
    private static let speed: CGFloat = 60, gap: CGFloat = 58

    init(router: SceneRouter, skippable: Bool, then: @escaping () -> Void) {
        self.then = then; self.skippable = skippable
        super.init(router: router)
    }
    required init?(coder: NSCoder) { fatalError() }

    private var height: CGFloat { CGFloat(Credits.lines.count) * CreditsScene.gap }

    override func didMove(to view: SKView) {
        backgroundColor = Palette.nightSky
        addMenuBackdrop(to: self, theme: "aurora")
        let snow = Snow.layers(intensity: 0.4, size: size); snow.zPosition = 30; addChild(snow)
        roll.position = CGPoint(x: 640, y: -40); roll.zPosition = 20; addChild(roll)
        for (i, line) in Credits.lines.enumerated() where !line.isEmpty {
            let big = i == 0, made = line.hasPrefix("Made ")
            let l = UIArt.label(line, size: big ? 56 : (made ? 40 : 32), color: big || made ? Palette.gold : Palette.scarfWhite)
            l.position.y = -CGFloat(i) * CreditsScene.gap; roll.addChild(l)
        }
        let pom = PomNode(); pom.setScale(1.1); pom.position = CGPoint(x: 640, y: -height - 220); roll.addChild(pom)
        var p = Pom(at: .zero); p.body.onGround = true; pom.sync(p, events: [], dt: 0)
        if skippable {
            let hint = UIArt.label(router.input.hasController ? "Ⓐ: skip" : "Enter: skip", size: 21, color: Palette.gold)
            hint.position = CGPoint(x: 1180, y: 30); hint.zPosition = 40; addChild(hint)
        }
        router.audio?.playMusic("ending")
    }

    override func tick(input: InputState, dt: Double) {
        guard !finished else { return }
        t += dt
        roll.position.y = -40 + CGFloat(t) * CreditsScene.speed
        let over = roll.position.y > height + 720 + 120
        let skip = skippable && t > 0.5 && (anyConfirm(input) || input.pausePressed)
        if over || skip {
            finished = true
            router.save.data.creditsSeen = true; router.save.save()
            then()
        }
    }
}

/// Santa's List: every golden ornament in the three story worlds, what's still missing, and the hand-over.
final class SantaListScene: GameScene {
    private var takeAt: CGRect?
    private static let backAt = CGPoint(x: 90, y: 675)

    override func didMove(to view: SKView) {
        backgroundColor = Palette.nightSky
        addMenuBackdrop(to: self, theme: "santa")
        guard let m = router.manifest else { return }
        let tally = router.save.ornamentTally(m), save = router.save.data
        let back = UIArt.button("Map", size: CGSize(width: 130, height: 50), fontSize: 24); back.position = SantaListScene.backAt; back.zPosition = 20; addChild(back)
        let title = UIArt.label("Santa's List", size: 54, color: Palette.gold); title.position = CGPoint(x: 640, y: 664); title.zPosition = 20; addChild(title)
        let ask = UIArt.paragraph("Santa wants every golden ornament from Jingle Peak, the Great Tree and the Road North (3 in every level; Snowman School's don't count).", size: 22, width: 1000)
        ask.position = CGPoint(x: 640, y: 606); ask.zPosition = 20; addChild(ask)
        let count = UIArt.label("★ \(tally.have) / \(tally.total)", size: 46, color: tally.have == tally.total ? Palette.gold : Palette.scarfWhite)
        count.position = CGPoint(x: 640, y: 540); count.zPosition = 20; addChild(count)

        let worlds = m.worlds.filter { !$0.isTutorial }
        for (k, w) in worlds.enumerated() {
            let x = 230 + CGFloat(k) * 410
            let panel = UIArt.panel(CGSize(width: 390, height: 380)); panel.position = CGPoint(x: x, y: 300); panel.zPosition = 10; addChild(panel)
            let name = UIArt.label(w.name, size: 26, color: Palette.gold); name.position = CGPoint(x: x, y: 462); name.zPosition = 20; addChild(name)
            for (i, l) in w.levels.enumerated() {
                let got = Set(save.levels[l.id]?.ornaments ?? []).intersection(0..<3).count
                let levelName = (try? LevelLoader.load(id: l.id, dir: router.resources))?.data.name ?? l.id
                let y = 420 - CGFloat(i) * 40
                let n = UIArt.label("\(i + 1). \(levelName)", size: 20, color: got == 3 ? Palette.mint : Palette.scarfWhite)
                n.position = CGPoint(x: x - 40, y: y); n.zPosition = 20; addChild(n)
                let stars = UIArt.label(String(repeating: "★", count: got) + String(repeating: "☆", count: 3 - got), size: 22, color: Palette.gold)
                stars.position = CGPoint(x: x + 145, y: y); stars.zPosition = 20; addChild(stars)
            }
        }
        let foot: SKNode
        if save.rewardsUnlocked {
            foot = UIArt.paragraph("Santa has all 66! Your rewards: Maker World on the map, and the Admin Panel on the title screen.", size: 24, width: 1100)
        } else if tally.have == tally.total {
            foot = UIArt.button("Take them to Santa!", size: CGSize(width: 420, height: 64), fontSize: 32, color: Palette.holly)
            takeAt = CGRect(x: 640 - 210, y: 70 - 32, width: 420, height: 64)
        } else {
            let left = tally.total - tally.have
            foot = UIArt.paragraph("Find \(left) more golden ornament\(left == 1 ? "" : "s"), then come back to Santa's Workshop. The ☆ show where they're hiding.", size: 24, width: 1100)
        }
        foot.position = CGPoint(x: 640, y: 70); foot.zPosition = 20; addChild(foot)
        router.audio?.playMusic("map")
    }

    private var t = 0.0
    override func tick(input: InputState, dt: Double) {
        t += dt
        guard t > 0.3 else { return }
        if let c = click, abs(c.x - SantaListScene.backAt.x) < 65, abs(c.y - SantaListScene.backAt.y) < 25 { leave(); return }
        if input.pausePressed { leave(); return }
        if let r = takeAt, (click.map { r.contains($0) } ?? false) || router.input.confirmPressed || input.jumpPressed { take(); return }
        if takeAt == nil, router.input.confirmPressed || input.jumpPressed { leave() }
    }
    private func leave() { router.audio?.play(.menuSelect); router.goMap() }
    private func take() {
        guard let m = router.manifest, router.save.handOver(m) else { return }
        router.audio?.play(.ornament)
        router.show(CutsceneScene(router: router, story: Story.handOver) { [weak router] in router?.goSantasList() })
    }
}
