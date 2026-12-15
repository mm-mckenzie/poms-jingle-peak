import SpriteKit

/// Maps actor kinds to nodes and keeps them in sync with the simulation.
enum ActorViews {
    /// `tree`: the level is part of the great tree, where the goal is a light switch instead of a chimney.
    static func make(_ a: Actor, tree: Bool = false) -> SKNode {
        let n = SKNode()
        func sprite(_ tex: SKTexture, _ size: CGSize, anchorY: CGFloat = 0) -> SKSpriteNode {
            let s = SKSpriteNode(texture: tex, size: size); s.anchorPoint = CGPoint(x: 0.5, y: anchorY); s.name = "sprite"; return s
        }
        switch a.kind {
        case "grumpyGift": n.addChild(sprite(EnemyArt.grumpyGift(frame: 0), CGSize(width: 72, height: 72)))
        case "hollyHedgehog": n.addChild(sprite(EnemyArt.hollyHedgehog(frame: 0), CGSize(width: 76, height: 62)))
        case "jingleBat": n.addChild(sprite(EnemyArt.jingleBat(frame: 0), CGSize(width: 96, height: 64)))
        case "fruitcakeBlob": n.addChild(sprite(EnemyArt.fruitcake(small: false), CGSize(width: 72, height: 62)))
        case "fruitcakeCrumb": n.addChild(sprite(EnemyArt.fruitcake(small: true), CGSize(width: 40, height: 34)))
        case "peppermint": n.addChild(sprite(EnemyArt.peppermint(), CGSize(width: 36, height: 36), anchorY: 0.5))
        case "goldenOrnament": n.addChild(sprite(EnemyArt.ornament(), CGSize(width: 56, height: 64), anchorY: 0.5))
        case "powerupGift":
            let p = PowerKind(gift: a.props["power"])
            n.addChild(sprite(EnemyArt.powerGift(p), CGSize(width: 130, height: 130), anchorY: 0))
            let l = UIArt.label(Prompt.name(p), size: 26, color: Prompt.color(p)); l.position.y = 152; n.addChild(l)
        case "checkpoint" where a.box.h > 1000:     // in the sky: a hoop, and a faint line where it counts
            let beam = SKSpriteNode(color: Palette.gold.withAlphaComponent(0.08), size: CGSize(width: 18, height: a.box.h)); beam.anchorPoint = CGPoint(x: 0.5, y: 0); beam.name = "beam"; beam.zPosition = -1; n.addChild(beam)
            n.addChild(sprite(NorthArt.hoop(lit: false), CGSize(width: 110, height: 200)))
        case "checkpoint": n.addChild(sprite(EnemyArt.checkpoint(lit: false), CGSize(width: 64, height: 140)))
        case "goal": n.addChild(sprite(tree ? TreeArt.goal() : EnemyArt.goal(), CGSize(width: 140, height: 200)))
        case "sign": n.addChild(sprite(EnemyArt.sign(), CGSize(width: 64, height: 110)))
        case "giantSnowball": n.addChild(sprite(EnemyArt.snowball(), CGSize(width: 104, height: 104), anchorY: 0.5))
        case "fallingIcicle": n.addChild(sprite(EnemyArt.icicle(), CGSize(width: 36, height: 68)))
        case "avalanche":
            let s = sprite(EnemyArt.avalancheFront(), CGSize(width: 260, height: 1600)); s.anchorPoint = CGPoint(x: 1, y: 0.5)
            let wall = SKSpriteNode(color: Palette.snowWhite, size: CGSize(width: 3000, height: 1600)); wall.anchorPoint = CGPoint(x: 1, y: 0.5)
            wall.position.x = -250
            n.addChild(wall); n.addChild(s)
        case "windZone":
            let w = CGFloat(a.box.w), h = CGFloat(a.box.h)
            let e = SKEmitterNode()
            e.particleTexture = EnemyArt.windStreak()
            e.particleBirthRate = w / 64 * 14; e.particleLifetime = Double(h / 420)
            e.particlePositionRange = CGVector(dx: w, dy: 0); e.position = CGPoint(x: w / 2, y: 0)
            e.emissionAngle = .pi / 2; e.particleSpeed = 420; e.particleAlpha = 0.5; e.particleAlphaSpeed = -0.4
            e.particleScale = 0.7; e.particleScaleRange = 0.3
            n.addChild(e)
            let glow = SKSpriteNode(color: SKColor.white.withAlphaComponent(0.06), size: CGSize(width: w, height: h)); glow.anchorPoint = .zero
            n.addChild(glow)
        case "oldDrift":
            n.addChild(sprite(EnemyArt.oldDrift(mood: 0), CGSize(width: 240, height: 190), anchorY: 0.12))
            let stars = SKSpriteNode(texture: EnemyArt.dizzyStars()); stars.size = CGSize(width: 150, height: 50)
            stars.position.y = 185; stars.zPosition = 1; stars.name = "stars"; stars.isHidden = true; n.addChild(stars)
        case "marshmallow": n.addChild(sprite(EnemyArt.marshmallow(), CGSize(width: 96, height: 60)))
        case "cocoa": n.addChild(sprite(EnemyArt.cocoa(), CGSize(width: 64, height: 68)))
        case "nutcracker": n.addChild(sprite(EnemyArt.nutcracker(windUp: false), CGSize(width: 84, height: 108)))
        case "candyShot": n.addChild(sprite(EnemyArt.candyShot(), CGSize(width: 36, height: 36), anchorY: 0.5))
        case "crumble": n.addChild(sprite(EnemyArt.crumble(), CGSize(width: 70, height: 34), anchorY: 1))
        case "gondola", "cableCar": n.addChild(sprite(EnemyArt.gondola(CGFloat(a.box.w)), CGSize(width: a.box.w + 12, height: 120)))
        case "twinkle":
            let g = Int(a.props["group"] ?? 0)
            n.addChild(sprite(EnemyArt.twinkle(CGFloat(a.box.w), group: g, lit: true), CGSize(width: a.box.w + 8, height: 40)))
            let ghost = SKSpriteNode(texture: EnemyArt.twinkle(CGFloat(a.box.w), group: g, lit: false), size: CGSize(width: a.box.w + 8, height: 40)); ghost.anchorPoint = CGPoint(x: 0.5, y: 0); ghost.zPosition = -1; n.addChild(ghost)
        case "rideStar": n.addChild(sprite(EnemyArt.star(CGFloat(a.box.w)), CGSize(width: a.box.w + 90, height: 110)))
        case "toyTrain": n.addChild(sprite(EnemyArt.train(CGFloat(a.box.w)), CGSize(width: a.box.w + 96, height: 120)))
        case "popper": let s = sprite(EnemyArt.popper(), CGSize(width: 130, height: 90), anchorY: 0.5); s.anchorPoint.x = 0.4; n.addChild(s)
        case "bell": n.addChild(sprite(EnemyArt.bell(rung: false), CGSize(width: 90, height: 116)))
        case "snowLauncher": n.addChild(sprite(EnemyArt.snowLauncher(), CGSize(width: 150, height: 130)))
        case "gate":
            let g = a as! Gate; let h = g.height
            n.addChild(sprite(EnemyArt.gate(h), CGSize(width: 72, height: CGFloat(h) * 64)))
            for i in 0..<g.total { let b = SKShapeNode(circleOfRadius: 9); b.strokeColor = Palette.outline; b.lineWidth = 3; b.name = "lamp\(i)"; b.zPosition = 1; b.position = CGPoint(x: CGFloat(i) * 26 - CGFloat(g.total - 1) * 13, y: CGFloat(h) * 32); n.addChild(b) }
        case "slush", "gloomTide":
            let s = a as! Slush, w = CGFloat(s.width)
            let body = SKSpriteNode(color: a.kind == "gloomTide" ? TreeArt.gloomDark.withAlphaComponent(0.92) : SKColor(hex: 0xFF8FB4).withAlphaComponent(0.9), size: CGSize(width: w, height: 4000)); body.anchorPoint = CGPoint(x: 0.5, y: 1); n.addChild(body)
            for i in 0..<Int(w / 48) { let b = SKShapeNode(ellipseOf: CGSize(width: 66, height: 40)); b.fillColor = a.kind == "gloomTide" ? TreeArt.gloom : Palette.snowWhite; b.strokeColor = Palette.outline; b.lineWidth = 3; b.name = "wave\(i)"; b.zPosition = -0.5; b.position.x = CGFloat(i) * 48 + 24 - w / 2; n.addChild(b) }
 
        case "bauble":
            let b = a as! Bauble, s = sprite(TreeArt.bauble(CGFloat(b.home.w), Int(b.home.x / 64)), CGSize(width: b.home.w + 10, height: 120)); s.zPosition = 1
            let string = SKShapeNode(); string.name = "string"; string.strokeColor = Palette.gold; string.lineWidth = 4; string.lineJoin = .round; n.addChild(string); n.addChild(s)
            let sprig = SKSpriteNode(texture: TreeArt.sprig(), size: CGSize(width: 90, height: 49)); sprig.name = "sprig"; sprig.zPosition = 0.5; n.addChild(sprig)
        case "candle":
            let w = CGFloat(a.box.w), h = CGFloat(a.box.h), count = Int(a.box.w / 64)
            let air = SKSpriteNode(color: Palette.windowGlow.withAlphaComponent(0.1), size: CGSize(width: w, height: h)); air.anchorPoint = .zero; air.name = "air"; n.addChild(air)
            let e = SKEmitterNode(); e.name = "warmth"; e.particleTexture = EnemyArt.windStreak(); e.particleBirthRate = w / 64 * 9; e.particleLifetime = Double(h / 300)
            e.particlePositionRange = CGVector(dx: w, dy: 0); e.position = CGPoint(x: w / 2, y: 30); e.emissionAngle = .pi / 2; e.particleSpeed = 300; e.particleAlpha = 0.6; e.particleAlphaSpeed = -0.3 * 300 / h
            e.particleColor = Palette.windowGlow; e.particleColorBlendFactor = 1; e.particleScale = 0.7; e.particleScaleRange = 0.3; n.addChild(e)
            for i in 0..<count {
                let v = i + Int(a.box.x / 64), x = (CGFloat(i) + 0.5) * 64
                let s = SKSpriteNode(texture: TreeArt.candle(v), size: CGSize(width: 64, height: 84)); s.anchorPoint = CGPoint(x: 0.5, y: 0); s.position.x = x; s.zPosition = 1; n.addChild(s)
                let f = SKSpriteNode(texture: TreeArt.flame(), size: CGSize(width: 90, height: 100)); f.anchorPoint = CGPoint(x: 0.5, y: 0.18); f.position = CGPoint(x: x, y: TreeArt.candleTops[v % 3]); f.zPosition = 2; f.name = "flame"; n.addChild(f)
            }
        case "skyLantern": n.addChild(sprite(TreeArt.lantern(CGFloat(a.box.w)), CGSize(width: a.box.w + 70, height: 160)))
        case "fairyLight":
            let g = Int(a.props["group"] ?? 0), size = CGSize(width: a.box.w + 40, height: 70)
            n.addChild(sprite(TreeArt.fairy(CGFloat(a.box.w), group: g, lit: true), size))
            let ghost = SKSpriteNode(texture: TreeArt.fairy(CGFloat(a.box.w), group: g, lit: false), size: size); ghost.anchorPoint = CGPoint(x: 0.5, y: 0); ghost.zPosition = -1; n.addChild(ghost)
        case "squirrel": n.addChild(sprite(TreeArt.squirrel(aiming: false), CGSize(width: 92, height: 92)))
        case "pinecone": n.addChild(sprite(TreeArt.pinecone(), CGSize(width: 44, height: 52), anchorY: 0.5))
        case "tangle": n.addChild(sprite(TreeArt.tangle(lit: true), CGSize(width: 104, height: 104), anchorY: 0.5))
        case "gloomling": n.addChild(sprite(TreeArt.gloomling(), CGSize(width: 84, height: 84), anchorY: 0.5))
        case "crookedStar": n.addChild(sprite(TreeArt.star(healed: 0), CGSize(width: 220, height: 220), anchorY: 0.48))
        case "starBulb": n.addChild(sprite(TreeArt.bulb(lit: false), CGSize(width: 120, height: 129), anchorY: 0.11))
        case "gloomShard": n.addChild(sprite(TreeArt.shard(), CGSize(width: 70, height: 50), anchorY: 0.5))
        case "gloomBeam":
            for (w, col) in [(1.0, TreeArt.gloom.withAlphaComponent(0.75)), (0.6, TreeArt.gloomGlow), (0.25, SKColor.white)] { let s = SKSpriteNode(color: col, size: CGSize(width: a.box.w * w, height: a.box.h)); s.anchorPoint = CGPoint(x: 0.5, y: 0); n.addChild(s) }
        case "penguin": n.addChild(sprite(EnemyArt.penguin(frame: 0), CGSize(width: 92, height: 64)))
        // World 3
        case "iceFloe":
            let water = SKSpriteNode(color: SKColor(hex: 0x1C4E7A).withAlphaComponent(0.6), size: CGSize(width: a.box.w + 30, height: 10)); water.name = "water"; water.zPosition = 1
            n.addChild(sprite(NorthArt.floe(CGFloat(a.box.w)), CGSize(width: a.box.w + 8, height: 44), anchorY: 0.9)); n.addChild(water)
        case "seal": n.addChild(sprite(NorthArt.seal(up: true), CGSize(width: 80, height: 64)))
        case "snowHare": n.addChild(sprite(NorthArt.hare(frame: 0), CGSize(width: 70, height: 64)))
        case "gust":
            let w = CGFloat(a.box.w), h = CGFloat(a.box.h), push = (a as! Gust).strength
            let e = SKEmitterNode(); e.name = "wind"; e.particleTexture = NorthArt.gustStreak()
            e.particleBirthRate = 0; e.particleLifetime = Double(w) / 700
            e.particlePositionRange = CGVector(dx: 0, dy: h); e.position = CGPoint(x: push < 0 ? w : 0, y: h / 2)
            e.emissionAngle = push < 0 ? .pi : 0; e.particleSpeed = 700; e.particleAlpha = 0.6; e.particleScale = 0.8; e.particleScaleRange = 0.4
            n.addChild(e)
        case "auroraBridge":
            let c = Int(a.props["color"] ?? 0)
            n.addChild(sprite(NorthArt.bridge(CGFloat(a.box.w), color: c), CGSize(width: a.box.w + 8, height: 34), anchorY: 0.7))
            let ghost = SKShapeNode(rectOf: CGSize(width: a.box.w, height: 10), cornerRadius: 5); ghost.strokeColor = NorthArt.auroraColors[c % 3].withAlphaComponent(0.5)
            ghost.lineWidth = 2; ghost.name = "ghost"; ghost.zPosition = -1; n.addChild(ghost)
        case "toyPress":
            let rod = SKSpriteNode(color: SKColor(hex: 0x8A8FA6), size: CGSize(width: 22, height: 900)); rod.anchorPoint = CGPoint(x: 0.5, y: 0); rod.position.y = 60; rod.zPosition = -1
            n.addChild(rod); n.addChild(sprite(NorthArt.pressHead(), CGSize(width: 108, height: 72)))
        case "lever": n.addChild(sprite(NorthArt.lever(pulled: false), CGSize(width: 64, height: 80)))
        case "toySoldier": n.addChild(sprite(NorthArt.soldier(frame: 0), CGSize(width: 64, height: 88)))
        case "tapeBug": n.addChild(sprite(NorthArt.tapeBug(frame: 0), CGSize(width: 64, height: 46)))
        case "paperRolls": n.addChild(sprite(NorthArt.paperChute(), CGSize(width: 90, height: 96)))
        case "paperRoll": n.addChild(sprite(NorthArt.paperRoll(Int(a.spawnBox.minX / 64)), CGSize(width: 60, height: 60), anchorY: 0.5))
        case "ribbon":
            let r = a as! Ride, dx = CGFloat(r.props["dx"] ?? 0), dy = CGFloat(r.props["dy"] ?? 0)
            let line = SKShapeNode(); let p = CGMutablePath(); p.move(to: CGPoint(x: 0, y: 70)); p.addLine(to: CGPoint(x: dx, y: dy + 70)); line.path = p
            line.strokeColor = Palette.gold; line.lineWidth = 4; line.name = "track"; line.zPosition = -1; n.addChild(line)
            n.addChild(sprite(NorthArt.ribbonSeat(CGFloat(a.box.w)), CGSize(width: a.box.w + 20, height: 90)))
        case "gloomCloud": n.addChild(sprite(NorthArt.gloomCloud(), CGSize(width: 150, height: 104), anchorY: 0.5))
        case "icicleStorm":
            let h = CGFloat(a.box.h)
            let dust = SKEmitterNode(); dust.name = "dust"; dust.particleTexture = PomArt.puff(); dust.particleBirthRate = 0; dust.particleLifetime = Double(h / 260)
            dust.particlePositionRange = CGVector(dx: 60, dy: 0); dust.position.y = h; dust.emissionAngle = -.pi / 2; dust.particleSpeed = 260; dust.particleAlpha = 0.8
            dust.particleScale = 0.6; n.addChild(dust)
            for i in 0..<3 { let s = SKSpriteNode(texture: EnemyArt.icicle(), size: CGSize(width: 36, height: 68)); s.anchorPoint = CGPoint(x: 0.5, y: 0); s.name = "ice\(i)"; s.position.x = CGFloat(i - 1) * 24; n.addChild(s) }
        case "gloomSanta": n.addChild(sprite(StoryArt.santa(gloomy: true).texture!, CGSize(width: 170, height: 218)))
        case "gloomPresent": n.addChild(sprite(NorthArt.gloomPresent(returned: false), CGSize(width: 56, height: 56), anchorY: 0.5))
        case "shockwave": n.addChild(sprite(NorthArt.shockwave(), CGSize(width: 70, height: 52)))
        default:
            NSLog("PomsJinglePeak: no view for actor kind \(a.kind)")
            n.addChild(SKSpriteNode(color: .magenta, size: CGSize(width: a.box.w, height: a.box.h)))
        }
        n.zPosition = a.kind == "windZone" || a.kind == "candle" || a.kind == "gust" ? -3 : (a.kind == "avalanche" ? 80 : (a is Slush ? 35 : (a is Platform ? 8 : 10)))
        return n
    }

