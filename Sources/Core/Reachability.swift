import Foundation

public struct ReachReport: Equatable {
    public var goalReachable: Bool
    public var unreachableOrnaments: [Int]
    public var unreachablePeppermintCount: Int
    public var totalPeppermints: Int
    /// Where those peppermints are.
    public var doubtful: [[Double]] = []
}

/// Approximate static check that a level can be finished and its collectibles reached,
/// using Pom's jump envelope rather than a full simulation.
public enum Reachability {
    struct Ctx { let maxUp: Int; let bonus: Int; let sled: Bool; let scarf: Bool }
    enum Node: Hashable { case ground(Int, Int), rope(Int, Int, Int), swing(Int), air(Int, Int) }

    static func baseReach(_ dy: Int) -> Int? {
        switch dy {
        case 4...: return nil
        case 3: return 2
        case 2: return 4
        case 1, 0: return 5
        case -1, -2: return 6
        default: return 7
        }
    }

    /// `checkpointsReachable`: also start from every checkpoint (when the Pathfinder has proven the route).
    public static func check(_ def: LevelDefinition, checkpointsReachable: Bool = false) -> ReachReport {
        var map = def.map
        let data = def.data
        for a in data.actors where a.type == "crumble" && a.at.count >= 2 { map.set(Int(a.at[0]), Int(a.at[1]), .oneWay) }
        LevelData.frozenAsPlatforms(&map, data)
        var flights: [(Int, Int)] = []
        for a in data.actors where a.at.count >= 2 {
            switch ActorRegistry.make(kind: a.type, at: a.at, props: a.props) {
            case let p as Platform:
                for k in 0...48 {
                    let t = Double(k) / 48
                    guard let r = p.rect(t * (p.props["period"] ?? 6), ride: p.rideLength.map { _ in t * ((p as? Ride)?.travel ?? 1) }) else { continue }
                    let row = Int((r.maxY / Tuning.tile).rounded()) - 1
                    for c in Int((r.minX / Tuning.tile).rounded())..<max(1, Int((r.maxX / Tuning.tile).rounded())) where map.tile(c, row) == .empty { map.set(c, row, .oneWay) }
                }
            case let c as Popper:
                for k in 0...20 {
                    let t = Double(k) / 20 * (c.props["time"] ?? 1)
                    let x = Int((c.box.center.x + c.velocity.x * t) / Tuning.tile), y = Int((c.box.center.y + c.velocity.y * t) / Tuning.tile)
                    if map.tile(x, y).isSolid { break }
                    flights.append((x, y))
                }
            default: break
            }
        }
        let springs = Set(data.actors.filter { $0.type == "marshmallow" && $0.at.count >= 2 }.map { [Int($0.at[0]), Int($0.at[1])] })
        let ropes = data.ropes.filter { $0.at.count >= 2 }
        let zones = data.actors.filter { ($0.type == "windZone" || $0.type == "candle") && $0.at.count >= 2 }

        let powers = (0...(data.climb ? map.height : map.width) + 3).map { data.power(at: Double($0)) }
        func ctx(_ c: Int, _ r: Int) -> Ctx {
            // The latest gift at or before this spot decides the power (a second gift switches it).
            switch powers[min(powers.count - 1, max(0, data.climb ? r : c))] {
            case .gustScarf: return Ctx(maxUp: 6, bonus: 9, sled: false, scarf: true)
            case .rocketSled: return Ctx(maxUp: 3, bonus: 3, sled: true, scarf: false)
            case .stickyMittens, .jingleBoots, nil: return Ctx(maxUp: 3, bonus: 1, sled: false, scarf: false)
            }
        }
        /// No need to look further down than this for places to land.
        let drop = data.climb ? 14 : map.height
        func solid(_ c: Int, _ r: Int, _ x: Ctx) -> Bool {
            let t = map.tile(c, r)
            if x.sled && t == .breakable { return false }
            return t.isSolid
        }
        func standable(_ c: Int, _ r: Int, _ x: Ctx) -> Bool {
            guard c >= 0, c < map.width, r >= 0, r < map.height + 2 else { return false }
            let below = map.tile(c, r - 1)
            return !solid(c, r, x) && map.tile(c, r) != .spikes && !solid(c, r + 1, x)
                && (solid(c, r - 1, x) || below == .oneWay)
        }
        func reach(_ dy: Int, _ x: Ctx) -> Int? {
            guard dy <= x.maxUp else { return nil }
            if dy > 3 { return max(1, 2 + x.bonus - 2 * (dy - 3)) }
            return baseReach(dy).map { $0 + x.bonus }
        }
        /// Some parabola from (c,r) to (c2,r2) with apex ≤ maxUp keeps Pom's two cells clear.
        func arcClear(_ c: Int, _ r: Int, _ c2: Int, _ r2: Int, _ x: Ctx) -> Bool {
            let dx = Double(c2 - c), dy = Double(r2 - r)
            var heights: [Double] = dy < 0 ? [0] : []
            var h = max(dy, 0) + 0.5
            while h <= Double(x.maxUp) + 0.6 { heights.append(h); h += 1 }
            for H in heights {
                let B = H == 0 ? 0 : 2 * H + 2 * (H * (H - dy)).squareRoot()
                let A = B - dy
                var ok = true
                for i in 1..<16 {
                    let t = Double(i) / 16
                    let y = Double(r) + B * t - A * t * t
                    let col = Int(floor(Double(c) + 0.5 + dx * t))
                    let row = Int(floor(y + 0.05))
                    if solid(col, row, x) || solid(col, row + 1, x) { ok = false; break }
                }
                if ok { return true }
            }
            return false
        }

        // Start: first standable cell at or below the start tile.
        let sc = Int(data.start[0]); var sr = Int(data.start.count > 1 ? data.start[1] : 0)
        while sr > 0 && !standable(sc, sr, ctx(sc, sr)) { sr -= 1 }

        var seen: Set<Node> = [.ground(sc, sr)]
        var queue: [Node] = [.ground(sc, sr)]
        for f in flights { let n = Node.air(f.0, f.1); if seen.insert(n).inserted { queue.append(n) } }
        func visit(_ n: Node) { if seen.insert(n).inserted { queue.append(n) } }
        if checkpointsReachable { for c in data.checkpoints { visit(.ground(Int(c[0]), Int(c[1]))) } }

        /// Jump/fall edges from a launch point to standable cells.
        func jumpsFrom(_ c: Int, _ r: Int, checkArc: Bool, spring: Bool = false) {
            let x = spring ? Ctx(maxUp: 6, bonus: 4, sled: false, scarf: false) : ctx(c, r)
            let maxDx = (reach(-3, x) ?? 8)
            for c2 in max(0, c - maxDx)...min(map.width - 1, c + maxDx) {
                for r2 in max(0, r - drop)...min(map.height + 1, r + x.maxUp) {
                    if c2 == c && r2 == r { continue }
                    guard let rr = reach(r2 - r, x), abs(c2 - c) <= rr else { continue }
                    guard standable(c2, r2, ctx(c2, r2)) || standable(c2, r2, x) else { continue }
                    if checkArc && !arcClear(c, r, c2, r2, x) { continue }
                    visit(.ground(c2, r2))
                }
            }
            // Ropes within jump reach.
            for (i, rp) in ropes.enumerated() {
                let rc = Int(rp.at[0]), top = Int(rp.at[1]), len = Int(rp.length.rounded())
                if rp.kind == "climb" {
                    for rr in (top - len + 1)...top {
                        if let k = reach(rr - r, x), abs(rc - c) <= k { visit(.rope(i, rc, rr)) }
                    }
                } else {
                    let tipRow = top - len
                    if let k = reach(tipRow - r, x), abs(rc - c) <= k { visit(.swing(i)) }
                }
            }
            // Wind zones lift Pom when the scarf is active.
            if x.scarf || data.climb {
                for z in zones where x.scarf || z.type == "candle" {
                    let zc = Int(z.at[0]), zr = Int(z.at[1])
                    let w = Int(z.props?["w"] ?? 1), h = Int(z.props?["h"] ?? 4)
                    let near = c >= zc - 3 && c < zc + w + 3 && r <= zr + h && r >= zr - 2
                    if near { visit(.air(zc + w / 2, zr + h)) }
                }
            }
        }

        while let n = queue.popLast() {
            switch n {
            case .ground(let c, let r):
                jumpsFrom(c, r, checkArc: true)
                if springs.contains([c, r]) { jumpsFrom(c, r, checkArc: false, spring: true) }
                // Snowball roll: slide along the floor through 1-tile-high gaps to the next standing spot.
                for dir in [-1, 1] {
                    var c2 = c + dir
                    while abs(c2 - c) <= 12, c2 >= 0, c2 < map.width {
                        let x = ctx(c2, r)
                        if solid(c2, r, x) || map.tile(c2, r) == .spikes || !(solid(c2, r - 1, x) || map.tile(c2, r - 1) == .oneWay) { break }
                        if standable(c2, r, x) { visit(.ground(c2, r)); break }
                        c2 += dir
                    }
                }
            case .rope(let i, let c, _):
                let rp = ropes[i]; let top = Int(rp.at[1]), len = Int(rp.length.rounded())
                for rr in (top - len + 1)...top { visit(.rope(i, c, rr)) }
                for rr in (top - len + 1)...top { jumpsFrom(c, rr, checkArc: false) }
            case .swing(let i):
                let rp = ropes[i]; let rc = Int(rp.at[0]); let tipRow = Int(rp.at[1]) - Int(rp.length.rounded())
                let span = Int(rp.length.rounded()) + 5
                for c2 in max(0, rc - span)...min(map.width - 1, rc + span) {
                    for r2 in max(0, tipRow - drop)...(tipRow + 3) where standable(c2, r2, ctx(c2, r2)) { visit(.ground(c2, r2)) }
                }
                for (j, o) in ropes.enumerated() where j != i && o.kind == "swing" {
                    let oTip = Int(o.at[1]) - Int(o.length.rounded())
                    if abs(Int(o.at[0]) - rc) <= span && oTip <= tipRow + 3 { visit(.swing(j)) }
                }
                jumpsFrom(rc, tipRow, checkArc: false)
            case .air(let c, let r):
                for c2 in max(0, c - 12)...min(map.width - 1, c + 12) {
                    for r2 in max(0, r - drop)...(r + 1) where standable(c2, r2, ctx(c2, r2)) || standable(c2, r2, ctx(c, r)) {
                        visit(.ground(c2, r2))
                    }
                }
            }
        }

        // Points Pom can occupy: ground nodes (plus jump height), rope cells, swing tips, air nodes.
        var grounds: [(Int, Int)] = [], others: [(Int, Int)] = []
        for n in seen {
            switch n {
            case .ground(let c, let r):
                grounds.append((c, r))
                if springs.contains([c, r]) { for up in 4...7 { others.append((c, r + up)) } }
            case .rope(_, let c, let r): others.append((c, r))
            case .swing(let i):
                // Pom hangs from the rope tip, which sweeps an arc up to the pendulum clamp (±1.35 rad).
                let rp = ropes[i]
                for k in -6...6 {
                    let th = Double(k) / 6 * 1.3
                    others.append((Int((rp.at[0] + rp.length * sin(th)).rounded()), Int((rp.at[1] - rp.length * cos(th)).rounded())))
                }
            case .air(let c, let r): others.append((c, r))
            }
        }
        func itemReachable(_ at: [Double]) -> Bool {
            let c = Int(at[0]), r = Int(at.count > 1 ? at[1] : 0)
            if data.plane { return !map.tile(c, r).isSolid }
            for (gc, gr) in grounds {
                let up = ctx(gc, gr).maxUp + 1
                if abs(c - gc) <= 3 && r - gr <= up && r - gr >= -1 { return true }
            }
            for (oc, or) in others where abs(c - oc) <= 2 && abs(r - or) <= 2 { return true }
            return false
        }

        let ornaments = data.actors.filter { $0.type == "goldenOrnament" }
        let mints = data.actors.filter { $0.type == "peppermint" }
        let goalOK = data.boss ? true : itemReachable(data.goal)
        return ReachReport(
            goalReachable: goalOK,
            unreachableOrnaments: ornaments.filter { !itemReachable($0.at) }.map { Int($0.props?["index"] ?? 0) }.sorted(),
            unreachablePeppermintCount: mints.filter { !itemReachable($0.at) }.count,
            totalPeppermints: mints.count,
            // Walls he can climb with the mittens aren't modelled here, so leave those to the Pathfinder.
            doubtful: mints.filter { !itemReachable($0.at) || data.power(at: data.progress($0.at)) == .stickyMittens }.map(\.at))
    }
}
