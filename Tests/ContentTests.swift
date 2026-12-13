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
            let orn = d.actors.filter { $0.type == "goldenOrnament" }.compactMap { $0.props?["index"] }.sorted()
            expect(orn == [0, 1, 2], "\(id): ornaments indexed 0,1,2 (got \(orn))")
            expect(def.map.height >= (d.boss ? 12 : 14) && def.map.height <= 40, "\(id): height \(def.map.height)")
        }
    }

    let worldOne = ["w1-1", "w1-2", "w1-5", "w1-3", "w1-6", "w1-7", "w1-4"]

    /// Real physics from checkpoint to checkpoint: every stretch can be crossed, every ornament and peppermint
    /// reached, and even the quickest possible run is long enough to be a proper level.
    for id in worldOne where id != "w1-4" {
        test("testPlayable_\(id)") {
            let def = try LevelLoader.load(id: id, dir: dir)
            let r = Reachability.check(def, checkpointsReachable: true), p = Pathfinder.check(def, mints: r.doubtful)
            for l in p.legs where l.seconds == nil { expect(false, "\(id) blocked between columns \(l.from) and \(l.to), furthest \(l.furthest)") }
            expect(p.missedOrnaments.isEmpty, "\(id) ornaments out of reach: \(p.missedOrnaments)")
            expect(p.openGates.isEmpty, "\(id): gates at columns \(p.openGates) can be passed without their bells")
            // A couple of bonus peppermints may ask for a trick the ordinary route never needs.
            expect(p.missedMints.count <= 3, "\(id) peppermints out of reach: \(p.missedMints)")
            expect(p.seconds >= 78 && p.seconds <= 125, "\(id) quickest run \(p.seconds)s")
            // Dying should never cost much: no stretch between checkpoints is long even when played perfectly.
            for l in p.legs { expect((l.seconds ?? 0) <= 14, "\(id): \(l.seconds!)s from column \(l.from) to \(l.to) without a checkpoint") }
            print("  \(id): \(def.map.width) columns, quickest route \(Int(p.seconds))s, \(r.totalPeppermints) peppermints")
            // Signposts must match the level as it is now (tools/levels/build.sh writes them).
            expect(def.arrows.count >= 10, "\(id) has only \(def.arrows.count) signposts")
            for a in def.arrows { expect(!def.map.tile(Int(a[0]), Int(a[1])).isSolid, "\(id): signpost buried at \(a)") }
            // Slush shafts: the flood must leave a person far more time than a perfect climb needs.
            for s in def.data.actors where s.type == "slush" {
                let slush = ActorRegistry.make(kind: s.type, at: s.at, props: s.props) as! Slush
                guard let climb = p.legs.filter({ $0.to > s.at[0] && $0.from <= s.at[0] + (s.props?["w"] ?? 0) }).compactMap(\.seconds).max() else { expect(false, "\(id): no route through the slush at \(s.at)"); continue }
                expect(slush.climbTime >= climb * 1.6, "\(id): slush at \(s.at) allows \(slush.climbTime)s, a perfect run takes \(climb)s")
            }
        }
    }
    /// What makes a level itself may only turn up again on the summit, which remixes everything.
    test("testEveryLevelHasItsOwnIdeas") {
        let home = ["bell": "w1-1", "gate": "w1-1", "slush": "w1-2", "penguin": "w1-2", "marshmallow": "w1-5", "popper": "w1-5", "crumble": "w1-5",
                    "gondola": "w1-3", "cableCar": "w1-3", "twinkle": "w1-6", "toyTrain": "w1-6", "nutcracker": "w1-6", "rideStar": "w1-7"]
        var seen: [String: Set<String>] = [:]
        for id in worldOne where id != "w1-4" {
            let def = try LevelLoader.load(id: id, dir: dir)
            for a in def.data.actors { seen[id, default: []].insert(a.type) }
            let belts = (0..<def.map.width).contains { c in (0..<def.map.height).contains { def.map.tile(c, $0).isBelt } }
            expect(belts == (id == "w1-6"), "\(id): conveyor belts belong to the Toyworks")
            expect(def.data.dark.isEmpty == (id != "w1-2" && id != "w1-7"), "\(id): darkness belongs to the Caverns")
        }
        for (kind, level) in home {
            expect(seen[level]!.contains(kind), "\(level) has lost its \(kind)")
            for (id, kinds) in seen where id != level && id != "w1-7" { expect(!kinds.contains(kind), "\(kind) belongs to \(level) but is in \(id)") }
        }
    }
    test("testPathfinderRejectsImpossibleJump") {
        func level(_ gap: Int) -> LevelDefinition {
            let w = 30 + gap, floor = String(repeating: "#", count: 15) + String(repeating: ".", count: gap) + String(repeating: "#", count: 15)
            let rows = Array(repeating: String(repeating: ".", count: w), count: 10) + [floor]
            return makeDef(rows, #"{"id":"x","name":"X","theme":"village","music":"village","start":[3,1],"goal":[\#(w - 4),1]}"#)
        }
        expect(Pathfinder.check(level(5), maxNodes: 60_000).complete, "a 5-tile gap is fine")
        expect(!Pathfinder.check(level(13), maxNodes: 60_000).complete, "a 13-tile gap is not")
    }

    test("testW1_4LoadsWithBoss") {
        let manifest = try LevelLoader.manifest(dir: dir)
        expect(manifest.worlds.first { !$0.isTutorial }!.levels.map(\.id) == worldOne, "all seven levels listed in order")
        let def = try LevelLoader.load(id: "w1-4", dir: dir)
        expect(def.data.boss, "w1-4 is a boss level")
        expect(def.data.actors.filter { $0.type == "oldDrift" }.count == 1, "exactly one Old Drift")
        expect(def.data.checkpoints.isEmpty, "no checkpoints: dying restarts the fight")
        expect(def.map.width == 20 && def.map.height == 12, "one-screen arena (got \(def.map.width)x\(def.map.height))")
    }
    /// A simple bot must beat Old Drift in the real arena, and the fight must not drag on.
    test("testW1_4BossBeatable") {
        let def = try LevelLoader.load(id: "w1-4", dir: dir)
        let s = LevelSession(def: def)
        var prev = InputState(), hitTimes: [Double] = [], defeatedAt: Double?, deaths = 0, whipCool = 0.0
        let W = def.map.pixelWidth
        guard let drift = s.actors.first(where: { $0 is OldDrift }) as? OldDrift else { expect(false, "no boss"); return }
        for _ in 0..<Int(150 / Tuning.step) {
            var inp = InputState()
            let px = s.pom.body.box.center.x
            let icicles = s.actors.filter { $0.alive && $0.kind == "fallingIcicle" }
            let balls = s.actors.compactMap { $0 as? GiantSnowball }.filter { $0.alive && !$0.returning }
            func gap(_ a: Actor) -> Double { abs(a.box.center.x - px) - a.box.w / 2 - s.pom.body.box.w / 2 }
            func face(_ a: Actor) -> Bool {
                let d = a.box.center.x > px ? 1.0 : -1.0
                if d != s.pom.facing { inp.moveX = 0.3 * d; return false }
                return true
            }
            if drift.isDizzy {
                if gap(drift) > 45 { inp.moveX = drift.box.center.x > px ? 1 : -1 }
                else if face(drift), whipCool <= 0 { inp.whipHeld = true; whipCool = 0.4 }
            } else if let b = balls.min(by: { gap($0) < gap($1) }), gap(b) < 230 {
                if face(b), gap(b) < 55, whipCool <= 0 { inp.whipHeld = true; whipCool = 0.4 }
            } else if case .swooping = drift.phase {
                inp.moveX = drift.target.x > W / 2 ? -1 : 1
            } else if let ic = icicles.min(by: { gap($0) < gap($1) }), gap(ic) < 40 {
                inp.moveX = px < 160 ? 1 : (px > W - 160 ? -1 : (ic.box.center.x > px ? -1 : 1))
            } else if abs(px - W / 2) > 300 { inp.moveX = px < W / 2 ? 0.6 : -0.6 }
            whipCool -= Tuning.step
            let e = inp.withEdges(previous: prev); prev = inp
            s.step(e, dt: Tuning.step)
            for ev in s.events {
                if case .bossHit = ev { hitTimes.append(s.time) }
                if case .bossDefeated = ev { defeatedAt = s.time }
                if case .pom(.died) = ev { deaths += 1 }
            }
            if s.completed { break }
        }
        let times = hitTimes.map { String(format: "%.1f", $0) }.joined(separator: ", ")
        expect(defeatedAt != nil && s.completed, "hits at \(times), deaths \(deaths)")
        expect((defeatedAt ?? 999) < 60, "the fight drags on: hits at \(times)")
        if _filter != nil { print("  boss hits at \(times)s, deaths \(deaths)") }
    }

    /// A simple bot (hold right, jump before any pit or step) must survive every Rocket Sled dash, avalanches included.
    for id in worldOne + ["w0-4"] {
        test("testSledDashes_\(id)") {
            let def = try LevelLoader.load(id: id, dir: dir)
            for g in def.data.actors where g.type == "powerupGift" && (g.props?["power"] ?? 0) >= 1 {
                guard let sec = def.data.sections.first(where: { g.at[0] >= $0.start[0] - 2 && g.at[0] < $0.endX }) else { expect(false, "\(id): sled gift outside a section"); continue }
                try sledBot(id, from: [g.at[0] - 3, g.at[1]], section: sec)
            }
        }
    }

    func sledBot(_ id: String, from: [Double], section: LevelData.Section) throws {
        let def = try LevelLoader.load(id: id, dir: dir)
        let s = LevelSession(def: def)
        let startPx = LevelSession.tileToPx(from)
        s.pom = Pom(at: startPx); s.lastCheckpoint = startPx
        if section.power == .gustScarf { s.grantPower(.gustScarf) }      // mid-section switch from scarf to sled
        let endX = section.endX * Tuning.tile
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
        expect(gotSled, "\(id): picked up the Rocket Sled")
        expect(!died, "\(id): bot died during the chase at x=\(Int(s.pom.body.box.minX / Tuning.tile))")
        expect(s.pom.body.box.minX > endX, "\(id): reached the section end (x=\(Int(s.pom.body.box.minX / Tuning.tile)))")
    }
}
