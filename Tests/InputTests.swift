func runInputTests() {
    test("testInputMerge") {
        var a = InputState(); a.moveX = -0.3; a.jumpHeld = true
        var b = InputState(); b.moveX = 0.9; b.whipHeld = true
        let m = InputState.merged(a, b)
        expect(m.moveX == 0.9); expect(m.jumpHeld && m.whipHeld)
    }
    test("edges") {
        var p = InputState(); p.jumpHeld = true
        var n = InputState(); n.jumpHeld = true
        expect(!n.withEdges(previous: p).jumpPressed)
        expect(n.withEdges(previous: InputState()).jumpPressed)
    }
}
