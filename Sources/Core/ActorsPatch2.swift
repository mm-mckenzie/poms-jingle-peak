import Foundation

/// Party-popper cannon: Pom hops in and is fired in a straight line. props angle (degrees), time (s), speed (px/s).
public final class Popper: Actor {
    override public class var size: (w: Double, h: Double) { (72, 72) }
    public var angle: Double { (props["angle"] ?? 45) * .pi / 180 }
    public var sinceFired = 9.0
    var velocity: Vec2 { let v = props["speed"] ?? 1000; return Vec2(x: cos(angle) * v, y: sin(angle) * v) }
    func load(_ pom: inout Pom) -> Bool { pom.load(at: box.center, velocity: velocity, time: props["time"] ?? 1) }
    override public func update(dt: Double, world: ActorWorld) { super.update(dt: dt, world: world); sinceFired += dt }
    override public func pomTouched(world: ActorWorld, stomp: Bool) { if load(&world.pom) { sinceFired = -Pom.fuse } }
    override public func reset() {}
}

/// Village bell: touch or whip it. Every bell with a gate's id must ring before that gate opens.
public class Bell: Actor {
    override public class var size: (w: Double, h: Double) { (52, 64) }
    public var rung = false
    func ring(_ world: ActorWorld) { guard !rung else { return }; rung = true; world.emit(.bell(Int(props["id"] ?? 0))) }
    override public func pomTouched(world: ActorWorld, stomp: Bool) { ring(world) }
    override public func whipped(world: ActorWorld) { ring(world) }
    override public func reset() {}                     // a rung bell stays rung
}

/// Candy-striped gate `h` tiles tall, standing on row at[1].
public final class Gate: Actor {
    public var height: Int { Int(props["h"] ?? 4) }
    public var col: Int { Int(spawnBox.center.x / Tuning.tile) }
    public var row: Int { Int(spawnBox.minY / Tuning.tile) }
    /// Bells still to ring (set by the session).
    public var waiting = 1
    public var total = 1
    public private(set) var open = false
    private var placed = false
    func setTiles(_ map: inout TileMap, _ t: Tile) { for r in row..<(row + height) { map.set(col, r, t) } }
    override public func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        if !placed { placed = true; setTiles(&world.map, .solid) }
        if waiting <= 0 && !open { open = true; setTiles(&world.map, .empty); world.emit(.gateOpened) }
    }
    override public func pomTouched(world: ActorWorld, stomp: Bool) {}
    override public func reset() {}
}

/// Peppermint slush that floods a shaft from below once Pom steps in. `at` = left column and floor row;
/// props w (tiles), top (row where he's safe), speed (tiles/s).
public final class Slush: Actor {
    public private(set) var active = false
    public private(set) var escaped = false
    public private(set) var front = 0.0
    var row: Double { spawnBox.minY / Tuning.tile }
    public var left: Double { spawnBox.center.x - Tuning.tile / 2 }
    public var width: Double { (props["w"] ?? 10) * Tuning.tile }
    var top: Double { (props["top"] ?? 20) * Tuning.tile }
    /// How far below the floor it starts. Gloom begins lower, so nobody is caught just looking round.
    var runUp: Double { kind == "gloomTide" ? 5 : 3 }
    public required init(kind: String, at: Vec2, props: [String: Double]) { super.init(kind: kind, at: at, props: props); reset() }
    /// Seconds until the slush reaches the safe row.
    var climbTime: Double { ((props["top"] ?? 20) - row + runUp) / (props["speed"] ?? 2) }
    override public func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        guard !escaped else { return }
        let p = world.pom.body.box, inside = p.center.x > left && p.center.x < left + width
        if !active { active = inside && p.minY > spawnBox.minY - 8 && p.minY < top - 2 * Tuning.tile && world.pom.isAlive; return }
        if p.minY >= top - 1 && (world.pom.body.onGround || !inside) { escaped = true; active = false; alive = false; return }
        front = min(top - Tuning.tile, front + (props["speed"] ?? 2) * Tuning.tile * dt)
        if inside && front > p.minY + 24 { world.pom.kill() }
    }
    override public func pomTouched(world: ActorWorld, stomp: Bool) {}
    override public func reset() { guard !escaped else { alive = false; return }; active = false; alive = true; front = spawnBox.minY - runUp * Tuning.tile }
}

/// Belly-sliding penguin: quick, turns at walls and ledges.
final class Penguin: Actor {
    override class var size: (w: Double, h: Double) { (64, 44) }
    override var isEnemy: Bool { true }
    override func update(dt: Double, world: ActorWorld) { super.update(dt: dt, world: world); walk(speed: props["speed"] ?? 290, dt: dt, world: world) }
}
