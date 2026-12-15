import Foundation

/// Plays a level with Pom's real physics, checkpoint to checkpoint (always starting from a standstill, like a
/// respawn), and reports how long the quickest route it found takes. Enemies are ignored; tiles, spikes,
/// ropes, wind, powerups, marshmallows, crumbling steps, moving platforms, cannons, bells and gates are not.
/// It plays like an ordinary person: it changes its mind at most every 0.15 s and knows no roll-jump tricks,
/// so "possible" means possible without stunts.
enum Pathfinder {
    struct Leg { let from: Double, to: Double; let seconds: Double?; let furthest: Double; var path: [Spot] = [] }
    /// A place on the route he found, in tiles; `held` when he stands or hangs there.
    struct Spot { let x: Double, y: Double; let held: Bool }
    struct Ridden: Equatable { var index: Int; var t: Double }
    /// The fixed furniture of a level.
    struct Props { var winds: [Actor] = [], springs: [AABB] = [], poppers: [Popper] = [], platforms: [Platform] = [] }
    struct Report {
        var missedMints: [[Double]] = []
        var legs: [Leg] = []
        var missedOrnaments: [Int] = []
        /// Columns of gates he can get past without ringing their bells.
        var openGates: [Int] = []
        /// Stops the route visits although leaving them out is at least 4 s quicker: (column, seconds saved).
        var detours: [(Int, Double)] = []
        var complete: Bool { legs.allSatisfy { $0.seconds != nil } && missedOrnaments.isEmpty && openGates.isEmpty }
        var seconds: Double { legs.compactMap(\.seconds).reduce(0, +) }
    }
    struct Key: Hashable { let a: Int32, b: Int32, c: Int32, d: Int32 }
    struct Node { var pom: Pom; var input: InputState; var pend: Pendulum?; var t: Double; var ride: Ridden? = nil; var parent = -1 }

