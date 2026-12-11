/// Minimal ActorWorld for exercising actors without a full session.
final class StubWorld: ActorWorld {
    var map: TileMap
    var pom: Pom
    var jumpHeld = false
    var events: [SessionEvent] = []
    var spawned: [Actor] = []
    var granted: PowerKind? = nil
    init(_ rows: [String], pomAt: Vec2) { map = mapOf(rows); pom = Pom(at: pomAt) }
    func emit(_ e: SessionEvent) { events.append(e) }
    func spawn(_ a: Actor) { spawned.append(a) }
    func grantPower(_ k: PowerKind) { granted = k; pom.power = k }
    func reachCheckpoint(_ index: Int, at: Vec2) { events.append(.checkpoint(index)) }
    func reachGoal() { events.append(.levelComplete) }
}

let arena = ["....................", "....................", "....................", "....................", "####################"]

func stepActors(_ w: StubWorld, _ actors: [Actor], _ frames: Int) {
    var r: [Rope] = []
    for _ in 0..<frames {
        let prevBottom = w.pom.body.box.minY
        _ = w.pom.step(InputState(), dt: Tuning.step, map: &w.map, ropes: &r, windLift: 0)
        for a in actors where a.alive { a.update(dt: Tuning.step, world: w) }
        Interactions.resolve(world: w, actors: actors, prevPomBottom: prevBottom)
    }
}

