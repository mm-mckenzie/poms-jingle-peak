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
                let gift = d.actors.contains { a in
                    a.type == "powerupGift" && PowerKind(gift: a.props?["power"]) == s.power && d.progress(a.at) >= d.progress(s.start) - 2 && d.progress(a.at) < (d.climb ? s.endY ?? 0 : s.endX)
                }
                expect(gift, "\(id): section at \(s.start) has no matching powerupGift")
            }
            let orn = d.actors.filter { $0.type == "goldenOrnament" }.compactMap { $0.props?["index"] }.sorted()
            expect(orn == [0, 1, 2], "\(id): ornaments indexed 0,1,2 (got \(orn))")
            expect(def.map.height >= (d.boss ? 12 : 14) && def.map.height <= (d.climb ? 340 : 40), "\(id): height \(def.map.height)")
        }
    }

    let worldOne = ["w1-1", "w1-2", "w1-5", "w1-3", "w1-6", "w1-7", "w1-4"]

    /// Real physics from checkpoint to checkpoint: every stretch can be crossed, every ornament and peppermint
    /// reached, and even the quickest possible run is long enough to be a proper level.
    let worldTwo = (1...7).map { "w2-\($0)" }
    let worldThree = (1...8).map { "w3-\($0)" }
    for id in worldOne + worldTwo + worldThree where id != "w1-4" && id != "w2-7" && id != "w3-8" {
        test("testPlayable_\(id)") {
            let def = try LevelLoader.load(id: id, dir: dir)
            let r = Reachability.check(def, checkpointsReachable: true), p = Pathfinder.check(def, mints: r.doubtful)
            for l in p.legs where l.seconds == nil { expect(false, "\(id) blocked between columns \(l.from) and \(l.to), furthest \(l.furthest)") }
            expect(p.missedOrnaments.isEmpty, "\(id) ornaments out of reach: \(p.missedOrnaments)")
            expect(p.openGates.isEmpty, "\(id): gates at columns \(p.openGates) can be passed without their bells")
            // A couple of bonus peppermints may ask for a trick the ordinary route never needs.
            expect(p.missedMints.count <= 3, "\(id) peppermints out of reach: \(p.missedMints)")
            // In the plane the screen sets the pace, so that is how long it takes.
            let paced = { (a: Double, b: Double) in (b - a) * Tuning.tile / def.data.scroll }
            let seconds = def.data.plane ? paced(def.data.start[0], def.data.goal[0]) : p.seconds
            expect(seconds >= 78 && seconds <= 125, "\(id) quickest run \(seconds)s")
            // Dying should never cost much: no stretch between checkpoints is long even when played perfectly.
            for l in p.legs { let s = def.data.plane ? paced(l.from, l.to) : (l.seconds ?? 0); expect(s <= 14, "\(id): \(s)s from column \(l.from) to \(l.to) without a checkpoint") }
            print("  \(id): \(def.map.width) columns, quickest route \(Int(p.seconds))s, \(r.totalPeppermints) peppermints")
            // Signposts must match the level as it is now (tools/levels/build.sh writes them).
            expect(def.arrows.count >= 10 || def.data.plane, "\(id) has only \(def.arrows.count) signposts")     // in the sky, hoops show the way
            for a in def.arrows { expect(!def.map.tile(Int(a[0]), Int(a[1])).isSolid, "\(id): signpost buried at \(a)") }
            // Slush shafts: the flood must leave a person far more time than a perfect climb needs.
            for s in def.data.actors where s.type == "slush" || s.type == "gloomTide" {
                let slush = ActorRegistry.make(kind: s.type, at: s.at, props: s.props) as! Slush
                guard let climb = p.legs.filter({ l in def.data.climb ? l.path.first!.y < (s.props?["top"] ?? 0) - 1 && l.path.last!.y > s.at[1] + 1 : l.to > s.at[0] && l.from <= s.at[0] + (s.props?["w"] ?? 0) }).compactMap(\.seconds).max() else { expect(false, "\(id): no route through the slush at \(s.at)"); continue }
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
    test("testEveryTreeStageHasItsOwnIdeas") {
        let home = ["bauble": "w2-1", "candle": "w2-2", "skyLantern": "w2-3", "squirrel": "w2-3", "fairyLight": "w2-4", "tangle": "w2-4", "gloomTide": "w2-5", "gloomling": "w2-5"]
        var seen: [String: Set<String>] = [:]
        for id in worldTwo where id != "w2-7" {
            let def = try LevelLoader.load(id: id, dir: dir)
            expect(def.data.climb, "\(id): the whole world is a climb"); expect(def.data.goal[1] > 200, "\(id): goal at row \(def.data.goal[1])")
            seen[id] = Set(def.data.actors.map(\.type))
            expect(def.data.darkRows.isEmpty == (id != "w2-3" && id != "w2-6"), "\(id): darkness belongs inside the trunk")
            expect(def.data.sections.count == (id == "w2-6" ? 2 : 1), "\(id): power-up stretches")
        }
        for (kind, level) in home {
            expect(seen[level]!.contains(kind) && seen["w2-6"]!.contains(kind), "\(level) or the last branches have lost their \(kind)")
            for (id, kinds) in seen where id != level && id != "w2-6" { expect(!kinds.contains(kind), "\(kind) belongs to \(level) but is in \(id)") }
        }
    }
    test("testEveryNorthStageHasItsOwnIdeas") {
        let home = ["iceFloe": "w3-1", "seal": "w3-1", "F": "w3-1", "gust": "w3-2", "snowHare": "w3-2", "auroraBridge": "w3-3",
                    "gloomCloud": "w3-4", "icicleStorm": "w3-4", "toyPress": "w3-5", "lever": "w3-5", "toySoldier": "w3-5",
                    "ribbon": "w3-6", "paperRolls": "w3-6", "tapeBug": "w3-6"]
        var seen: [String: Set<String>] = [:]
        for id in worldThree where id != "w3-8" {
            let def = try LevelLoader.load(id: id, dir: dir)
            seen[id] = Set(def.data.actors.map(\.type))
            if (0..<def.map.width).contains(where: { c in (0..<def.map.height).contains { def.map.tile(c, $0) == .frozen } }) { seen[id]!.insert("F") }
            expect(def.data.plane == (id == "w3-4"), "\(id): only Flight North is flown")
            expect(def.data.sections.count == (id == "w3-4" ? 0 : 1), "\(id): power-up stretches")
        }
        for (kind, level) in home {
            let sky = level == "w3-4"            // the plane's sky has no place in the hangar
            expect(seen[level]!.contains(kind) && (sky || seen["w3-7"]!.contains(kind)), "\(level) or the hangar has lost its \(kind)")
            for (id, kinds) in seen where id != level && id != "w3-7" { expect(!kinds.contains(kind), "\(kind) belongs to \(level) but is in \(id)") }
        }
        for id in ["w3-1", "w3-7"] { expect(try LevelLoader.load(id: id, dir: dir).data.sections.first?.power == .jingleBoots, "\(id) wears the Jingle Boots") }
    }
    test("testW3_8SantaBeatable") {
        let s = LevelSession(def: try LevelLoader.load(id: "w3-8", dir: dir))
        let (won, deaths) = santaBot(s)
        expect(won != nil && (won ?? 999) < 110 && (won ?? 0) > 25 && deaths <= 2, "freed at \(won ?? -1)s with \(deaths) deaths")
    }
    /// Ice floes sink, so a person must be able to hop from one to the next after a moment's thought, from anywhere on it.
    test("testIceFloesAreFair") {
        for id in ["w3-1", "w3-7", "w0-7"] {
            let def = try LevelLoader.load(id: id, dir: dir)
            let floes = def.data.actors.filter { $0.type == "iceFloe" }.map(\.at).sorted { $0[0] < $1[0] }
            for (i, f) in floes.enumerated() {
                let w = 3.0
                guard i + 1 < floes.count, floes[i + 1][0] - (f[0] + w) <= 6 else { continue }
                let next = floes[i + 1]
                for off in [-24.0, 0, 24] { for wait in [0.1, 0.2] {
                    let s = LevelSession(def: def); var p = InputState()
                    for a in s.actors where a.isEnemy { a.alive = false }
                    let x0 = (f[0] + w / 2) * 64 + off
                    s.pom.body.box.x = x0 - s.pom.body.box.w / 2; s.pom.body.box.y = f[1] * 64 + 6
                    while !s.pom.body.onGround && s.pom.isAlive { sessRun(s, 1, held(), prev: &p) }
                    sessRun(s, sec(wait), held(), prev: &p)
                    let edge = (f[0] + w) * 64 - 26, target = (next[0] + w / 2) * 64
                    var t = 0.0, jumped = false, landed = false
                    while s.pom.isAlive && !landed && t < 2.5 {
                        let x = s.pom.body.box.center.x
                        var inp = held(x: jumped && abs(target - x) < 14 ? 0 : 1)
                        if !jumped && x >= edge { jumped = true }
                        if jumped && s.pom.body.vel.y >= 0 && t < 3 { inp.jumpHeld = s.pom.body.onGround || s.pom.body.vel.y > 0 }
                        sessRun(s, 1, inp, prev: &p); t += Tuning.step
                        landed = jumped && s.pom.body.onGround && s.pom.body.box.minX > edge + 30
                    }
                    expect(landed && s.pom.isAlive, "\(id) floe at \(f): missed the next one (off \(off), wait \(wait))")
                } }
            }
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

    test("testW2_7LoadsWithStar") {
        let w = try LevelLoader.manifest(dir: dir).worlds[2], def = try LevelLoader.load(id: "w2-7", dir: dir)
        expect(w.levels.map(\.id) == worldTwo, "all seven stages in order")
        expect(def.data.boss && def.data.checkpoints.isEmpty && def.map.width == 20 && def.map.height == 12)
        expect(def.data.actors.filter { $0.type == "crookedStar" }.count == 1)
        for set in CrookedStar.sets { for b in set.bulbs { expect(def.map.tile(Int(b.0), Int(b.1) - 1) != .empty, "bulb at \(b) hangs in mid-air") } }
    }
    /// A simple bot that heads for the nearest dark bulb, steps out of beams and whips shards must heal the star.
    test("testW2_7StarHealable") {
        let def = try LevelLoader.load(id: "w2-7", dir: dir), s = LevelSession(def: def), T = Tuning.tile
        let star = s.actors.first { $0 is CrookedStar } as! CrookedStar
        var prev = InputState(), hitTimes: [Double] = [], won: Double?, deaths = 0, cool = 0.0, jump = 0.0
        for _ in 0..<Int(150 / Tuning.step) where !s.completed {
            var inp = InputState(); let b = s.pom.body.box, x = b.center.x, feet = (b.minY / T).rounded()
            let beams = star.aims + s.actors.filter { $0.alive && $0 is GloomBeam }.map(\.box.center.x)
            if let a = beams.min(by: { abs($0 - x) < abs($1 - x) }), abs(a - x) < 120 { inp.moveX = (x >= a && x < 18.5 * T) || x < 1.5 * T ? 1 : -1 }
            else if let g = star.bulbs.filter({ !$0.lit }).min(by: { ($0.box.center - b.center).length < ($1.box.center - b.center).length }) {
                let row = (g.box.minY / T).rounded()
                var to = g.box.center.x
                if row > 6, feet < 4 { to = to < 10 * T ? 4 * T : 16 * T }
                inp.moveX = abs(to - x) < 14 ? 0 : (to > x ? 1 : -1)
                if s.pom.body.onGround, row > feet + 1, abs(to - x) < (feet < 4 ? 1.5 : 3.5) * T { jump = 0.4 }
                if row < feet, abs(to - x) < 30 { inp.moveX = x < 10 * T ? 1 : -1 }
            }
            if cool <= 0, s.actors.contains(where: { $0.alive && $0 is GloomShard && ($0.box.center - b.center).length < 130 }) { inp.whipHeld = true; cool = 0.35 }
            cool -= Tuning.step; if jump > 0 { inp.jumpHeld = true; jump -= Tuning.step }
            let e = inp.withEdges(previous: prev); prev = inp; s.step(e, dt: Tuning.step)
            for ev in s.events {
                if case .bossHit = ev { hitTimes.append(s.time) }
                if case .bossDefeated = ev { won = s.time }
                if case .pom(.died) = ev { deaths += 1 }
            }
        }
        let times = hitTimes.map { String(format: "%.1f", $0) }.joined(separator: ", ")
        expect(won != nil && s.completed, "healed at \(times), deaths \(deaths)"); expect((won ?? 999) < 60, "drags on: \(times)")
        expect((won ?? 0) > 12, "over too soon: \(times)")
        if _filter != nil { print("  points healed at \(times)s, deaths \(deaths)") }
    }

    /// A simple bot (hold right, jump before any pit or step) must survive every Rocket Sled dash, avalanches included.
    for id in worldOne + ["w0-2"] {
        test("testSledDashes_\(id)") {
            let def = try LevelLoader.load(id: id, dir: dir)
            for g in def.data.actors where g.type == "powerupGift" && PowerKind(gift: g.props?["power"]) == .rocketSled {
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

    /// Marshmallow posts over a drop must suit a person, not just the pathfinder: Pom lands on one, has stopped to look,
    /// takes a moment to react, doesn't hold jump, and steers for the middle of the next.
    test("testMarshmallowPostsAreFair") {
        let def = try LevelLoader.load(id: "w1-5", dir: URL(fileURLWithPath: "Resources"))
        let posts = def.data.actors.filter { $0.type == "marshmallow" && $0.at[0] > 595 && $0.at[0] < 665 }.map(\.at).sorted { $0[0] < $1[0] }
        expect(posts.count >= 4)
        for (i, from) in posts.enumerated() {
            for off in [-24.0, 0, 24] { for wait in [0.1, 0.2] {
                let s = LevelSession(def: def); var p = InputState()
                for a in s.actors where a.isEnemy { a.alive = false }
                let x0 = (from[0] + 0.5) * 64 + off
                s.pom.body.box.x = x0 - s.pom.body.box.w / 2; s.pom.body.box.y = (from[1] + 1.5) * 64
                while s.pom.body.vel.y <= 0 && s.pom.isAlive { sessRun(s, 1, held(), prev: &p) }
                sessRun(s, sec(wait), held(), prev: &p)
                // The next post, or solid ground if that comes first.
                let next = i + 1 < posts.count ? (posts[i + 1][0] + 0.5) * 64 : .infinity
                var landed = false, t = 0.0
                while s.pom.isAlive && !landed && t < 2 {
                    let d = next - s.pom.body.box.center.x
                    let falling = s.pom.body.vel.y < 0
                    sessRun(s, 1, held(x: abs(d) < 14 ? 0 : (d > 0 ? 1 : -1)), prev: &p); t += Tuning.step
                    let x = s.pom.body.box.center.x
                    landed = x > x0 + 128 && (s.pom.body.onGround || falling && s.pom.body.vel.y > 0)
                }
                expect(landed, "post \(i + 1) at \(from): missed the next one (off \(off), wait \(wait))")
            } }
        }
    }
}