    static func check(_ def: LevelDefinition, maxNodes: Int = 1_500_000, mints: [[Double]] = []) -> Report {
        ActorRegistry.registerDefaults()
        let data = def.data
        var map = def.map
        for a in data.actors where a.type == "crumble" { map.set(Int(a.at[0]), Int(a.at[1]), .oneWay) }
        for s in data.sections where !data.climb {     // the sled smashes through ice walls
            for c in Int(s.start[0])...Int(s.endX) { for r in 0..<map.height where map.tile(c, r) == .breakable && data.power(at: Double(c)) == .rocketSled { map.set(c, r, .empty) } }
        }
        LevelData.frozenAsPlatforms(&map, data)
        var props = Props()
        props.winds = data.actors.filter { $0.type == "windZone" || $0.type == "candle" || $0.type == "gust" }.compactMap { ActorRegistry.make(kind: $0.type, at: $0.at, props: $0.props) }
        props.springs = data.actors.filter { $0.type == "marshmallow" }.compactMap { ActorRegistry.make(kind: $0.type, at: $0.at, props: $0.props)?.box }
        let others = data.actors.compactMap { ActorRegistry.make(kind: $0.type, at: $0.at, props: $0.props) }
        props.poppers = others.compactMap { $0 as? Popper }; props.platforms = others.compactMap { $0 as? Platform }
        let gates = others.compactMap { $0 as? Gate }
        let bells = data.actors.filter { $0.type == "bell" || $0.type == "snowLauncher" || $0.type == "lever" }
        let ropes = data.ropes.compactMap { Rope(spec: $0) }

        struct Stop { let at: [Double]; let kind: String; var bell: Double? = nil }
        let saves = [data.start] + data.checkpoints.sorted { data.progress($0) < data.progress($1) }
        var points = saves.enumerated().map { Stop(at: $1, kind: $0 == 0 ? "start" : "checkpoint") } + [Stop(at: data.goal, kind: "goal")]
        // Ring a gate's bells on the way from the last checkpoint before it.
        for g in gates.sorted(by: { $0.col < $1.col }) {
            let id = g.props["id"] ?? 0, i = points.firstIndex { $0.bell == nil && $0.at[0] > Double(g.col) } ?? points.count - 1
            points.insert(contentsOf: bells.filter { ($0.props?["id"] ?? 0) == id }.map { Stop(at: $0.at, kind: "bell", bell: id) }, at: i)
        }
        let openMap = map
        var rep = Report()
        // Every stretch, ornament and doubtful peppermint is its own search, so spread them over the cores.
        func spread<T>(_ n: Int, _ work: @escaping (Int) -> T) -> [T] {
            var out = [T?](repeating: nil, count: n); let lock = NSLock()
            DispatchQueue.concurrentPerform(iterations: n) { i in let r = work(i); lock.lock(); out[i] = r; lock.unlock() }
            return out.map { $0! }
        }
        /// The level as it stands on stretch i: gates whose bells are still ahead are shut.
        func mapFor(_ i: Int) -> TileMap {
            var map = openMap
            for g in gates {
                let id = g.props["id"] ?? 0, left = points[(i + 1)...].contains { $0.bell == id }
                if left || !bells.contains(where: { ($0.props?["id"] ?? 0) == id }) { g.setTiles(&map, .solid) }
            }
            return map
        }
        func box(_ s: Stop) -> AABB { ActorRegistry.make(kind: s.kind, at: s.at, props: nil)!.box }
        rep.legs = spread(points.count - 1) { i in
            let a = LevelSession.tileToPx(points[i].at), target = box(points[i + 1]), map = mapFor(i)
            var path: [Spot] = []
            let (secs, far) = leg(from: a, to: target, data: data, map: map, props: props, ropes: ropes, maxNodes: maxNodes, route: { path = $0 })
            return Leg(from: points[i].at[0], to: points[i + 1].at[0], seconds: secs, furthest: far / Tuning.tile, path: path)
        }
        if ProcessInfo.processInfo.environment["QUICK"] != nil { return rep }      // while drawing: only the way through
        // A bell only matters if its gate really is in the way: try to get past with every gate shut.
        var shut = openMap
        for g in gates { g.setTiles(&shut, .solid) }
        let past = spread(gates.count) { i -> Bool in
            let g = gates[i], from = saves.last { $0[0] < Double(g.col) }!
            let beyond = AABB(x: Double(g.col + 6) * Tuning.tile, y: 0, w: 2 * Tuning.tile, h: Double(map.height + 10) * Tuning.tile)
            return leg(from: LevelSession.tileToPx(from), to: beyond, data: data, map: shut, props: props, ropes: ropes, maxNodes: maxNodes, route: { if ProcessInfo.processInfo.environment["ROOMS"] != nil { print("past gate \(g.col):", $0.filter(\.held).map { "\(Int($0.x)),\(Int($0.y.rounded()))" }.joined(separator: " ")) } }).0 != nil
        }
        rep.openGates = zip(gates, past).filter { $1 }.map { $0.0.col }
        // Likewise for checkpoints the signs lead to but the way on doesn't need. (On a climb every branch has to be passed.)
        let quick = spread(data.climb ? 0 : max(0, points.count - 2)) { i -> Double? in
            guard points[i + 1].bell == nil, points[i].bell == nil, let a = rep.legs[i].seconds, let b = rep.legs[i + 1].seconds else { return nil }
            return leg(from: LevelSession.tileToPx(points[i].at), to: box(points[i + 2]), data: data, map: mapFor(i + 1), props: props, ropes: ropes, maxNodes: maxNodes).0.map { a + b - $0 }
        }
        rep.detours = quick.enumerated().compactMap { i, s in s.flatMap { $0 >= 4 ? (Int(points[i + 1].at[0]), $0) : nil } }
        /// Can he get there from one of the last few checkpoints before it?
        func reachable(_ box: AABB, _ at: [Double], tries: Int, nodes: Int) -> Bool {
            saves.filter { data.climb ? $0[1] <= at[1] + 1 : $0[0] <= at[0] + 12 }.suffix(tries).reversed().contains { leg(from: LevelSession.tileToPx($0), to: box, data: data, map: openMap, props: props, ropes: ropes, maxNodes: nodes).0 != nil }
        }
        let orns = data.actors.filter { $0.type == "goldenOrnament" }
        let got = spread(orns.count) { reachable(ActorRegistry.make(kind: orns[$0].type, at: orns[$0].at, props: orns[$0].props)!.box, orns[$0].at, tries: 3, nodes: min(maxNodes, 700_000)) }
        rep.missedOrnaments = zip(orns, got).filter { !$1 }.map { Int($0.0.props?["index"] ?? 0) }
        let ok = spread(mints.count) { reachable(ActorRegistry.make(kind: "peppermint", at: mints[$0], props: nil)!.box, mints[$0], tries: 2, nodes: 250_000) }
        rep.missedMints = zip(mints, ok).filter { !$1 }.map { $0.0 }
        return rep
    }

