import Foundation

/// Santa's quest: every golden ornament in the story worlds, then the rewards.
func runQuestTests() {
    let dir = URL(fileURLWithPath: "Resources"), m = try! LevelLoader.manifest(dir: dir)
    let story = m.worlds.filter { !$0.isTutorial }.flatMap(\.levels)
    func everything(_ s: SaveStore) { for l in story { s.recordClear(level: l.id, ornaments: [0, 1, 2], peppermints: 1) } }

    test("testTallyCountsStoryWorldsOnly") {
        let s = SaveStore(dir: tempDir())
        s.recordClear(level: "w1-1", ornaments: [0, 2], peppermints: 5)
        s.recordClear(level: "w0-1", ornaments: [0, 1, 2], peppermints: 5)     // school doesn't count
        let t = s.ornamentTally(m)
        expect(t.total == 66 && t.have == 2, "\(t.have)/\(t.total)")
        expect(t.missing.first { $0.id == "w1-1" }?.count == 1 && t.missing.first { $0.id == "w1-2" }?.count == 3 && !t.missing.contains { $0.id.hasPrefix("w0") })
        expect(t.missing.reduce(0) { $0 + $1.count } == 64)
    }
    test("testHandOverNeedsEveryOrnament") {
        let s = SaveStore(dir: tempDir()); everything(s)
        s.data.levels["w3-5"]!.ornaments = [0, 1]
        expect(!s.handOver(m) && !s.data.rewardsUnlocked, "one short")
        s.recordClear(level: "w3-5", ornaments: [2], peppermints: 1)
        expect(s.handOver(m) && s.data.rewardsUnlocked)
    }
    test("testRewardsStayUnlocked") {
        let d = tempDir(), s = SaveStore(dir: d); everything(s); s.data.questGiven = true
        expect(s.handOver(m))
        let again = SaveStore(dir: d)
        expect(again.data.rewardsUnlocked && again.data.questGiven)
    }
    test("testOldSaveLoads") {
        let d = tempDir()
        let old = #"{"version":1,"levels":{"w1-1":{"cleared":true,"ornaments":[0,1],"bestPeppermints":80}},"settings":{"music":0.5,"sfx":0.9,"fullscreen":false,"autoUpdate":true},"greetedVersion":"1.2.2","announcedLessons":["w0-1"],"arrivals":["w2"]}"#
        try old.write(to: d.appendingPathComponent("save.json"), atomically: true, encoding: .utf8)
        let s = SaveStore(dir: d)
        expect(s.data.levels["w1-1"]?.ornaments == [0, 1] && s.data.arrivals == ["w2"] && s.data.settings.music == 0.5)
        expect(!s.data.questGiven && !s.data.rewardsUnlocked && !s.data.creditsSeen)
    }
    test("testFinaleAfterSantaFirstTime") {
        let s = SaveStore(dir: tempDir())
        expect(s.finale(m) == [.quest], "\(s.finale(m))")
        s.data.questGiven = true
        expect(s.finale(m).isEmpty, "the quest is only given once")
    }
    test("testQuestWithEverythingHandsOverAtOnce") {
        let s = SaveStore(dir: tempDir()); everything(s)
        expect(s.finale(m) == [.quest, .handOver], "\(s.finale(m))")
        s.data.questGiven = true; _ = s.handOver(m)
        expect(s.finale(m).isEmpty)
    }
    test("testFinaleOwedAfterQuittingBeforeTheCredits") {
        let s = SaveStore(dir: tempDir())
        expect(!s.finaleOwed(m), "nothing before Santa is beaten")
        s.recordClear(level: "w3-8", ornaments: [], peppermints: 0)
        expect(s.finaleOwed(m), "Santa beaten but the game was quit before the quest")
        s.data.questGiven = true; expect(!s.finaleOwed(m), "once given, never again")
        let r = SaveStore(dir: tempDir()); r.recordClear(level: "w3-8", ornaments: [], peppermints: 0); r.data.rewardsUnlocked = true
        expect(!r.finaleOwed(m))
    }
}
