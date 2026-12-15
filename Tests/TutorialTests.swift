import Foundation

func runTutorialTests() {
    let dir = URL(fileURLWithPath: "Resources")
    let two = try! JSONDecoder().decode(WorldManifest.self, from: Data(#"{"worlds":[{"id":"w0","name":"School","tutorial":true,"levels":[{"id":"a","map":[0,0]},{"id":"b","map":[0,0]}]},{"id":"w1","name":"One","levels":[{"id":"c","map":[0,0]},{"id":"d","map":[0,0]}]},{"id":"w2","name":"Two","levels":[{"id":"e","map":[0,0]}]}]}"#.utf8))
    func store(_ cleared: String...) -> SaveStore {
        let s = SaveStore(dir: FileManager.default.temporaryDirectory.appendingPathComponent("poms-\(UUID().uuidString)"))
        for id in cleared { var r = SaveData.LevelRecord(); r.cleared = true; s.data.levels[id] = r }
        return s
    }
    test("testTutorialNeverLocksTheRealGame") {
        let s = store()
        expect(s.isUnlocked("a", manifest: two) && s.isUnlocked("b", manifest: two), "every lesson is open from the start")
        expect(s.isUnlocked("c", manifest: two) && !s.isUnlocked("d", manifest: two), "the first real level is open from the start")
        expect(s.isOpen(world: 1, manifest: two) && !s.isOpen(world: 2, manifest: two), "world two waits for world one")
        expect(!store("c").isOpen(world: 2, manifest: two)); expect(store("c", "d").isOpen(world: 2, manifest: two), "finishing world one opens world two")
        expect(s.startLevel(world: 0, manifest: two) == 0 && store("a").startLevel(world: 0, manifest: two) == 1 && store("a", "b").startLevel(world: 0, manifest: two) == 1, "the map points at the next lesson, not the last")
        expect(s.startLevel(world: 1, manifest: two) == 0 && store("c").startLevel(world: 1, manifest: two) == 1, "and at the furthest open level elsewhere")
        expect(!s.isOpen(world: 3, manifest: two) && !s.isOpen(world: -1, manifest: two), "no such world")
    }
    test("testMapOpensAtTheRightWorld") {
        expect(store().homeWorld(two) == 0, "somebody new starts at the tutorial")
        expect(store("a").homeWorld(two) == 0); expect(store("a", "b").homeWorld(two) == 1, "school's out")
        expect(store("c").homeWorld(two) == 1, "someone already playing isn't sent back to school")
        expect(store("c", "d").homeWorld(two) == 2); expect(store("c", "d", "e").homeWorld(two) == 2, "nothing after the last world")
    }
    /// Lessons "a" and "b" belong to world one, "t" to world two.
    let tied = try! JSONDecoder().decode(WorldManifest.self, from: Data(#"{"worlds":[{"id":"w0","name":"School","tutorial":true,"levels":[{"id":"a","map":[0,0],"world":"w1"},{"id":"b","map":[0,0],"world":"w1"},{"id":"t","map":[0,0],"world":"w2"}]},{"id":"w1","name":"One","levels":[{"id":"c","map":[0,0]},{"id":"d","map":[0,0]}]},{"id":"w2","name":"Two","levels":[{"id":"e","map":[0,0]}]}]}"#.utf8))
    test("testLessonsOpenWithTheirWorld") {
        let s = store()
        expect(s.isUnlocked("a", manifest: tied) && s.isUnlocked("b", manifest: tied), "world one's lessons are open from the start")
        expect(!s.isUnlocked("t", manifest: tied) && !store("a", "b", "c").isUnlocked("t", manifest: tied), "world two's wait for world two")
        expect(store("c", "d").isUnlocked("t", manifest: tied), "and open with it, school or no school")
        expect(store("t").isUnlocked("t", manifest: tied), "a lesson already passed stays open")
        expect(store("a", "b").startLevel(world: 0, manifest: tied) == 1, "the map never points at a locked lesson")
        expect(store("c", "d").startLevel(world: 0, manifest: tied) == 0 && store("a", "b", "c", "d").startLevel(world: 0, manifest: tied) == 2)
        expect(store("a", "b").homeWorld(tied) == 1, "a locked lesson doesn't hold anyone at school")
    }
    test("testWorldsStayHiddenUntilTheBossIsBeaten") {
        expect(store().visibleWorlds(tied) == [0, 1] && store("a", "b", "c").visibleWorlds(tied) == [0, 1], "no sign of world two yet")
        expect(store("d").visibleWorlds(tied) == [0, 1, 2], "beating the boss reveals it")
        expect(store("e").visibleWorlds(tied) == [0, 1, 2], "someone already playing it keeps it")
    }
    test("testTheWayToANewWorldIsShownOnce") {
        expect(store().arrival(tied) == nil && store("a", "c").arrival(tied) == nil, "nothing until the boss is beaten")
        let s = store("c", "d")
        expect(s.arrival(tied) == 2); s.arrived(at: "w2"); expect(s.arrival(tied) == nil && SaveStore(dir: s.dir).arrival(tied) == nil, "once, even after a restart")
        expect(store("c", "d", "e").arrival(tied) == nil, "not for someone who is already there")
    }
    test("testNewLessonsAreAnnouncedOnce") {
        expect(store().newLessons(tied).isEmpty && store("a", "c").newLessons(tied).isEmpty, "nothing has opened yet")
        let s = store("c", "d")
        expect(s.newLessons(tied) == ["t"], "only what opened along the way, not the lessons that were always there")
        s.announced(lessons: ["t"]); expect(s.newLessons(tied).isEmpty, "once is enough")
        expect(SaveStore(dir: s.dir).newLessons(tied).isEmpty, "even after a restart")
        expect(store("c", "d", "t").newLessons(tied).isEmpty, "no news for someone who has done it")
    }
    test("testLessonsComeOnceAndInOrder") {
        func lesson(_ x: Double) -> Lesson { Lesson(at: [x, 1], title: "\(x)", hint: "", lines: []) }
        var plan = LessonPlan([lesson(5), lesson(20)]), pom = Pom(at: Vec2(x: 3 * 64, y: 64))
        pom.body.onGround = true
        expect(plan.due(pom) == nil && plan.current == nil)
        pom.body.box.x = 6 * 64; pom.body.onGround = false; expect(plan.due(pom) == nil, "not in mid-air")
        pom.body.onGround = true; expect(plan.due(pom)?.title == "5.0"); expect(plan.due(pom) == nil, "only once")
        pom.body.box.x = 2 * 64; expect(plan.due(pom) == nil); expect(plan.current?.title == "5.0", "the hint stays")
        pom.body.box.x = 21 * 64; expect(plan.due(pom)?.title == "20.0")
        var late = LessonPlan([lesson(5), lesson(20)]); expect(late.due(pom)?.title == "20.0" && late.due(pom) == nil, "starting further on skips what's behind")
    }
    test("testClimbingLessonsStartOnTheirOwnBranch") {
        func lesson(_ c: Double, _ r: Double) -> Lesson { Lesson(at: [c, r], title: "\(r)", hint: "", lines: []) }
        var plan = LessonPlan([lesson(5, 1), lesson(5, 12)], climb: true), pom = Pom(at: Vec2(x: 6 * 64, y: 64)); pom.body.onGround = true
        expect(plan.due(pom)?.title == "1.0"); pom.body.box.y = 6 * 64; expect(plan.due(pom) == nil, "not on the way up")
        pom.body.box.y = 12 * 64; pom.body.box.x = 2 * 64; expect(plan.due(pom) == nil, "he has to walk over to Nan")
        pom.body.box.x = 6 * 64; expect(plan.due(pom)?.title == "12.0")
    }
    test("testLessonsNameTheRightButtons") {
        expect(Lesson.fill("Press {jump}, then {whip}", pad: false) == "Press Space, then C"); expect(Lesson.fill("{jump}{roll}", pad: true) == "ⒶⓍ")
        expect(Set(Lesson.pad.keys) == Lesson.words)
    }
    test("testSendingSnowballsBackOpensTheGate") {
        let w = 40, rows = Array(repeating: String(repeating: ".", count: w), count: 10) + [String(repeating: "#", count: w)]
        let def = makeDef(rows, #"{"id":"x","name":"X","theme":"village","music":"village","start":[10,1],"goal":[38,1],"actors":[{"type":"snowLauncher","at":[20,1],"props":{"id":1,"hits":2}},{"type":"gate","at":[24,1],"props":{"id":1,"h":4}}]}"#)
        let s = LevelSession(def: def), cannon = s.actors.first { $0 is SnowLauncher } as! SnowLauncher, gate = s.actors.first { $0 is Gate } as! Gate
        var prev = InputState(), returned = 0
        for _ in 0..<Int(14 / Tuning.step) where !gate.open {
            var i = InputState()
            let ball = s.actors.compactMap { $0 as? GiantSnowball }.first { $0.alive && !$0.returning }
            i.whipHeld = ball.map { $0.box.minX - s.pom.body.box.maxX < 50 } ?? false
            let e = i.withEdges(previous: prev); prev = i
            let before = cannon.hits; s.step(e, dt: Tuning.step); if cannon.hits > before { returned += 1 }
            if returned == 1 { expect(!gate.open, "one isn't enough") }
        }
        expect(returned == 2 && gate.open, "returned \(returned), gate open \(gate.open)"); expect(s.pom.hearts == Tuning.maxHearts)
    }

    /// Every tutorial level can be finished, and every lesson is one the player will meet, understand and be able to read.
    let manifest = try! LevelLoader.manifest(dir: dir), school = manifest.worlds.first { $0.isTutorial }
    test("testEveryLessonBelongsToAWorld") {
        let story = manifest.worlds.filter { !$0.isTutorial }
        for l in school?.levels ?? [] { expect(story.contains { $0.id == l.world }, "\(l.id) belongs to no world") }
        expect(story.allSatisfy { w in school!.levels.contains { $0.world == w.id } }, "every world has a lesson of its own")
        // A lesson for a climbing world is a climb, and the other way round.
        for l in school!.levels { expect((try LevelLoader.load(id: l.id, dir: dir)).data.climb == (l.world == "w2"), "\(l.id) is in the wrong world's class") }
    }
    test("testThereIsATutorialWorld") { expect(manifest.worlds.first?.isTutorial == true && (school?.levels.count ?? 0) >= 3) }
    var taught = Set<String>()
    for id in school?.levels.map(\.id) ?? [] {
        test("testTutorial_\(id)") {
            let def = try LevelLoader.load(id: id, dir: dir), d = def.data
            let r = Reachability.check(def, checkpointsReachable: true), p = Pathfinder.check(def, mints: r.doubtful)
            for l in p.legs where l.seconds == nil { expect(false, "\(id) blocked between columns \(l.from) and \(l.to), furthest \(l.furthest)") }
            expect(p.complete && p.missedMints.isEmpty, "\(id): ornaments \(p.missedOrnaments), open gates \(p.openGates), peppermints \(p.missedMints)")
            expect(d.lessons.count >= 4, "\(id) teaches \(d.lessons.count) things")
            for (i, l) in d.lessons.enumerated() {
                let c = Int(l.at[0]), row = Int(l.at[1])
                for k in c...(c + Int(Lesson.nanAhead) + 1) { expect(def.map.tile(k, row - 1).isSolid && !def.map.tile(k, row).isSolid && !def.map.tile(k, row + 1).isSolid, "\(id) “\(l.title)”: needs level ground at column \(k)") }
                if i > 0 { expect(d.climb ? l.at[1] - d.lessons[i - 1].at[1] >= 10 : l.at[0] - d.lessons[i - 1].at[0] >= 18, "\(id) “\(l.title)” comes too soon after the last") }
                expect(!d.actors.contains { ($0.at[0] - l.at[0]).magnitude < 4 && (!d.climb || ($0.at[1] - l.at[1]).magnitude < 6) && ActorRegistry.make(kind: $0.type, at: $0.at, props: $0.props)!.isEnemy }, "\(id) “\(l.title)”: an enemy is too close")
                expect((2...6).contains(l.lines.count), "\(id) “\(l.title)” has \(l.lines.count) lines")
                expect(!l.hint.isEmpty && l.hint.count <= 62, "\(id) “\(l.title)”: hint is \(l.hint.count) letters")
                for pad in [false, true] {
                    for t in l.lines.map(\.text) + [l.hint, l.title] { expect(!Lesson.fill(t, pad: pad).contains("{"), "unknown button in: \(t)"); expect(t.count <= 150, "too long: \(t)") }
                }
                for t in l.lines { expect(Speaker(rawValue: t.who) != nil, "who is \(t.who)?") }
            }
            for a in d.actors { taught.insert(a.type) }; for r in d.ropes { taught.insert(r.kind) }
            for s in d.sections { taught.insert(s.power.rawValue) }
            for c in 0..<def.map.width { for row in 0..<def.map.height { taught.insert(String(def.map.tile(c, row).rawValue)) } }
            if !d.dark.isEmpty || !d.darkRows.isEmpty { taught.insert("dark") }
        }
    }
    /// Whatever the real levels use has to appear in the tutorial first.
    test("testTutorialCoversEverything") {
        for w in manifest.worlds where !w.isTutorial { for l in w.levels {
            let def = try LevelLoader.load(id: l.id, dir: dir), d = def.data
            var used = Set(d.actors.map(\.type)).union(d.ropes.map(\.kind)).union(d.sections.map(\.power.rawValue))
            for c in 0..<def.map.width { for row in 0..<def.map.height { used.insert(String(def.map.tile(c, row).rawValue)) } }
            if !d.dark.isEmpty || !d.darkRows.isEmpty { used.insert("dark") }
            used.remove("oldDrift"); used.remove("crookedStar"); used.remove("gloomSanta")   // the fight itself stays a surprise
            expect(used.isSubset(of: taught), "\(l.id) uses things nobody has taught: \(used.subtracting(taught).sorted())")
        } }
    }
}