    /// Jumps where he has to swing out from under a ledge and curl back onto it: possible, but nasty.
    static func hooks(_ l: Leg, _ map: TileMap) -> [Spot] {
        var out: [Spot] = []; let held = l.path.indices.filter { l.path[$0].held }
        for (a, b) in zip(held, held.dropFirst()) where b - a > 1 {
            let p = l.path[a], q = l.path[b], xs = l.path[a...b].map(\.x)
            let above = (Int(p.y.rounded()) + 2)...max(Int(p.y.rounded()) + 2, Int(q.y.rounded()) - 1)
            if q.y - p.y >= 2, above.contains(where: { map.tile(Int(p.x), $0).isSolid }), min(p.x, q.x) - xs.min()! > 0.6 || xs.max()! - max(p.x, q.x) > 0.6 { out.append(p) }
        }
        return out
    }

    /// Signposts for a route: wherever the way on stops being "keep going right", and where it becomes that again.
    static func arrows(_ legs: [Leg], _ def: LevelDefinition) -> [[Double]] {
        var out: [[Double]] = []
        let m = def.map
        func clear(_ c: Int, _ r: Int) -> Bool { c >= 0 && c < m.width && !m.tile(c, r).isSolid && m.tile(c, r) != .spikes }
        for l in legs {
            let p = l.path.filter(\.held)
            var i = 0, last = 0
            while i < p.count - 1 {
                guard let j = p.indices.first(where: { $0 > i && hypot(p[$0].x - p[i].x, p[$0].y - p[i].y) >= 3.2 }) else { break }
                let dx = p[j].x - p[i].x, dy = p[j].y - p[i].y
                var d = (Int((atan2(dy, dx) / (.pi / 4)).rounded()) + 8) % 8
                let feet = Int(p[i].y.rounded()), top = Int(p[j].y.rounded())
                if (1...3).contains(d), top > feet + 2, (feet + 2..<top).contains(where: { m.tile(Int(p[i].x), $0).isSolid }) {
                    // The way up is blocked right here: point to the side he goes round by.
                    let xs = l.path.drop { $0.x != p[i].x || $0.y != p[i].y }.prefix { $0.x != p[j].x || $0.y != p[j].y }.map(\.x)
                    d = (xs.max() ?? 0) - p[i].x > p[i].x - (xs.min() ?? 0) ? 0 : 4
                }
                defer { i = j; last = d }
                if d == 0 && last == 0 || d == last && d != 0 && (out.last.map { hypot($0[0] - p[i].x, $0[1] - p[i].y) < 9 } ?? false) { continue }
                // Nearly the same way as the sign he has just passed: it would only be clutter.
                if let o = out.last, hypot(o[0] - p[i].x, o[1] - p[i].y) < 14, [0, 1, 7].contains((d - Int(o[2]) + 8) % 8) { continue }
                if !def.data.climb && def.data.power(at: p[i].x) == .rocketSled { continue }
                let c = Int(p[i].x), base = Int(p[i].y.rounded())
                // Never on the far side of a ceiling: everything between his feet and the sign must be open.
                guard let r = [2, 3, 1].map({ base + $0 }).first(where: { (base...$0).allSatisfy { clear(c, $0) } }) else { continue }
                if out.contains(where: { abs($0[0] - Double(c)) < 3 && abs($0[1] - Double(r)) < 3 }) { continue }
                out.append([Double(c), Double(r), Double(d)])
            }
        }
        return out
    }

