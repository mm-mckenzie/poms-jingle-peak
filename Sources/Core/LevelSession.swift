import Foundation

/// A running level: Pom, actors, ropes, and the rules that tie them together.
public final class LevelSession: ActorWorld {
    public let def: LevelDefinition
    public var map: TileMap
    public var pom: Pom
    public var actors: [Actor] = []
    public var ropes: [Rope] = []
    public private(set) var platforms: [Platform] = []
    public var time = 0.0
    public var peppermints = 0
    public var totalPeppermints = 0
    public var ornaments: Set<Int> = []
    public var completed = false
    public var lastCheckpoint: Vec2
    public var activeSection: Int?
    /// Power granted by the latest gift inside the active section (a second gift can switch it).
    public var sectionPower: PowerKind?
    public var events: [SessionEvent] = []
    public var unknownActorKinds: [String] = []
    public private(set) var jumpHeld = false
    public var deathTimer: Double?
    /// Flying levels: the left edge of the screen, which moves on by itself (px).
    public private(set) var view: Double?
    public var isBoss: Bool { def.data.boss }
    /// Level testing only.
    public var invincible = false { didSet { pom.invincible = invincible } }

    var accumulator = 0.0
    var runtimeSpawned: [ObjectIdentifier] = []
    var pendingSpawns: [Actor] = []
    static let respawnDelay = 0.8

    public init(def: LevelDefinition) {
        self.def = def
        self.map = def.map
        let start = LevelSession.tileToPx(def.data.start)
        self.pom = Pom(at: start)
        self.lastCheckpoint = start
        for spec in def.data.actors {
            if let a = ActorRegistry.make(kind: spec.type, at: spec.at, props: spec.props) { actors.append(a) }
            else { unknownActorKinds.append(spec.type) }
        }
        for (i, c) in def.data.checkpoints.enumerated() {
            if let a = ActorRegistry.make(kind: "checkpoint", at: c, props: ["index": Double(i)]) { actors.append(a) }
        }
        if !def.data.boss, let g = ActorRegistry.make(kind: "goal", at: def.data.goal, props: nil) { actors.append(g) }
        for g in actors.compactMap({ $0 as? Gate }) {
            let bells = actors.filter { $0 is Bell && $0.props["id"] == g.props["id"] }.count
            g.total = max(1, bells); g.waiting = g.total
        }
        platforms = actors.compactMap { $0 as? Platform }
        ropes = def.data.ropes.compactMap { Rope(spec: $0) }
        if def.data.plane {
            // Hoops and the landing count at any height.
            for a in actors where a.kind == "checkpoint" || a.kind == "goal" { a.box = AABB(x: a.box.x, y: 0, w: a.box.w, h: map.pixelHeight) }
            takeOff()
        }
        totalPeppermints = actors.filter { $0.kind == "peppermint" }.count
    }

    /// Tile coords (column center, row bottom) to pixels.
    public static func tileToPx(_ t: [Double]) -> Vec2 {
        Vec2(x: ((t.first ?? 0) + 0.5) * Tuning.tile, y: (t.count > 1 ? t[1] : 0) * Tuning.tile)
    }

    /// Level testing: start at a checkpoint, with every bell behind it already rung.
    public func begin(atCheckpoint i: Int) {
        guard def.data.checkpoints.indices.contains(i) else { return }
        let p = LevelSession.tileToPx(def.data.checkpoints[i])
        pom = Pom(at: p); pom.invincible = invincible; lastCheckpoint = p
        for a in actors where a is Bell && a.box.center.x < p.x { (a as! Bell).ring(self) }
        // Climbs have lanterns inside the power-up stretches: hand over what he would be holding there.
        if def.data.climb, let i = def.data.section(at: here) {
            activeSection = i; sectionPower = def.data.power(at: here); pom.power = sectionPower
        }
        events.removeAll()
    }

