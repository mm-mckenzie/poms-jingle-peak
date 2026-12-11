import Foundation

/// Checks the shipped levels in Resources against the design rules.
func runContentTests() {
    ActorRegistry.registerDefaults()
    let dir = URL(fileURLWithPath: "Resources")

    test("testAllManifestLevelsLoad") {
        let manifest = try LevelLoader.manifest(dir: dir)
        expect(!manifest.levelOrder.isEmpty, "manifest lists levels")
        for id in manifest.levelOrder {
            let def = try LevelLoader.load(id: id, dir: dir)
            let d = def.data
            for a in d.actors { expect(ActorRegistry.registeredKinds.contains(a.type), "\(id): unknown actor \(a.type)") }
            for s in d.sections {
                let want: Double = s.power == .rocketSled ? 1 : 0
                let gift = d.actors.contains { a in
                    a.type == "powerupGift" && (a.props?["power"] ?? 0) == want && a.at[0] >= s.start[0] - 2 && a.at[0] < s.endX
                }
                expect(gift, "\(id): section at \(s.start) has no matching powerupGift")
            }
            let endX = d.boss ? Double(def.map.width) : d.goal[0]
            let xs = ([d.start[0]] + d.checkpoints.map { $0[0] } + [endX]).sorted()
            for (a, b) in zip(xs, xs.dropFirst()) { expect(b - a <= 60, "\(id): checkpoint gap \(a)→\(b) > 60 columns") }
            let orn = d.actors.filter { $0.type == "goldenOrnament" }.compactMap { $0.props?["index"] }.sorted()
            expect(orn == [0, 1, 2], "\(id): ornaments indexed 0,1,2 (got \(orn))")
            expect(def.map.height >= 14 && def.map.height <= 40, "\(id): height \(def.map.height)")
        }
    }

    for id in ["w1-1", "w1-2", "w1-3", "w1-4"] {
        test("testW\(id.dropFirst())Reachable") {
            let manifest = try LevelLoader.manifest(dir: dir)
            guard manifest.levelOrder.contains(id) else { return }  // authored in a later task
            let def = try LevelLoader.load(id: id, dir: dir)
            let r = Reachability.check(def)
            if !def.data.boss { expect(r.goalReachable, "\(id) goal unreachable") }
            expect(r.unreachableOrnaments.isEmpty, "\(id) ornaments unreachable: \(r.unreachableOrnaments)")
            expect(r.unreachablePeppermintCount * 10 <= r.totalPeppermints, "\(id) too many unreachable peppermints \(r.unreachablePeppermintCount)/\(r.totalPeppermints)")
        }
    }
}
