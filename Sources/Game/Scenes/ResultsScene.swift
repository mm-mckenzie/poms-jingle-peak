import SpriteKit

final class ResultsScene: GameScene {
    let result: LevelResult
    init(router: SceneRouter, result: LevelResult) { self.result = result; super.init(router: router) }
    required init?(coder: NSCoder) { fatalError() }

    override func didMove(to view: SKView) {
        backgroundColor = Palette.nightSky
        addMenuBackdrop(to: self, theme: "village")
        let p = UIArt.panel(CGSize(width: 820, height: 520)); p.position = CGPoint(x: 640, y: 370); p.zPosition = 10; addChild(p)
        let tree = result.levelId.hasPrefix("w2")
        let title = UIArt.label(result.levelId == "w2-7" ? "The star shines!" : (tree ? "Lights on!" : "Delivered!"), size: 64, color: Palette.gold); title.position = CGPoint(x: 640, y: 560); title.zPosition = 11; addChild(title)
        let name = UIArt.label(result.name, size: 38); name.position = CGPoint(x: 640, y: 490); name.zPosition = 11; addChild(name)
        let mint = SKSpriteNode(texture: EnemyArt.peppermint(), size: CGSize(width: 48, height: 48)); mint.position = CGPoint(x: 470, y: 405); mint.zPosition = 11; addChild(mint)
        let ml = UIArt.label("\(result.peppermints) / \(result.totalPeppermints)", size: 40); ml.position = CGPoint(x: 600, y: 405); ml.zPosition = 11; addChild(ml)
        let m = Int(result.time) / 60, s = Int(result.time) % 60
        let tl = UIArt.label(String(format: "Time %d:%02d", m, s), size: 40); tl.position = CGPoint(x: 870, y: 405); tl.zPosition = 11; addChild(tl)
        for i in 0..<3 {
            let o = SKSpriteNode(texture: EnemyArt.ornament(), size: CGSize(width: 84, height: 96))
            o.position = CGPoint(x: 540 + CGFloat(i) * 100, y: 290); o.zPosition = 11
            o.alpha = result.ornaments.contains(i) ? 1 : 0.2
            if result.ornaments.contains(i) {
                o.setScale(0.1)
                o.run(.sequence([.wait(forDuration: 0.3 + Double(i) * 0.25), .scale(to: 1, duration: 0.25)]))
            }
            addChild(o)
        }
        let go = UIArt.label("Enter, Ⓐ or click to continue", size: 30); go.position = CGPoint(x: 640, y: 170); go.zPosition = 11; addChild(go)
        router.audio?.playMusic("map")
        router.audio?.play(.ornament)
    }
    var t = 0.0
    override func tick(input: InputState, dt: Double) {
        t += dt
        guard t > 0.5 else { return }
        if anyConfirm(input) {
            router.audio?.play(.menuSelect)
            if result.boss { router.goEnding(world: result.levelId.hasPrefix("w3") ? 3 : (result.levelId.hasPrefix("w2") ? 2 : 1)) } else { router.goMap() }
        }
    }
}

