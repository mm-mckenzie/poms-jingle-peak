import Foundation

/// Maker World: levels people build, their share codes, and the shelf of 8 slots.
func runMakerTests() {
    func simple() -> MakerLevel {
        var l = MakerLevel.blank(width: 40, height: 14)
        l.name = "My First Level"; l.start = [2, 2]; l.goal = [30, 2]
        l.things.append(.init(type: "peppermint", at: [10, 3], props: nil))
        l.things.append(.init(type: "checkpoint", at: [16, 2], props: nil))
        return l
    }
    test("testCodeRoundTrips") {
        var l = simple(); l.beaten = true
        let code = l.shareCode()
        expect(code.hasPrefix("PJP1:") && code.count < 2000, "\(code.count) letters")
        expect(!code.contains("+") && !code.contains("/") && !code.contains("="), "safe in a web address")
        let back = try MakerLevel.from(code: code)
        expect(back == l, "the same level comes back")
    }
    test("testHostileCodesRefused") {
        let good = simple().shareCode()
        func refused(_ code: String, _ why: String) {
            do { _ = try MakerLevel.from(code: code); expect(false, "accepted: \(why)") }
            catch let e as MakerProblem { expect(e == .badCode, "\(why): \(e)") }
            catch { expect(false, "\(why): \(error)") }
        }
        refused(String(good.prefix(good.count / 2)), "truncated")
        refused("PJP2:" + good.dropFirst(5), "wrong prefix")
        refused("hello", "not a code")
        refused("PJP1:" + String(repeating: "A", count: 9_000_000), "9 MB")
        var many = simple(); many.things = (0..<2000).map { .init(type: "peppermint", at: [Double($0 % 38) + 1, 5], props: nil) }
        refused(many.shareCode(), "2 000 things")
        var odd = simple(); odd.things.append(.init(type: "crookedStar", at: [5, 5], props: nil))
        refused(odd.shareCode(), "a kind the maker doesn't offer")
        var wide = simple(); wide.width = 401; wide.tiles = wide.tiles.map { $0 + String(repeating: ".", count: 361) }
        refused(wide.shareCode(), "too wide")
        var outside = simple(); outside.things.append(.init(type: "peppermint", at: [900, 3], props: nil))
        refused(outside.shareCode(), "a thing outside the level")
        var tiles = simple(); tiles.tiles[3] = String(repeating: "Z", count: 40)
        refused(tiles.shareCode(), "unknown tiles")
    }
    test("testNeedsStartAndGoal") {
        var l = simple(); l.beaten = true
        expect(l.problems(forSharing: true).isEmpty, "\(l.problems(forSharing: true))")
        l.start = nil; expect(l.problems(forSharing: false).contains(.noStart))
        l = simple(); l.goal = nil; expect(l.problems(forSharing: false).contains(.noGoal))
        l = simple(); l.name = "  "; expect(l.problems(forSharing: false).contains(.badName))
        l = simple(); expect(l.problems(forSharing: true) == [.notBeaten] && l.problems(forSharing: false).isEmpty)
    }
    test("testEditingClearsBeaten") {
        var l = simple(); l.beaten = true
        l.setTile(5, 5, "#"); expect(!l.beaten && l.tile(5, 5) == "#")
        l.beaten = true; l.place(.init(type: "seal", at: [8, 2], props: nil)); expect(!l.beaten && l.things.count == 3)
        l.beaten = true; l.erase(at: 8, 2); expect(!l.beaten && l.things.count == 2)
    }
    test("testMakerLevelPlays") {
        let s = LevelSession(def: try simple().definition())
        var p = InputState()
        for _ in 0..<sec(12) where !s.completed { _ = sessRun(s, 1, held(x: 1), prev: &p) }
        expect(s.completed, "walked right to the finish (x \(s.pom.body.box.center.x / 64))")
        expect(s.def.data.checkpoints == [[16, 2]] && !s.def.data.actors.contains { $0.type == "checkpoint" }, "lanterns become checkpoints")
    }
    test("testGiftsMakeTheirStretch") {
        var l = simple(); l.place(.init(type: "powerupGift", at: [6, 2], props: ["power": 3]))
        let d = try l.definition().data
        expect(d.sections.count == 1 && d.sections[0].power == .jingleBoots && d.sections[0].endX == 39, "\(d.sections.map(\.power))")
    }
    test("testShelfSavesEverySlot") {
        let dir = tempDir(), shelf = MakerShelf(dir: dir)
        expect(shelf.slots.count == 8 && shelf.slots.allSatisfy { $0 == nil })
        shelf.save(simple(), slot: 0); var other = simple(); other.name = "Second"; shelf.save(other, slot: 7)
        let again = MakerShelf(dir: dir)
        expect(again.slots[0] == simple() && again.slots[7]?.name == "Second" && again.slots[3] == nil)
        again.save(nil, slot: 0); expect(MakerShelf(dir: dir).slots[0] == nil)
        try "junk".write(to: dir.appendingPathComponent("maker.json"), atomically: true, encoding: .utf8)
        expect(MakerShelf(dir: dir).slots.count == 8, "a broken file doesn't crash")
    }
    test("testResizeNeverLosesAnything") {
        var l = simple()                       // 40×14, ground on the bottom two rows, things up to column 30
        expect(l.resize(width: 60, height: 14) && l.width == 60 && l.tile(59, 0) == "#" && l.tile(59, 2) == ".", "wider: the ground carries on")
        expect(l.resize(width: 60, height: 18) && l.height == 18 && l.tile(5, 0) == "#" && l.things.count == 2 && l.goal == [30, 2], "taller keeps everything where it was")
        l.setTile(50, 9, "#")
        expect(!l.resize(width: 40, height: 18) && l.width == 60, "narrower would cut off a tile: refused")
        l.setTile(50, 9, ".")
        expect(l.resize(width: 40, height: 18) && l.width == 40 && l.tiles.allSatisfy { $0.count == 40 }, "an empty edge can go")
        l.place(.init(type: "peppermint", at: [5, 16], props: nil))
        expect(!l.resize(width: 40, height: 14) && l.height == 18, "shorter would cut off a peppermint: refused")
        expect(!l.resize(width: 30, height: 18), "the finish is at column 30")
        expect(!l.resize(width: 19, height: 18) && !l.resize(width: 40, height: 31), "limits")
        l.beaten = true; _ = l.resize(width: 60, height: 18); expect(!l.beaten, "a new size has to be beaten again")
    }
    test("testPlaceKeepsToTheLimits") {
        var l = simple()
        for c in 0..<3 { l.place(.init(type: "goldenOrnament", at: [Double(c), 5], props: nil)) }
        l.place(.init(type: "goldenOrnament", at: [9, 5], props: nil))
        expect(l.things.filter { $0.type == "goldenOrnament" }.count == 3)
        l.things = (0..<MakerLevel.maxThings).map { .init(type: "peppermint", at: [Double($0 % 40), Double(3 + $0 / 40)], props: nil) }
        l.place(.init(type: "seal", at: [39, 13], props: nil)); expect(l.things.count == MakerLevel.maxThings, "600 at most")
        l.place(.init(type: "seal", at: [0, 3], props: nil)); expect(l.things.count == MakerLevel.maxThings && l.things.contains { $0.type == "seal" }, "swapping one is fine")
    }
    test("testShelfKeepsTheGoodSlots") {
        let dir = tempDir(), shelf = MakerShelf(dir: dir)
        shelf.save(simple(), slot: 2)
        var text = try String(contentsOf: dir.appendingPathComponent("maker.json"), encoding: .utf8)
        text = text.replacingOccurrences(of: "[null,null,", with: #"[{"oops":1},{"name":"Bad","theme":"village","music":"village","width":40,"height":14,"tiles":["."],"things":[],"ropes":[],"beaten":false},"#)
        try text.write(to: dir.appendingPathComponent("maker.json"), atomically: true, encoding: .utf8)
        let again = MakerShelf(dir: dir)
        expect(again.slots[0] == nil && again.slots[1] == nil && again.slots[2] == simple(), "a broken slot doesn't take the others with it")
    }
    test("testNamesRefuseStackedMarks") {
        expect(MakerLevel.nameOK("Élan Ridge") && MakerLevel.nameOK("Snow & Ice!"))
        expect(!MakerLevel.nameOK("Z" + String(repeating: "\u{0301}", count: 400)), "zalgo")
        expect(MakerLevel.cleanName("Hi😀 there\u{0301}!") == "Hi there!", "typed names keep only what's allowed")
    }
}
