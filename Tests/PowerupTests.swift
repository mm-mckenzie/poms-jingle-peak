func runPowerupTests() {
    test("testSledDisablesRoll") {
        let s = LevelSession(def: makeDef(longFloor, basicJSON())); var p = InputState()
        sessRun(s, 2, held(), prev: &p); s.pom.power = .rocketSled
        let ev = sessRun(s, 3, held(roll: true), prev: &p)
        expect(!ev.contains(.pom(.rolled)))
    }
}
