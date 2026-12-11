import Foundation

func makeDef(_ rows: [String], _ json: String) -> LevelDefinition {
    let d = try! JSONDecoder().decode(LevelData.self, from: Data(json.utf8))
    return LevelDefinition(data: d, map: mapOf(rows))
}
@discardableResult
func sessRun(_ s: LevelSession, _ frames: Int, _ input: InputState, prev: inout InputState) -> [SessionEvent] {
    var ev: [SessionEvent] = []
    for _ in 0..<frames { let i = input.withEdges(previous: prev); prev = input; s.step(i, dt: Tuning.step); ev += s.events }
    return ev
}
let longFloor = [String](repeating: String(repeating: ".", count: 60), count: 8) + [String(repeating: "#", count: 60)]

func basicJSON(extra: String = "") -> String {
    #"{"id":"t","name":"T","theme":"village","music":"village","snow":1,"start":[2,1],"goal":[57,1],"boss":false"# + extra + "}"
}

func runSessionTests() {
    ActorRegistry.registerDefaults()
    test("testCheckpointSetsRespawn") {
        let s = LevelSession(def: makeDef(longFloor, basicJSON(extra: #","checkpoints":[[8,1]]"#))); var p = InputState()
        let ev = sessRun(s, sec(2), held(x: 1), prev: &p)
        expect(ev.contains(.checkpoint(0)))
        s.pom.kill()
        sessRun(s, sec(1), held(), prev: &p)
        expect(s.pom.isAlive); expectClose(s.pom.body.box.center.x, 8.5 * 64, tol: 2)
    }
    test("testDeathRespawnsFullHearts") {
        let s = LevelSession(def: makeDef(longFloor, basicJSON())); var p = InputState()
        sessRun(s, 2, held(), prev: &p)
        s.pom.hurt(); s.pom.invuln = 0; s.pom.hurt(); s.pom.invuln = 0; s.pom.hurt()
        let ev = sessRun(s, sec(1), held(), prev: &p)
        expect(ev.contains(.respawned)); expect(s.pom.hearts == 3)
    }
    let sectionJSON = basicJSON(extra: #","actors":[{"type":"powerupGift","at":[10,1],"props":{"power":0}}],"sections":[{"power":"gustScarf","start":[9,1],"endX":30}]"#)
    test("testGiftGrantsPower") {
        let s = LevelSession(def: makeDef(longFloor, sectionJSON)); var p = InputState()
        let ev = sessRun(s, sec(2), held(x: 1), prev: &p)
        expect(ev.contains(.powerGained(.gustScarf))); expect(s.pom.power == .gustScarf && s.activeSection == 0)
    }
    test("testPitInSectionRestoresPower") {
        var rows = longFloor; rows[rows.count - 1] = String(repeating: "#", count: 15) + String(repeating: ".", count: 5) + String(repeating: "#", count: 40)
        let s = LevelSession(def: makeDef(rows, sectionJSON)); var p = InputState()
        var respawned = false
        for _ in 0..<sec(5) where !respawned { // walks into the pit at cols 15-19
            respawned = sessRun(s, 1, held(x: 1), prev: &p).contains(.respawned)
        }
        expect(respawned)
        expect(s.pom.isAlive && s.pom.power == .gustScarf, "respawned with power")
        expectClose(s.pom.body.box.center.x, 9.5 * 64, tol: 2)
    }
    test("testHitInSectionKeepsPower") {
        let s = LevelSession(def: makeDef(longFloor, sectionJSON)); var p = InputState()
        sessRun(s, sec(2), held(x: 1), prev: &p)
        s.pom.hurt(); sessRun(s, 2, held(), prev: &p)
        expect(s.pom.power == .gustScarf && s.pom.hearts == 2)
    }
    test("testDeathAfterSectionNoPower") {
        let s = LevelSession(def: makeDef(longFloor, sectionJSON)); var p = InputState()
        let ev = sessRun(s, sec(4.5), held(x: 1), prev: &p)
        expect(ev.contains(.powerLost)); expect(s.pom.power == nil)
        s.pom.kill(); sessRun(s, sec(1), held(), prev: &p)
        expect(s.pom.isAlive && s.pom.power == nil)
        expect(s.pom.body.box.center.x >= 29 * 64, "respawn at section end")
    }
    test("testScarfDoubleJumpOncePerAir") {
        let s = LevelSession(def: makeDef(longFloor, basicJSON())); var p = InputState()
        sessRun(s, 2, held(), prev: &p); s.pom.power = .gustScarf
        sessRun(s, sec(0.2), held(jump: true), prev: &p)
        sessRun(s, 2, held(), prev: &p)
        let e1 = sessRun(s, 2, held(jump: true), prev: &p)
        sessRun(s, 2, held(), prev: &p)
        let e2 = sessRun(s, 2, held(jump: true), prev: &p)
        expect(e1.contains(.pom(.doubleJumped))); expect(!e2.contains(.pom(.doubleJumped)))
    }
    test("testScarfGlideCapsFall") {
        let s = LevelSession(def: makeDef(longFloor, #"{"id":"t","name":"T","theme":"village","music":"village","snow":1,"start":[2,7],"goal":[57,1],"boss":false}"#)); var p = InputState()
        s.pom.power = .gustScarf
        sessRun(s, sec(0.4), held(jump: true), prev: &p)
        expect(s.pom.body.vel.y >= -Tuning.scarfGlideFall - 0.01 && s.pom.gliding, "vy \(s.pom.body.vel.y)")
    }
    test("testSledAutoRunsAndSmashes") {
        var rows = longFloor; rows[rows.count - 2] = String(repeating: ".", count: 20) + "B" + String(repeating: ".", count: 39)
        let s = LevelSession(def: makeDef(rows, basicJSON())); var p = InputState()
        sessRun(s, 2, held(), prev: &p); s.pom.power = .rocketSled
        let ev = sessRun(s, sec(1.5), held(), prev: &p)
        expect(s.pom.body.box.center.x > 21 * 64, "passed the ice block: \(s.pom.body.box.center.x)")
        expect(ev.contains(.pom(.smashed(1)))); expect(s.map.tile(20, 1) == .empty)
    }
    test("testOrnamentKeptAfterDeath") {
        let s = LevelSession(def: makeDef(longFloor, basicJSON(extra: #","actors":[{"type":"goldenOrnament","at":[5,1],"props":{"index":1}}]"#))); var p = InputState()
        sessRun(s, sec(1.5), held(x: 1), prev: &p)
        expect(s.ornaments == [1])
        s.pom.kill(); sessRun(s, sec(1), held(), prev: &p)
        expect(s.ornaments == [1]); expect(s.actors.first { $0.kind == "goldenOrnament" }?.alive == false)
    }
    test("testGoalCompletes") {
        let s = LevelSession(def: makeDef(longFloor, #"{"id":"t","name":"T","theme":"village","music":"village","snow":1,"start":[2,1],"goal":[8,1],"boss":false}"#)); var p = InputState()
        let ev = sessRun(s, sec(2), held(x: 1), prev: &p)
        expect(s.completed && ev.contains(.levelComplete))
    }
    test("testClampLongFrame") {
        let s = LevelSession(def: makeDef(longFloor, basicJSON()))
        s.step(InputState(), dt: 2.0)
        expect(s.time <= 0.25 + 1e-9 && s.time > 0.2)
    }
    test("testEnemiesResetOnRespawn") {
        let s = LevelSession(def: makeDef(longFloor, basicJSON(extra: #","actors":[{"type":"grumpyGift","at":[20,1]}]"#))); var p = InputState()
        let g = s.actors.first { $0.kind == "grumpyGift" }!
        g.alive = false
        s.pom.kill(); sessRun(s, sec(1), held(), prev: &p)
        expect(g.alive)
    }
}
