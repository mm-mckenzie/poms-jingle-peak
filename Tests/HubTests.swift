import Foundation

/// The community hub's list of levels and the link that sends one in.
func runHubTests() {
    func level(_ name: String = "Hop Along") -> MakerLevel {
        var l = MakerLevel.blank(width: 40, height: 14); l.name = name; l.start = [2, 2]; l.goal = [30, 2]; l.beaten = true; return l
    }
    test("testHubIndexDecoding") {
        let code = level().shareCode()
        let json = #"[{"id": 12, "name": "Hop Along", "maker": "pom_fan", "theme": "village", "code": "\#(code)"}]"#
        let list = HubFeed.decode(Data(json.utf8)) ?? []
        expect(HubFeed.decode(Data("[]".utf8)) == [], "an empty hub is a list, not a failure")
        expect(list.count == 1 && list[0].id == 12 && list[0].name == "Hop Along" && list[0].maker == "pom_fan", "\(list)")
        expect((try? list[0].level()) == level(), "the code inside plays")
    }
    test("testHubIgnoresJunk") {
        let code = level().shareCode()
        expect(HubFeed.decode(Data("not json".utf8)) == nil, "garbage counts as can't reach the hub")
        expect(HubFeed.decode(Data("<html>Rate limited</html>".utf8)) == nil, "an error page too")
        expect(HubFeed.decode(Data(#"{"id": 1}"#.utf8)) == nil, "not a list")
        let mixed = #"[{"id": "x"}, 7, {"id": 3, "name": "Fine", "maker": "a", "theme": "woods", "code": "\#(code)"}, {"id": 4, "name": "\#(String(repeating: "n", count: 500))", "maker": "a", "theme": "woods", "code": "\#(code)"}, {"id": 5, "name": "Broken", "maker": "a", "theme": "woods", "code": "PJP1:nope"}]"#
        let list = HubFeed.decode(Data(mixed.utf8)) ?? []
        expect(list.map(\.id) == [3], "only the good entry survives: \(list.map(\.id))")
        let many = "[" + (0..<900).map { #"{"id": \#($0), "name": "L\#($0)", "maker": "a", "theme": "woods", "code": "\#(code)"}"# }.joined(separator: ",") + "]"
        expect(HubFeed.decode(Data(many.utf8))?.count == HubFeed.maxLevels, "at most \(HubFeed.maxLevels)")
    }
    test("testShareLinkCarriesTheCode") {
        let l = level("Snow & Ice!")
        let (url, inLink) = HubFeed.shareLink(l)
        let s = url.absoluteString
        expect(inLink && s.hasPrefix("https://github.com/mm-mckenzie/poms-jingle-peak/issues/new?template=level.yml"), s)
        let q = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        expect(q.first { $0.name == "title" }?.value == "Level: Snow & Ice!" && q.first { $0.name == "code" }?.value == l.shareCode(), "\(q)")
        var big = MakerLevel.blank(width: 400, height: 30); big.name = "Big"; big.start = [1, 2]; big.goal = [398, 2]
        var seed: UInt64 = 7
        func roll(_ n: Int) -> Int { seed = seed &* 6364136223846793005 &+ 1442695040888963407; return Int(seed >> 33) % n }
        for c in 0..<400 { for r in 2..<28 { big.setTile(c, r, Array(".#I=^F")[roll(6)]) } }
        for _ in 0..<600 { big.things.append(.init(type: "peppermint", at: [Double(roll(400)), Double(roll(28))], props: nil)) }
        let (u2, in2) = HubFeed.shareLink(big)
        expect(big.shareCode().count > 7500, "the big level's code is long: \(big.shareCode().count)")
        expect(!in2 && u2.absoluteString.count < 7500 && !u2.absoluteString.contains("code="), "a long code is pasted by hand")
    }
    test("testPythonMadeCodeDecodes") {
        // Made by tools/hub/test_approve.py: both sides must read each other's codes.
        let l = try MakerLevel.from(code: HubFixtures.pythonCode)
        expect(l.name == "From Python" && l.width == 20 && l.things.count == 1, "\(l.name)")
    }
    test("testSwiftCodeFixtureIsCurrent") {
        // tools/hub/test_approve.py reads this file: it must be what the game makes today.
        var l = MakerLevel.blank(width: 24, height: 12); l.name = "From Swift"; l.theme = "frost"; l.music = "frost"
        l.start = [1, 2]; l.goal = [22, 2]; l.place(.init(type: "goldenOrnament", at: [10, 4], props: nil)); l.ropes.append(.init(kind: "climb", at: [6, 8], length: 3)); l.beaten = true
        let file = URL(fileURLWithPath: "tools/hub/fixtures/swift_code.txt")
        let saved = (try? String(contentsOf: file, encoding: .utf8))?.trimmingCharacters(in: .whitespacesAndNewlines)
        if saved != l.shareCode() { print("  swift_code.txt should be:\n" + l.shareCode()) }
        expect(saved == l.shareCode(), "fixture matches")
    }
}
