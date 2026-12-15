import Foundation

// World 3, the road north: the frozen sea, the tundra, the aurora, and Santa's workshop.

/// Repeating timer shared by the timed hazards: how far through its period it is (0–1).
func cycleShare(_ t: Double, _ props: [String: Double], period: Double) -> Double {
    let v = t / (props["period"] ?? period) + (props["phase"] ?? 0); return v - floor(v)
}

/// Ice floe on the open sea. It holds still until Pom lands, then slowly sinks: he has 1.6 s to hop on.
/// It bobs back up a little later. props w (tiles).
public final class IceFloe: Platform {
    static let hold = 0.4, sink = 1.2, under = 2.0
    override public var timed: Bool { false }
    override var rideLength: Double? { IceFloe.hold + IceFloe.sink + IceFloe.under }
    override public func rect(_ clock: Double, ride: Double?) -> AABB? {
        guard let t = ride else { return home }
        if t < IceFloe.hold { return home }
        let s = (t - IceFloe.hold) / IceFloe.sink
        return s >= 1 ? nil : moved(0, -s)
    }
    /// 0 afloat, 1 just under the water (for drawing).
    public func sunk(_ ride: Double?) -> Double { guard let t = ride else { return 0 }; return min(1, max(0, (t - IceFloe.hold) / IceFloe.sink)) }
}

/// Seal in an ice hole: pops up for a while, then ducks under. Only dangerous (and only stompable) while up.
/// props period (s), phase.
public final class Seal: Actor {
    override public class var size: (w: Double, h: Double) { (62, 50) }
    static let upShare = 0.45
    override public var isEnemy: Bool { true }
    public var share: Double { cycleShare(age, props, period: 3) }
    public var up: Bool { share < Seal.upShare }
    /// Bubbles just before he pops up.
    public var surfacing: Bool { share > 0.85 }
    override public var harmful: Bool { up }
    override public var stompable: Bool { up }
    override public func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        let dx = world.pom.body.box.center.x - box.center.x; if abs(dx) > 10 { facing = dx > 0 ? 1 : -1 }
    }
    override public func whipped(world: ActorWorld) { if up { defeat(world: world) } }
    override public func rolledInto(world: ActorWorld) { if up { defeat(world: world) } }
    override public func pomTouched(world: ActorWorld, stomp: Bool) { if up { super.pomTouched(world: world, stomp: stomp) } }
}

/// Tundra gust: blows sideways across its area in bursts, with blowing snow a second before.
/// props w, h (tiles), push (px/s, minus = to the left), period, phase. It blows for the first half of each period.
public final class Gust: Actor {
    static let blowShare = 0.5, warn = 1.0
    public required init(kind: String, at: Vec2, props: [String: Double]) {
        super.init(kind: kind, at: at, props: props)
        box = AABB(x: at.x - Tuning.tile / 2, y: at.y, w: (props["w"] ?? 10) * Tuning.tile, h: (props["h"] ?? 6) * Tuning.tile)
    }
    public var strength: Double { props["push"] ?? -300 }
    public func blowing(_ clock: Double) -> Bool { cycleShare(clock, props, period: 4) < Gust.blowShare }
    /// Snow streaks warn that the next burst is coming.
    public func warning(_ clock: Double) -> Bool { !blowing(clock) && (1 - cycleShare(clock, props, period: 4)) * (props["period"] ?? 4) < Gust.warn }
    override public func push(for b: AABB, clock: Double) -> Double { b.intersects(box) && blowing(clock) ? strength : 0 }
    override public func pomTouched(world: ActorWorld, stomp: Bool) {}
    override public func reset() {}
}

/// Snow hare: sits still, then leaps at Pom.
public final class SnowHare: Actor {
    override public class var size: (w: Double, h: Double) { (50, 46) }
    override public var isEnemy: Bool { true }
    var rest = 0.4
    override public func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        let dx = world.pom.body.box.center.x - box.center.x
        if onGround {
            vel.x = 0; rest -= dt
            if rest <= 0 && world.pom.isAlive && abs(dx) < 9 * Tuning.tile {
                facing = dx > 0 ? 1 : -1; vel = Vec2(x: facing * 260, y: 820); rest = 1.3
            }
        }
        fall(dt: dt, world: world)
    }
    override public func reset() { super.reset(); rest = 0.4 }
}

/// A bridge of light. The aurora lights its three colours in turn (each for half the period), and a bridge is only there while its colour is lit,
/// drawing itself across as it comes on. Colours overlap briefly so Pom can step from one to the next.
/// props w (tiles), color (0, 1 or 2), period (s, default 6), phase.
public final class AuroraBridge: Platform {
    static let litShare = 0.5, grow = 0.3
    func since(_ clock: Double) -> Double? {
        let p = props["period"] ?? 6
        var s = cycleShare(clock, props, period: 6) - (props["color"] ?? 0) / 3; s -= floor(s)
        return s < AuroraBridge.litShare ? s * p : nil
    }
    override public func rect(_ clock: Double, ride: Double?) -> AABB? {
        guard let t = since(clock) else { return nil }
        let w = home.w * min(1, t / AuroraBridge.grow)
        return w < 8 ? nil : AABB(x: home.x, y: home.y, w: w, h: home.h)
    }
    /// 1 while lit, flickering in its last half second, 0 when out.
    public func glow(_ clock: Double) -> Double {
        guard let t = since(clock) else { return 0 }
        let left = AuroraBridge.litShare * (props["period"] ?? 6) - t
        return left < 0.5 ? (Int(left * 14) % 2 == 0 ? 0.45 : 1) : 1
    }
}

