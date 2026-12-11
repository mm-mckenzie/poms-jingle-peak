func runRopeTests() {
    test("testPendulumSwingsAndDamps") {
        var pd = Pendulum(angle: 0.6, angVel: 0, length: 256)
        var crossed = false, maxLate = 0.0
        for i in 0..<(120 * 10) {
            pd.step(dt: Tuning.step, push: 0)
            if pd.angle < 0 { crossed = true }
            if i > 120 * 9 { maxLate = max(maxLate, abs(pd.angle)) }
        }
        expect(crossed); expect(maxLate < 0.6, "damped \(maxLate)")
        let tip = Pendulum(angle: 0, angVel: 0, length: 100).tip(anchor: Vec2(x: 0, y: 0))
        expectClose(tip.x, 0); expectClose(tip.y, -100)
    }
}