func runActorTests() {
    ActorRegistry.registerDefaults()
    test("testRegistryUnknownIsNil") {
        expect(ActorRegistry.make(kind: "nope", at: [1, 1], props: nil) == nil)
        let g = ActorRegistry.make(kind: "grumpyGift", at: [2, 1], props: nil)
        expect(g?.kind == "grumpyGift"); expectClose(g!.box.center.x, 160); expectClose(g!.box.minY, 64)
    }
    test("testGiftTurnsAtLedge") {
        let w = StubWorld(["......", "......", "###..."], pomAt: Vec2(x: 2000, y: 64))
        let g = ActorRegistry.make(kind: "grumpyGift", at: [1, 1], props: nil)!
        g.facing = 1
        stepActors(w, [g], 120 * 3)
        expect(g.box.maxX <= 192 + 1, "stayed on platform, maxX \(g.box.maxX)"); expect(g.box.minY >= 63)
    }
    test("testStompGiftBouncesPom") {
        let w = StubWorld(arena, pomAt: Vec2(x: 320, y: 200))
        let g = ActorRegistry.make(kind: "grumpyGift", at: [5, 1], props: nil)!
        var bounced = false
        for _ in 0..<60 { stepActors(w, [g], 1); if w.pom.body.vel.y >= 1000 { bounced = true } }
        expect(!g.alive); expect(bounced); expect(w.pom.hearts == 3)
        expect(w.events.contains(.enemyDefeated("grumpyGift")))
    }
    test("testWalkIntoGiftHurts") {
        let w = StubWorld(arena, pomAt: Vec2(x: 320, y: 64))
        let g = ActorRegistry.make(kind: "grumpyGift", at: [5, 1], props: nil)!
        stepActors(w, [g], 10)
        expect(w.pom.hearts == 2 && g.alive)
    }
    test("testStompHedgehogHurts") {
        let w = StubWorld(arena, pomAt: Vec2(x: 320, y: 200))
        let h = ActorRegistry.make(kind: "hollyHedgehog", at: [5, 1], props: nil)!
        stepActors(w, [h], 60)
        expect(h.alive); expect(w.pom.hearts == 2)
    }
    test("testRollKillsHedgehog") {
        let w = StubWorld(arena, pomAt: Vec2(x: 200, y: 64))
        let h = ActorRegistry.make(kind: "hollyHedgehog", at: [6, 1], props: nil)!
        var r: [Rope] = []
        _ = w.pom.step(InputState(), dt: Tuning.step, map: &w.map, ropes: &r, windLift: 0)
        var i = InputState(); i.rollHeld = true; i.rollPressed = true; i.moveX = 1
        _ = w.pom.step(i, dt: Tuning.step, map: &w.map, ropes: &r, windLift: 0)
        stepActors(w, [h], 40)
        expect(!h.alive); expect(w.pom.hearts == 3)
    }
    test("testWhipKillsGift") {
        let w = StubWorld(arena, pomAt: Vec2(x: 280, y: 64))
        let g = ActorRegistry.make(kind: "grumpyGift", at: [5, 1], props: nil)!
        g.facing = 1
        var r: [Rope] = []
        _ = w.pom.step(InputState(), dt: Tuning.step, map: &w.map, ropes: &r, windLift: 0)
        var i = InputState(); i.whipHeld = true; i.whipPressed = true
        _ = w.pom.step(i, dt: Tuning.step, map: &w.map, ropes: &r, windLift: 0)
        Interactions.resolve(world: w, actors: [g], prevPomBottom: w.pom.body.box.minY)
        expect(!g.alive)
    }
    test("testBlobSplits") {
        let w = StubWorld(arena, pomAt: Vec2(x: 280, y: 64))
        let b = ActorRegistry.make(kind: "fruitcakeBlob", at: [5, 1], props: nil)!
        b.whipped(world: w)
        expect(!b.alive); expect(w.spawned.count == 2 && w.spawned.allSatisfy { $0.kind == "fruitcakeCrumb" })
        w.spawned[0].whipped(world: w)
        expect(!w.spawned[0].alive); expect(w.spawned.count == 2, "crumbs don't split")
    }
    test("testBatJingleBeforeDive") {
        let w = StubWorld(arena, pomAt: Vec2(x: 1200, y: 64))
        let bat = ActorRegistry.make(kind: "jingleBat", at: [5, 4], props: nil)!
        let y0 = bat.box.minY
        var jingleAt = -1, diveAt = -1
        for f in 0..<(120 * 4) {
            stepActors(w, [bat], 1)
            if jingleAt < 0 && w.events.contains(.jingle) { jingleAt = f }
            if diveAt < 0 && bat.box.minY < y0 - 40 { diveAt = f }
        }
        expect(jingleAt >= 0 && diveAt > jingleAt, "jingle \(jingleAt) dive \(diveAt)")
        expect(Double(diveAt - jingleAt) / 120 >= 0.5, "telegraph long enough")
    }
    test("testWindZoneLifts") {
        let z = ActorRegistry.make(kind: "windZone", at: [2, 0], props: ["w": 2, "h": 6])!
        expect(z.lift(for: AABB(x: 150, y: 100, w: 44, h: 96)) == 5200)
        expect(z.lift(for: AABB(x: 600, y: 100, w: 44, h: 96)) == 0)
    }
    test("testAvalancheKills") {
        let w = StubWorld(arena, pomAt: Vec2(x: 300, y: 64))
        let a = ActorRegistry.make(kind: "avalanche", at: [3, 0], props: ["startX": 3, "endX": 19])!
        stepActors(w, [a], 120 * 2)
        expect(w.pom.state == .dead)
    }
    test("testIcicleDropsWhenNear") {
        let w = StubWorld(arena, pomAt: Vec2(x: 330, y: 64))
        let ic = ActorRegistry.make(kind: "fallingIcicle", at: [5, 4], props: nil)!
        let y0 = ic.box.minY
        stepActors(w, [ic], 30)
        expect(ic.box.minY == y0, "shakes before falling")
        stepActors(w, [ic], 60)
        expect(w.pom.hearts == 2 || ic.box.minY < y0, "fell")
        expect(w.pom.hearts == 2, "hit pom standing under it")
    }
    test("pickupsAndGift") {
        let w = StubWorld(arena, pomAt: Vec2(x: 320, y: 64))
        let pm = ActorRegistry.make(kind: "peppermint", at: [5, 1], props: nil)!
        let orn = ActorRegistry.make(kind: "goldenOrnament", at: [5, 1], props: ["index": 2])!
        let gift = ActorRegistry.make(kind: "powerupGift", at: [5, 1], props: ["power": 1])!
        stepActors(w, [pm, orn, gift], 2)
        expect(!pm.alive && !orn.alive); expect(w.events.contains(.collected("peppermint")) && w.events.contains(.ornament(2)))
        expect(w.granted == .rocketSled)
    }
    test("testSignIsHarmlessDecoration") {
        let w = StubWorld(arena, pomAt: Vec2(x: 320, y: 64))
        guard let sign = ActorRegistry.make(kind: "sign", at: [5, 1], props: nil) else { expect(false, "sign registered"); return }
        stepActors(w, [sign], 10)
        expect(w.pom.hearts == 3 && sign.alive && w.events.isEmpty, "touching a sign does nothing")
    }
    test("testDormantAvalancheIsHarmless") {
        // Pom well behind the avalanche's start column, before it has been triggered.
        let w = StubWorld(arena, pomAt: Vec2(x: 320, y: 64))
        let av = ActorRegistry.make(kind: "avalanche", at: [12, 1], props: ["startX": 12, "endX": 30])!
        var all: [Actor] = [av]
        stepActors(w, all, 30)
        expect(w.pom.isAlive && w.pom.hearts == 3, "a dormant avalanche must not kill Pom behind it")
        all = []
        _ = all
    }
}
