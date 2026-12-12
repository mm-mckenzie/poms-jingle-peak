import Foundation

/// Springy marshmallow: land on it to be flung high (higher while holding jump).
public final class Marshmallow: Actor {
    override public class var size: (w: Double, h: Double) { (80, 44) }
    /// Seconds since the last bounce (drives the squash animation).
    public var squash = 9.0
    override public func update(dt: Double, world: ActorWorld) { super.update(dt: dt, world: world); squash += dt }
    override public func pomTouched(world: ActorWorld, stomp: Bool) {
        guard stomp else { return }
        squash = 0
        world.pom.launch(world.jumpHeld ? Tuning.marshmallowHoldVel : Tuning.marshmallowVel)
    }
    override public func reset() {}
}

/// Mug of cocoa: gives one heart back. Left alone while Pom is at full health.
final class Cocoa: Actor {
    override class var size: (w: Double, h: Double) { (44, 48) }
    override func pomTouched(world: ActorWorld, stomp: Bool) {
        guard world.pom.hearts < Tuning.maxHearts else { return }
        world.pom.hearts += 1
        alive = false
        world.emit(.healed)
    }
}

/// Toy soldier that stands guard and lobs candy at Pom.
public final class Nutcracker: Actor {
    override public class var size: (w: Double, h: Double) { (52, 84) }
    override public var isEnemy: Bool { true }
    static let period = 2.2, windUp = 0.45, range = 10.0
    var timer = 1.0
    public var windingUp: Bool { timer < Nutcracker.windUp }
    override public func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        let dx = world.pom.body.box.center.x - box.center.x
        facing = dx >= 0 ? 1 : -1
        guard abs(dx) < Nutcracker.range * Tuning.tile else { timer = max(timer, 1.0); return }
        timer -= dt
        if timer <= 0 {
            timer = Nutcracker.period
            let c = CandyShot(kind: "candyShot", at: Vec2(x: box.center.x + facing * 30, y: box.minY + 60), props: [:])
            c.vel = Vec2(x: facing * min(420, max(180, abs(dx) * 0.9)), y: 560)
            world.spawn(c)
        }
    }
    override public func reset() { super.reset(); timer = 1.0 }
}

/// Lobbed candy ball. Whip it out of the air or dodge it.
final class CandyShot: Actor {
    override class var size: (w: Double, h: Double) { (28, 28) }
    override var harmful: Bool { true }
    override var stompable: Bool { false }
    override func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        vel.y = max(-900, vel.y - 1300 * dt)
        var b = Body(box: box, vel: vel)
        let r = Collision.move(&b, dt: dt, map: &world.map)
        box = b.box; vel = b.vel
        if r.landed || r.hitWall || box.maxY < -200 || age > 5 { alive = false; world.emit(.shatter) }
    }
    override func pomTouched(world: ActorWorld, stomp: Bool) { world.pom.hurt(); alive = false; world.emit(.shatter) }
    override func whipped(world: ActorWorld) { alive = false; world.emit(.shatter) }
    override func reset() { alive = false }
}

/// Gingerbread step that cracks under Pom, falls away, then grows back.
/// `at` is the tile cell it fills; it behaves like a one-way platform there.
public final class CrumbleStep: Actor {
    override public class var size: (w: Double, h: Double) { (64, 64) }
    public enum Phase: Equatable { case whole, shaking(Double), gone(Double) }
    public var phase: Phase = .whole
    static let hold = 0.5, away = 2.2
    var col: Int { Int(spawnBox.center.x / Tuning.tile) }
    var row: Int { Int(spawnBox.center.y / Tuning.tile) }
    private var placed = false

    override public func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        if !placed { world.map.set(col, row, .oneWay); placed = true }
        switch phase {
        case .whole:
            let p = world.pom.body
            if p.onGround, abs(p.box.minY - box.maxY) < 1, p.box.maxX > box.minX, p.box.minX < box.maxX { phase = .shaking(CrumbleStep.hold) }
        case .shaking(let t):
            if t - dt > 0 { phase = .shaking(t - dt) }
            else { phase = .gone(CrumbleStep.away); world.map.set(col, row, .empty); world.emit(.shatter) }
        case .gone(let t):
            if t - dt > 0 { phase = .gone(t - dt) } else { phase = .whole; world.map.set(col, row, .oneWay) }
        }
    }
    override public func pomTouched(world: ActorWorld, stomp: Bool) {}
    /// Put the tile back on the next update.
    override public func reset() { phase = .whole; placed = false }
}