/// Toy press in the workshop: a heavy stamp that rests up high, shakes, slams down, waits and rises again.
/// `at` is the column and the floor row under it. props h (tiles it rests above the floor), period, phase.
public final class ToyPress: Actor {
    override public class var size: (w: Double, h: Double) { (100, 64) }
    // Shares of the period: resting up, shaking, falling, down, rising.
    static let shake = 0.37, slam = 0.5, down = 0.53, rise = 0.7
    var floorY: Double { spawnBox.minY }
    var restH: Double { (props["h"] ?? 3) * Tuning.tile }
    func share(_ t: Double) -> Double { cycleShare(t, props, period: 3) }
    public func warning(_ t: Double) -> Bool { let s = share(t); return s >= ToyPress.shake && s < ToyPress.slam }
    /// Bottom of the stamp's face.
    public func headBottom(_ t: Double) -> Double {
        let s = share(t)
        if s < ToyPress.slam { return floorY + restH }
        if s < ToyPress.down { return floorY + restH * (1 - (s - ToyPress.slam) / (ToyPress.down - ToyPress.slam)) }
        if s < ToyPress.rise { return floorY }
        return floorY + restH * (s - ToyPress.rise) / (1 - ToyPress.rise)
    }
    public var crushing: Bool { let s = share(age); return s >= ToyPress.slam && s < ToyPress.rise }
    override public var harmful: Bool { crushing }
    override public var stompable: Bool { false }
    override public func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        box = AABB(x: spawnBox.minX, y: headBottom(age), w: spawnBox.w, h: spawnBox.h)
    }
    override public func pomTouched(world: ActorWorld, stomp: Bool) { if crushing { world.pom.hurt() } }
    override public func whipped(world: ActorWorld) {}
    override public func reset() {}
}

/// Workshop lever: whip it or bump it to open the gate with the same id (works just like a bell).
public final class Lever: Bell {
    override public class var size: (w: Double, h: Double) { (44, 64) }
}

/// Wind-up toy soldier: marches up and down, turning at edges. Stomp, whip or roll into him.
public final class ToySoldier: Actor {
    override public class var size: (w: Double, h: Double) { (46, 70) }
    override public var isEnemy: Bool { true }
    override public func update(dt: Double, world: ActorWorld) { super.update(dt: dt, world: world); walk(speed: 95, dt: dt, world: world) }
}

/// Sticky-tape bug: scuttles quickly along the floor.
public final class TapeBug: Actor {
    override public class var size: (w: Double, h: Double) { (52, 34) }
    override public var isEnemy: Bool { true }
    override public func update(dt: Double, world: ActorWorld) { super.update(dt: dt, world: world); walk(speed: 150, dt: dt, world: world) }
}

/// Sends a wrapping-paper roll rolling out every `period` seconds while Pom is near. props period, dir (+1/-1), phase.
public final class PaperRolls: Actor {
    override public class var size: (w: Double, h: Double) { (64, 64) }
    var timer = 0.0
    override public func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        guard abs(world.pom.body.box.center.x - box.center.x) < 16 * Tuning.tile, world.pom.isAlive else { return }
        timer -= dt
        if timer <= 0 {
            timer = props["period"] ?? 3
            world.spawn(PaperRoll(kind: "paperRoll", at: Vec2(x: box.center.x, y: box.minY), props: ["facing": props["dir"] ?? -1]))
        }
    }
    override public func pomTouched(world: ActorWorld, stomp: Bool) {}
    override public func reset() { timer = props["phase"] ?? 0 }
}

/// A roll of wrapping paper bowling along the floor. Jump it or whip it away.
public final class PaperRoll: Actor {
    override public class var size: (w: Double, h: Double) { (56, 56) }
    override public var harmful: Bool { true }
    override public var stompable: Bool { false }
    override public func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        vel.x = facing * 300
        let r = fall(dt: dt, world: world)
        if r.hitWall || age > 14 || box.maxY < -100 { alive = false }
    }
    override public func pomTouched(world: ActorWorld, stomp: Bool) { world.pom.hurt() }
    override public func whipped(world: ActorWorld) { alive = false; world.emit(.shatter) }
    override public func reset() { alive = false }
}

extension Actor {
    /// Gravity and the tile map, keeping whatever sideways speed it has.
    @discardableResult
    func fall(dt: Double, world: ActorWorld) -> CollisionResult {
        vel.y = max(-Tuning.maxFall, vel.y - Tuning.gravity * dt)
        var b = Body(box: box, vel: vel)
        let r = Collision.move(&b, dt: dt, map: &world.map)
        box = b.box; vel = b.vel; onGround = b.onGround
        return r
    }
}

/// Sideways pushes (tundra gusts): shared by LevelSession and the Pathfinder.
public enum Gusts {
    public static func blow(_ pom: inout Pom, _ push: Double, map: inout TileMap) {
        guard push != 0, pom.isAlive, pom.platform == nil else { return }
        switch pom.state { case .normal, .rolling: break; default: return }
        var ghost = Body(box: pom.body.box, vel: Vec2(x: push, y: 0))
        Collision.move(&ghost, dt: Tuning.step, map: &map)
        pom.body.box.x = ghost.box.x
    }
}
