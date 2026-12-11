import Foundation

/// Checks the shipped levels in Resources against the design rules.
func runContentTests() {
    ActorRegistry.registerDefaults()
    let dir = URL(fileURLWithPath: "Resources")

    test("testAllManifestLevelsLoad") {
        let manifest = try LevelLoader.manifest(dir: dir)
        expect(!manifest.levelOrder.isEmpty, "manifest lists levels")
        for id in manifest.levelOrder {
            let def = try LevelLoader.load(id: id, dir: dir)
            let d = def.data
            for a in d.actors { expect(ActorRegistry.registeredKinds.contains(a.type), "\(id): unknown actor \(a.type)") }
            for s in d.sections {
                let want: Double = s.power == .rocketSled ? 1 : 0
                let gift = d.actors.contains { a in
                    a.type == "powerupGift" && (a.props?["power"] ?? 0) == want && a.at[0] >= s.start[0] - 2 && a.at[0] < s.endX
                }
                expect(gift, "\(id): section at \(s.start) has no matching powerupGift")
            }
            let endX = d.boss ? Double(def.map.width) : d.goal[0]
            let xs = ([d.start[0]] + d.checkpoints.map { $0[0] } + [endX]).sorted()
            for (a, b) in zip(xs, xs.dropFirst()) { expect(b - a <= 60, "\(id): checkpoint gap \(a)→\(b) > 60 columns") }
            let orn = d.actors.filter { $0.type == "goldenOrnament" }.compactMap { $0.props?["index"] }.sorted()
            expect(orn == [0, 1, 2], "\(id): ornaments indexed 0,1,2 (got \(orn))")
            expect(def.map.height >= (d.boss ? 12 : 14) && def.map.height <= 40, "\(id): height \(def.map.height)")
        }
    }

    for id in ["w1-1", "w1-2", "w1-3", "w1-4"] {
        test("testW\(id.dropFirst())Reachable") {
            let manifest = try LevelLoader.manifest(dir: dir)
            guard manifest.levelOrder.contains(id) else { return }  // authored in a later task
            let def = try LevelLoader.load(id: id, dir: dir)
            let r = Reachability.check(def)
            if !def.data.boss { expect(r.goalReachable, "\(id) goal unreachable") }
            expect(r.unreachableOrnaments.isEmpty, "\(id) ornaments unreachable: \(r.unreachableOrnaments)")
            expect(r.unreachablePeppermintCount * 10 <= r.totalPeppermints, "\(id) too many unreachable peppermints \(r.unreachablePeppermintCount)/\(r.totalPeppermints)")
        }
    }

    /// A simple bot (hold right, jump a tile before any pit or step) must survive the level-2 avalanche chase.
    test("testW1_4LoadsWithBoss") {
        let manifest = try LevelLoader.manifest(dir: dir)
        expect(manifest.levelOrder == ["w1-1", "w1-2", "w1-3", "w1-4"], "all four levels listed in order")
        let def = try LevelLoader.load(id: "w1-4", dir: dir)
        expect(def.data.boss, "w1-4 is a boss level")
        expect(def.data.actors.filter { $0.type == "oldDrift" }.count == 1, "exactly one Old Drift")
        expect(def.data.checkpoints.isEmpty, "no checkpoints: dying restarts the fight")
        expect(def.map.width == 20 && def.map.height == 12, "one-screen arena (got \(def.map.width)x\(def.map.height))")
    }
    /// A simple bot (dodge icicles, whip incoming snowballs) must be able to beat Old Drift in the real arena.
    test("testW1_4BossBeatable") {
        let def = try LevelLoader.load(id: "w1-4", dir: dir)
        let s = LevelSession(def: def)
        var prev = InputState(), defeated = false, hits = 0, deaths = 0, whipCool = 0.0
        let midX = Double(def.map.width) * Tuning.tile / 2
        for _ in 0..<Int(90 / Tuning.step) {
            var inp = InputState()
            let px = s.pom.body.box.center.x
            let icicles = s.actors.filter { $0.alive && $0.kind == "fallingIcicle" }
            let balls = s.actors.compactMap { $0 as? GiantSnowball }.filter { $0.alive && !$0.returning }
            if let ic = icicles.min(by: { abs($0.box.center.x - px) < abs($1.box.center.x - px) }), abs(ic.box.center.x - px) < 90 {
                var dir: Double = ic.box.center.x > px ? -1 : 1
                if px < 2.5 * Tuning.tile { dir = 1 }; if px > Double(def.map.width - 3) * Tuning.tile { dir = -1 }
                inp.moveX = dir
            } else if let b = balls.min(by: { abs($0.box.center.x - px) < abs($1.box.center.x - px) }) {
                let dx = b.box.center.x - px
                if abs(dx) < 300 {
                    if (dx > 0) != (s.pom.facing > 0) { inp.moveX = dx > 0 ? 0.3 : -0.3 }
                    else if abs(dx) - b.box.w / 2 - s.pom.body.box.w / 2 < 50, whipCool <= 0 { inp.whipHeld = true; whipCool = 0.4 }
                }
            } else if abs(px - midX) > Tuning.tile {
                inp.moveX = px < midX ? 0.6 : -0.6
            }
            whipCool -= Tuning.step
            let e = inp.withEdges(previous: prev); prev = inp
            s.step(e, dt: Tuning.step)
            for ev in s.events {
                if case .bossHit = ev { hits += 1 }
                if case .bossDefeated = ev { defeated = true }
                if case .pom(.died) = ev { deaths += 1 }
            }
            if s.completed { break }
        }
        expect(hits >= 3 && defeated, "bot landed \(hits) hits, defeated: \(defeated), deaths: \(deaths)")
        expect(s.completed, "boss level completes after the defeat")
    }

    test("testW1_2SledChaseSurvivable") { try sledBot("w1-2", from: [99, 13]) }
    test("testW1_3SledDashSurvivable") { try sledBot("w1-3", from: [131, 16], activate: true) }

    func sledBot(_ id: String, from: [Double], activate: Bool = false) throws {
        let manifest = try LevelLoader.manifest(dir: dir)
        guard manifest.levelOrder.contains(id) else { return }
        let def = try LevelLoader.load(id: id, dir: dir)
        let s = LevelSession(def: def)
        let startPx = LevelSession.tileToPx(from)
        s.pom = Pom(at: startPx); s.lastCheckpoint = startPx
        if activate { s.grantPower(def.data.sections[0].power) }
        let endX = def.data.sections[0].endX * Tuning.tile
        var prev = InputState(), jumpT = 0.0, died = false, gotSled = false
        for _ in 0..<Int(12 / Tuning.step) {
            var inp = InputState(); inp.moveX = 1
            let col = Int(((s.pom.body.box.maxX) / Tuning.tile).rounded(.down))
            let floorRow = Int((s.pom.body.box.minY / Tuning.tile).rounded()) - 1
            if s.pom.body.onGround {
                for ahead in 1...2 {
                    let c = col + ahead
                    let pit = !s.map.tile(c, floorRow).isSolid && s.map.tile(c, floorRow) != .oneWay
                    let step = s.map.tile(c, floorRow + 1).isSolid && s.map.tile(c, floorRow + 1) != .breakable
                    if pit || step { jumpT = 0.3 }
                }
            }
            if jumpT > 0 { inp.jumpHeld = true; jumpT -= Tuning.step }
            let e = inp.withEdges(previous: prev); prev = inp
            s.step(e, dt: Tuning.step)
            for ev in s.events {
                if case .pom(.died) = ev { died = true }
                if case .powerGained(.rocketSled) = ev { gotSled = true }
            }
            if died || s.pom.body.box.minX > endX { break }
        }
        expect(gotSled, "picked up the Rocket Sled")
        expect(!died, "bot died during the chase at x=\(Int(s.pom.body.box.minX / Tuning.tile))")
        expect(s.pom.body.box.minX > endX, "reached the section end (x=\(Int(s.pom.body.box.minX / Tuning.tile)))")
    }
}