    /// `clock` is the level's own clock (platforms run on it); `t` only drives decoration.
    static func sync(_ n: SKNode, _ a: Actor, t: Double, clock: Double) {
        n.isHidden = !a.alive && a.kind != "checkpoint"
        let b = a.box
        if a.kind == "windZone" { n.position = CGPoint(x: b.minX, y: b.minY); return }
        if a.kind == "avalanche" {
            n.position = CGPoint(x: b.maxX, y: 640)
            n.isHidden = !(a as! Avalanche).active || !a.alive
            return
        }
        if let sl = a as? Slush {
            n.isHidden = !sl.active
            n.position = CGPoint(x: sl.left + sl.width / 2, y: sl.front)
            for c in n.children where c.name != nil { c.position.y = CGFloat(sin(t * 4 + Double(c.position.x) * 0.03) * 7) - 4 }
            return
        }
        if let c = a as? Candle {
            n.position = CGPoint(x: b.minX, y: b.minY)
            let g = CGFloat(c.glow(clock))
            for f in n.children {
                switch f.name {
                case "flame": f.yScale = g * CGFloat(1 + 0.08 * sin(t * 13 + Double(f.position.x))); f.xScale = g > 0 ? 1 : 0; f.isHidden = g == 0
                case "air": f.alpha = g
                case "warmth": (f as? SKEmitterNode)?.particleBirthRate = g > 0 ? CGFloat(b.w) / 64 * 9 : 0
                default: break
                }
            }
            return
        }
        if a.kind == "gloomBeam" { n.position = CGPoint(x: b.center.x, y: b.minY); n.xScale = CGFloat(min(1, a.age * 14) * min(1, max(0.05, (GloomBeam.time - a.age) * 8))); return }
        guard let s = n.childNode(withName: "sprite") as? SKSpriteNode else { return }
        switch a.kind {
        case "peppermint", "goldenOrnament":
            n.position = CGPoint(x: b.center.x, y: b.center.y + sin(t * 3 + b.minX * 0.01) * 4)
            if a.kind == "goldenOrnament" { s.zRotation = CGFloat(sin(t * 2) * 0.15) }
        case "giantSnowball":
            n.position = CGPoint(x: b.center.x, y: b.center.y)
            s.zRotation -= CGFloat(a.vel.x / 52 / 60)
        case "powerupGift":
            n.position = CGPoint(x: b.center.x, y: b.minY + 8 + sin(t * 2.5) * 7)
        case "checkpoint":
            let hoop = b.h > 1000
            n.position = CGPoint(x: b.center.x, y: b.minY)
            if hoop { s.position.y = CGFloat(a.spawnBox.minY) - 40; n.childNode(withName: "beam")?.alpha = CGFloat(0.6 + 0.4 * sin(t * 3)) }
            if (a as! Checkpoint).reached && s.userData?["lit"] == nil {
                s.texture = hoop ? NorthArt.hoop(lit: true) : EnemyArt.checkpoint(lit: true); s.userData = ["lit": true]
            }
        case "fallingIcicle":
            var x = b.center.x
            if case .shaking = (a as! FallingIcicle).phase { x += sin(t * 60) * 2 }
            n.position = CGPoint(x: x, y: b.minY)
        case "oldDrift":
            let d = a as! OldDrift
            n.position = CGPoint(x: b.center.x, y: b.minY + sin(t * 2) * 6)
            var mood = min(d.hits / 2, 2)
            if case .defeated = d.phase { mood = 3 }; if case .done = d.phase { mood = 3 }
            if s.userData?["mood"] as? Int != mood { s.texture = EnemyArt.oldDrift(mood: mood); s.userData = ["mood": mood] }
            switch d.phase {
            case .tell(.snowball, let r): let k = 1 + 0.2 * (1 - r / OldDrift.tellTime); s.setScale(CGFloat(k)); s.colorBlendFactor = 0   // inhale
            case .tell(.swoop, let r): s.setScale(1); s.colorBlendFactor = 0.45; s.color = Palette.candyRed; s.zRotation = CGFloat(sin(t * 45) * 0.06); n.position.y += 40 * CGFloat(1 - r / OldDrift.tellTime)
            case .swooping: s.setScale(1); s.xScale = 0.9; s.yScale = 1.15; s.colorBlendFactor = 0.3; s.color = Palette.candyRed; s.zRotation = 0
            case .dizzy: s.xScale = 1.12; s.yScale = 0.82; s.colorBlendFactor = 0; s.zRotation = CGFloat(sin(t * 6) * 0.07)
            case .tell: s.setScale(1); s.colorBlendFactor = CGFloat(0.4 + 0.3 * sin(t * 30)); s.color = Palette.ice
            case .flinch: s.setScale(1); s.zRotation = CGFloat(sin(t * 40) * 0.08); s.colorBlendFactor = 0.5; s.color = .white
            default: s.setScale(1); s.zRotation = 0; s.colorBlendFactor = 0
            }
            if let stars = n.childNode(withName: "stars") { stars.isHidden = !d.isDizzy; stars.position.x = CGFloat(sin(t * 5) * 14) }
        case "snowLauncher":
            let c = a as! SnowLauncher
            n.position = CGPoint(x: b.center.x, y: b.minY)
            s.xScale = 1 + 0.14 * CGFloat(c.puff); s.yScale = 1 - 0.1 * CGFloat(c.puff)
            s.zRotation = c.rung ? -0.16 : 0; s.color = Palette.outline; s.colorBlendFactor = c.rung ? 0.45 : 0      // out of action
        case "marshmallow":
            n.position = CGPoint(x: b.center.x, y: b.minY - 2)
            let q = (a as! Marshmallow).squash, k = q < 0.5 ? cos(q * 25) * (0.5 - q) * 0.7 : 0
            s.xScale = CGFloat(1 + k); s.yScale = CGFloat(1 - k)
        case "gondola": n.position = CGPoint(x: b.center.x, y: b.minY - 4)
        case "cableCar":
            let r = a as! Ride
            n.isHidden = r.rect(clock, ride: r.rideTime) == nil
            n.position = CGPoint(x: b.center.x, y: b.minY - 4)
        case "bauble":
            let w = CGFloat(b.w) / 2 - 8, h = (a as! Bauble).hook
            n.position = CGPoint(x: b.center.x, y: b.minY - 88)
            let top = CGPoint(x: CGFloat(h.x - b.center.x), y: CGFloat(h.y - b.minY) + 88), p = CGMutablePath()
            p.move(to: CGPoint(x: -w, y: 112)); p.addLine(to: top); p.addLine(to: CGPoint(x: w, y: 112)); n.childNode(withName: "sprig")?.position = top; (n.childNode(withName: "string") as? SKShapeNode)?.path = p
        case "skyLantern":
            let r = a as! Ride
            n.isHidden = r.rect(clock, ride: r.rideTime) == nil
            n.position = CGPoint(x: b.center.x, y: b.maxY - 154 + (r.rideTime == nil ? CGFloat(sin(t * 2.4) * 3) : 0))
        case "fairyLight":
            n.position = CGPoint(x: b.center.x, y: b.maxY - 48); s.alpha = CGFloat((a as! Twinkle).glow(clock))
        case "squirrel":
            n.position = CGPoint(x: b.center.x, y: b.minY); s.xScale = a.facing >= 0 ? 1 : -1; s.texture = TreeArt.squirrel(aiming: (a as! Squirrel).aiming != nil)
            if (a as! Squirrel).aiming != nil { n.position.x += CGFloat(sin(t * 40) * 2) }
        case "pinecone": n.position = CGPoint(x: b.center.x, y: b.center.y); s.zRotation = CGFloat(sin(t * 20) * 0.25)
        case "tangle":
            let k = a as! Tangle
            n.position = CGPoint(x: b.center.x, y: b.center.y + 2); s.zRotation = CGFloat(-b.center.x / 28)
            s.texture = TreeArt.tangle(lit: k.lit || k.warming && Int(t * 12) % 2 == 0)
        case "gloomling": n.position = CGPoint(x: b.center.x, y: b.center.y); s.xScale = a.facing >= 0 ? 1 : -1; s.yScale = CGFloat(1 + 0.05 * sin(t * 5))
        case "starBulb": n.position = CGPoint(x: b.center.x, y: b.minY); s.texture = TreeArt.bulb(lit: (a as! StarBulb).lit); s.setScale((a as! StarBulb).lit ? 1 : CGFloat(1 + 0.05 * sin(t * 6)))
        case "gloomShard": n.position = CGPoint(x: b.center.x, y: b.center.y); s.zRotation = CGFloat(atan2(a.vel.y, a.vel.x))
        case "crookedStar":
            let d = a as! CrookedStar
            n.position = CGPoint(x: b.center.x, y: b.center.y); s.texture = TreeArt.star(healed: d.hits)
            switch d.phase {
            case .tell: s.setScale(CGFloat(1.1 + 0.05 * sin(t * 30))); s.zRotation = CGFloat(sin(t * 45) * 0.05)
            case .healing: s.setScale(1); s.zRotation = CGFloat(sin(t * 12) * 0.2)
            default: s.setScale(1); s.zRotation = CGFloat(sin(t * 1.5) * 0.1)
            }
        case "twinkle":
            n.position = CGPoint(x: b.center.x, y: b.minY - 6)
            let g = (a as! Twinkle).glow(clock); s.alpha = CGFloat(g)
        case "rideStar", "toyTrain":
            let r = a as! Ride
            n.isHidden = r.rect(clock, ride: r.rideTime) == nil
            let star = a.kind == "rideStar"
            n.position = CGPoint(x: b.center.x + (star ? 0 : 42), y: b.minY + (star ? -48 : -24) + (r.rideTime == nil ? CGFloat(sin(t * 3) * 3) : 0))
        case "popper":
            let p = a as! Popper, k = p.sinceFired < 0 ? 0.85 : (p.sinceFired < 0.3 ? 1.25 - p.sinceFired * 0.8 : 1)
            n.position = CGPoint(x: b.center.x, y: b.center.y)
            s.zRotation = CGFloat(p.angle); s.xScale = CGFloat(k); s.yScale = CGFloat(2 - k)
        case "bell":
            let r = (a as! Bell).rung
            n.position = CGPoint(x: b.center.x, y: b.minY - 2)
            if r && s.userData == nil { s.texture = EnemyArt.bell(rung: true); s.userData = ["rung": true] }
        case "gate":
            let g = a as! Gate
            for i in 0..<g.total { (n.childNode(withName: "lamp\(i)") as? SKShapeNode)?.fillColor = i < g.total - g.waiting ? Palette.gold : Palette.navy }
            n.position = CGPoint(x: b.center.x, y: b.minY)
            if g.open && s.userData == nil { s.userData = ["open": true]; n.run(.group([.scaleY(to: 0.02, duration: 0.45), .fadeOut(withDuration: 0.5)])) }
        case "cocoa": n.position = CGPoint(x: b.center.x, y: b.minY + sin(t * 2.5) * 4)
        case "candyShot": n.position = CGPoint(x: b.center.x, y: b.center.y); s.zRotation = CGFloat(-t * 8)
        case "nutcracker":
            n.position = CGPoint(x: b.center.x, y: b.minY)
            s.xScale = a.facing >= 0 ? 1 : -1
            s.texture = EnemyArt.nutcracker(windUp: (a as! Nutcracker).windingUp)
        // World 3
        case "iceFloe":
            let f = a as! IceFloe, k = f.sunk(f.rideTime)
            n.isHidden = f.rect(clock, ride: f.rideTime) == nil && k >= 1
            n.position = CGPoint(x: b.center.x, y: b.maxY + CGFloat(sin(t * 2 + b.minX * 0.01) * 2) * CGFloat(1 - k))
            s.alpha = CGFloat(1 - 0.6 * k)
            n.childNode(withName: "water")?.position.y = -30 + CGFloat(k) * 26
        case "seal":
            let sl = a as! Seal
            n.position = CGPoint(x: b.center.x, y: b.minY - 6)
            let up = sl.up || sl.surfacing
            if s.userData?["up"] as? Bool != up { s.texture = NorthArt.seal(up: up); s.userData = ["up": up] }
            s.xScale = sl.surfacing && !sl.up ? CGFloat(1 + 0.06 * sin(t * 40)) : 1
        case "snowHare":
            n.position = CGPoint(x: b.center.x, y: b.minY)
            s.xScale = a.facing >= 0 ? 1 : -1; s.texture = NorthArt.hare(frame: abs(a.vel.y) > 50 ? 1 : 0)
        case "auroraBridge":
            let br = a as! AuroraBridge, g = br.glow(clock)
            n.position = CGPoint(x: b.minX + b.w / 2, y: br.home.maxY)
            let w = br.rect(clock, ride: nil)?.w ?? 0
            s.alpha = CGFloat(g); s.xScale = CGFloat(max(0.01, w / br.home.w)); s.position.x = -CGFloat(br.home.w) / 2 * (1 - s.xScale)
            n.childNode(withName: "ghost")?.alpha = g > 0 ? 0 : CGFloat(0.4 + 0.2 * sin(t * 3))
        case "toyPress":
            let p = a as! ToyPress
            n.position = CGPoint(x: b.center.x + (p.warning(p.age) ? CGFloat(sin(t * 60) * 3) : 0), y: b.minY)
        case "lever":
            n.position = CGPoint(x: b.center.x, y: b.minY - 2)
            if (a as! Bell).rung && s.userData == nil { s.texture = NorthArt.lever(pulled: true); s.userData = ["rung": true] }
        case "gust":
            let gst = a as! Gust
            n.position = CGPoint(x: b.minX, y: b.minY)
            (n.childNode(withName: "wind") as? SKEmitterNode)?.particleBirthRate = gst.blowing(clock) ? CGFloat(b.h) / 64 * 10 : (gst.warning(clock) ? 3 : 0)
        case "paperRoll":
            n.position = CGPoint(x: b.center.x, y: b.center.y); s.zRotation -= CGFloat(a.vel.x / 28 / 60)
        case "ribbon":
            let r = a as! Ride
            n.isHidden = r.rect(clock, ride: r.rideTime) == nil
            n.position = CGPoint(x: b.center.x, y: b.minY - 8)
            n.childNode(withName: "track")?.position = CGPoint(x: CGFloat(r.home.center.x - b.center.x), y: CGFloat(r.home.minY - b.minY))
        case "gloomCloud": n.position = CGPoint(x: b.center.x, y: b.center.y); s.xScale = CGFloat(1 + 0.04 * sin(t * 3))
        case "icicleStorm":
            let st = a as! IcicleStorm, h = CGFloat(b.h)
            n.position = CGPoint(x: b.center.x, y: b.minY)
            (n.childNode(withName: "dust") as? SKEmitterNode)?.particleBirthRate = st.warning(st.age) ? 14 : 0
            let share = cycleShare(st.age, a.props, period: 4)
            for i in 0..<3 {
                guard let ice = n.childNode(withName: "ice\(i)") else { continue }
                if st.falling(st.age) { let k = CGFloat((share - 0.5) / 0.25); ice.isHidden = false; ice.position.y = h - 40 - (h + 40) * min(1, k * 1.1 + CGFloat(i) * 0.08) }
                else if st.warning(st.age) { ice.isHidden = false; ice.position.y = h - 40 + CGFloat(sin(t * 50 + Double(i)) * 3) }
                else { ice.isHidden = true }
            }
        case "gloomSanta":
            let g = a as! GloomSanta
            n.position = CGPoint(x: b.center.x, y: b.minY); s.xScale = CGFloat(a.facing >= 0 ? -1 : 1)
            var free = false; if case .freed = g.phase { free = true }; if case .done = g.phase { free = true }
            if s.userData?["free"] as? Bool != free { s.texture = StoryArt.santa(gloomy: !free).texture; s.userData = ["free": free] }
            switch g.phase {
            case .tell(.stamp, let r): s.yScale = CGFloat(0.86 + 0.14 * r / 0.85); s.colorBlendFactor = 0.3; s.color = TreeArt.gloomGlow
            case .tell(.toss, _): s.yScale = 1; s.zRotation = CGFloat(sin(t * 30) * 0.04); s.colorBlendFactor = 0
            case .resting: s.yScale = CGFloat(1 + 0.03 * sin(t * 3)); s.zRotation = CGFloat(sin(t * 4) * 0.06); s.colorBlendFactor = 0.25; s.color = .white
            case .freed: s.yScale = CGFloat(1 + 0.06 * abs(sin(t * 8))); s.zRotation = 0; s.colorBlendFactor = 0
            default: s.yScale = 1; s.zRotation = 0; s.colorBlendFactor = 0
            }
        case "gloomPresent":
            let gp = a as! GloomPresent
            n.position = CGPoint(x: b.center.x, y: b.center.y); s.zRotation = CGFloat(-t * (gp.returned ? 14 : 5))
            if s.userData?["back"] as? Bool != gp.returned { s.texture = NorthArt.gloomPresent(returned: gp.returned); s.userData = ["back": gp.returned] }
        case "shockwave": n.position = CGPoint(x: b.center.x, y: b.minY); s.yScale = CGFloat(1 + 0.15 * sin(t * 20))
        case "crumble":
            var x = b.center.x
            switch (a as! CrumbleStep).phase {
            case .whole: s.alpha = 1
            case .shaking: s.alpha = 1; x += sin(t * 70) * 3
            case .gone(let r): s.alpha = r < 0.4 ? CGFloat(1 - r / 0.4) * 0.6 : 0
            }
            n.position = CGPoint(x: x, y: b.maxY + 2)
        default:
            n.position = CGPoint(x: b.center.x, y: b.minY)
            if a.isEnemy {
                s.xScale = CGFloat(a.facing >= 0 ? 1 : -1) * abs(s.xScale)
                let frame = Int(t * 6) % 2
                switch a.kind {
                case "grumpyGift": s.texture = EnemyArt.grumpyGift(frame: frame)
                case "hollyHedgehog": s.texture = EnemyArt.hollyHedgehog(frame: frame)
                case "penguin": s.texture = EnemyArt.penguin(frame: frame)
                case "toySoldier": s.texture = NorthArt.soldier(frame: frame)
                case "tapeBug": s.texture = NorthArt.tapeBug(frame: Int(t * 10) % 2)
                case "jingleBat": s.texture = EnemyArt.jingleBat(frame: Int(t * 10) % 2)
                default: break
                }
            }
        }
    }
}

