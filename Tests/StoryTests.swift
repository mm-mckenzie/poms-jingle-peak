import Foundation

func runStoryTests() {
    test("testWorldsAndBossesOpenWithACutscene") {
        let dir = URL(fileURLWithPath: "Resources"), m = try LevelLoader.manifest(dir: dir)
        var want = Set<String>()
        for w in m.worlds {
            if let first = w.levels.first { want.insert(first.id) }
            for l in w.levels where try LevelLoader.load(id: l.id, dir: dir).data.boss { want.insert(l.id) }
        }
        expect(Set(Story.scenes.keys) == want, "cutscenes for \(Story.scenes.keys.sorted()), wanted \(want.sorted())")
        expect(Set(Story.arrivals.keys) == Set(m.worlds.filter { !$0.isTutorial }.dropFirst().map(\.id)), "every later world needs a cutscene that leads to it")
        for (id, s) in Array(Story.scenes) + Array(Story.arrivals) {
            expect(Set(s.lines.map(\.who)).count >= 2, "\(id): a conversation needs two")
            for l in s.lines { expect(!l.text.isEmpty && l.text.count <= 150, "\(id): doesn't fit the bubble: \(l.text)") }
            expect(s.lines.allSatisfy { $0.who != .drift } || s.lines.first { $0.cue == .driftArrives || $0.cue == .driftVisits }.map { c in s.lines.firstIndex { $0.who == .drift }! >= s.lines.firstIndex { $0.text == c.text }! } ?? false, "\(id): Old Drift speaks before he arrives")
        }
    }
    test("testConfirmFinishesTheLineThenMovesOn") {
        var p = StoryPlayer(Cutscene(theme: "village", music: "map", lines: [.init(.pom, "Hello there"), .init(.nutmeg, "Hi")]))
        p.tick(0.1); expect(p.shown > 0 && p.shown < 11, "types the words out (\(p.shown))")
        p.confirm(); expect(p.index == 0 && p.shown == 11, "first press shows the whole line")
        p.confirm(); expect(p.index == 1 && p.shown == 0 && !p.done, "second press goes to the next line")
        p.tick(5); expect(p.shown == 2 && !p.done, "waits for the player")
        p.confirm(); expect(p.done, "over after the last line")
        p.confirm(); p.tick(1); expect(p.index == 1 && p.done, "stays over")
    }
    test("testSkipEndsTheCutsceneAtOnce") {
        var p = StoryPlayer(Story.scenes["w1-1"]!); p.tick(0.05); p.skip(); expect(p.done)
    }
}
