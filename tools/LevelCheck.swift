import Foundation

/// Prints a reachability report for every level in Resources/worlds.json.
/// Exits 1 if any goal or Golden Ornament is unreachable.
@main
enum LevelCheck {
    static func main() {
        let dir = URL(fileURLWithPath: CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "Resources")
        ActorRegistry.registerDefaults()
        guard let manifest = try? LevelLoader.manifest(dir: dir) else {
            print("LevelCheck: no worlds.json in \(dir.path), skipping"); exit(0)
        }
        var failed = false
        for id in manifest.levelOrder {
            do {
                let def = try LevelLoader.load(id: id, dir: dir)
                let r = Reachability.check(def)
                let orn = def.data.actors.filter { $0.type == "goldenOrnament" }.count
                let ornOK = r.unreachableOrnaments.isEmpty
                print("\(id) goal:\(r.goalReachable ? "OK" : "UNREACHABLE") ornaments:\(ornOK ? "OK" : "MISSING \(r.unreachableOrnaments)")(\(orn - r.unreachableOrnaments.count)/\(orn)) peppermints:\(r.totalPeppermints - r.unreachablePeppermintCount)/\(r.totalPeppermints)")
                if !r.goalReachable || !ornOK { failed = true }
            } catch {
                print("\(id) LOAD ERROR: \(error)"); failed = true
            }
        }
        exit(failed ? 1 : 0)
    }
}