/// Draws a rope: tinsel for climbing ropes, a string of lights for swinging garlands.
final class RopeNode: SKNode {
    let line = SKShapeNode()
    var bulbs: [SKShapeNode] = []
    let kind: Rope.Kind

    init(rope: Rope) {
        kind = rope.kind
        super.init()
        line.lineWidth = rope.kind == .climb ? 7 : 4
        line.strokeColor = rope.kind == .climb ? Palette.gold : Palette.holly
        line.lineCap = .round
        addChild(line)
        let anchor = SKShapeNode(circleOfRadius: 8)
        anchor.fillColor = Palette.navy; anchor.strokeColor = Palette.outline; anchor.lineWidth = 3
        anchor.position = CGPoint(x: rope.anchor.x, y: rope.anchor.y)
        addChild(anchor)
        if rope.kind == .swing {
            let count = max(3, Int(rope.length / 40))
            for i in 0..<count {
                let b = SKShapeNode(circleOfRadius: 6)
                b.fillColor = [Palette.candyRed, Palette.gold, Palette.ice, Palette.holly][i % 4]
                b.strokeColor = Palette.outline; b.lineWidth = 2
                b.glowWidth = 4
                addChild(b); bulbs.append(b)
            }
        }
        zPosition = 5
    }
    required init?(coder: NSCoder) { fatalError() }

    func sync(_ rope: Rope, t: Double) {
        let a = CGPoint(x: rope.anchor.x, y: rope.anchor.y)
        let tip: CGPoint
        if rope.kind == .swing { let p = rope.pendulum.tip(anchor: rope.anchor); tip = CGPoint(x: p.x, y: p.y) }
        else { tip = CGPoint(x: a.x, y: a.y - rope.length) }
        let path = CGMutablePath()
        path.move(to: a)
        if rope.kind == .climb {
            var y = a.y
            var flip: CGFloat = 1
            while y > tip.y { y -= 12; path.addLine(to: CGPoint(x: a.x + 3 * flip, y: max(y, tip.y))); flip = -flip }
        } else { path.addLine(to: tip) }
        line.path = path
        for (i, b) in bulbs.enumerated() {
            let f = CGFloat(i + 1) / CGFloat(bulbs.count)
            b.position = CGPoint(x: a.x + (tip.x - a.x) * f, y: a.y + (tip.y - a.y) * f)
            b.alpha = 0.7 + 0.3 * CGFloat(sin(t * 4 + Double(i)))
        }
    }
}