    static let actions: [InputState] = {
        func i(_ x: Double, _ y: Double = 0, jump: Bool = false, roll: Bool = false) -> InputState {
            var s = InputState(); s.moveX = x; s.moveY = y; s.jumpHeld = jump; s.rollHeld = roll; return s
        }
        return [i(1), i(1, jump: true), i(1, roll: true), i(-1), i(-1, jump: true), i(0, jump: true), i(0), i(0, 1), i(0, -1), i(1, 1), i(0, -1, jump: true)]
    }()

    static func leg(from: Vec2, to target: AABB, data: LevelData, map: TileMap, props: Props, ropes: [Rope], maxNodes: Int, route: (([Spot]) -> Void)? = nil) -> (Double?, Double) {
        var map = map, ropes = ropes
        let winds = props.winds, springs = props.springs, plats = props.platforms
        func close(_ p: Platform, _ x: Double, _ y: Double) -> Bool { let r = p.sweep; return x > r.minX - 900 && x < r.maxX + 900 && (!data.climb || y > r.minY - 560 && y < r.maxY + 700) }
        let macro = 18                                 // frames each choice is held
        func h(_ p: Pom) -> Double {
            let dx = target.center.x - p.body.box.center.x
            return max(0, abs(dx) - 30) / 560 * (data.climb ? 0.8 : 1.7) + abs(target.minY - p.body.box.minY) / (data.climb ? 420 : 900)
        }
        func key(_ n: Node) -> Key {
            let b = n.pom.body
            var st: Int32 = 0
            switch n.pom.state { case .normal: st = 0; case .rolling: st = 1; case .climbing(let r): st = Int32(10 + 2 * r); case .swinging(let r): st = Int32(11 + 2 * r); case .dead: st = 3 }
            if let f = n.pom.flight { st = f.wait > 0 ? 4 + 1000 * Int32(1 + f.wait * 24) : 5 }
            let flags: Int32 = (n.input.jumpHeld ? 1 : 0) + (n.pom.puffUsed ? 2 : 0) + (b.onGround ? 4 : 0) + (n.input.rollHeld ? 8 : 0)
            let sw = n.pend.map { Int32(($0.angle * 8).rounded()) * 64 + Int32(($0.angVel * 3).rounded()) } ?? 0
            // Platforms run on the clock, so near them it matters when he is somewhere, not just where.
            var when: Int32 = 0
            var loop = 0.0                             // how long until everything nearby is back where it was
            for p in plats where p.timed && close(p, b.box.x, b.box.y) { let q = p.props["period"] ?? (p is Twinkle ? 4 : 6); loop = loop == 0 || loop == q ? q : Platform.cycle }
            for w in winds { if let q = w.props["period"], b.box.y > w.box.minY - 400, b.box.y < w.box.maxY + 200 { loop = loop == 0 || loop == q ? q : Platform.cycle } }
            if loop > 0 { when = 1 + Int32(n.t.truncatingRemainder(dividingBy: loop) * 4) }
            if data.plane { when = 1 + Int32(n.t * 4) }
            if let r = n.ride { when += Int32(100 + r.index * 200) + Int32(r.t * 4) }
            return Key(a: Int32(b.box.x / 22), b: Int32((b.box.y + 1000) / 22), c: Int32(b.vel.x / 170) * 100 + Int32(b.vel.y / 220) + sw * 10_000, d: (st * 16 + flags) &+ when &* 20_000)
        }
        let powers = (0...(data.climb ? map.height : map.width)).map { data.power(at: Double($0) + 0.5) }
        func powerIndex(_ b: AABB) -> Int { min(powers.count - 1, max(0, Int((data.climb ? b.minY + 1 : b.center.x) / Tuning.tile))) }
        let pit = data.climb ? from.y - LevelSession.fallRows * Tuning.tile : -60      // dropped too far

        var start = Node(pom: Pom(at: from), input: InputState(), pend: nil, t: 0)
        let view0 = Plane.viewStart(from.x), viewEnd = max(0, map.pixelWidth - Tuning.planeView)
        if data.plane { start.pom.plane = data.scroll; start.pom.body.vel.x = data.scroll }
        start.pom.power = powers[powerIndex(start.pom.body.box)]
        var heap = Heap(); var nodes = [start]; var seen: Set<Key> = [key(start)]
        heap.push(h(start.pom), 0)
        var far = from.x, closest = (Vec2.zero, Double.infinity)      // for reports: the nearest place he could stand
        while let (_, idx) = heap.pop() {
            let n = nodes[idx]
            let near = plats.indices.filter { close(plats[$0], n.pom.body.box.x, n.pom.body.box.y) }
            let aboard = n.pom.flight != nil
            for act in actions {
                if aboard && act.moveY != 0 || aboard && act.rollHeld || aboard && act.jumpHeld && act.moveX != 0 { continue }   // in a cannon: just choose where to steer next, or bail out with Jump
                let drop = act.moveY < 0 && act.jumpHeld       // down through a candy-cane platform
                if drop { guard case .normal = n.pom.state, n.pom.body.onGround, n.pom.body.groundTile == .oneWay, !n.input.jumpHeld else { continue } }
                if !data.plane { switch n.pom.state {
                case .climbing: if act.rollHeld { continue }
                case .swinging: if act.rollHeld || act.moveY != 0 { continue }
                default: if act.moveY != 0 && !drop || (act.rollHeld && !n.pom.body.onGround) { continue }
                } }
                if n.pom.isRolling && act.jumpHeld { continue }
                if data.plane && (act.rollHeld || act.moveY < 0 && act.jumpHeld) { continue }
                var m = n; var prev = n.input; var ok = true, reached = false
                var active = -1
                if case .swinging(let r) = m.pom.state, let p = m.pend { ropes[r].pendulum = p; active = r }
                for _ in 0..<macro {
                    let e = act.withEdges(previous: prev); prev = act
                    m.pom.power = powers[powerIndex(m.pom.body.box)]
                    var lift = 0.0, push = 0.0
                    if m.pom.power == .gustScarf || !winds.isEmpty { for w in winds where abs(w.box.center.x - m.pom.body.box.center.x) < 800 + w.box.w { lift += w.lift(for: m.pom.body.box, clock: m.t + Tuning.step); push += w.push(for: m.pom.body.box, clock: m.t + Tuning.step) } }
                    let feet = m.pom.body.box.minY, oldRide = m.ride
                    if let r = m.ride { m.ride = r.t + Tuning.step >= plats[r.index].rideLength! ? nil : Ridden(index: r.index, t: r.t + Tuning.step) }
                    let t0 = m.t, t1 = m.t + Tuning.step
                    func was(_ i: Int) -> AABB? { plats[i].rect(t0, ride: oldRide?.index == i ? oldRide!.t : nil) }
                    func isNow(_ i: Int) -> AABB? { plats[i].rect(t1, ride: m.ride?.index == i ? m.ride!.t : nil) }
                    if let i = m.pom.platform { Platforms.carry(&m.pom, from: was(i), to: isNow(i), map: &map) }
                    let standing = m.pom.platform
                    let bottom = m.pom.body.box.minY
                    _ = m.pom.step(e, dt: Tuning.step, map: &map, ropes: &ropes, windLift: lift)
                    Gusts.blow(&m.pom, push, map: &map)
                    if data.plane && !Plane.keep(&m.pom, view: min(viewEnd, view0 + data.scroll * (m.t + Tuning.step)), map: &map) { ok = false; break }
                    var held = false
                    for i in near {
                        guard let a = was(i), let b = isNow(i), Platforms.lands(m.pom, prevBottom: i == standing ? bottom : feet, from: i == standing ? b : a, to: b) else { continue }
                        held = true; _ = Platforms.settle(&m.pom, on: i, at: b)
                        if plats[i].rideLength != nil && m.ride?.index != i { m.ride = Ridden(index: i, t: 0) }
                        break
                    }
                    if !held { m.pom.platform = nil }
                    for c in props.poppers where c.box.intersects(m.pom.body.box) { _ = c.load(&m.pom) }
                    if case .swinging(let r) = m.pom.state { active = r }
                    for s in springs where m.pom.body.vel.y <= 0 && bottom >= s.maxY - 14 && s.intersects(m.pom.body.box) {
                        m.pom.launch(act.jumpHeld ? Tuning.marshmallowHoldVel : Tuning.marshmallowVel)
                    }
                    m.t += Tuning.step
                    if m.pom.hearts < Tuning.maxHearts || m.pom.body.box.maxY < pit { ok = false; break }
                    if m.pom.body.box.intersects(target) { reached = true; break }
                }
                if case .swinging(let r) = m.pom.state { m.pend = ropes[r].pendulum } else { m.pend = nil }
                if active >= 0 { ropes[active].pendulum = Pendulum(angle: 0, angVel: 0, length: ropes[active].length) }
                guard ok else { continue }
                if reached {
                    if let route {
                        var out = [Spot(x: target.center.x / Tuning.tile, y: target.minY / Tuning.tile, held: true)], c = idx
                        while c >= 0 {
                            let p = nodes[c].pom
                            var held = p.body.onGround
                            switch p.state { case .climbing, .swinging: held = true; default: break }
                            out.append(Spot(x: p.body.box.center.x / Tuning.tile, y: p.body.box.minY / Tuning.tile, held: held)); c = nodes[c].parent
                        }
                        route(out.reversed())
                    }
                    return (m.t, target.center.x)
                }
                m.input = act; m.parent = idx
                far = max(far, m.pom.body.box.center.x)
                if m.pom.body.onGround { let q = Vec2(x: (m.pom.body.box.center.x / Tuning.tile).rounded(.down), y: (m.pom.body.box.minY / Tuning.tile).rounded()), d = abs(q.x - target.center.x / Tuning.tile) + 3 * abs(q.y - target.minY / Tuning.tile); if d < closest.1 { closest = (q, d) } }
                guard m.pom.body.box.center.x < target.maxX + 24 * Tuning.tile else { continue }
                if data.climb { guard m.pom.body.box.minY < target.maxY + 9 * Tuning.tile else { continue } }
                guard seen.insert(key(m)).inserted else { continue }
                nodes.append(m); heap.push(m.t + h(m.pom), nodes.count - 1)
            }
            if nodes.count > maxNodes { break }
        }
        if maxNodes > 250_000, ProcessInfo.processInfo.environment["ROOMS"] != nil { print("    stuck: nearest footing column \(Int(closest.0.x)) row \(Int(closest.0.y)), target column \(Int(target.center.x / Tuning.tile)) row \(Int(target.minY / Tuning.tile)), \(nodes.count) states") }
        return (nil, far)
    }

    struct Heap {
        var a: [(Double, Int)] = []
        mutating func push(_ p: Double, _ i: Int) {
            a.append((p, i)); var c = a.count - 1
            while c > 0, a[c].0 < a[(c - 1) / 2].0 { a.swapAt(c, (c - 1) / 2); c = (c - 1) / 2 }
        }
        mutating func pop() -> (Double, Int)? {
            guard let top = a.first else { return nil }
            let l = a.removeLast(); if a.isEmpty { return top }
            a[0] = l; var p = 0
            while true {
                var m = p; let x = 2 * p + 1
                if x < a.count, a[x].0 < a[m].0 { m = x }
                if x + 1 < a.count, a[x + 1].0 < a[m].0 { m = x + 1 }
                if m == p { return top }
                a.swapAt(p, m); p = m
            }
        }
    }
}
