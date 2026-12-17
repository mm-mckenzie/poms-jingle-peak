import Foundation
import CryptoKit

/// Golden replays for the browser version: plays every level with the Mac rules from its start and from every
/// checkpoint, with seeded made-up input, and writes what happened so the JavaScript rules can be held to it.
/// Usage: record <Resources dir> <out dir> [level ids…]

struct SplitMix { var s: UInt64; mutating func next() -> UInt64 { s &+= 0x9E3779B97F4A7C15; var z = s; z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9; z = (z ^ (z >> 27)) &* 0x94D049BB133111EB; return z ^ (z >> 31) }
    mutating func int(_ n: Int) -> Int { Int(next() % UInt64(n)) } }

/// Input as bits: 0/1 left/right, 2/3 up/down (moveY ±1), 4 jump, 5 roll, 6 whip, 7 alt jump, 8 alt roll.
func input(_ m: Int) -> InputState {
    var s = InputState()
    s.moveX = (m & 2 != 0 ? 1 : 0) - (m & 1 != 0 ? 1 : 0)
    s.moveY = (m & 4 != 0 ? 1 : 0) - (m & 8 != 0 ? 1 : 0)
    s.jumpHeld = m & 16 != 0; s.rollHeld = m & 32 != 0; s.whipHeld = m & 64 != 0
    s.altJumpHeld = m & 128 != 0; s.altRollHeld = m & 256 != 0
    return s
}

let R = 2, L = 1, U = 4, D = 8, J = 16, RO = 32, W = 64, AJ = 128, AR = 256
let plain: [(Int, Int)] = [(R, 6), (R | J, 6), (R | RO, 3), (R | W, 2), (J, 1), (W, 1), (L, 1), (L | J, 1), (0, 1),
                           (U, 1), (D, 1), (D | J, 1), (R | U, 1), (R | AJ, 1), (R | AR, 1), (U | J, 1)]
let boss: [(Int, Int)] = [(R, 3), (L, 3), (R | J, 3), (L | J, 3), (W, 4), (R | W, 2), (L | W, 2), (D | J, 1), (J, 2), (RO | R, 1), (RO | L, 1), (0, 1)]

func stream(seed: UInt64, steps: Int, table: [(Int, Int)]) -> [[Int]] {
    var g = SplitMix(s: seed), out: [[Int]] = [], n = 0
    let total = table.reduce(0) { $0 + $1.1 }
    while n < steps {
        var pick = g.int(total), m = 0
        for (bits, w) in table { if pick < w { m = bits; break }; pick -= w }
        let len = min(steps - n, 18 + g.int(55))
        out.append([len, m]); n += len
    }
    return out
}

func r(_ v: Double) -> Double { v }
func stateName(_ s: PomState) -> String {
    switch s { case .normal: return "normal"; case .rolling: return "rolling"; case .climbing(let i): return "climbing:\(i)"
    case .swinging(let i): return "swinging:\(i)"; case .dead: return "dead" }
}

func sample(_ s: LevelSession, step: Int, full: Bool) -> [String: Any] {
    let b = s.pom.body
    var d: [String: Any] = ["step": step, "t": s.time, "x": b.box.x, "y": b.box.y, "vx": b.vel.x, "vy": b.vel.y,
        "state": stateName(s.pom.state), "hearts": s.pom.hearts, "mints": s.peppermints, "orn": s.ornaments.sorted(),
        "power": s.pom.power?.rawValue ?? "", "done": s.completed, "alive": s.actors.filter(\.alive).count,
        "ax": s.actors.reduce(0) { $0 + $1.box.x }, "ay": s.actors.reduce(0) { $0 + $1.box.y },
        "cx": s.lastCheckpoint.x, "cy": s.lastCheckpoint.y, "n": s.actors.count]
    if let v = s.view { d["view"] = v }
    if full { d["actors"] = s.actors.map { [$0.kind, $0.box.x, $0.box.y, $0.vel.x, $0.vel.y, $0.alive ? 1 : 0] as [Any] } }
    return d
}

func hash(_ urls: [URL]) -> String {
    var h = SHA256()
    for u in urls { h.update(data: (try? Data(contentsOf: u)) ?? Data()) }
    return h.finalize().map { String(format: "%02x", $0) }.joined()
}

let args = CommandLine.arguments
let res = URL(fileURLWithPath: args[1]), out = URL(fileURLWithPath: args[2])
ActorRegistry.registerDefaults()
let core = try! FileManager.default.contentsOfDirectory(atPath: "Sources/Core").filter { $0.hasSuffix(".swift") }.sorted().map { URL(fileURLWithPath: "Sources/Core/\($0)") }
let coreHash = hash(core)
let manifest = try! LevelLoader.manifest(dir: res)
var ids = manifest.worlds.flatMap { $0.levels.map(\.id) }
if args.count > 3 { ids = Array(args[3...]) }
try? FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)

for id in ids {
    let def = try! LevelLoader.load(id: id, dir: res)
    let lv = res.appendingPathComponent("levels")
    var runs: [[String: Any]] = []
    let starts = [-1] + Array(def.data.checkpoints.indices)
    for (k, cp) in starts.enumerated() {
        for (variant, invincible) in (def.data.boss ? [(0, false), (1, true), (2, false), (3, true), (4, false), (5, true), (6, false), (7, true)] : [(0, false), (1, true)]) {
            let seed = UInt64(abs(id.hashValueStable)) &* 1000 &+ UInt64(k * 10 + variant)
            let steps = def.data.boss ? 3600 : 1200
            let ins = stream(seed: seed, steps: steps, table: def.data.boss ? boss : plain)
            let s = LevelSession(def: def)
            s.invincible = invincible
            if cp >= 0 { s.begin(atCheckpoint: cp) }
            var samples: [[String: Any]] = [sample(s, step: 0, full: true)]
            var prev = InputState(), n = 0
            for seg in ins { for _ in 0..<seg[0] {
                let i = input(seg[1]).withEdges(previous: prev); prev = input(seg[1])
                s.step(i, dt: Tuning.step); n += 1
                if n % 30 == 0 { samples.append(sample(s, step: n, full: n % 600 == 0)) }
            } }
            runs.append(["checkpoint": cp, "invincible": invincible, "inputs": ins, "samples": samples])
        }
    }
    let doc: [String: Any] = ["level": id, "core": coreHash,
        "levelHash": hash(["json", "txt", "arrows.json"].map { lv.appendingPathComponent("\(id).\($0)") }), "runs": runs]
    let data = try! JSONSerialization.data(withJSONObject: doc, options: [.sortedKeys])
    let tmp = out.appendingPathComponent("\(id).json")
    try! data.write(to: tmp)
    let gz = Process(); gz.executableURL = URL(fileURLWithPath: "/usr/bin/gzip"); gz.arguments = ["-9", "-n", "-f", tmp.path]
    try! gz.run(); gz.waitUntilExit()
    print("\(id): \(runs.count) runs, \(data.count / 1024) KB")
}

extension String {
    /// A hash that is the same on every run (Swift's own is randomised per process).
    var hashValueStable: Int64 { var h: Int64 = 5381; for b in utf8 { h = (h &* 33) &+ Int64(b) }; return h & 0xFFFFFFFF }
}
