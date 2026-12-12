import Foundation

/// Plays a level with Pom's real physics, checkpoint to checkpoint (always starting from a standstill, like a
/// respawn), and reports how long the quickest route it found takes. Enemies are ignored; tiles, spikes,
/// ropes, wind, powerups, marshmallows and crumbling steps are not.
enum Pathfinder {
    struct Leg { let from: Double, to: Double; let seconds: Double?; let furthest: Double }
    struct Report {
        var legs: [Leg] = []
        var missedOrnaments: [Int] = []
        var complete: Bool { legs.allSatisfy { $0.seconds != nil } && missedOrnaments.isEmpty }
        var seconds: Double { legs.compactMap(\.seconds).reduce(0, +) }
    }
    struct Key: Hashable { let a: Int32, b: Int32, c: Int32, d: Int32 }
    struct Node { var pom: Pom; var input: InputState; var pend: Pendulum?; var t: Double }

    static func check(_ def: LevelDefinition, maxNodes: Int = 1_500_000) -> Report {
        ActorRegistry.registerDefaults()
        let data = def.data
        var map = def.map
        for a in data.actors where a.type == "crumble" { map.set(Int(a.at[0]), Int(a.at[1]), .oneWay) }
        for s in data.sections {                       // the sled smashes through ice walls
            for c in Int(s.start[0])...Int(s.endX) { for r in 0..<map.height where map.tile(c, r) == .breakable && power(data, Double(c) * Tuning.tile) == .rocketSled { map.set(c, r, .empty) } }
        }
        let winds = data.actors.filter { $0.type == "windZone" }.compactMap { ActorRegistry.make(kind: $0.type, at: $0.at, props: $0.props) }
        let springs = data.actors.filter { $0.type == "marshmallow" }.compactMap { ActorRegistry.make(kind: $0.type, at: $0.at, props: $0.props)?.box }
        let ropes = data.ropes.compactMap { Rope(spec: $0) }

        var points = [data.start] + data.checkpoints.sorted { $0[0] < $1[0] }
        points.append(data.goal)
        var rep = Report()
        for i in 0..<(points.count - 1) {
            let a = LevelSession.tileToPx(points[i]), kind = i == points.count - 2 ? "goal" : "checkpoint"
            let target = ActorRegistry.make(kind: kind, at: points[i + 1], props: nil)!.box
            let (secs, far) = leg(from: a, to: target, data: data, map: map, winds: winds, springs: springs, ropes: ropes, maxNodes: maxNodes)
            rep.legs.append(Leg(from: points[i][0], to: points[i + 1][0], seconds: secs, furthest: far / Tuning.tile))
        }
        // Every Golden Ornament, from the checkpoint before it (or the one before that).
        for o in data.actors where o.type == "goldenOrnament" {
            let box = ActorRegistry.make(kind: o.type, at: o.at, props: o.props)!.box
            let before = points.dropLast().filter { $0[0] <= o.at[0] + 1 }.suffix(2).reversed()
            let got = before.contains { leg(from: LevelSession.tileToPx($0), to: box, data: data, map: map, winds: winds, springs: springs, ropes: ropes, maxNodes: maxNodes).0 != nil }
            if !got { rep.missedOrnaments.append(Int(o.props?["index"] ?? 0)) }
        }
        return rep
    }

    /// The power Pom holds at a pixel x (the latest gift inside the section he's in).
    static func power(_ d: LevelData, _ x: Double) -> PowerKind? {
        let c = x / Tuning.tile
        guard let s = d.sections.first(where: { c >= $0.start[0] && c < $0.endX }) else { return nil }
        let gift = d.actors.filter { $0.type == "powerupGift" && $0.at[0] >= s.start[0] - 2 && $0.at[0] <= c && $0.at[0] < s.endX }.max { $0.at[0] < $1.at[0] }
        return gift.map { ($0.props?["power"] ?? 0) >= 1 ? .rocketSled : .gustScarf } ?? s.power
    }

    static let actions: [InputState] = {
        func i(_ x: Double, _ y: Double = 0, jump: Bool = false, roll: Bool = false) -> InputState {
            var s = InputState(); s.moveX = x; s.moveY = y; s.jumpHeld = jump; s.rollHeld = roll; return s
        }
        return [i(1), i(1, jump: true), i(1, roll: true), i(-1), i(-1, jump: true), i(0, jump: true), i(0), i(0, 1), i(0, -1), i(1, 1)]
    }()

