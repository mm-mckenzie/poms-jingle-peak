let bossArena = [String](repeating: "....................", count: 11) + ["####################"]

func runBossTests() {
    test("testBossCycleSpawnsIcicles") {
        let w = StubWorld(bossArena, pomAt: Vec2(x: 640, y: 64))
        let d = ActorRegistry.make(kind: "oldDrift", at: [10, 8], props: nil)! as! OldDrift
        d.hits = 1; d.step = 1                                  // second attack of phase 2
        for _ in 0..<sec(2.5) { d.update(dt: Tuning.step, world: w) }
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
        expect(firstSnowballTime(hits: 2) < firstSnowballTime(hits: 0) * 0.9)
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
}
