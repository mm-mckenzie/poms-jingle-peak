import Foundation

/// World 2: climbing levels, the mittens, the tree's own toys and creatures, and the crooked star.
func runTreeTests() {
    func tower(_ w: Int = 12, _ h: Int = 60, _ change: (inout TileMap) -> Void = { _ in }) -> TileMap {
        let rows = [String](repeating: String(repeating: ".", count: w), count: h - 1) + [String(repeating: "#", count: w)]
        var m = try! TileMap(ascii: rows.joined(separator: "\n")); change(&m); return m
    }
    func climb(_ extra: String = "", _ map: TileMap) -> LevelDefinition {
        let json = #"{"id":"t","name":"T","theme":"boughs","music":"boughs","climb":true,"start":[3,1],"goal":[3,50]"# + extra + "}"
        return LevelDefinition(data: try! JSONDecoder().decode(LevelData.self, from: Data(json.utf8)), map: map)
    }
    func pom(_ map: TileMap, at: Vec2, _ power: PowerKind? = nil) -> Pom { var p = Pom(at: at); p.power = power; return p }

    test("testClimbProgressGoesByHeight") {
        let s = LevelSession(def: climb(#","checkpoints":[[8,10],[2,20]]"#, tower()))
        s.reachCheckpoint(1, at: LevelSession.tileToPx([2, 20])); s.reachCheckpoint(0, at: LevelSession.tileToPx([8, 10]))
        expect(s.lastCheckpoint.y == 20 * 64, "a lower checkpoint never takes over")
    }
    test("testClimbLongFallReturnsToCheckpoint") {
        let s = LevelSession(def: climb("", tower())); var p = InputState()
        s.reachCheckpoint(0, at: LevelSession.tileToPx([3, 30])); s.pom = Pom(at: LevelSession.tileToPx([3, 29]))
        for _ in 0..<sec(2) where s.pom.isAlive { sessRun(s, 1, held(), prev: &p) }
        expect(!s.pom.isAlive && s.pom.body.box.minY > 15 * 64, "stopped well above the ground")
        sessRun(s, sec(1), held(), prev: &p)
        expect(s.pom.isAlive && s.pom.hearts == 3)
        let low = LevelSession(def: climb("", tower())); sessRun(low, sec(1), held(), prev: &p); expect(low.pom.isAlive, "nothing happens at the bottom")
    }
    test("testClimbPowerSectionGoesByHeight") {
        let s = LevelSession(def: climb(#","actors":[{"type":"powerupGift","at":[5,1],"props":{"power":2,"reach":4}}],"sections":[{"power":"stickyMittens","start":[3,1],"endX":6,"endY":12}]"#, tower())); var p = InputState()
        sessRun(s, 5, held(), prev: &p)
        expect(s.pom.power == .stickyMittens, "the wide gift catches him")
        s.pom.body.box.x = 9 * 64; sessRun(s, 5, held(), prev: &p); expect(s.pom.power == .stickyMittens, "walking about keeps it")
        s.pom.body.box.y = 12 * 64 + 1; sessRun(s, 1, held(), prev: &p); expect(s.pom.power == nil, "gone at the top")
        expect(s.lastCheckpoint == LevelSession.tileToPx([6, 12]), "and he's safe there")
    }
    test("testMittensClingAndSpring") {
        var map = tower { m in for r in 1..<40 { m.set(8, r, .solid) } }; var ropes: [Rope] = []
        let x = 8 * 64 - 22.0 - 1
        var a = pom(map, at: Vec2(x: x, y: 1500), .stickyMittens), b = pom(map, at: Vec2(x: x, y: 1500)); let right = held(x: 1)
        for _ in 0..<sec(1) { _ = a.step(right, dt: Tuning.step, map: &map, ropes: &ropes, windLift: 0); _ = b.step(right, dt: Tuning.step, map: &map, ropes: &ropes, windLift: 0) }
        expect(a.clinging == 1 && a.body.box.minY > 1400, "holds on (\(a.body.box.minY))"); expect(b.clinging == 0 && b.body.box.minY < 800, "bare hands slip")
        let y = a.body.box.minY; var j = held(x: 1); j.jumpHeld = true; j.jumpPressed = true
        let ev = a.step(j, dt: Tuning.step, map: &map, ropes: &ropes, windLift: 0); j.jumpPressed = false
        expect(ev.contains(.wallJumped) && a.body.vel.x < -300 && a.body.vel.y > 1000)
        for _ in 0..<sec(0.6) { _ = a.step(j, dt: Tuning.step, map: &map, ropes: &ropes, windLift: 0) }
        expect(a.body.box.minY > y + 64 && a.clinging == 1, "back on the same wall, higher up (\(a.body.box.minY - y))")
    }
    test("testBaubleSwingsAndCarriesPom") {
        let s = LevelSession(def: climb(#","actors":[{"type":"bauble","at":[5,6],"props":{"w":3,"len":6,"swing":2,"period":4}}]"#, tower())); var p = InputState()
        let b = s.platforms[0] as! Bauble, r0 = b.rect(0, ride: nil)!, r1 = b.rect(1, ride: nil)!
        expectClose(r0.maxY, 6 * 64, tol: 0.01); expectClose(r1.minX - r0.minX, 128, tol: 0.5); expect(r1.maxY > r0.maxY, "rises as it swings out")
        s.pom = Pom(at: Vec2(x: 6.5 * 64, y: 6 * 64 + 4)); sessRun(s, sec(3), held(), prev: &p)
        expect(s.pom.platform == 0 && abs(s.pom.body.box.minY - b.rect(s.time, ride: nil)!.maxY) < 1, "he rides it")
    }
    test("testCandleLiftsOnlyWhileItBurns") {
        let c = Candle(kind: "candle", at: Vec2(x: 320, y: 64), props: ["w": 2, "h": 8, "period": 4]), box = AABB(x: 330, y: 200, w: 44, h: 96)
        expect(c.lift(for: box, clock: 0.5) > Tuning.gravity && c.lift(for: box, clock: 3) == 0)
        expect(c.glow(2.2) < 1 || c.glow(2.25) < 1 || c.glow(2.15) < 1, "flickers first"); expect(Candle(kind: "candle", at: .zero, props: [:]).glow(99) == 1)
    }
    let open = [String](repeating: String(repeating: ".", count: 20), count: 20) + [String(repeating: "#", count: 20)]
    test("testSquirrelDropsConesOnlyOnWhoeverIsBelow") {
        let w = StubWorld(open, pomAt: Vec2(x: 320, y: 64)), q = Squirrel(kind: "squirrel", at: Vec2(x: 330, y: 512), props: [:])
        for _ in 0..<sec(0.5) { q.update(dt: Tuning.step, world: w) }; expect(q.aiming != nil && w.spawned.isEmpty, "shows it first")
        for _ in 0..<sec(0.2) { q.update(dt: Tuning.step, world: w) }; expect(w.spawned.map(\.kind) == ["pinecone"])
        let far = StubWorld(open, pomAt: Vec2(x: 900, y: 64)), q2 = Squirrel(kind: "squirrel", at: Vec2(x: 330, y: 512), props: [:])
        for _ in 0..<sec(2) { q2.update(dt: Tuning.step, world: far) }; expect(far.spawned.isEmpty)
        let cone = w.spawned[0]; w.pom = Pom(at: Vec2(x: 1000, y: 64)); for _ in 0..<sec(3) where cone.alive { cone.update(dt: Tuning.step, world: w) }; expect(!cone.alive, "breaks on the ground")
    }
    test("testTangleStingsOnlyWhileLit") {
        let w = StubWorld(open, pomAt: Vec2(x: 320, y: 64)), t = Tangle(kind: "tangle", at: Vec2(x: 320, y: 64), props: [:])
        expect(t.lit); t.pomTouched(world: w, stomp: true); expect(w.pom.hearts == 2 && t.alive)
        t.age = Tangle.period * 0.7; w.pom = Pom(at: Vec2(x: 320, y: 100)); t.pomTouched(world: w, stomp: true); expect(!t.alive && w.pom.hearts == 3)
    }
    /// Starting again from any lantern must hand back whatever that part of the climb needs, and be safe for a moment.
    for id in (1...6).map({ "w2-\($0)" }) + ["w0-6"] {
        test("testLanternsAreSafeStarts_\(id)") {
            let def = try LevelLoader.load(id: id, dir: URL(fileURLWithPath: "Resources"))
            for (i, c) in def.data.checkpoints.enumerated() {
                let s = LevelSession(def: def); var p = InputState(); s.begin(atCheckpoint: i)
                sessRun(s, sec(0.5), held(), prev: &p)
                expect(abs(s.pom.body.box.minY - c[1] * 64) < 2, "\(id) lantern \(i): he doesn't stay put")
                expect(s.pom.power == def.data.power(at: c[1] + 0.01), "\(id) lantern \(i) at row \(c[1]): has \(String(describing: s.pom.power))")
                sessRun(s, sec(1.5), held(), prev: &p)
                expect(s.pom.isAlive && s.pom.hearts >= 2, "\(id) lantern \(i): hurt while standing still")
            }
        }
    }
    for id in (1...6).map({ "w2-\($0)" }) + ["w0-6"] {
        test("testDyingPastALanternKeepsThePower_\(id)") {
            let def = try LevelLoader.load(id: id, dir: URL(fileURLWithPath: "Resources"))
            for c in def.data.checkpoints {
                guard let i = def.data.section(at: c[1]), let k = def.data.power(at: c[1]) else { continue }
                let s = LevelSession(def: def); var p = InputState(); s.invincible = true
                let start = def.data.sections[i].start
                s.pom.body.box.x = start[0] * 64; s.pom.body.box.y = start[1] * 64
                s.grantPower(k)                                        // the gift, the way a player gets it
                s.reachCheckpoint(0, at: LevelSession.tileToPx(c))
                s.pom.kill(fell: true); sessRun(s, sec(LevelSession.respawnDelay + 0.2), held(), prev: &p)
                expect(s.pom.isAlive && s.pom.power == k, "\(id) row \(c[1]): came back with \(String(describing: s.pom.power)), wanted \(k)")
                expect(abs(s.pom.body.box.minY - c[1] * 64) < 2, "\(id) row \(c[1]): came back somewhere else")
            }
        }
    }
    // The boss
    let arena = [String](repeating: "....................", count: 11) + ["####################"]
    func star() -> CrookedStar { ActorRegistry.make(kind: "crookedStar", at: [9.5, 8.4], props: nil)! as! CrookedStar }
    test("testLightingEveryBulbHealsAPoint") {
        let w = StubWorld(arena, pomAt: Vec2(x: 640, y: 64)), s = star(); s.update(dt: Tuning.step, world: w)
        expect(s.bulbs.count == 2 && s.left == 2)
        s.bulbs[0].pomTouched(world: w, stomp: false); s.update(dt: Tuning.step, world: w); expect(s.hits == 0 && s.left == 1)
        s.bulbs[1].whipped(world: w); s.update(dt: Tuning.step, world: w); expect(s.hits == 1 && w.events.contains(.bossHit(1)))
        for _ in 0..<sec(2) { s.update(dt: Tuning.step, world: w) }; expect(s.bulbs.count == 3, "the next set")
    }
    test("testFivePointsHealTheStar") {
        let w = StubWorld(arena, pomAt: Vec2(x: 640, y: 64)), s = star()
        for i in 0..<5 { expect(!w.events.contains(.bossDefeated), "not after \(i)"); for _ in 0..<sec(1.5) { s.update(dt: Tuning.step, world: w) }; for b in s.bulbs { b.whipped(world: w) }; s.update(dt: Tuning.step, world: w) }
        expect(s.isBeaten && w.events.contains(.bossDefeated)); for _ in 0..<sec(4) { s.update(dt: Tuning.step, world: w) }; expect(w.events.contains(.levelComplete))
    }
    test("testBeamShowsWhereInTimeToRun") {
        let w = StubWorld(arena, pomAt: Vec2(x: 640, y: 64)), s = star(); s.hits = 1
        while true { s.update(dt: Tuning.step, world: w); if case .tell(.beam, let t) = s.phase, t < CrookedStar.lockTime { break } }
        let spot = s.aims[0]; w.pom = Pom(at: Vec2(x: 900, y: 64)); for _ in 0..<sec(0.5) { s.update(dt: Tuning.step, world: w) }
        let b = w.spawned.first { $0.kind == "gloomBeam" }!; expectClose(spot, 640, tol: 1); expectClose(b.box.center.x, spot, tol: 1)
        expect(CrookedStar.lockTime * Tuning.runMax > b.box.w / 2 + Tuning.pomSize.w / 2 + 60, "time to step out of it")
    }
    test("testFallingRestartsOnlyThisSet") {
        let json = #"{"id":"b","name":"B","theme":"crooked","music":"crooked","start":[3,1],"goal":[3,1],"actors":[{"type":"crookedStar","at":[9.5,8.4]}],"boss":true}"#
        let s = LevelSession(def: makeDef(arena, json)); var p = InputState(); let d = s.actors.first { $0 is CrookedStar } as! CrookedStar
        d.hits = 2; sessRun(s, 5, held(), prev: &p); d.bulbs[0].light(s); s.pom.kill(); sessRun(s, sec(1.2), held(), prev: &p)
        expect(d.hits == 2 && d.left == 3 && s.actors.filter { $0 is StarBulb }.count == 3, "bulbs \(d.left)")
    }
}
