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
            expect(def.map.height >= 14 && def.map.height <= 40, "\(id): height \(def.map.height)")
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
