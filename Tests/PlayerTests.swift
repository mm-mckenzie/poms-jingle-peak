// Helpers for driving Pom in tests.
let flat = ["..........................................", "##########################################"]
func held(x: Double = 0, y: Double = 0, jump: Bool = false, roll: Bool = false, whip: Bool = false) -> InputState {
    var s = InputState(); s.moveX = x; s.moveY = y; s.jumpHeld = jump; s.rollHeld = roll; s.whipHeld = whip; return s
}
/// Runs Pom for `frames` fixed steps with the given input, applying edge detection.
@discardableResult
func run(_ pom: inout Pom, _ map: inout TileMap, _ frames: Int, _ input: InputState, prev: inout InputState, ropes: inout [Rope]) -> [PomEvent] {
    var ev: [PomEvent] = []
    for _ in 0..<frames {
        let i = input.withEdges(previous: prev); prev = input
        ev += pom.step(i, dt: Tuning.step, map: &map, ropes: &ropes, windLift: 0)
    }
    return ev
}
func sec(_ s: Double) -> Int { Int((s * 120).rounded()) }

func runPlayerTests() {
    test("testRunAccelCapped") {
        var m = mapOf(flat); var r: [Rope] = []; var p = InputState()
        var pom = Pom(at: Vec2(x: 100, y: 64))
        run(&pom, &m, sec(2), held(x: 1), prev: &p, ropes: &r)
        expectClose(pom.body.vel.x, 520)
    }
    test("testIceSlides") {
        var m = mapOf(["..........................................", "IIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIIII"]); var r: [Rope] = []; var p = InputState()
        var pom = Pom(at: Vec2(x: 100, y: 64))
        run(&pom, &m, sec(1), held(x: 1), prev: &p, ropes: &r)
        run(&pom, &m, sec(0.5), held(), prev: &p, ropes: &r)
        expect(pom.body.vel.x > 50, "still sliding on ice: \(pom.body.vel.x)")
        var m2 = mapOf(flat); var p2 = InputState()
        var pom2 = Pom(at: Vec2(x: 100, y: 64))
        run(&pom2, &m2, sec(1), held(x: 1), prev: &p2, ropes: &r)
        run(&pom2, &m2, sec(0.5), held(), prev: &p2, ropes: &r)
        expect(pom2.body.vel.x == 0, "stopped on snow")
    }
    test("testJumpApexAbout3Tiles") {
        var m = mapOf(["....", "....", "....", "....", "....", "....", "####"]); var r: [Rope] = []; var p = InputState()
        var pom = Pom(at: Vec2(x: 100, y: 64)); var top = 0.0
        run(&pom, &m, 1, held(), prev: &p, ropes: &r) // settle: spawn has no ground contact until the first step
        let ev = run(&pom, &m, 1, held(jump: true), prev: &p, ropes: &r)
        expect(ev.contains(.jumped))
        for _ in 0..<sec(1) { run(&pom, &m, 1, held(jump: true), prev: &p, ropes: &r); top = max(top, pom.body.box.minY) }
        expect(top - 64 >= 200 && top - 64 <= 225, "rise \(top - 64)")
    }
    test("testJumpCut") {
        var m = mapOf(["....", "....", "....", "....", "....", "....", "####"]); var r: [Rope] = []; var p = InputState()
        var pom = Pom(at: Vec2(x: 100, y: 64)); var top = 0.0
        run(&pom, &m, sec(0.05), held(jump: true), prev: &p, ropes: &r)
        for _ in 0..<sec(1) { run(&pom, &m, 1, held(), prev: &p, ropes: &r); top = max(top, pom.body.box.minY) }
        expect(top - 64 < 120, "short hop rise \(top - 64)")
    }
    test("testCoyote") {
        for (delay, shouldJump) in [(0.08, true), (0.15, false)] {
            var m = mapOf(["..........", "..........", "..........", "###......."]); var r: [Rope] = []; var p = InputState()
            var pom = Pom(at: Vec2(x: 100, y: 64))
            while pom.body.onGround || pom.body.box.minX < 150 { run(&pom, &m, 1, held(x: 1), prev: &p, ropes: &r) }
            run(&pom, &m, sec(delay) - 1, held(x: 1), prev: &p, ropes: &r)
            let ev = run(&pom, &m, 1, held(x: 1, jump: true), prev: &p, ropes: &r)
            expect(ev.contains(.jumped) == shouldJump, "delay \(delay)")
        }
    }
    test("testJumpBuffer") {
        let rows = ["....", "....", "....", "....", "....", "....", "####"]
        var m = mapOf(rows); var r: [Rope] = []; var p = InputState()
        var trial = Pom(at: Vec2(x: 100, y: 300)); var landFrame = 0
        for f in 0..<240 { if run(&trial, &m, 1, held(), prev: &p, ropes: &r).contains(.landed) { landFrame = f; break } }
        m = mapOf(rows); p = InputState()
        var pom = Pom(at: Vec2(x: 100, y: 300))
        run(&pom, &m, landFrame - sec(0.1), held(), prev: &p, ropes: &r)
        let ev = run(&pom, &m, sec(0.15), held(jump: true), prev: &p, ropes: &r)
        expect(ev.contains(.jumped), "buffered jump fires on landing")
    }
    test("testRollSpeedAndHitbox") {
        var m = mapOf(flat); var r: [Rope] = []; var p = InputState()
        var pom = Pom(at: Vec2(x: 100, y: 64))
        run(&pom, &m, 5, held(x: 1), prev: &p, ropes: &r)
        let ev = run(&pom, &m, 2, held(x: 1, roll: true), prev: &p, ropes: &r)
        expect(ev.contains(.rolled))
        if case .rolling = pom.state {} else { expect(false, "state \(pom.state)") }
        expect(abs(pom.body.vel.x) >= 760); expect(pom.body.box.w == 56 && pom.body.box.h == 56)
        run(&pom, &m, sec(0.6), held(x: 1), prev: &p, ropes: &r)
        expect(pom.state == .normal && pom.body.box.h == 96, "roll ends")
    }
    test("testRollJumpLonger") {
        func distance(roll: Bool) -> Double {
            var m = mapOf(["........................................", "........................................", "........................................", "#####..................................."]); var r: [Rope] = []; var p = InputState()
            var pom = Pom(at: Vec2(x: 40, y: 192))
            run(&pom, &m, sec(0.6), held(x: 1), prev: &p, ropes: &r)
            if roll { run(&pom, &m, 1, held(x: 1, roll: true), prev: &p, ropes: &r) }
            while pom.body.onGround { run(&pom, &m, 1, held(x: 1), prev: &p, ropes: &r) }
            let startX = pom.body.box.minX
            // jump during coyote window off the ledge, hold until back at ledge height
            run(&pom, &m, 1, held(x: 1, jump: true), prev: &p, ropes: &r)
            while pom.body.box.minY > 192 || pom.body.vel.y > 0 { run(&pom, &m, 1, held(x: 1, jump: true), prev: &p, ropes: &r) }
            return pom.body.box.minX - startX
        }
        let a = distance(roll: false), b = distance(roll: true)
        expect(b > a + 64, "roll-jump \(b) vs jump \(a)")
    }
    test("testWhipBoxFacing") {
        var m = mapOf(flat); var r: [Rope] = []; var p = InputState()
        var pom = Pom(at: Vec2(x: 300, y: 64))
        run(&pom, &m, 3, held(x: -1), prev: &p, ropes: &r)
        let ev = run(&pom, &m, 1, held(whip: true), prev: &p, ropes: &r)
        expect(ev.contains(.whipped))
        let wb = pom.whipBox()!
        expect(wb.maxX <= pom.body.box.minX + 0.001 && wb.w == 72, "whip to the left")
        run(&pom, &m, sec(0.3), held(), prev: &p, ropes: &r)
        expect(pom.whipBox() == nil)
    }
    test("testHurtInvuln") {
        var pom = Pom(at: Vec2(x: 100, y: 64))
        expect(pom.hurt()); expect(pom.hearts == 2); expect(!pom.hurt()); expect(pom.hearts == 2)
    }
    test("testThreeHitsDies") {
        var m = mapOf(flat); var r: [Rope] = []; var p = InputState()
        var pom = Pom(at: Vec2(x: 100, y: 64)); var ev: [PomEvent] = []
        for _ in 0..<3 { _ = pom.hurt(); ev += run(&pom, &m, sec(1.3), held(), prev: &p, ropes: &r) }
        expect(pom.state == .dead && pom.hearts == 0); expect(ev.contains(.died))
    }
    test("testSpikesHurt") {
        var m = mapOf(["....", "..^.", "####"]); var r: [Rope] = []; var p = InputState()
        var pom = Pom(at: Vec2(x: 40, y: 64))
        let ev = run(&pom, &m, sec(0.5), held(x: 1), prev: &p, ropes: &r)
        expect(ev.contains(.hurt) && pom.hearts == 2)
    }
    test("testClimbRope") {
        var m = mapOf(Array(repeating: "........", count: 10) + ["########"]); var p = InputState()
        var ropes = [Rope(kind: .climb, anchor: Vec2(x: 160, y: 600), length: 400)]
        var pom = Pom(at: Vec2(x: 160, y: 300)); pom.body.vel.y = -10
        let ev = run(&pom, &m, 2, held(), prev: &p, ropes: &ropes)
        expect(ev.contains(.grabbedRope)); expect(pom.state == .climbing(rope: 0))
        let y0 = pom.body.box.minY
        run(&pom, &m, sec(0.5), held(y: 1), prev: &p, ropes: &ropes)
        expectClose(pom.body.box.minY - y0, 130, tol: 3)
        let ev2 = run(&pom, &m, 1, held(x: 1, jump: true), prev: &p, ropes: &ropes)
        expect(ev2.contains(.releasedRope) && pom.state == .normal && pom.body.vel.y > 0)
    }
    test("testSwingReleaseCarriesMomentum") {
        var m = mapOf(Array(repeating: "................", count: 12) + ["################"]); var p = InputState()
        var ropes = [Rope(kind: .swing, anchor: Vec2(x: 500, y: 700), length: 256)]
        var pom = Pom(at: Vec2(x: 500, y: 700 - 256 - 60)); pom.body.vel.y = 100
        let ev = run(&pom, &m, 3, held(), prev: &p, ropes: &ropes)
        expect(ev.contains(.grabbedRope) && pom.state == .swinging(rope: 0))
        for i in 0..<sec(2.0) { run(&pom, &m, 1, held(x: (i / 30) % 2 == 0 ? 1 : -1), prev: &p, ropes: &ropes) }
        // release when swinging fast
        while abs(ropes[0].pendulum.angVel) < 1.0 { run(&pom, &m, 1, held(x: ropes[0].pendulum.angVel >= 0 ? 1 : -1), prev: &p, ropes: &ropes) }
        let ev2 = run(&pom, &m, 1, held(jump: true), prev: &p, ropes: &ropes)
        expect(ev2.contains(.releasedRope)); expect(abs(pom.body.vel.x) > 250, "vx \(pom.body.vel.x)")
    }
}
