let bossArena = [String](repeating: "....................", count: 11) + ["####################"]

func runBossTests() {
    test("testBossCycleSpawnsIcicles") {
        let w = StubWorld(bossArena, pomAt: Vec2(x: 640, y: 64))
        let d = ActorRegistry.make(kind: "oldDrift", at: [10, 8], props: nil)! as! OldDrift
        d.hits = 2                                              // phase 3 opens with icicles
        for _ in 0..<sec(2.2) { d.update(dt: Tuning.step, world: w) }
        expect(w.spawned.filter { $0.kind == "fallingIcicle" }.count == 3, "spawned \(w.spawned.map(\.kind))")
    }
    test("testWhippedSnowballHitsBoss") {
        let w = StubWorld(bossArena, pomAt: Vec2(x: 200, y: 64))
        let d = ActorRegistry.make(kind: "oldDrift", at: [10, 8], props: nil)! as! OldDrift
        let sb = GiantSnowball(kind: "giantSnowball", at: Vec2(x: 300, y: 64), props: [:]); sb.owner = d
        sb.whipped(world: w)
        for _ in 0..<sec(3) where d.hits == 0 { sb.update(dt: Tuning.step, world: w); if sb.box.intersects(d.box) { sb.pomTouched(world: w, stomp: false) } }
        expect(d.hits == 1); expect(w.events.contains(.bossHit(1))); expect(!sb.alive)
    }
    test("testSnowballHurtsPom") {
        let w = StubWorld(bossArena, pomAt: Vec2(x: 300, y: 64))
        let sb = GiantSnowball(kind: "giantSnowball", at: Vec2(x: 300, y: 64), props: [:])
        Interactions.resolve(world: w, actors: [sb], prevPomBottom: 64)
        expect(w.pom.hearts == 2)
    }
    test("testBossSpeedsUp") {
        func firstSnowballTime(hits: Int) -> Double {
            let w = StubWorld(bossArena, pomAt: Vec2(x: 640, y: 64))
            let d = ActorRegistry.make(kind: "oldDrift", at: [10, 8], props: nil)! as! OldDrift
            d.hits = hits
            var t = 0.0
            while !w.spawned.contains(where: { $0.kind == "giantSnowball" }) && t < 20 { d.update(dt: Tuning.step, world: w); t += Tuning.step }
            return t
        }
        let (a, b) = (OldDrift(kind: "oldDrift", at: .zero, props: [:]), OldDrift(kind: "oldDrift", at: .zero, props: [:])); b.hits = 4
        expect(b.speedMul > a.speedMul); expect(firstSnowballTime(hits: 0) < 3)
    }
    test("testFiveHitsDefeats") {
        let w = StubWorld(bossArena, pomAt: Vec2(x: 640, y: 64))
        let d = ActorRegistry.make(kind: "oldDrift", at: [10, 8], props: nil)! as! OldDrift
        for i in 0..<5 { expect(!w.events.contains(.bossDefeated), "not beaten after \(i)"); d.hit(world: w); for _ in 0..<sec(1.0) { d.update(dt: Tuning.step, world: w) } }
        expect(w.events.contains(.bossDefeated))
        for _ in 0..<sec(2) { d.update(dt: Tuning.step, world: w) }
        expect(w.events.contains(.levelComplete))
    }
    test("testPomDeathRestartsTheCurrentPhase") {
        let json = #"{"id":"b","name":"B","theme":"treetop","music":"boss","snow":1.4,"start":[3,1],"goal":[3,1],"actors":[{"type":"oldDrift","at":[10,8]}],"boss":true}"#
        let s = LevelSession(def: makeDef(bossArena, json)); var p = InputState()
        let d = s.actors.first { $0.kind == "oldDrift" } as! OldDrift
        d.hits = 2
        s.pom.kill(); sessRun(s, sec(1), held(), prev: &p)
        expect(d.hits == 2 && s.pom.isAlive, "keeps the damage already done")
        expect(!s.actors.contains { $0.kind == "giantSnowball" || $0.kind == "fallingIcicle" })
    }
    test("testSnowballsAlwaysRollInFromFarAway") {
        for hits in 0..<OldDrift.maxHits { for x in stride(from: 60.0, to: 1260, by: 100) {
            let w = StubWorld(bossArena, pomAt: Vec2(x: x, y: 64))
            let d = ActorRegistry.make(kind: "oldDrift", at: [10, 8], props: nil)! as! OldDrift
            d.hits = hits
            for _ in 0..<sec(9) { d.update(dt: Tuning.step, world: w) }
            for b in w.spawned where b.kind == "giantSnowball" {
                let gap = abs(b.box.center.x - x)
                expect(gap > 450, "phase \(hits + 1), Pom at \(Int(x)): snowball appears \(Int(gap)) px away")
                expect(b.vel.x * (x - b.box.center.x) > 0, "rolls toward him")
            }
        } }
    }
    test("testBellyFlopShowsWhereItLandsInTimeToRun") {
        let w = StubWorld(bossArena, pomAt: Vec2(x: 640, y: 64))
        let d = ActorRegistry.make(kind: "oldDrift", at: [10, 8], props: nil)! as! OldDrift; d.hits = 4
        while d.phase != .swooping && w.events.isEmpty { d.update(dt: Tuning.step, world: w); if case .tell(.swoop, let t) = d.phase, t < OldDrift.lockTime { break } }
        let spot = d.target.x; expectClose(spot, 640, tol: 1); expect(d.hint == .dodgeFlop)
        w.pom = Pom(at: Vec2(x: 1000, y: 64))                  // he runs once the spot is set
        for _ in 0..<sec(2) where !d.isDizzy { d.update(dt: Tuning.step, world: w) }
        d.update(dt: Tuning.step, world: w)
        expectClose(d.box.center.x, spot, tol: 1, "lands where it said"); expect(d.hint == .bonk)
    }
}
