import Foundation

/// Big candle: warm air rises off it and carries Pom up. `at` is its left tile and the row it stands on.
/// props w, h (tiles of warm air), and for flickering ones period and phase (it burns for 60% of each period).
public final class Candle: Actor {
    static let burnShare = 0.6, warn = 0.5
    public required init(kind: String, at: Vec2, props: [String: Double]) {
        super.init(kind: kind, at: at, props: props)
        box = AABB(x: at.x - Tuning.tile / 2, y: at.y, w: (props["w"] ?? 2) * Tuning.tile, h: (props["h"] ?? 8) * Tuning.tile)
    }
    /// How brightly it burns: 1, flickering just before it goes out, 0 when out.
    public func glow(_ clock: Double) -> Double {
        guard let p = props["period"] else { return 1 }
        let v = clock / p + (props["phase"] ?? 0), s = v - floor(v)
        if s >= Candle.burnShare { return 0 }
        return (Candle.burnShare - s) * p < Candle.warn ? (Int(s * p * 14) % 2 == 0 ? 0.5 : 1) : 1
    }
    override public func lift(for b: AABB, clock: Double) -> Double { b.intersects(box) && glow(clock) > 0 ? (props["lift"] ?? 5000) : 0 }
    override public func pomTouched(world: ActorWorld, stomp: Bool) {}
    override public func reset() {}
}

/// Squirrel on a bough: when Pom is underneath it holds up a pinecone, then lets go.
public final class Squirrel: Actor {
    override public class var size: (w: Double, h: Double) { (56, 60) }
    override public var isEnemy: Bool { true }
    static let aim = 0.55, rest = 1.5, rows = 10.0
    public private(set) var aiming: Double?
    var timer = 0.0
    override public func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        let p = world.pom.body.box, dx = p.center.x - box.center.x
        if abs(dx) > 20 { facing = dx > 0 ? 1 : -1 }
        timer = max(0, timer - dt)
        if let a = aiming {
            if a - dt > 0 { aiming = a - dt; return }
            aiming = nil; timer = Squirrel.rest
            world.spawn(Pinecone(kind: "pinecone", at: Vec2(x: box.center.x, y: box.minY - Tuning.tile - 30), props: [:]))
        } else if timer <= 0, world.pom.isAlive, abs(dx) < 1.6 * Tuning.tile, p.maxY < box.minY, box.minY - p.maxY < Squirrel.rows * Tuning.tile { aiming = Squirrel.aim }
    }
    override public func reset() { super.reset(); aiming = nil; timer = 0 }
}

/// Falls straight down, through candy-cane platforms, and breaks on anything solid. Whip it away.
public final class Pinecone: Actor {
    override public class var size: (w: Double, h: Double) { (34, 40) }
    override public var harmful: Bool { true }
    override public var stompable: Bool { false }
    override public func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        vel.y = max(-700, vel.y - 1500 * dt)
        var b = Body(box: box, vel: vel)
        let r = Collision.move(&b, dt: dt, map: &world.map, dropThrough: true)
        box = b.box; vel = b.vel
        if r.landed || age > 4 { smash(world) }
    }
    func smash(_ world: ActorWorld) { alive = false; world.emit(.shatter) }
    override public func pomTouched(world: ActorWorld, stomp: Bool) { world.pom.hurt(); smash(world) }
    override public func whipped(world: ActorWorld) { smash(world) }
    override public func rolledInto(world: ActorWorld) { smash(world) }
    override public func reset() { alive = false }
}

/// A grumpy knot of fairy lights that rolls about. Safe to jump on while its bulbs are dark, not while they're lit.
public final class Tangle: Actor {
    override public class var size: (w: Double, h: Double) { (58, 52) }
    override public var isEnemy: Bool { true }
    static let period = 2.6, litShare = 0.5
    var share: Double { let v = age / Tangle.period + (props["phase"] ?? 0); return v - floor(v) }
    public var lit: Bool { share < Tangle.litShare }
    /// Blinking: about to light up.
    public var warming: Bool { share > 0.82 }
    override public var stompable: Bool { !lit }
    override public func update(dt: Double, world: ActorWorld) { super.update(dt: dt, world: world); walk(speed: 65, dt: dt, world: world) }
}

/// Little ghost of gloom from the crooked star. Drifts round and round one spot. props r (tiles), period, phase.
public final class Gloomling: Actor {
    override public class var size: (w: Double, h: Double) { (52, 52) }
    override public var isEnemy: Bool { true }
    override public func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        let a = 2 * .pi * (age / (props["period"] ?? 4) + (props["phase"] ?? 0)), r = (props["r"] ?? 1.5) * Tuning.tile
        box.x = spawnBox.x + r * cos(a); box.y = spawnBox.y + r * 0.7 * sin(a)
        facing = world.pom.body.box.center.x >= box.center.x ? 1 : -1
    }
}
