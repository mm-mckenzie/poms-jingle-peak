import Foundation

/// World 3: the Jingle Boots, the creatures and gadgets of the road north, the plane, and Santa.
func runNorthTests() {
    func field(_ w: Int = 30, _ h: Int = 14, _ change: (inout TileMap) -> Void = { _ in }) -> TileMap {
        let rows = [String](repeating: String(repeating: ".", count: w), count: h - 1) + [String(repeating: "#", count: w)]
        var m = try! TileMap(ascii: rows.joined(separator: "\n")); change(&m); return m
    }
    func down() -> InputState { var i = InputState(); i.moveY = -1; i.altRollHeld = true; return i }

    // MARK: Jingle Boots
    test("testGiftThreeIsJingleBoots") { expect(PowerKind(gift: 3) == .jingleBoots && PowerKind(gift: 2) == .stickyMittens) }
    test("testStompFallsFastAndBreaksIce") {
        var map = field { m in m.set(5, 3, .frozen); m.set(5, 2, .frozen) }; var ropes: [Rope] = []; var p = InputState()
        var pom = Pom(at: Vec2(x: 5.5 * 64, y: 8 * 64)); pom.power = .jingleBoots
        run(&pom, &map, 3, held(), prev: &p, ropes: &ropes)
        let ev = run(&pom, &map, 2, down(), prev: &p, ropes: &ropes)
        expect(ev.contains(.stomped) == false && pom.body.vel.y <= -Tuning.stompVel + 1, "dives at once (\(pom.body.vel.y))")
        var all: [PomEvent] = []
        for _ in 0..<sec(1.5) { all += run(&pom, &map, 1, held(), prev: &p, ropes: &ropes) }
        expect(map.tile(5, 3) == .empty && map.tile(5, 2) == .empty, "both frozen blocks smashed")
        expect(all.filter { $0 == .stomped }.count >= 1 && pom.body.onGround && pom.body.box.minY == 64, "lands on the real ground")
    }
    test("testNoStompWithoutBoots") {
        var map = field { m in m.set(5, 3, .frozen) }; var ropes: [Rope] = []; var p = InputState()
        var pom = Pom(at: Vec2(x: 5.5 * 64, y: 8 * 64))
        run(&pom, &map, 3, held(), prev: &p, ropes: &ropes); run(&pom, &map, 2, down(), prev: &p, ropes: &ropes)
        expect(pom.body.vel.y > -Tuning.stompVel + 100, "just falls")
        run(&pom, &map, sec(1.5), held(), prev: &p, ropes: &ropes)
        expect(map.tile(5, 3) == .frozen && pom.body.box.minY == 4 * 64, "the ice holds")
    }
    test("testStompOnEnemyBouncesHigher") {
        var pom = Pom(at: .zero); pom.power = .jingleBoots; pom.stomping = true
        pom.bounce(holdingJump: false); expect(pom.body.vel.y >= Tuning.stompBounceVel && !pom.stomping)
        var plain = Pom(at: .zero); plain.bounce(holdingJump: false); expect(plain.body.vel.y < Tuning.stompBounceVel)
    }
    test("testFrozenBlockIsSolidAndReadable") { expect(Tile(rawValue: "F") == .frozen && Tile.frozen.isSolid) }

    // MARK: World 3 creatures and gadgets
    let T = Tuning.tile
    let sea = [String](repeating: String(repeating: ".", count: 60), count: 20)
        + [String](repeating: String(repeating: "#", count: 10) + String(repeating: ".", count: 40) + String(repeating: "#", count: 10), count: 5)
    func world(_ actors: String, rows: [String] = longFloor) -> LevelSession {
        LevelSession(def: makeDef(rows, basicJSON(extra: #","actors":["# + actors + "]")))
    }
    func actor<A: Actor>(_ s: LevelSession, _ t: A.Type) -> A { s.actors.compactMap { $0 as? A }.first! }

    test("testIceFloeSinksAndRises") {
        let s = world(#"{"type":"iceFloe","at":[20,5],"props":{"w":3}}"#, rows: sea); var p = InputState()
        let f = actor(s, IceFloe.self); let top = f.box.maxY
        s.pom = Pom(at: Vec2(x: 21 * T, y: 5 * T + 4)); sessRun(s, 12, held(), prev: &p)
        expect(s.pom.body.onGround, "stands on it")
        sessRun(s, sec(1.5), held(), prev: &p)
        expectClose(top - f.box.maxY, 64, tol: 4, "a whole tile lower after 1.6 s")
        sessRun(s, sec(0.3), held(), prev: &p)
        expect(!s.pom.body.onGround || !s.pom.isAlive, "then it's gone under")
        s.pom = Pom(at: Vec2(x: 3 * T, y: 5 * T)); sessRun(s, sec(2.5), held(), prev: &p)
        expectClose(f.box.maxY, top, tol: 0.5, "and back up again")
    }
    test("testSealOnlyBitesWhenUp") {
        let s = world(#"{"type":"seal","at":[10,1],"props":{"period":3}}"#); let seal = actor(s, Seal.self); var p = InputState()
        s.pom = Pom(at: Vec2(x: 14 * T, y: T)); sessRun(s, 2, held(), prev: &p)
        expect(seal.up && seal.harmful && seal.stompable, "starts up")
        sessRun(s, sec(1.6), held(), prev: &p); expect(!seal.up && !seal.harmful, "ducks under")
        s.pom = Pom(at: Vec2(x: 10.5 * T, y: T)); sessRun(s, sec(0.3), held(), prev: &p)
        expect(s.pom.hearts == Tuning.maxHearts, "safe to walk over the hole while he's down")
    }
    test("testGustPushesInBursts") {
        let s = world(#"{"type":"gust","at":[5,1],"props":{"w":40,"h":6,"push":-300,"period":4}}"#); var p = InputState()
        let g = actor(s, Gust.self)
        expect(g.blowing(0.5) && !g.blowing(2.5) && g.warning(3.3) && !g.warning(2.0))
        s.pom = Pom(at: Vec2(x: 20 * T, y: T)); sessRun(s, sec(2.0), held(), prev: &p)
        expect(s.pom.body.box.center.x < 20 * T - 5 * T, "blown back (\(s.pom.body.box.center.x / T))")
        let x = s.pom.body.box.center.x; sessRun(s, sec(1.5), held(), prev: &p)
        expectClose(s.pom.body.box.center.x, x, tol: 4, "still air in between")
    }
    test("testSnowHareLeapsAtPom") {
        let s = world(#"{"type":"snowHare","at":[20,1]}"#); let h = actor(s, SnowHare.self); var p = InputState()
        s.pom = Pom(at: Vec2(x: 14 * T, y: T)); var high = 0.0
        for _ in 0..<sec(1) { sessRun(s, 1, held(), prev: &p); high = max(high, h.box.minY) }
        expect(high > 1.8 * T && h.box.center.x < 20 * T, "leapt up and toward him")
        expect(h.stompable && h.isEnemy)
    }
    test("testAuroraBridgesTakeTurns") {
        let a = AuroraBridge(kind: "auroraBridge", at: .zero, props: ["w": 4, "color": 0, "period": 6])
        let b = AuroraBridge(kind: "auroraBridge", at: .zero, props: ["w": 4, "color": 1, "period": 6])
        expect(a.rect(1.0, ride: nil) != nil && b.rect(1.0, ride: nil) == nil, "only the lit colour is there")
        expect(a.rect(2.3, ride: nil) != nil && b.rect(2.3, ride: nil) != nil, "a moment of overlap to step across")
        expect(a.rect(3.5, ride: nil) == nil && b.rect(3.5, ride: nil) != nil)
        let growing = b.rect(2.05, ride: nil)!; expect(growing.w < 4 * T && growing.w > 0, "a new bridge draws itself across")
    }
    test("testToyPressCrushesOnlyWhenDown") {
        let s = world(#"{"type":"toyPress","at":[10,1],"props":{"period":3}}"#); let press = actor(s, ToyPress.self); var p = InputState()
        expect(press.warning(1.4) && !press.warning(0.5), "it shakes before it falls")
        expect(press.headBottom(0.5) > 3 * T && press.headBottom(1.8) <= T + 1, "up, then all the way down")
        s.pom = Pom(at: Vec2(x: 10.5 * T, y: T)); sessRun(s, sec(1.2), held(), prev: &p)
        expect(s.pom.hearts == Tuning.maxHearts, "safe underneath while it's up")
        sessRun(s, sec(0.6), held(), prev: &p); expect(s.pom.hearts < Tuning.maxHearts, "but not when it comes down")
    }
    test("testLeverOpensGate") {
        let s = world(#"{"type":"lever","at":[8,1],"props":{"id":1}},{"type":"gate","at":[14,1],"props":{"id":1,"h":4}}"#); var p = InputState()
        sessRun(s, 2, held(), prev: &p); expect(s.map.tile(14, 2).isSolid, "shut")
        s.pom = Pom(at: Vec2(x: 7 * T, y: T)); let ev = sessRun(s, sec(1), held(x: 1, whip: true), prev: &p)
        expect(ev.contains(.gateOpened) && !s.map.tile(14, 2).isSolid, "open")
    }
    test("testToySoldierMarchesAndCanBeStomped") {
        let s = world(#"{"type":"toySoldier","at":[20,1]}"#); let t = actor(s, ToySoldier.self); var p = InputState()
        s.pom = Pom(at: Vec2(x: 30 * T, y: T)); sessRun(s, sec(1), held(), prev: &p)
        expect(abs(t.box.center.x - 20.5 * T) > 40, "marches")
        s.pom = Pom(at: Vec2(x: t.box.center.x, y: 4 * T)); sessRun(s, sec(0.6), held(), prev: &p)
        expect(!t.alive && s.pom.hearts == Tuning.maxHearts)
    }
    test("testRibbonCarriesPomDownhillFast") {
        let s = world(#"{"type":"ribbon","at":[12,6],"props":{"w":2,"dx":20,"dy":-4,"speed":12}}"#); var p = InputState()
        s.pom = Pom(at: Vec2(x: 13 * T, y: 6 * T + 4)); sessRun(s, sec(2), held(), prev: &p)
        expect(s.pom.body.box.center.x > 28 * T, "zipped along (\(s.pom.body.box.center.x / T))")
    }
    test("testPaperRollsRollOutAndCanBeWhipped") {
        let s = world(#"{"type":"paperRolls","at":[40,1],"props":{"period":3,"dir":-1}}"#); var p = InputState()
        s.pom = Pom(at: Vec2(x: 26 * T, y: T)); sessRun(s, sec(1.5), held(), prev: &p)
        let rolls = s.actors.compactMap { $0 as? PaperRoll }.filter(\.alive)
        expect(rolls.count == 1 && rolls[0].box.center.x < 38 * T, "one rolled out toward him")
        expect(!rolls[0].stompable && rolls[0].harmful)
        s.pom = Pom(at: Vec2(x: rolls[0].box.center.x + 70, y: T)); s.pom.facing = -1; sessRun(s, 8, held(whip: true), prev: &p)
        expect(!rolls[0].alive, "whipped away")
    }
    test("testTapeBugIsAnEnemy") {
        let s = world(#"{"type":"tapeBug","at":[20,1]}"#); let b = actor(s, TapeBug.self); var p = InputState()
        s.pom = Pom(at: Vec2(x: 40 * T, y: T)); sessRun(s, sec(1), held(), prev: &p)
        expect(b.isEnemy && abs(b.box.center.x - 20.5 * T) > 40)
    }

    // MARK: Flight North
    let sky = [String](repeating: String(repeating: ".", count: 160), count: 11) + [String(repeating: "#", count: 160)]
    func flight(_ extra: String = "", rows: [String]? = nil) -> LevelSession {
        LevelSession(def: makeDef(rows ?? sky, #"{"id":"t","name":"T","theme":"flight","music":"flight","plane":true,"scroll":360,"start":[3,6],"goal":[150,6]"# + extra + "}"))
    }
    test("testScreenScrollsBySelf") {
        let s = flight(); var p = InputState(); let v0 = s.view!
        sessRun(s, sec(2), held(), prev: &p)
        expectClose(s.view! - v0, 720, tol: 4); expect(s.pom.plane != nil && s.pom.body.box.center.x > 3 * T + 600, "the plane keeps up by itself")
        expectClose(s.pom.body.box.minY, 6 * T, tol: 1, "and holds its height")
    }
    test("testPlaneStaysOnScreen") {
        let s = flight(); var p = InputState()
        sessRun(s, sec(3), held(x: -1), prev: &p); expect(s.pom.body.box.minX >= s.view! - 0.5, "can't fall behind")
        sessRun(s, sec(4), held(x: 1), prev: &p); expect(s.pom.body.box.maxX <= s.view! + Tuning.planeView + 0.5, "or run ahead")
        sessRun(s, sec(3), held(y: 1), prev: &p); expect(s.pom.body.box.maxY <= s.map.pixelHeight + 0.5 && s.pom.isAlive)
        sessRun(s, sec(3), held(y: -1), prev: &p); expect(s.pom.hearts < Tuning.maxHearts, "flying into the snow is a bump")
    }
    test("testHoopIsACheckpoint") {
        let s = flight(#","checkpoints":[[20,3]]"#); var p = InputState()
        let ev = sessRun(s, sec(4), held(y: 1), prev: &p)
        expect(ev.contains(.checkpoint(0)), "through the hoop at any height")
    }
    test("testFlightRespawnsAtHoopWithScrollReset") {
        let s = flight(#","checkpoints":[[20,6]]"#); var p = InputState()
        sessRun(s, sec(4), held(), prev: &p); s.pom.kill(); sessRun(s, sec(1), held(), prev: &p)
        expect(s.pom.isAlive && s.pom.plane != nil, "flying again")
        expect(s.pom.body.box.center.x < 24 * T && s.view! < 20 * T, "from the hoop, with the screen wound back")
    }
    test("testSqueezedOffScreenLosesTheRun") {
        var rows = sky; for r in 0..<11 { var a = Array(rows[r]); a[30] = "#"; rows[r] = String(a) }
        let s = flight(rows: rows); var p = InputState(); var died = false
        for _ in 0..<sec(9) { if sessRun(s, 1, held(), prev: &p).contains(.pom(.died)) { died = true } }
        expect(died, "a wall with no way round ends the try")
    }
    test("testIcicleStormWarnsFirst") {
        let i = IcicleStorm(kind: "icicleStorm", at: Vec2(x: 10 * T, y: 0), props: ["period": 4, "rows": 11])
        expect(i.warning(1.6) && !i.falling(1.6) && i.falling(2.5) && !i.warning(0.5) && !i.falling(0.5))
        expect(i.box.h >= 10 * T, "the whole column")
    }
    test("testGloomCloudIsHarmful") {
        let c = GloomCloud(kind: "gloomCloud", at: Vec2(x: 10 * T, y: 3 * T), props: ["dy": 2])
        expect(c.harmful && !c.stompable)
    }

    test("testPathfinderFliesThePlane") {
        var rows = sky
        for r in 0..<11 { var a = Array(rows[r]); if r < 7 { a[40] = "#" }; if r > 8 { a[70] = "#" }; rows[r] = String(a) }   // a low gap, then a high one
        let ok = Pathfinder.check(makeDef(rows, #"{"id":"t","name":"T","theme":"flight","music":"flight","plane":true,"scroll":360,"start":[3,6],"goal":[100,6]}"#))
        expect(ok.complete, "flies under the first wall and over the second (\(ok.legs.map { $0.furthest / T }))")
        var shut = rows; for r in 0..<11 { var a = Array(shut[r]); a[55] = "#"; shut[r] = String(a) }
        let no = Pathfinder.check(makeDef(shut, #"{"id":"t","name":"T","theme":"flight","music":"flight","plane":true,"scroll":360,"start":[3,6],"goal":[100,6]}"#))
        expect(!no.complete, "a solid wall can't be flown through")
    }

    // MARK: Santa
    let hall = ["#" + String(repeating: ".", count: 18) + "#"] + [String](repeating: "#" + String(repeating: ".", count: 18) + "#", count: 10) + [String(repeating: "#", count: 20)]
    func santaFight() -> (LevelSession, GloomSanta) {
        let s = LevelSession(def: makeDef(hall, #"{"id":"t","name":"T","theme":"santa","music":"santa","boss":true,"start":[4,1],"goal":[10,1],"actors":[{"type":"gloomSanta","at":[16,1]}]}"#))
        return (s, actor(s, GloomSanta.self))
    }
    test("testWhippedPresentHitsSanta") {
        let (s, santa) = santaFight(); var p = InputState()
        let g = GloomPresent(kind: "gloomPresent", at: Vec2(x: 5.6 * T, y: 1 * T + 20), props: [:]); g.santa = santa; s.spawn(g)
        s.pom = Pom(at: Vec2(x: 4.5 * T, y: T)); s.pom.facing = 1
        sessRun(s, 6, held(whip: true), prev: &p); expect(g.returned, "sent back")
        sessRun(s, sec(2), held(), prev: &p); expect(santa.hits == 1 && !g.alive, "and it hit him (hits \(santa.hits))")
        expect(s.pom.hearts == Tuning.maxHearts)
    }
    test("testUnwhippedPresentHurts") {
        let (s, santa) = santaFight(); var p = InputState()
        let g = GloomPresent(kind: "gloomPresent", at: Vec2(x: 4.5 * T, y: 3 * T), props: [:]); g.santa = santa; s.spawn(g)
        s.pom = Pom(at: Vec2(x: 4.5 * T, y: T)); sessRun(s, sec(1), held(), prev: &p)
        expect(s.pom.hearts < Tuning.maxHearts && santa.hits == 0)
    }
    test("testShockwaveWarnsThenTravels") {
        let (s, santa) = santaFight(); var p = InputState(); var told = -1.0, waved = -1.0
        s.pom = Pom(at: Vec2(x: 3 * T, y: T)); s.invincible = true
        for _ in 0..<sec(12) {
            sessRun(s, 1, held(), prev: &p)
            if case .tell(.stamp, _) = santa.phase, told < 0 { told = s.time }
            if waved < 0, s.actors.contains(where: { $0.alive && $0 is Shockwave }) { waved = s.time }
        }
        expect(told > 0 && waved - told >= 0.75, "the stamp is shown first (\(told), \(waved))")
        let w = s.actors.compactMap { $0 as? Shockwave }.first!; let x = w.spawnBox.center.x
        expect(w.box.maxY < 2 * T && (!w.alive || w.box.center.x < x), "and rolls along the floor toward Pom")
    }
    test("testThreeRoundsThenFreed") {
        let (s, santa) = santaFight(); var p = InputState(); var ev: [SessionEvent] = []
        for i in 1...9 { santa.hit(world: s); expect(santa.round == (i == 9 ? 3 : i / 3)) }
        expect(santa.isBeaten && santa.freed)
        ev += sessRun(s, sec(5), held(), prev: &p)
        expect(s.completed && ev.contains(.levelComplete))
        expect(GloomSanta.maxHits == 9)
    }
    test("testFallingKeepsEarlierRounds") {
        let (s, santa) = santaFight(); var p = InputState()
        for _ in 0..<4 { santa.hit(world: s) }
        s.pom.kill(); sessRun(s, sec(1.2), held(), prev: &p)
        expect(santa.hits == 3 && santa.round == 1, "back to the start of round 2 (hits \(santa.hits))")
    }
    test("testSantaGetsQuicker") {
        let (s, santa) = santaFight()
        let a = santa.speed; for _ in 0..<6 { santa.hit(world: s) }; expect(santa.speed > a * 1.25)
    }
    test("testSantaBeatableByAPerson") {
        let (s, santa) = santaFight()
        let (won, deaths) = santaBot(s)
        expect(won != nil && s.completed, "freed (hits \(santa.hits), deaths \(deaths))")
        expect((won ?? 999) < 110 && (won ?? 0) > 25, "takes a while but not forever: \(won ?? -1)"); expect(deaths <= 2, "deaths \(deaths)")
        if _filter != nil { print("  Santa freed at \(won ?? -1)s, deaths \(deaths)") }
    }
}

/// Plays Santa like a person: stands about six tiles in, jumps the shockwaves as they come, whips the presents.
func santaBot(_ s: LevelSession) -> (won: Double?, deaths: Int) {
    var prev = InputState(), won: Double?, deaths = 0, cool = 0.0, jump = 0.0; let T = Tuning.tile
    for _ in 0..<Int(150 / Tuning.step) where !s.completed {
        var inp = InputState(); let b = s.pom.body.box, x = b.center.x
        inp.moveX = abs(x - 6 * T) < 20 ? 0 : (x < 6 * T ? 1 : -1)
        if s.pom.body.onGround, s.actors.contains(where: { $0.alive && $0 is Shockwave && $0.box.center.x > x && $0.box.center.x - x < 150 }) { jump = 0.35 }
        if cool <= 0, s.actors.contains(where: { $0.alive && ($0 as? GloomPresent)?.returned == false && ($0.box.center - b.center).length < 105 }) {
            s.pom.facing = 1; inp.whipHeld = true; cool = 0.35
        }
        cool -= Tuning.step; if jump > 0 { inp.jumpHeld = true; jump -= Tuning.step }
        let e = inp.withEdges(previous: prev); prev = inp; s.step(e, dt: Tuning.step)
        for ev in s.events { if case .bossDefeated = ev { won = s.time }; if case .pom(.died) = ev { deaths += 1 } }
    }
    return (won, deaths)
}
