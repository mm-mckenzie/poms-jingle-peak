import SpriteKit

/// Plays a conversation from Story, then whatever comes next. Enter / Space / Ⓐ / click: next. Esc / Menu / the button: skip.
final class CutsceneScene: GameScene {
    private let then: () -> Void
    private var player: StoryPlayer
    private let boss: Bool
    private let pom = PomNode()
    private var pomState = Pom(at: .zero)
    private let nutmeg = StoryArt.nutmeg()
    private let drift = SKSpriteNode(texture: EnemyArt.oldDrift(mood: 0), size: CGSize(width: 264, height: 209))
    private let star = SKSpriteNode(texture: EnemyArt.treeStar(lit: true), size: CGSize(width: 70, height: 70))
    private var santa: SKSpriteNode?
    private var snow: SKNode!
    private var peak: SKNode?
    /// The boss on stage is the star itself.
    private var starTalks: Bool { player.story.lines.contains { $0.who == .star } }
    private let stage = SKNode()
    private let words = TalkText(width: 1000)
    private var nameTag: SKNode?
    private var next: SKNode!
    private var cued = -1, t = 0.0, shake = 0.0
    private static let floor: CGFloat = 236, skipAt = CGPoint(x: 1165, y: 672), driftHome = CGPoint(x: 960, y: 470)

    init(router: SceneRouter, story: Cutscene, then: @escaping () -> Void) {
        self.then = then; player = StoryPlayer(story)
        boss = !story.lines.contains { $0.who == .nutmeg }
        super.init(router: router)
    }
    required init?(coder: NSCoder) { fatalError() }

    override func didMove(to view: SKView) {
        backgroundColor = Palette.nightSky
        addChild(stage)
        let b = Backdrop(theme: Theme.named(player.story.theme)); b.position = CGPoint(x: 640, y: 360); b.scroll(camera: CGPoint(x: 400, y: 360)); stage.addChild(b)
        snow = Snow.layers(intensity: 0.5, size: size); snow.zPosition = 30; addChild(snow)
        let ground = StoryArt.snowGround(); ground.position = CGPoint(x: 640, y: 0); ground.zPosition = 10; stage.addChild(ground)
        star.zPosition = 6
        if player.story.santa {
            star.isHidden = true
            let s = StoryArt.santa(gloomy: player.story.lines.contains { $0.cue == .santaGloomy }); s.position = CGPoint(x: 930, y: CutsceneScene.floor); s.zPosition = 12; stage.addChild(s); santa = s
            for i in 0..<5 { let g = PropArt.present(i % 3); g.position = CGPoint(x: 1090 + CGFloat(i % 3) * 40, y: CutsceneScene.floor + 24 + CGFloat(i / 3) * 50); g.zPosition = 11; stage.addChild(g) }
        } else if starTalks {
            star.texture = TreeArt.star(healed: 0); star.size = CGSize(width: 290, height: 290); star.position = CGPoint(x: 900, y: 480)
        } else if boss {
            star.texture = EnemyArt.treeStar(lit: false); star.size = CGSize(width: 130, height: 130); star.position = CGPoint(x: 560, y: 600)
        } else {
            let peak = StoryArt.farPeak(); peak.position = CGPoint(x: 560, y: 225); peak.zPosition = 5; stage.addChild(peak); self.peak = peak
            star.position = CGPoint(x: 560, y: 225 + 302)
            if player.story.underTree {
                peak.isHidden = true; star.isHidden = true
                let tree = TreeArt.tallTree(); tree.position = CGPoint(x: 560, y: 225); tree.zPosition = 5.5; stage.addChild(tree)
            }
            nutmeg.position = CGPoint(x: 190, y: CutsceneScene.floor); nutmeg.zPosition = 12; stage.addChild(nutmeg)
            for i in 0..<3 {
                let g = PropArt.present(i); g.position = CGPoint(x: 60 + CGFloat(i % 2) * 34, y: CutsceneScene.floor + (i == 2 ? 70 : 24)); g.zPosition = 11 + CGFloat(i) * 0.1; stage.addChild(g)
            }
        }
        stage.addChild(star)
        let fx = SKNode(); fx.zPosition = 14; stage.addChild(fx)
        pom.effectsLayer = fx; pom.setScale(1.5); pom.zPosition = 13; stage.addChild(pom)
        pomState.body.onGround = true; pomState.facing = boss ? 1 : -1
        drift.position = CGPoint(x: 1500, y: 700); drift.zPosition = 15; stage.addChild(drift)

        let panel = UIArt.panel(CGSize(width: 1120, height: 190)); panel.position = CGPoint(x: 640, y: 112); panel.zPosition = 40; addChild(panel)
        words.position = CGPoint(x: 140, y: 160); words.zPosition = 41; addChild(words)
        next = UIArt.label(router.input.hasController ? "Ⓐ Next" : "Enter: Next", size: 21, color: Palette.gold); next.position = CGPoint(x: 1095, y: 46); next.zPosition = 42; addChild(next)
        let skip = UIArt.button(router.input.hasController ? "Skip (Menu)" : "Skip (Esc)", size: CGSize(width: 180, height: 50), fontSize: 23, color: Palette.navy)
        skip.position = CutsceneScene.skipAt; skip.zPosition = 42; addChild(skip)
        router.audio?.playMusic(player.story.music)
        beginLine(); sync(dt: 0)
    }

