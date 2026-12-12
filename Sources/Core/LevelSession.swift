import Foundation

/// A running level: Pom, actors, ropes, and the rules that tie them together.
public final class LevelSession: ActorWorld {
    public let def: LevelDefinition
    public var map: TileMap
    public var pom: Pom
    public var actors: [Actor] = []
    public var ropes: [Rope] = []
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
    public var isBoss: Bool { def.data.boss }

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
        ropes = def.data.ropes.compactMap { Rope(spec: $0) }
        totalPeppermints = actors.filter { $0.kind == "peppermint" }.count
    }

    /// Tile coords (column center, row bottom) to pixels.
    public static func tileToPx(_ t: [Double]) -> Vec2 {
        Vec2(x: ((t.first ?? 0) + 0.5) * Tuning.tile, y: (t.count > 1 ? t[1] : 0) * Tuning.tile)
    }

    // MARK: ActorWorld

    public func emit(_ e: SessionEvent) {
        switch e {
        case .collected("peppermint"): peppermints += 1
        case .ornament(let i): ornaments.insert(i)
        default: break
        }
        events.append(e)
    }

    public func spawn(_ a: Actor) { pendingSpawns.append(a); runtimeSpawned.append(ObjectIdentifier(a)) }

    public func grantPower(_ k: PowerKind) {
        let switching = activeSection != nil && sectionPower != nil && sectionPower != k
        pom.power = k
        if activeSection == nil, let i = sectionIndex(containing: pom.body.box.center.x) {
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
    func setRespawn(_ p: Vec2) { if p.x >= lastCheckpoint.x { lastCheckpoint = p } }

    public func reachCheckpoint(_ index: Int, at: Vec2) {
        if activeSection == nil { setRespawn(at) }
        emit(.checkpoint(index))
    }

    public func reachGoal() {
        guard !completed else { return }
        completed = true
        emit(.levelComplete)
    }

    func sectionIndex(containing x: Double) -> Int? {
        def.data.sections.firstIndex { x >= $0.start[0] * Tuning.tile && x < $0.endX * Tuning.tile }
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

        var lift = 0.0
        for a in actors where a.alive { lift += a.lift(for: pom.body.box) }
        let prevBottom = pom.body.box.minY
        for e in pom.step(input, dt: dt, map: &map, ropes: &ropes, windLift: lift) { emit(.pom(e)) }

        let px = pom.body.box.center.x, wake = Tuning.wakeTiles * Tuning.tile
        for a in actors where a.alive && (!a.isEnemy || isBoss || abs(a.box.center.x - px) < wake) { a.update(dt: dt, world: self) }
        Interactions.resolve(world: self, actors: actors, prevPomBottom: prevBottom)
        if !pendingSpawns.isEmpty { actors += pendingSpawns; pendingSpawns.removeAll() }
        for e in pom.drainPending() { emit(.pom(e)) }

        // Leaving a powerup section.
        if let s = activeSection, pom.isAlive, pom.body.box.center.x >= def.data.sections[s].endX * Tuning.tile {
            activeSection = nil
            sectionPower = nil
            pom.power = nil
            pom.gliding = false
            emit(.powerLost)
            setRespawn(groundPoint(column: Int(def.data.sections[s].endX), nearY: pom.body.box.minY))
        }

        // Falling out of the world.
        if pom.isAlive && pom.body.box.maxY < -2 * Tuning.tile { pom.kill(); emit(.pom(.died)) }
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
        pom = Pom(at: lastCheckpoint)
        if let s = activeSection { pom.power = sectionPower ?? def.data.sections[s].power }
        actors.removeAll { runtimeSpawned.contains(ObjectIdentifier($0)) }
        runtimeSpawned.removeAll()
        for a in actors { a.reset() }
        actors.removeAll { !$0.alive && ($0.props["boss"] != nil) }
        for i in ropes.indices { ropes[i].pendulum = Pendulum(angle: 0, angVel: 0, length: ropes[i].length) }
        emit(.respawned)
    }
}
