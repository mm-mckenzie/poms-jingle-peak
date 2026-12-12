import Foundation

// Version 1.1: W/Up hang on ropes, livelier boss, calmer far-away enemies, new level objects, clickable menus.
func runV11Tests() {
    ActorRegistry.registerDefaults()
    let air = Array(repeating: "............", count: 12) + ["############"]

    // ── Ropes ──
    test("testUpHangsWhileHeldAndJumpsOffWhenPressedAgain") {
        var m = mapOf(air); var p = InputState()
        var ropes = [Rope(kind: .swing, anchor: Vec2(x: 380, y: 760), length: 300)]
        var pom = Pom(at: Vec2(x: 380, y: 375)); pom.body.vel.y = -10
        p = altHeld(y: 1, upJump: true)                         // W already held when he catches the swing
        run(&pom, &m, sec(0.5), altHeld(y: 1, upJump: true), prev: &p, ropes: &ropes)
        expect(pom.state == .swinging(rope: 0), "holding W keeps hanging (\(pom.state))")
        run(&pom, &m, 3, held(), prev: &p, ropes: &ropes)
        expect(pom.state == .swinging(rope: 0), "letting go of W keeps hanging")
        let ev = run(&pom, &m, 2, altHeld(x: 1, y: 1, upJump: true), prev: &p, ropes: &ropes)
        expect(ev.contains(.releasedRope) && pom.body.vel.y > 500, "pressing W jumps off (\(pom.state))")
        run(&pom, &m, sec(0.4), altHeld(x: 1, y: 1, upJump: true), prev: &p, ropes: &ropes)
        expect(pom.state == .normal, "and doesn't snap straight back on")
    }
    func climber(_ y: Double) -> (Pom, TileMap, [Rope]) {
        var pom = Pom(at: Vec2(x: 380, y: y)); pom.body.vel.y = -10
        return (pom, mapOf(air), [Rope(kind: .climb, anchor: Vec2(x: 380, y: 760), length: 500)])
    }
    test("testUpPlusDirectionJumpsOffClimbRope") {
        for dir in [-1.0, 1.0] {
            var (pom, m, ropes) = climber(400); var p = InputState()
            run(&pom, &m, 3, held(), prev: &p, ropes: &ropes)
            run(&pom, &m, 10, altHeld(y: 1, upJump: true), prev: &p, ropes: &ropes)
            expect(pom.state == .climbing(rope: 0), "W alone climbs")
            run(&pom, &m, 3, held(x: dir), prev: &p, ropes: &ropes)
            let ev = run(&pom, &m, 2, altHeld(x: dir, y: 1, upJump: true), prev: &p, ropes: &ropes)
            expect(ev.contains(.releasedRope) && pom.body.vel.x * dir > 300 && pom.body.vel.y > 500, "jumps off toward \(dir) (\(pom.state))")
        }
    }
    test("testUpJumpsOffTopOfClimbRope") {
        for dir in [0.0, 1.0] {
            var (pom, m, ropes) = climber(600); var p = InputState()
            run(&pom, &m, 3, held(), prev: &p, ropes: &ropes)
            run(&pom, &m, sec(0.6), altHeld(y: 1, upJump: true), prev: &p, ropes: &ropes)
            expect(pom.state == .climbing(rope: 0), "holding W waits at the top")
            if dir == 0 { run(&pom, &m, 3, held(), prev: &p, ropes: &ropes) }   // tap W again; or keep holding and steer
            let ev = run(&pom, &m, 2, altHeld(x: dir, y: 1, upJump: true), prev: &p, ropes: &ropes)
            expect(ev.contains(.releasedRope), "dir \(dir): \(pom.state)")
        }
    }
    test("testGrabbingFromGroundDoesNotJumpStraightOff") {
        // One slow rendered frame runs several physics steps; the single W press must only grab the rope.
        let json = basicJSON(extra: #","ropes":[{"kind":"climb","at":[5,9],"length":8.5}]"#)
        let s = LevelSession(def: makeDef([String](repeating: String(repeating: ".", count: longFloor[0].count), count: 10) + [longFloor.last!], json))
        s.pom = Pom(at: LevelSession.tileToPx([5, 1])); var p = InputState()
        sessRun(s, 4, held(), prev: &p)
        s.step(altHeld(x: 1, y: 1, upJump: true).withEdges(previous: p), dt: 1.0 / 30)
        expect(s.pom.state == .climbing(rope: 0), "\(s.pom.state)")
    }
    test("testUpReachesForARopeFurtherAway") {
        for reach in [false, true] {
            var m = mapOf(air); var p = InputState()
            var ropes = [Rope(kind: .swing, anchor: Vec2(x: 380, y: 760), length: 300)]
            var pom = Pom(at: Vec2(x: 310, y: 375)); pom.body.vel.y = -10
            run(&pom, &m, 2, altHeld(y: reach ? 1 : 0, upJump: reach), prev: &p, ropes: &ropes)
            expect((pom.state == .swinging(rope: 0)) == reach, "reach \(reach): \(pom.state)")
        }
    }
    test("testUpGrabsClimbRopeFromGround") {
        var m = mapOf(air); var p = InputState()
        var ropes = [Rope(kind: .climb, anchor: Vec2(x: 160, y: 640), length: 500)]
        var pom = Pom(at: Vec2(x: 190, y: 64))
        run(&pom, &m, 4, held(), prev: &p, ropes: &ropes)
        expect(pom.state == .normal, "standing by the rope")
        let ev = run(&pom, &m, 2, altHeld(y: 1, upJump: true), prev: &p, ropes: &ropes)
        expect(pom.state == .climbing(rope: 0) && !ev.contains(.jumped), "grabs instead of jumping (\(pom.state) \(ev) \(pom.body.box))")
    }
    test("testDownLetsGoOfSwing") {
        var m = mapOf(air); var p = InputState()
        var ropes = [Rope(kind: .swing, anchor: Vec2(x: 380, y: 760), length: 300)]
        var pom = Pom(at: Vec2(x: 380, y: 375)); pom.body.vel.y = -10
        run(&pom, &m, 2, held(), prev: &p, ropes: &ropes)
        let ev = run(&pom, &m, 2, altHeld(y: -1, downRoll: true), prev: &p, ropes: &ropes)
        expect(ev.contains(.releasedRope) && pom.state == .normal)
    }

    // ── Long levels: far-away enemies sleep, bats stay near home ──
    test("testFarEnemiesSleep") {
        let json = basicJSON(extra: #","actors":[{"type":"grumpyGift","at":[50,1]},{"type":"grumpyGift","at":[10,1]}]"#)
        let s = LevelSession(def: makeDef(longFloor, json)); var p = InputState()
        let xs = s.actors.filter { $0.kind == "grumpyGift" }.map(\.box.x)
        sessRun(s, sec(0.3), held(), prev: &p)
        let after = s.actors.filter { $0.kind == "grumpyGift" }.map(\.box.x)
        expect(after[0] == xs[0], "far enemy waits"); expect(after[1] != xs[1], "near enemy walks")
    }
    test("testBatStaysNearHome") {
        let w = StubWorld(arena, pomAt: Vec2(x: 5000, y: 64))
        let b = ActorRegistry.make(kind: "jingleBat", at: [5, 4], props: nil)!
        for _ in 0..<sec(40) { b.update(dt: Tuning.step, world: w) }
        expect(abs(b.box.center.x - b.spawnBox.center.x) < 8 * Tuning.tile, "drifted \((b.box.x - b.spawnBox.x) / 64) tiles")
    }

    // ── New level objects ──
    test("testMarshmallowLaunchesHigh") {
        let w = StubWorld(arena, pomAt: Vec2(x: 160, y: 190)); w.jumpHeld = true
        let m = ActorRegistry.make(kind: "marshmallow", at: [2, 1], props: nil)!
        var top = 0.0
        for _ in 0..<sec(1.2) { stepActors(w, [m], 1); top = max(top, w.pom.body.box.minY) }
        expect(top > 64 + 6 * 64, "bounced to \(top / 64) tiles"); expect(w.pom.hearts == 3)
    }
    test("testCocoaHealsOneHeart") {
        let w = StubWorld(arena, pomAt: Vec2(x: 160, y: 64)); w.pom.hearts = 1
        let c = ActorRegistry.make(kind: "cocoa", at: [2, 1], props: nil)!
        stepActors(w, [c], 2)
        expect(w.pom.hearts == 2 && !c.alive)
        let full = StubWorld(arena, pomAt: Vec2(x: 160, y: 64)); c.reset()
        stepActors(full, [c], 2)
        expect(c.alive, "kept for later when hearts are full")
    }
    test("testNutcrackerThrowsCandy") {
        let w = StubWorld(arena, pomAt: Vec2(x: 160, y: 64))
        let n = ActorRegistry.make(kind: "nutcracker", at: [8, 1], props: nil)!
        for _ in 0..<sec(3) { n.update(dt: Tuning.step, world: w) }
        let shots = w.spawned.filter { $0.kind == "candyShot" }
        expect(!shots.isEmpty && shots[0].vel.x < 0, "throws toward Pom")
        let far = StubWorld(arena, pomAt: Vec2(x: 4000, y: 64)); n.reset()
        for _ in 0..<sec(3) { n.update(dt: Tuning.step, world: far) }
        expect(far.spawned.isEmpty, "holds fire when Pom is far away")
        shots[0].box = w.pom.body.box; Interactions.resolve(world: w, actors: [shots[0]], prevPomBottom: 64)
        expect(w.pom.hearts == 2, "candy hurts")
    }
    test("testCrumbleStepFallsAndReturns") {
        let w = StubWorld(arena, pomAt: Vec2(x: 160, y: 4 * 64))
        let c = ActorRegistry.make(kind: "crumble", at: [2, 3], props: nil)!
        c.update(dt: Tuning.step, world: w)
        stepActors(w, [c], 4)
        expect(w.map.tile(2, 3) == .oneWay && w.pom.body.onGround, "holds Pom at first")
        stepActors(w, [c], sec(0.9))
        expect(w.map.tile(2, 3) == .empty && w.pom.body.box.minY < 4 * 64 - 10, "then drops him")
        stepActors(w, [c], sec(3))
        expect(w.map.tile(2, 3) == .oneWay, "and comes back")
    }

    // ── Old Drift ──
    func drift(_ pomX: Double, hits: Int) -> (StubWorld, OldDrift) {
        let w = StubWorld(bossArena, pomAt: Vec2(x: pomX, y: 64))
        let d = ActorRegistry.make(kind: "oldDrift", at: [10, 8], props: nil)! as! OldDrift
        d.hits = hits
        return (w, d)
    }
    test("testBossOpensWithinThreeSeconds") {
        // Every phase gives Pom something to hit quickly: a snowball to return or a dizzy boss.
        for hits in 0..<OldDrift.maxHits {
            let (w, d) = drift(300, hits: hits)
            var t = 0.0
            while t < 10 && !d.isDizzy && !w.spawned.contains(where: { $0.kind == "giantSnowball" }) { d.update(dt: Tuning.step, world: w); t += Tuning.step }
            expect(t < 3.5, "phase \(hits) opening after \(t)s")
        }
    }
    test("testSwoopLeavesBossDizzyAndStompable") {
        let (w, d) = drift(300, hits: 1)
        for _ in 0..<sec(6) where !d.isDizzy { d.update(dt: Tuning.step, world: w) }
        expect(d.isDizzy && d.box.minY < 2 * 64, "landed on the branch (y=\(d.box.minY))")
        expect(!d.harmful, "safe to touch while dizzy")
        d.pomTouched(world: w, stomp: true)
        expect(d.hits == 2 && w.pom.hearts == 3 && w.pom.body.vel.y > 0, "stomp lands a hit and bounces")
        d.pomTouched(world: w, stomp: true)
        expect(d.hits == 2, "one hit per opening")
    }
    test("testSnowballReturnedByStompAndRoll") {
        for roll in [false, true] {
            let (w, d) = drift(300, hits: 0)
            let sb = GiantSnowball(kind: "giantSnowball", at: Vec2(x: 300, y: 64), props: [:]); sb.owner = d
            if roll { sb.rolledInto(world: w) } else { sb.pomTouched(world: w, stomp: true) }
            expect(sb.returning && w.pom.hearts == 3, "roll \(roll)")
        }
    }

    // ── Clickable menus ──
    test("testMenuRowHitTesting") {
        let m = MenuLayout(count: 4, spacing: 60, halfWidth: 200)
        expect(m.row(x: 0, y: 0) == 0); expect(m.row(x: -150, y: -125) == 2); expect(m.row(x: 0, y: -209) == 3)
        expect(m.row(x: 0, y: 31) == nil); expect(m.row(x: 0, y: -211) == nil); expect(m.row(x: 260, y: 0) == nil)
    }
    test("testClearedLevelsStayUnlocked") {
        // 1.1 adds levels in the middle of the world: anything already cleared must stay playable.
        let m = try JSONDecoder().decode(WorldManifest.self, from: Data(#"{"worlds":[{"id":"w","name":"W","levels":[{"id":"a","map":[0,0]},{"id":"new","map":[0,0]},{"id":"b","map":[0,0]}]}]}"#.utf8))
        let s = SaveStore(dir: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        s.data.levels["a"] = SaveData.LevelRecord(); s.data.levels["a"]!.cleared = true
        expect(s.isUnlocked("new", manifest: m) && !s.isUnlocked("b", manifest: m))
        s.data.levels["b"] = SaveData.LevelRecord(); s.data.levels["b"]!.cleared = true
        expect(s.isUnlocked("b", manifest: m), "already cleared → still playable")
    }
}