    /// "Back to Checkpoint" in the pause menu: a way out of anywhere.
    public func giveUp() { if !completed { pom.kill(fell: true) } }
    public func sectionEnd(_ i: Int) -> Vec2 {
        if def.data.climb { return LevelSession.tileToPx([def.data.sections[i].endX, def.data.end(def.data.sections[i])]) }
        return groundPoint(column: Int(def.data.sections[i].endX), nearY: def.data.sections[i].start[1] * Tuning.tile + 3 * Tuning.tile)
    }
    /// How much of the power-up stretch is behind him (0…1), while he holds the power.
    public var powerProgress: Double? {
        guard let i = activeSection, pom.power != nil else { return nil }
        let s = def.data.sections[i], a = def.data.progress(s.start), b = def.data.end(s)
        return min(1, max(0, (here - a) / (b - a)))
    }

    /// How far Pom has come, in tiles (his column, or the row his feet are on when climbing).
    var here: Double { def.data.progress(Vec2(x: pom.body.box.center.x, y: pom.body.box.minY)) }
    /// Climbing levels: dropping this many rows below the last checkpoint counts as falling into a pit.
    public static let fallRows = 9.0

    // MARK: ActorWorld

    public func emit(_ e: SessionEvent) {
        switch e {
        case .collected("peppermint"): peppermints += 1
        case .ornament(let i): ornaments.insert(i)
        case .bell(let id): for a in actors { if let g = a as? Gate, Int(g.props["id"] ?? 0) == id { g.waiting -= 1 } }
        default: break
        }
        events.append(e)
    }

    public func spawn(_ a: Actor) { pendingSpawns.append(a); runtimeSpawned.append(ObjectIdentifier(a)) }

    public func grantPower(_ k: PowerKind) {
        let switching = activeSection != nil && sectionPower != nil && sectionPower != k
        pom.power = k
        if activeSection == nil, let i = def.data.section(at: here) {
            activeSection = i
            setRespawn(LevelSession.tileToPx(def.data.sections[i].start))
        } else if switching {
            // Mid-section switch: respawn here with the new power rather than back at the section start.
            setRespawn(groundPoint(column: Int(pom.body.box.center.x / Tuning.tile), nearY: pom.body.box.minY))
        }
        if activeSection != nil { sectionPower = k }
        emit(.powerGained(k))
    }

    /// The respawn point only ever moves forward, so walking back for collectibles never loses progress.
    func setRespawn(_ p: Vec2) { if def.data.progress(p) >= def.data.progress(lastCheckpoint) { lastCheckpoint = p } }

    /// Into the plane, with the screen wound back to just behind him.
    func takeOff() {
        pom.plane = def.data.scroll; pom.body.vel.x = def.data.scroll
        view = Plane.viewStart(pom.body.box.center.x)
    }

    public func reachCheckpoint(_ index: Int, at: Vec2) {
        let at = def.data.plane && def.data.checkpoints.indices.contains(index) ? LevelSession.tileToPx(def.data.checkpoints[index]) : at
        if activeSection == nil || def.data.climb { setRespawn(at) }
        emit(.checkpoint(index))
    }

    public func reachGoal() {
        guard !completed else { return }
        completed = true
        emit(.levelComplete)
    }

    // MARK: Stepping

    /// Advance by a real frame time; runs fixed sub-steps and clamps long frames.
    public func step(_ input: InputState, dt: Double) {
        events.removeAll(keepingCapacity: true)
        accumulator += min(max(dt, 0), Tuning.maxFrameAccum)
        var i = input
        while accumulator >= Tuning.step - 1e-12 {
            accumulator -= Tuning.step
            fixedStep(i)
            // Button presses only count on the first sub-step of a frame.
            i.jumpPressed = false; i.rollPressed = false; i.whipPressed = false; i.pausePressed = false
            i.altJumpPressed = false; i.altRollPressed = false
        }
    }

