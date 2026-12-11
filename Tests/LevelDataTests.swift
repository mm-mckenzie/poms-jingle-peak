import Foundation
func runLevelDataTests() {
    test("levelJsonDefaults") {
        let json = #"{"id":"a","name":"A","theme":"village","music":"village","snow":1,"start":[0,0],"goal":[1,0],"boss":false}"#
        let d = try JSONDecoder().decode(LevelData.self, from: Data(json.utf8))
        expect(d.ropes.isEmpty && d.sections.isEmpty && d.actors.isEmpty && d.checkpoints.isEmpty)
        expect(d.boss == false && d.id == "a")
    }
    test("levelJsonFull") {
        let json = #"{"id":"w1-1","name":"G","theme":"village","music":"village","snow":0.6,"start":[2,3],"goal":[180,3],"checkpoints":[[40,3]],"actors":[{"type":"grumpyGift","at":[20,3],"props":{"range":4}}],"ropes":[{"kind":"swing","at":[50,12],"length":4}],"sections":[{"power":"gustScarf","start":[70,4],"endX":110}],"boss":false}"#
        let d = try JSONDecoder().decode(LevelData.self, from: Data(json.utf8))
        expect(d.actors[0].type == "grumpyGift" && d.actors[0].props?["range"] == 4)
        expect(d.ropes[0].kind == "swing" && d.sections[0].power == .gustScarf && d.sections[0].endX == 110)
    }
    test("loaderReadsFiles") {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("pjp-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dir.appendingPathComponent("levels"), withIntermediateDirectories: true)
        try "..\n##".write(to: dir.appendingPathComponent("levels/t.txt"), atomically: true, encoding: .utf8)
        try #"{"id":"t","name":"T","theme":"village","music":"village","snow":1,"start":[0,1],"goal":[1,1],"boss":false}"#.write(to: dir.appendingPathComponent("levels/t.json"), atomically: true, encoding: .utf8)
        try #"{"worlds":[{"id":"w1","name":"Jingle Peak","levels":[{"id":"t","map":[0.1,0.2]}]}]}"#.write(to: dir.appendingPathComponent("worlds.json"), atomically: true, encoding: .utf8)
        let def = try LevelLoader.load(id: "t", dir: dir)
        expect(def.map.tile(0, 0) == .solid && def.data.name == "T")
        expect(try LevelLoader.manifest(dir: dir).worlds[0].levels[0].id == "t")
    }
}