final class EndingScene: GameScene {
    static let treeText = "The crack is wrapped up warm in a stripy scarf, and the star shines gold again. Old Drift said sorry, and the star said thank you. Thanks for playing!"
    private let world: Int, then: () -> Void
    init(router: SceneRouter, world: Int, then: @escaping () -> Void) { self.world = world; self.then = then; super.init(router: router) }
    required init?(coder: NSCoder) { fatalError() }
    static let santaText = "Santa is himself again! The workshop hums, the toy soldiers march, and the sleigh is packed. Christmas is coming, all the way from the North Pole to Jingle Peak."
    static let text = "Old Drift got his very first present! The great tree lights up and everyone on Jingle Peak has a merry Christmas. But what's that flicker up on the star…?"
    let pom = PomNode()
    var pomState = Pom(at: .zero)
    override func didMove(to view: SKView) {
        backgroundColor = Palette.nightSky
        addMenuBackdrop(to: self, theme: "treetop")
        // Big lit tree
        let tree = TextureCache.shared.sprite("end.tree", size: CGSize(width: 420, height: 560), anchor: CGPoint(x: 0.5, y: 0)) { c in
            c.roundRect(CGRect(x: 190, y: 0, width: 40, height: 60), 6, fill: Palette.wood)
            for k in 0..<4 {
                let by = 50 + CGFloat(k) * 110, bw = 400 - CGFloat(k) * 85
                c.poly([CGPoint(x: 210 - bw / 2, y: by), CGPoint(x: 210 + bw / 2, y: by), CGPoint(x: 210, y: by + 170)], fill: Palette.pine)
                for j in 0..<6 {
                    let x = 210 - bw / 2 + 30 + CGFloat(j) * (bw - 60) / 5, y = by + 20 + CGFloat(j % 2) * 18
                    let col = [Palette.candyRed, Palette.gold, Palette.ice, Palette.mint][(j + k) % 4]
                    c.glow(CGPoint(x: x, y: y), 16, color: col, alpha: 0.9); c.circle(CGPoint(x: x, y: y), 7, fill: col, width: 2)
                }
            }
            c.glow(CGPoint(x: 210, y: 520), 60, color: Palette.gold, alpha: 0.9)
            c.poly([CGPoint(x: 210, y: 556), CGPoint(x: 220, y: 532), CGPoint(x: 246, y: 528), CGPoint(x: 226, y: 512), CGPoint(x: 232, y: 486), CGPoint(x: 210, y: 500), CGPoint(x: 188, y: 486), CGPoint(x: 194, y: 512), CGPoint(x: 174, y: 528), CGPoint(x: 200, y: 532)], fill: Palette.gold, width: 3)
        }
        tree.position = CGPoint(x: 640, y: 60); tree.zPosition = 5; addChild(tree)
        if world == 3 {
            let santa = StoryArt.santa(gloomy: false); santa.position = CGPoint(x: 930, y: 60); santa.xScale = -1; santa.zPosition = 8; addChild(santa)
            santa.run(.repeatForever(.sequence([.scaleY(to: 1.04, duration: 0.5), .scaleY(to: 1, duration: 0.5)])))
        }
        if world >= 2 {
            let star = SKSpriteNode(texture: TreeArt.star(healed: 5), size: CGSize(width: 170, height: 170)); star.position = CGPoint(x: 645, y: 588); star.zPosition = 6; addChild(star)
            let b = SKSpriteNode(texture: TreeArt.bandage(), size: CGSize(width: 85, height: 39)); b.position.y = -26; b.zPosition = 1; star.addChild(b)
            star.run(.repeatForever(.sequence([.scale(to: 1.06, duration: 0.9), .scale(to: 1, duration: 0.9)])))
            let nan = StoryArt.nutmeg(); nan.position = CGPoint(x: world == 3 ? 1170 : 1010, y: 60); nan.xScale = -1; nan.zPosition = 8; addChild(nan)
        }
        let drift = SKSpriteNode(texture: EnemyArt.oldDrift(mood: 3), size: CGSize(width: 220, height: 174))
        drift.position = CGPoint(x: world == 3 ? 1130 : 1010, y: 470); drift.zPosition = 6
        drift.run(.repeatForever(.sequence([.moveBy(x: 0, y: 12, duration: 1.2), .moveBy(x: 0, y: -12, duration: 1.2)])))
        addChild(drift)
        let gift = SKSpriteNode(texture: PropArt.present(0).texture, size: CGSize(width: 60, height: 62)); gift.position = CGPoint(x: 950, y: 380); gift.zPosition = 7; if world == 1 { addChild(gift) }
        let fx = SKNode(); fx.zPosition = 8; addChild(fx)
        pom.effectsLayer = fx; pom.setScale(1.4); pom.position = CGPoint(x: 330, y: 60); pom.zPosition = 8; addChild(pom)
        pomState.body.onGround = true
        let p = UIArt.panel(CGSize(width: 560, height: 260)); p.position = CGPoint(x: 300, y: 560); p.zPosition = 20; addChild(p)
        let tx = UIArt.paragraph(world == 3 ? EndingScene.santaText : (world == 2 ? EndingScene.treeText : EndingScene.text), size: 28, width: 480); tx.position = CGPoint(x: 300, y: 565); tx.zPosition = 21; addChild(tx)
        router.audio?.playMusic("ending")
        for i in 0..<12 {
            let s = SKSpriteNode(texture: PomArt.puff(), size: CGSize(width: 18, height: 18))
            s.color = [Palette.gold, Palette.candyRed, Palette.ice][i % 3]; s.colorBlendFactor = 1
            s.position = CGPoint(x: 640 + CGFloat.random(in: -180...180), y: CGFloat.random(in: 120...560)); s.zPosition = 9
            s.run(.repeatForever(.sequence([.fadeAlpha(to: 0.2, duration: Double.random(in: 0.5...1.2)), .fadeAlpha(to: 1, duration: 0.6)])))
            addChild(s)
        }
    }
    var t = 0.0
    override func tick(input: InputState, dt: Double) {
        t += dt
        pom.sync(pomState, events: [], dt: dt); pom.position = CGPoint(x: 330, y: 60)
        if t > 1.0 && anyConfirm(input) {
            router.audio?.play(.menuSelect); then()
        }
    }
}
