func runReachabilityTests() {
    ActorRegistry.registerDefaults()
    let tall = [String](repeating: String(repeating: ".", count: 40), count: 12)
    func withFloor(_ rows: [String]) -> [String] { rows + [String(repeating: "#", count: rows[0].count)] }
    func json(goal: Int, extra: String = "") -> String {
        #"{"id":"r","name":"R","theme":"village","music":"village","snow":1,"start":[1,1],"goal":["# + "\(goal)" + #",1],"boss":false"# + extra + "}"
    }
    test("testFlatReachable") {
        let def = makeDef(withFloor(tall), json(goal: 38, extra: #","actors":[{"type":"goldenOrnament","at":[20,3],"props":{"index":0}},{"type":"peppermint","at":[10,2]}]"#))
        let r = Reachability.check(def)
        expect(r.goalReachable); expect(r.unreachableOrnaments.isEmpty); expect(r.unreachablePeppermintCount == 0)
    }
    test("testTooHighWallBlocks") {
        var rows = withFloor(tall)
        for i in (rows.count - 6)..<(rows.count - 1) { var a = Array(rows[i]); a[20] = "#"; rows[i] = String(a) }
        let r = Reachability.check(makeDef(rows, json(goal: 38)))
        expect(!r.goalReachable)
        var low = withFloor(tall)
        for i in (low.count - 3)..<(low.count - 1) { var a = Array(low[i]); a[20] = "#"; low[i] = String(a) }
        expect(Reachability.check(makeDef(low, json(goal: 38))).goalReachable, "2-tile wall is jumpable")
    }
    test("testHighOrnamentUnreachable") {
        let def = makeDef(withFloor(tall), json(goal: 38, extra: #","actors":[{"type":"goldenOrnament","at":[20,9],"props":{"index":1}}]"#))
        expect(Reachability.check(def).unreachableOrnaments == [1])
    }
    test("testScarfSectionMakesWideGapReachable") {
        // 12-tile pit between col 10 and 22
        var rows = withFloor(tall)
        var a = Array(rows[rows.count - 1]); for c in 10..<22 { a[c] = "." }; rows[rows.count - 1] = String(a)
        expect(!Reachability.check(makeDef(rows, json(goal: 38))).goalReachable, "too wide without power")
        let sect = #","actors":[{"type":"powerupGift","at":[6,1],"props":{"power":0}}],"sections":[{"power":"gustScarf","start":[5,1],"endX":30}]"#
        expect(Reachability.check(makeDef(rows, json(goal: 38, extra: sect))).goalReachable)
    }
    test("testWindZoneLiftsToLedge") {
        var rows = withFloor(tall)
        // high ledge at row 9 from col 20 on, wall below it
        for i in 0..<rows.count - 1 {
            var a = Array(rows[i]); let row = rows.count - 1 - i
            if row == 8 { for c in 20..<40 { a[c] = "#" } }
            if row < 8 { a[20] = "#" }
            rows[i] = String(a)
        }
        let base = #","sections":[{"power":"gustScarf","start":[3,1],"endX":39}],"actors":[{"type":"powerupGift","at":[4,1],"props":{"power":0}}"#
        expect(!Reachability.check(makeDef(rows, json(goal: 30, extra: base + "]"))).goalReachable)
        // goal row 1 is inside the wall area; put goal on ledge instead
        let j2 = #"{"id":"r","name":"R","theme":"village","music":"village","snow":1,"start":[1,1],"goal":[30,9],"boss":false"#
        expect(!Reachability.check(makeDef(rows, j2 + base + "]}")).goalReachable, "ledge too high even with scarf")
        expect(Reachability.check(makeDef(rows, j2 + base + #",{"type":"windZone","at":[16,1],"props":{"w":3,"h":9}}]}"#)).goalReachable, "wind lifts to ledge")
    }
    test("testClimbRopeConnects") {
        var rows = withFloor(tall)
        for i in 0..<rows.count - 1 {
            var a = Array(rows[i]); let row = rows.count - 1 - i
            if row == 8 { for c in 20..<40 { a[c] = "#" } }
            if row < 8 { a[20] = "#" }
            rows[i] = String(a)
        }
        let j = #"{"id":"r","name":"R","theme":"village","music":"village","snow":1,"start":[1,1],"goal":[30,9],"boss":false"#
        expect(!Reachability.check(makeDef(rows, j + "}")).goalReachable)
        expect(Reachability.check(makeDef(rows, j + #","ropes":[{"kind":"climb","at":[18,10],"length":9}]}"#)).goalReachable)
    }
    test("testSwingRopeCrossesChasm") {
        var rows = withFloor(tall)
        var a = Array(rows[rows.count - 1]); for c in 8..<24 { a[c] = "." }; rows[rows.count - 1] = String(a)
        expect(!Reachability.check(makeDef(rows, json(goal: 38))).goalReachable)
        expect(Reachability.check(makeDef(rows, json(goal: 38, extra: #","ropes":[{"kind":"swing","at":[12,6],"length":4},{"kind":"swing","at":[19,6],"length":4}]"#))).goalReachable)
    }
    test("testRollTunnelPassable") {
        // A wall from row 2 up to the top, leaving only a 1-tile-high tunnel at row 1: walk can't pass, a roll can.
        var rows = withFloor(tall)
        for i in 0..<(rows.count - 2) { var a = Array(rows[i]); for c in 18...21 { a[c] = "#" }; rows[i] = String(a) }
        expect(Reachability.check(makeDef(rows, json(goal: 38))).goalReachable, "roll under a 1-tile gap")
        var sealed = rows
        var a = Array(sealed[sealed.count - 2]); a[20] = "#"; sealed[sealed.count - 2] = String(a)
        expect(!Reachability.check(makeDef(sealed, json(goal: 38))).goalReachable, "sealed tunnel blocks")
    }
    test("testSwingArcItemReachable") {
        // Ornament near the high end of a swing's arc (anchor row 10, length 8: tip row 2 at rest, ~row 8 at ±7.7 cols).
        let extra = #","ropes":[{"kind":"swing","at":[20,10],"length":8}],"actors":[{"type":"goldenOrnament","at":[27,8],"props":{"index":0}}]"#
        expect(Reachability.check(makeDef(withFloor(tall), json(goal: 38, extra: extra))).unreachableOrnaments.isEmpty, "ornament on swing arc")
        let far = #","ropes":[{"kind":"swing","at":[20,10],"length":8}],"actors":[{"type":"goldenOrnament","at":[20,11],"props":{"index":0}}]"#
        expect(!Reachability.check(makeDef(withFloor(tall), json(goal: 38, extra: far))).unreachableOrnaments.isEmpty, "above the anchor is out of reach")
    }
    test("testSecondGiftPowerAppliesAfterIt") {
        // Scarf section with a sled gift at col 20: the full-height ice wall at col 30 is smashable only by the sled.
        var rows = withFloor(tall)
        for i in 0..<(rows.count - 1) { var a = Array(rows[i]); a[30] = "B"; rows[i] = String(a) }
        let extra = #","actors":[{"type":"powerupGift","at":[6,1],"props":{"power":0}},{"type":"powerupGift","at":[20,1],"props":{"power":1}}],"sections":[{"power":"gustScarf","start":[5,1],"endX":36}]"#
        expect(Reachability.check(makeDef(rows, json(goal: 38, extra: extra))).goalReachable, "sled from the second gift smashes the wall")
    }
}
