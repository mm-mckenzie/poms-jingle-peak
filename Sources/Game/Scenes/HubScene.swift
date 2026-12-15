import SpriteKit

/// Community levels: everyone's approved Maker World levels, read from the game's GitHub repo.
final class HubScene: GameScene {
    private var levels: [HubLevel]?
    private var failed = false, page = 0, selected = 0, lastAxis = 0, t = 0.0
    private let list = SKNode()
    private static let perPage = 8, backAt = CGPoint(x: 150, y: 675)
    private func cardAt(_ i: Int) -> CGPoint { CGPoint(x: 345 + CGFloat(i % 2) * 590, y: 520 - CGFloat(i / 2) * 118) }

    override func didMove(to view: SKView) {
        backgroundColor = Palette.nightSky
        addMenuBackdrop(to: self, theme: "wrapping")
        let title = UIArt.label("Community Levels", size: 52, color: Palette.gold); title.position = CGPoint(x: 640, y: 660); title.zPosition = 20; addChild(title)
        let back = UIArt.button("◀ Maker World", size: CGSize(width: 230, height: 50), fontSize: 22); back.position = HubScene.backAt; back.zPosition = 20; addChild(back)
        let hint = UIArt.label("Made by players, checked by a person before they go in. They never count toward ornaments.", size: 19)
        hint.position = CGPoint(x: 640, y: 22); hint.zPosition = 20; addChild(hint)
        list.zPosition = 20; addChild(list)
        draw()
        HubFetch.load(from: router.options.hubURL ?? HubFeed.index) { [weak self] got in
            guard let self else { return }
            if let got { self.levels = got } else { self.failed = true }
            self.draw()
        }
    }

    private var pages: Int { max(1, ((levels?.count ?? 0) + HubScene.perPage - 1) / HubScene.perPage) }
    private var onPage: [HubLevel] { Array((levels ?? []).dropFirst(page * HubScene.perPage).prefix(HubScene.perPage)) }

    private func draw() {
        list.removeAllChildren()
        func note(_ s: String) { let l = UIArt.label(s, size: 30, color: Palette.scarfWhite); l.position = CGPoint(x: 640, y: 380); list.addChild(l) }
        guard let levels else { note(failed ? "Can't reach the hub right now" : "Looking for levels…"); return }
        guard !levels.isEmpty else { note("No levels yet. Make one and press Share!"); return }
        for (i, l) in onPage.enumerated() {
            let c = cardAt(i)
            let card = UIArt.panel(CGSize(width: 560, height: 100)); card.position = c; list.addChild(card)
            if i == selected { let ring = SKShapeNode(rectOf: CGSize(width: 574, height: 114), cornerRadius: 20); ring.strokeColor = Palette.gold; ring.lineWidth = 5; ring.position = c; list.addChild(ring) }
            let name = UIArt.label(l.name, size: 28, color: Palette.scarfWhite); name.position = CGPoint(x: c.x, y: c.y + 6); list.addChild(name)
            let by = UIArt.label("by \(l.maker)", size: 19, color: Palette.gold); by.position = CGPoint(x: c.x, y: c.y - 30); list.addChild(by)
        }
        if pages > 1 {
            let p = UIArt.label("Page \(page + 1) of \(pages)", size: 22, color: Palette.gold); p.position = CGPoint(x: 640, y: 66); list.addChild(p)
            for (d, text) in [(-1, "◀"), (1, "▶")] where (0..<pages).contains(page + d) {
                let b = UIArt.button(text, size: CGSize(width: 64, height: 44), fontSize: 24); b.position = CGPoint(x: 640 + CGFloat(d) * 150, y: 72); list.addChild(b)
            }
        }
    }

    override func tick(input: InputState, dt: Double) {
        t += dt
        guard t > 0.2 else { return }
        if let c = click {
            if abs(c.x - HubScene.backAt.x) < 115 && abs(c.y - HubScene.backAt.y) < 25 { leave(); return }
            if pages > 1 && abs(c.y - 72) < 24 && abs(abs(c.x - 640) - 150) < 34 { turn(c.x < 640 ? -1 : 1); return }
            if let i = onPage.indices.first(where: { abs(c.x - cardAt($0).x) < 280 && abs(c.y - cardAt($0).y) < 50 }) { selected = i; play(); return }
        }
        let n = onPage.count
        let axis = input.moveY > 0.5 ? -2 : (input.moveY < -0.5 ? 2 : (input.moveX > 0.5 ? 1 : (input.moveX < -0.5 ? -1 : 0)))
        if axis != lastAxis && axis != 0 && n > 0 {
            let to = selected + axis
            if to >= 0 && to < n { selected = to } else if abs(axis) == 1 { turn(axis) ; lastAxis = axis; return }
            router.audio?.play(.menuMove); draw()
        }
        lastAxis = axis
        if (router.input.confirmPressed || input.jumpPressed) && n > 0 { play() }
        else if input.pausePressed { leave() }
    }
    private func turn(_ d: Int) {
        let to = page + d
        guard to >= 0 && to < pages else { return }
        page = to; selected = 0; router.audio?.play(.menuMove); draw()
    }
    private func play() {
        guard onPage.indices.contains(selected), let level = try? onPage[selected].level() else { return }
        router.audio?.play(.menuSelect)
        router.goMakerPlay(MakerPlay(level: level, slot: nil, fromStart: true, fromHub: true))
    }
    private func leave() { router.audio?.play(.menuSelect); router.goMakerMap() }
}
