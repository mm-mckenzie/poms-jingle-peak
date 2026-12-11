func runPowerupTests() {
    test("testSledDisablesRoll") {
        let s = LevelSession(def: makeDef(longFloor, basicJSON())); var p = InputState()
        sessRun(s, 2, held(), prev: &p); s.pom.power = .rocketSled
        let ev = sessRun(s, 3, held(roll: true), prev: &p)
        expect(!ev.contains(.pom(.rolled)))
    }
    test("testSecondGiftSwitchesPower") {
        let json = basicJSON(extra: #","actors":[{"type":"powerupGift","at":[10,1],"props":{"power":0}},{"type":"powerupGift","at":[25,1],"props":{"power":1}}],"sections":[{"power":"gustScarf","start":[9,1],"endX":50}]"#)
        let s = LevelSession(def: makeDef(longFloor, json)); var p = InputState()
        sessRun(s, sec(1.2), held(x: 1), prev: &p)
        expect(s.pom.power == .gustScarf, "first gift gives the scarf")
        var ev: [SessionEvent] = []
        for _ in 0..<sec(4) where s.pom.body.box.center.x < 27 * Tuning.tile { ev += sessRun(s, 1, held(x: 1), prev: &p) }
        expect(s.pom.power == .rocketSled && ev.contains(.powerGained(.rocketSled)), "second gift switches to the sled")
        s.pom.kill()
        // Stop at the respawn frame: the sled auto-runs right afterwards.
        for _ in 0..<sec(2) { if sessRun(s, 1, held(), prev: &p).contains(.respawned) { break } }
        expect(s.pom.isAlive && s.pom.power == .rocketSled, "respawn keeps the switched power (got \(String(describing: s.pom.power)))")
        expect(abs(s.pom.body.box.center.x - 25.5 * Tuning.tile) <= 1.5 * Tuning.tile, "respawn at the second gift, not the section start (x=\(s.pom.body.box.center.x / Tuning.tile))")
    }
}