    override func tick(input: InputState, dt: Double) {
        guard !player.done else { return }
        t += dt; player.tick(dt)
        let skipClicked = click.map { abs($0.x - CutsceneScene.skipAt.x) < 90 && abs($0.y - CutsceneScene.skipAt.y) < 25 } ?? false
        if input.pausePressed || skipClicked { player.skip() }
        else if t > 0.3 && anyConfirm(input) { player.confirm() }
        if player.done { router.audio?.play(.menuSelect); then(); return }
        if player.index != cued { router.audio?.play(.menuMove); beginLine() }
        sync(dt: dt)
    }

    private func beginLine() {
        cued = player.index
        let l = player.line
        nameTag?.removeFromParent()
        let tag = TalkText.nameTag(l.who)
        tag.position = CGPoint(x: l.who == .drift || l.who == .star || l.who == .santa ? 1010 : 250, y: 206); tag.zPosition = 43; addChild(tag); nameTag = tag
        if l.cue == .driftArrives { pomState.facing = 1 }
        else if l.who == .nutmeg { pomState.facing = -1 }
        guard let cue = l.cue else { return }
        func move(_ to: CGPoint, _ d: Double) -> SKAction { let a = SKAction.move(to: to, duration: d); a.timingMode = .easeInEaseOut; return a }
        switch cue {
        case .driftArrives:
            drift.run(move(CutsceneScene.driftHome, 0.9)); router.audio?.play(.smash); shake = 0.35
            Snow.setIntensity(snow, 1.2)
        case .starGoesOut:
            drift.run(.sequence([move(CGPoint(x: star.position.x + 170, y: star.position.y + 10), 0.7), .run { [weak self] in
                guard let self else { return }
                self.star.texture = EnemyArt.treeStar(lit: false); self.shake = 0.35; self.router.audio?.play(.shatter); Snow.setIntensity(self.snow, 2)
            }]))
        case .driftLeaves:
            star.texture = EnemyArt.treeStar(lit: false); Snow.setIntensity(snow, 2)
            drift.removeAllActions(); drift.run(move(CGPoint(x: 1500, y: 760), 1.1))
        case .driftSulks: drift.texture = EnemyArt.oldDrift(mood: 1); Snow.setIntensity(snow, 0.4)
        case .driftStorms where starTalks: Snow.setIntensity(snow, 2); shake = 0.5; router.audio?.play(.smash)
        case .driftStorms: drift.texture = EnemyArt.oldDrift(mood: 0); Snow.setIntensity(snow, 2); shake = 0.5; router.audio?.play(.smash)
        case .driftVisits:
            drift.texture = EnemyArt.oldDrift(mood: 3); drift.run(move(CutsceneScene.driftHome, 0.8)); router.audio?.play(.jingle); pomState.facing = 1
        case .starTurns:
            star.texture = TreeArt.star(healed: 0); star.size = CGSize(width: 130, height: 130); star.run(.rotate(toAngle: 0.35, duration: 0.5)); router.audio?.play(.shatter); shake = 0.3; Snow.setIntensity(snow, 1.2)
        case .treeGrows:
            let tree = TreeArt.tallTree(); tree.position = CGPoint(x: star.position.x, y: 225 + 215); tree.zPosition = 5.5; tree.setScale(0.12); stage.addChild(tree)
            let d = 2.2, up = SKAction.group([.scale(to: 1, duration: d), .moveTo(y: 225, duration: d)]); up.timingMode = .easeIn; tree.run(up)
            let fly = SKAction.moveTo(y: 1250, duration: d); fly.timingMode = .easeIn; star.run(fly); peak?.run(.fadeOut(withDuration: d))
            shake = 2.2; router.audio?.play(.smash)
        case .gloomFliesNorth:
            let wisp = SKShapeNode(ellipseOf: CGSize(width: 70, height: 34)); wisp.fillColor = TreeArt.gloom; wisp.strokeColor = TreeArt.gloomDark; wisp.lineWidth = 4
            wisp.position = star.position; wisp.zPosition = 7; stage.addChild(wisp)
            let fly = SKAction.move(to: CGPoint(x: 1450, y: 700), duration: 1.6); fly.timingMode = .easeIn
            wisp.run(.sequence([fly, .removeFromParent()])); star.run(.sequence([.fadeAlpha(to: 0.4, duration: 0.1), .fadeAlpha(to: 1, duration: 0.4)]))
            router.audio?.play(.shatter); shake = 0.3
        case .letter:
            let note = StoryArt.letter(); note.position = CGPoint(x: 260, y: 760); note.zPosition = 14; stage.addChild(note)
            let drop = SKAction.move(to: CGPoint(x: 230, y: CutsceneScene.floor + 120), duration: 1.0); drop.timingMode = .easeOut
            note.run(.group([drop, .rotate(byAngle: 0.6, duration: 1.0)])); router.audio?.play(.menuSelect)
        case .santaGloomy:
            santa?.texture = StoryArt.santa(gloomy: true).texture; Snow.setIntensity(snow, 1.6); shake = 0.4; router.audio?.play(.smash)
        case .santaFreed:
            santa?.texture = StoryArt.santa(gloomy: false).texture; Snow.setIntensity(snow, 0.3); router.audio?.play(.jingle)
        case .ornaments:
            for i in 0..<9 {
                let o = SKSpriteNode(texture: EnemyArt.ornament(), size: CGSize(width: 42, height: 48)); o.zPosition = 16
                let a = Double(i) / 9 * 2 * .pi, c = CGPoint(x: 640, y: 470)
                o.position = c; o.setScale(0.1); stage.addChild(o)
                o.run(.sequence([.wait(forDuration: Double(i) * 0.08), .group([.scale(to: 1, duration: 0.3), .move(to: CGPoint(x: c.x + CGFloat(cos(a)) * 190, y: c.y + CGFloat(sin(a)) * 110), duration: 0.5)])]))
            }
            router.audio?.play(.ornament)
        case .present:
            let g = PropArt.present(1); g.setScale(0.1); g.position = CGPoint(x: 345, y: CutsceneScene.floor + 232); g.zPosition = 14; stage.addChild(g)
            g.run(.sequence([.scale(to: 1.5, duration: 0.25), .scale(to: 1.25, duration: 0.15)])); router.audio?.play(.ornament)
        }
    }

    private func sync(dt: Double) {
        let l = player.line
        pom.sync(pomState, events: [], dt: dt)
        func bob(_ who: Speaker) -> CGFloat { l.who == who && !player.lineFinished ? abs(CGFloat(sin(t * 11))) * 9 : 0 }
        pom.position = CGPoint(x: boss ? 330 : 400, y: CutsceneScene.floor + bob(.pom))
        nutmeg.position.y = CutsceneScene.floor + bob(.nutmeg)
        drift.anchorPoint.y = 0.5 - CGFloat(sin(t * 2)) * 0.03 - bob(.drift) / 209
        santa?.position.y = CutsceneScene.floor + bob(.santa)
        if starTalks { star.zRotation = CGFloat(sin(t * 1.6)) * 0.08; star.setScale(1 + bob(.star) / 150) }
        shake = max(0, shake - dt)
        stage.position = CGPoint(x: CGFloat(sin(t * 70)) * 12 * CGFloat(min(0.6, shake)), y: CGFloat(cos(t * 57)) * 12 * CGFloat(min(0.6, shake)))
        next.isHidden = !player.lineFinished
        words.show(l.text, letters: player.shown)
    }
}