    func fixedStep(_ input: InputState) {
        let dt = Tuning.step
        time += dt
        jumpHeld = input.jumpHeld || input.altJumpHeld
        if let t = deathTimer {
            deathTimer = t - dt
            if deathTimer! <= 0 { respawn() }
            return
        }
        if completed { return }

        var lift = 0.0, push = 0.0
        for a in actors where a.alive { lift += a.lift(for: pom.body.box, clock: time); push += a.push(for: pom.body.box, clock: time) }
        let feet = pom.body.box.minY
        let before = platforms.map { $0.rect(time - dt, ride: $0.rideTime) }
        for p in platforms {
            guard let t = p.rideTime, let len = p.rideLength else { continue }
            p.rideTime = t + dt >= len ? nil : t + dt
        }
        let now = platforms.map { $0.rect(time, ride: $0.rideTime) }
        if let i = pom.platform { Platforms.carry(&pom, from: before[i], to: now[i], map: &map) }
        let prevBottom = pom.body.box.minY
        for e in pom.step(input, dt: dt, map: &map, ropes: &ropes, windLift: lift) { emit(.pom(e)) }
        Gusts.blow(&pom, push, map: &map)
        if let v = view, pom.isAlive {
            let nv = min(v + def.data.scroll * dt, max(0, map.pixelWidth - Tuning.planeView)); view = nv
            if !Plane.keep(&pom, view: nv, map: &map) { pom.kill(fell: true) }
        }
        let standing = pom.platform
        var held: Int?
        for (i, p) in platforms.enumerated() {
            if let r = now[i] { p.box = r }
            guard let a = before[i], let b = now[i], held == nil,
                  Platforms.lands(pom, prevBottom: i == standing ? prevBottom : feet, from: i == standing ? b : a, to: b) else { continue }
            held = i
            if Platforms.settle(&pom, on: i, at: b) { emit(.pom(.landed)) }
            if p.rideLength != nil && p.rideTime == nil { p.rideTime = 0 }
        }
        if held == nil { pom.platform = nil }

        let px = pom.body.box.center.x, py = pom.body.box.center.y, wake = Tuning.wakeTiles * Tuning.tile
        for a in actors where a.alive && (!a.isEnemy || isBoss || abs(a.box.center.x - px) < wake && (!def.data.climb || abs(a.box.center.y - py) < Tuning.wakeRows * Tuning.tile)) { a.update(dt: dt, world: self) }
        Interactions.resolve(world: self, actors: actors, prevPomBottom: prevBottom)
        if !pendingSpawns.isEmpty { actors += pendingSpawns; pendingSpawns.removeAll() }
        for e in pom.drainPending() { emit(.pom(e)) }

        // Leaving a powerup section.
        if let s = activeSection, pom.isAlive, here >= def.data.end(def.data.sections[s]) {
            activeSection = nil
            sectionPower = nil
            pom.power = nil
            pom.gliding = false
            emit(.powerLost)
            setRespawn(def.data.climb ? sectionEnd(s) : groundPoint(column: Int(def.data.sections[s].endX), nearY: pom.body.box.minY))
        }

        // Falling out of the world.
        let pit = def.data.climb ? lastCheckpoint.y - LevelSession.fallRows * Tuning.tile : -2 * Tuning.tile
        if pom.isAlive && pom.body.box.maxY < pit { pom.kill(fell: true); emit(.pom(.died)) }
        if !pom.isAlive && deathTimer == nil { deathTimer = LevelSession.respawnDelay }
    }

    /// Top surface at a column, searching down from a height (fallback: that height).
    func groundPoint(column: Int, nearY y: Double) -> Vec2 {
        var row = Int(floor(y / Tuning.tile)) + 1
        while row >= 0 {
            let t = map.tile(column, row - 1), here = map.tile(column, row), above = map.tile(column, row + 1)
            if (t.isSolid || t == .oneWay) && !here.isSolid && !above.isSolid {
                return Vec2(x: (Double(column) + 0.5) * Tuning.tile, y: Double(row) * Tuning.tile)
            }
            row -= 1
        }
        return Vec2(x: (Double(column) + 0.5) * Tuning.tile, y: y)
    }

    func respawn() {
        deathTimer = nil
        pom = Pom(at: lastCheckpoint); pom.invincible = invincible
        if def.data.plane { takeOff() }
        if let s = activeSection { pom.power = sectionPower ?? def.data.sections[s].power }
        actors.removeAll { runtimeSpawned.contains(ObjectIdentifier($0)) }
        runtimeSpawned.removeAll()
        for a in actors { a.reset() }
        actors.removeAll { !$0.alive && ($0.props["boss"] != nil) }
        for i in ropes.indices { ropes[i].pendulum = Pendulum(angle: 0, angVel: 0, length: ropes[i].length) }
        emit(.respawned)
    }
}
