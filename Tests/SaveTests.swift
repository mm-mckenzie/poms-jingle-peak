import Foundation

func tempDir() -> URL {
    let d = FileManager.default.temporaryDirectory.appendingPathComponent("pjp-save-\(UUID().uuidString)")
    try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
    return d
}
let manifest3 = try! JSONDecoder().decode(WorldManifest.self, from: Data(#"{"worlds":[{"id":"w1","name":"Jingle Peak","levels":[{"id":"a","map":[0,0]},{"id":"b","map":[0,0]},{"id":"c","map":[0,0]}]}]}"#.utf8))

func runSaveTests() {
    test("testSaveRoundTrip") {
        let dir = tempDir()
        let s = SaveStore(dir: dir); s.recordClear(level: "a", ornaments: [0, 2], peppermints: 50)
        s.data.settings.music = 0.3; s.save()
        let s2 = SaveStore(dir: dir)
        expect(s2.data == s.data); expect(s2.data.levels["a"]?.cleared == true)
    }
    test("testCorruptSaveRecovers") {
        let dir = tempDir()
        try "{{".write(to: dir.appendingPathComponent("save.json"), atomically: true, encoding: .utf8)
        let s = SaveStore(dir: dir)
        expect(s.data == SaveData()); expect(FileManager.default.fileExists(atPath: dir.appendingPathComponent("save.json.bad").path))
    }
    test("testEmptySaveRecovers") {
        let dir = tempDir()
        try "".write(to: dir.appendingPathComponent("save.json"), atomically: true, encoding: .utf8)
        expect(SaveStore(dir: dir).data == SaveData())
    }
    test("testFutureVersionSaveRecovers") {
        let dir = tempDir()
        try #"{"version":99,"levels":{"a":{"cleared":true}}}"#.write(to: dir.appendingPathComponent("save.json"), atomically: true, encoding: .utf8)
        let s = SaveStore(dir: dir)
        expect(s.data.levels.isEmpty); expect(FileManager.default.fileExists(atPath: dir.appendingPathComponent("save.json.bad").path))
    }
    test("testMissingKeysTolerated") {
        let d = try JSONDecoder().decode(SaveData.self, from: Data(#"{"version":1}"#.utf8))
        expect(d == SaveData())
        let d2 = try JSONDecoder().decode(SaveData.self, from: Data(#"{"version":1,"levels":{"a":{"cleared":true}},"settings":{"music":0.2}}"#.utf8))
        expect(d2.levels["a"]?.ornaments == [] && d2.settings.music == 0.2 && d2.settings.sfx == 0.9)
    }
    test("testUnlockOrder") {
        let s = SaveStore(dir: tempDir())
        expect(s.isUnlocked("a", manifest: manifest3)); expect(!s.isUnlocked("b", manifest: manifest3))
        s.recordClear(level: "a", ornaments: [], peppermints: 0)
        expect(s.isUnlocked("b", manifest: manifest3)); expect(!s.isUnlocked("c", manifest: manifest3))
    }
    test("testRecordClearKeepsBest") {
        let s = SaveStore(dir: tempDir())
        s.recordClear(level: "a", ornaments: [0], peppermints: 80)
        s.recordClear(level: "a", ornaments: [2], peppermints: 40)
        expect(s.data.levels["a"]?.ornaments == [0, 2]); expect(s.data.levels["a"]?.bestPeppermints == 80)
    }
    test("testSaveCreatesMissingDir") {
        let dir = tempDir().appendingPathComponent("nested/PomsJinglePeak")
        let s = SaveStore(dir: dir); s.save()
        expect(FileManager.default.fileExists(atPath: dir.appendingPathComponent("save.json").path))
    }
}
