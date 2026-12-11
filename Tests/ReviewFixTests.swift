// Regressions found in the final review.
func runReviewFixTests() {
    ActorRegistry.registerDefaults()

    test("testAvalancheStaysGoneAfterEscape") {
        // Pom escaped past endX; a later respawn reset must not re-arm the chase behind him.
        let w = StubWorld(arena, pomAt: Vec2(x: 31 * Tuning.tile, y: 64))
        let av = ActorRegistry.make(kind: "avalanche", at: [12, 1], props: ["startX": 12, "endX": 30])!
        stepActors(w, [av], 10)
        av.reset()
        w.pom = Pom(at: Vec2(x: 29 * Tuning.tile, y: 64))   // walks back left of endX
        stepActors(w, [av], Int(3 / Tuning.step))
        expect(w.pom.isAlive, "an escaped avalanche must not come back")
    }

    test("testBossStaysDefeatedAcrossDeath") {
        let json = #"{"id":"b","name":"B","theme":"treetop","music":"boss","snow":1.4,"start":[3,1],"goal":[3,1],"actors":[{"type":"oldDrift","at":[10,8]}],"boss":true}"#
        let s = LevelSession(def: makeDef(bossArena, json)); var p = InputState()
        let d = s.actors.first { $0.kind == "oldDrift" } as! OldDrift
        for _ in 0..<3 { d.hit(world: s) }
        s.pom.kill()                                       // dies in the same moment as the final hit
        sessRun(s, sec(4), held(), prev: &p)
        expect(d.hits == 3, "still defeated after Pom respawns (hits \(d.hits))")
        expect(s.completed, "the level still completes")
    }

    test("testRespawnPointNeverMovesBack") {
        // Reach a checkpoint past the section, then walk back to the section's gift.
        let json = basicJSON(extra: #","checkpoints":[[40,1]],"actors":[{"type":"powerupGift","at":[10,1],"props":{"power":0}}],"sections":[{"power":"gustScarf","start":[9,1],"endX":30}]"#)
        let s = LevelSession(def: makeDef(longFloor, json)); var p = InputState()
        s.pom = Pom(at: LevelSession.tileToPx([38, 1]))
        sessRun(s, sec(0.6), held(x: 1), prev: &p)          // touches checkpoint 40
        let earned = s.lastCheckpoint.x
        expect(earned >= 39 * Tuning.tile, "checkpoint reached (x=\(earned / Tuning.tile))")
        s.pom = Pom(at: LevelSession.tileToPx([12, 1]))
        sessRun(s, sec(0.6), held(x: -1), prev: &p)         // back onto the gift
        expect(s.lastCheckpoint.x >= earned, "respawn moved back to x=\(s.lastCheckpoint.x / Tuning.tile)")
    }
}
