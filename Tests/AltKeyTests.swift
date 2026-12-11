// W/Up also jumps and S/Down also rolls — except where Up/Down already mean "climb" or "drop through".
func altHeld(x: Double = 0, y: Double = 0, upJump: Bool = false, downRoll: Bool = false, jump: Bool = false) -> InputState {
    var s = held(x: x, y: y, jump: jump); s.altJumpHeld = upJump; s.altRollHeld = downRoll; return s
}

func runAltKeyTests() {
    test("testAltEdgesAndMerge") {
        let e = altHeld(upJump: true, downRoll: true).withEdges(previous: InputState())
        expect(e.altJumpPressed && e.altRollPressed, "alt presses get edges")
        let again = altHeld(upJump: true, downRoll: true).withEdges(previous: altHeld(upJump: true, downRoll: true))
        expect(!again.altJumpPressed && !again.altRollPressed, "holding is not a new press")
        let m = InputState.merged(altHeld(upJump: true), altHeld(downRoll: true))
        expect(m.altJumpHeld && m.altRollHeld, "alt buttons OR together")
    }
    test("testUpKeyJumps") {
        var m = mapOf(flat); var r: [Rope] = []; var p = InputState()
        var pom = Pom(at: Vec2(x: 100, y: 64))
        run(&pom, &m, 2, held(), prev: &p, ropes: &r)
        let ev = run(&pom, &m, 2, altHeld(y: 1, upJump: true), prev: &p, ropes: &r)
        expect(ev.contains(.jumped) && pom.body.vel.y > 0, "Up/W jumps")
        run(&pom, &m, sec(0.15), altHeld(y: 1, upJump: true), prev: &p, ropes: &r)
        let yHeld = pom.body.box.minY
        expect(yHeld > 150, "holding Up keeps the full jump (y=\(yHeld))")
    }
    test("testDownKeyRolls") {
        var m = mapOf(flat); var r: [Rope] = []; var p = InputState()
        var pom = Pom(at: Vec2(x: 100, y: 64))
        run(&pom, &m, 5, held(x: 1), prev: &p, ropes: &r)
        let ev = run(&pom, &m, 2, altHeld(x: 1, y: -1, downRoll: true), prev: &p, ropes: &r)
        expect(ev.contains(.rolled), "Down/S rolls")
        if case .rolling = pom.state {} else { expect(false, "state \(pom.state)") }
    }
    test("testUpOnClimbRopeClimbsNotJumps") {
        var m = mapOf(Array(repeating: "........", count: 10) + ["########"]); var p = InputState()
        var ropes = [Rope(kind: .climb, anchor: Vec2(x: 160, y: 600), length: 400)]
        var pom = Pom(at: Vec2(x: 160, y: 300)); pom.body.vel.y = -10
        run(&pom, &m, 2, held(), prev: &p, ropes: &ropes)
        expect(pom.state == .climbing(rope: 0))
        let y0 = pom.body.box.minY
        run(&pom, &m, sec(0.5), altHeld(y: 1, upJump: true), prev: &p, ropes: &ropes)
        expect(pom.state == .climbing(rope: 0), "Up climbs instead of jumping off")
        expect(pom.body.box.minY > y0 + 100, "and Pom moved up the rope")
        let ev = run(&pom, &m, 1, altHeld(x: 1, y: 1, upJump: true, jump: true), prev: &p, ropes: &ropes)
        expect(ev.contains(.releasedRope), "Space still jumps off")
    }
    test("testDownOnPlatformStillDropsThrough") {
        // Standing on a candy-cane (one-way) platform: Down + jump drops through, Down alone doesn't roll.
        var m = mapOf(["............", "............", "............", "====........", "............", "............", "############"]); var r: [Rope] = []; var p = InputState()
        var pom = Pom(at: Vec2(x: 100, y: 256))
        run(&pom, &m, 10, held(), prev: &p, ropes: &r)
        expect(pom.body.onGround && pom.body.box.minY == 256, "standing on the platform")
        let ev = run(&pom, &m, 2, altHeld(y: -1, downRoll: true), prev: &p, ropes: &r)
        expect(!ev.contains(.rolled), "Down on a platform doesn't roll")
        run(&pom, &m, sec(0.4), altHeld(y: -1, downRoll: true, jump: true), prev: &p, ropes: &r)
        expect(pom.body.box.minY < 200, "dropped through (y=\(pom.body.box.minY))")
    }
}