    static func leg(from: Vec2, to target: AABB, data: LevelData, map: TileMap, winds: [Actor], springs: [AABB], ropes: [Rope], maxNodes: Int) -> (Double?, Double) {
        var map = map, ropes = ropes
        let macro = 10                                 // frames each choice is held
        func h(_ p: Pom) -> Double {
            let dx = target.center.x - p.body.box.center.x
            return max(0, abs(dx) - 30) / 560 * 1.7 + abs(target.minY - p.body.box.minY) / 900
        }
        func key(_ n: Node) -> Key {
            let b = n.pom.body
            var st: Int32 = 0
            switch n.pom.state { case .normal: st = 0; case .rolling: st = 1; case .climbing(let r): st = Int32(10 + 2 * r); case .swinging(let r): st = Int32(11 + 2 * r); case .dead: st = 3 }
            let flags: Int32 = (n.input.jumpHeld ? 1 : 0) + (n.pom.puffUsed ? 2 : 0) + (b.onGround ? 4 : 0) + (n.input.rollHeld ? 8 : 0)
            let sw = n.pend.map { Int32(($0.angle * 8).rounded()) * 64 + Int32(($0.angVel * 3).rounded()) } ?? 0
            return Key(a: Int32(b.box.x / 22), b: Int32((b.box.y + 1000) / 22), c: Int32(b.vel.x / 170) * 100 + Int32(b.vel.y / 220) + sw * 10_000, d: st * 16 + flags)
        }
        let powers = (0...map.width).map { power(data, (Double($0) + 0.5) * Tuning.tile) }

        var start = Node(pom: Pom(at: from), input: InputState(), pend: nil, t: 0)
        start.pom.power = powers[min(map.width, max(0, Int(from.x / Tuning.tile)))]
        var heap = Heap(); var nodes = [start]; var seen: Set<Key> = [key(start)]
        heap.push(h(start.pom), 0)
        var far = from.x
        while let (_, idx) = heap.pop() {
            let n = nodes[idx]
            for act in actions {
                switch n.pom.state {
                case .climbing: if act.rollHeld { continue }
                case .swinging: if act.rollHeld || act.moveY != 0 { continue }
                default: if act.moveY != 0 || (act.rollHeld && !n.pom.body.onGround) { continue }
                }
                var m = n; var prev = n.input; var ok = true, reached = false
                var active = -1
                if case .swinging(let r) = m.pom.state, let p = m.pend { ropes[r].pendulum = p; active = r }
                for _ in 0..<macro {
                    let e = act.withEdges(previous: prev); prev = act
                    let col = min(map.width, max(0, Int(m.pom.body.box.center.x / Tuning.tile)))
                    m.pom.power = powers[col]
                    var lift = 0.0
                    if m.pom.power == .gustScarf || !winds.isEmpty { for w in winds where abs(w.box.center.x - m.pom.body.box.center.x) < 800 { lift += w.lift(for: m.pom.body.box) } }
                    let bottom = m.pom.body.box.minY
                    _ = m.pom.step(e, dt: Tuning.step, map: &map, ropes: &ropes, windLift: lift)
                    if case .swinging(let r) = m.pom.state { active = r }
                    for s in springs where m.pom.body.vel.y <= 0 && bottom >= s.maxY - 14 && s.intersects(m.pom.body.box) {
                        m.pom.launch(act.jumpHeld ? Tuning.marshmallowHoldVel : Tuning.marshmallowVel)
                    }
                    m.t += Tuning.step
                    if m.pom.hearts < Tuning.maxHearts || m.pom.body.box.maxY < -60 { ok = false; break }
                    if m.pom.body.box.intersects(target) { reached = true; break }
                }
                if case .swinging(let r) = m.pom.state { m.pend = ropes[r].pendulum } else { m.pend = nil }
                if active >= 0 { ropes[active].pendulum = Pendulum(angle: 0, angVel: 0, length: ropes[active].length) }
                guard ok else { continue }
                if reached { return (m.t, target.center.x) }
                m.input = act
                far = max(far, m.pom.body.box.center.x)
                guard m.pom.body.box.center.x < target.maxX + 24 * Tuning.tile else { continue }
                guard seen.insert(key(m)).inserted else { continue }
                nodes.append(m); heap.push(m.t + h(m.pom), nodes.count - 1)
            }
            if nodes.count > maxNodes { break }
        }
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
