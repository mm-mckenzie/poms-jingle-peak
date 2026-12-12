import Foundation

/// Prints a reachability report for every level in Resources/worlds.json.
/// plus a play-through of its route by the Pathfinder. Usage: levelcheck Resources [level-id …]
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
        let only = CommandLine.arguments.dropFirst(2)
        for id in only.isEmpty ? manifest.levelOrder : Array(only) {
            do {
                let def = try LevelLoader.load(id: id, dir: dir)
                let orn = def.data.actors.filter { $0.type == "goldenOrnament" }.count
                if def.data.boss {
                    let r = Reachability.check(def)
                    print("\(id) boss arena, ornaments \(orn - r.unreachableOrnaments.count)/\(orn)")
                    if !r.unreachableOrnaments.isEmpty { failed = true }
                    continue
                }
                let r = Reachability.check(def, checkpointsReachable: true), p = Pathfinder.check(def, maxNodes: ProcessInfo.processInfo.environment["NODES"].flatMap { Int($0) } ?? 1_500_000, mints: r.doubtful)
                print("\(id) \(p.complete ? "OK" : "FAILED"): \(def.map.width) columns, quickest route \(Int(p.seconds))s over \(p.legs.count) legs, ornaments \(orn - p.missedOrnaments.count)/\(orn), peppermints \(r.totalPeppermints - p.missedMints.count)/\(r.totalPeppermints)")
                for l in p.legs where l.seconds == nil { print("    BLOCKED between column \(Int(l.from)) and \(Int(l.to)): got as far as \(Int(l.furthest))") }
                for c in p.openGates { print("    GATE at column \(c) can be passed without ringing its bells") }
                for d in p.detours { print("    detour: the stop at column \(d.0) can be skipped, saving \(Int(d.1))s") }
                if !p.missedOrnaments.isEmpty { print("    ornaments out of reach: \(p.missedOrnaments)") }
                if !p.missedMints.isEmpty { print("    peppermints out of reach:", p.missedMints.map { "\(Int($0[0])),\(Int($0[1]))" }.joined(separator: " ")) }
                for l in p.legs { for h in Pathfinder.hooks(l, def.map) { print("    hook jump at \(Int(h.x)),\(Int(h.y))") } }
                if let f = ProcessInfo.processInfo.environment["PATHS"] {   // the route, for looking at
                    let pts = p.legs.flatMap(\.path).map { String(format: "%.1f %.1f", $0.x, $0.y) }.joined(separator: "\n")
                    try pts.write(toFile: "\(f)/\(id).path", atomically: true, encoding: .utf8)
                }
                if !p.complete { failed = true }
                else if ProcessInfo.processInfo.environment["ARROWS"] != nil {
                    let a = Pathfinder.arrows(p.legs, def)
                    let text = "[" + a.map { "[\(Int($0[0])),\(Int($0[1])),\(Int($0[2]))]" }.joined(separator: ",") + "]\n"
                    try text.write(to: dir.appendingPathComponent("levels/\(id).arrows.json"), atomically: true, encoding: .utf8)
                    print("    \(a.count) signposts")
                }
            } catch {
                print("\(id) LOAD ERROR: \(error)"); failed = true
            }
        }
        exit(failed ? 1 : 0)
    }
}
