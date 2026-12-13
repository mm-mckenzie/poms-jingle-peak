import Foundation

/// Something Pom can stand on that isn't a tile. `at` is the left tile and the row he stands at on top of it.
/// Position depends only on the level clock (and, for rides, the time since he climbed aboard), so the
/// Pathfinder can replay it exactly.
public class Platform: Actor {
    static let thickness = 28.0
    /// Every timed platform repeats after this long; keep periods to 2, 3, 4, 6 or 12 seconds.
    public static let cycle = 12.0
    let home: AABB
    public required init(kind: String, at: Vec2, props: [String: Double]) {
        let w = (props["w"] ?? 3) * Tuning.tile
        home = AABB(x: at.x - Tuning.tile / 2, y: at.y - Platform.thickness, w: w, h: Platform.thickness)
        super.init(kind: kind, at: at, props: props)
        box = home
    }
    /// Seconds since Pom climbed aboard (rides only).
    public var rideTime: Double?
    /// Where it is, or nil while there's nothing to stand on.
    public func rect(_ clock: Double, ride: Double?) -> AABB? { home }
    public var timed: Bool { true }
    var rideLength: Double? { nil }
    /// Middle of the platform a share `s` of the way along its track (for drawing the cable or trail).
    public func trackPoint(_ s: Double) -> Vec2 {
        let wave = (props["wave"] ?? 0) * sin(s * .pi * 2 * (props["waves"] ?? 1))
        let r = moved((props["dx"] ?? 0) * s, (props["dy"] ?? 0) * s + wave); return r.center
    }
    /// Everywhere it can be, for telling whether Pom is anywhere near it.
    var sweep: AABB {
        let dx = (props["dx"] ?? 0) * Tuning.tile, dy = (props["dy"] ?? 0) * Tuning.tile, wave = abs(props["wave"] ?? 0) * Tuning.tile
        return AABB(x: home.x + min(0, dx), y: home.y + min(0, dy) - wave, w: home.w + abs(dx), h: home.h + abs(dy) + 2 * wave)
    }
    func moved(_ dx: Double, _ dy: Double) -> AABB { AABB(x: home.x + dx * Tuning.tile, y: home.y + dy * Tuning.tile, w: home.w, h: home.h) }
    override public func pomTouched(world: ActorWorld, stomp: Bool) {}
    override public func reset() { rideTime = nil; box = home }
}

/// Cable car gliding back and forth. props w, dx, dy (tiles), period, phase (0–1).
public final class Gondola: Platform {
    override public func rect(_ clock: Double, ride: Double?) -> AABB? {
        let p = props["period"] ?? 6
        let s = (1 - cos(2 * .pi * (clock / p + (props["phase"] ?? 0)))) / 2
        return moved((props["dx"] ?? 0) * s, (props["dy"] ?? 0) * s)
    }
}

/// Glass bauble on a long string: swings like a pendulum, always in time. `at` is where it hangs at rest.
/// props w, len (string, tiles), swing (how far to each side, tiles), period, phase (0–1).
public final class Bauble: Platform {
    var length: Double { (props["len"] ?? 6) * Tuning.tile }
    var reach: Double { min(0.95, (props["swing"] ?? 2) / (props["len"] ?? 6)) }
    public func angle(_ clock: Double) -> Double { asin(reach) * sin(2 * .pi * (clock / (props["period"] ?? 4) + (props["phase"] ?? 0))) }
    /// Where the string is tied.
    public var hook: Vec2 { Vec2(x: home.center.x, y: home.maxY + length) }
    override public func rect(_ clock: Double, ride: Double?) -> AABB? {
        let a = angle(clock); return AABB(x: home.x + length * sin(a), y: home.y + length * (1 - cos(a)), w: home.w, h: home.h)
    }
    override public func trackPoint(_ s: Double) -> Vec2 { home.center }
    override var sweep: AABB { let d = reach * length; return AABB(x: home.x - d, y: home.y, w: home.w + 2 * d, h: home.h + d) }
}

/// Music-box block: lit for almost two thirds of each period. Group 1 lights up while group 0 is dark.
public final class Twinkle: Platform {
    static let litShare = 0.64
    func share(_ clock: Double) -> Double {
        let v = clock / (props["period"] ?? 4) + (props["group"] ?? 0) / 2 + (props["phase"] ?? 0)
        return v - floor(v)
    }
    override public func rect(_ clock: Double, ride: Double?) -> AABB? { share(clock) < Twinkle.litShare ? home : nil }
    /// 1 while lit, flickering just before it goes dark, 0 when dark.
    public func glow(_ clock: Double) -> Double {
        let s = share(clock), left = (Twinkle.litShare - s) * (props["period"] ?? 4)
        return s >= Twinkle.litShare ? 0 : (left < 0.6 ? (Int(left * 14) % 2 == 0 ? 0.5 : 1) : 1)
    }
}

/// Shooting star or toy train: waits for Pom, carries him along its track, then returns to the start.
/// props w, dx, dy (tiles), speed (tiles/s), wave (tiles up and down along the way), waves (how many).
public final class Ride: Platform {
    static let ease = 0.5, rest = 1.2, away = 1.0
    var speed: Double { props["speed"] ?? 7 }
    var length: Double { max(1, hypot(props["dx"] ?? 0, props["dy"] ?? 0)) }
    var travel: Double { length / speed + Ride.ease / 2 }
    override public var timed: Bool { false }
    override var rideLength: Double? { travel + Ride.rest + Ride.away }
    override public func rect(_ clock: Double, ride: Double?) -> AABB? {
        guard let t = ride else { return home }
        if t > travel + Ride.rest { return nil }
        let d = t < Ride.ease ? speed * t * t / (2 * Ride.ease) : speed * (t - Ride.ease / 2)
        let s = min(1, d / length)
        return moved((props["dx"] ?? 0) * s, (props["dy"] ?? 0) * s + (props["wave"] ?? 0) * sin(s * .pi * 2 * (props["waves"] ?? 1)))
    }
}

/// Shared by LevelSession and the Pathfinder: carrying Pom and landing him on platforms.
public enum Platforms {
    /// Before Pom's own step: move him along with whatever he is standing on.
    public static func carry(_ pom: inout Pom, from: AABB?, to: AABB?, map: inout TileMap) {
        guard let a = from, let b = to else { pom.platform = nil; pom.body.onGround = false; return }
        pom.body.box.y = b.maxY
        guard b.x != a.x else { return }
        var ghost = Body(box: pom.body.box, vel: Vec2(x: (b.x - a.x) / Tuning.step, y: 0))
        Collision.move(&ghost, dt: Tuning.step, map: &map)
        pom.body.box.x = ghost.box.x
    }
    /// After Pom's step: did he come down on this platform? `prevBottom` is his feet before the step.
    public static func lands(_ pom: Pom, prevBottom: Double, from: AABB, to: AABB) -> Bool {
        guard pom.flight == nil, pom.dropTimer <= 0, pom.body.vel.y <= 0 else { return false }
        switch pom.state { case .normal, .rolling: break; default: return false }
        let b = pom.body.box
        return b.maxX > to.minX && b.minX < to.maxX && prevBottom >= from.maxY - 2 && b.minY <= to.maxY + 0.5 && b.minY > to.maxY - 60
    }
    /// Returns true when he has only just touched down.
    public static func settle(_ pom: inout Pom, on index: Int, at r: AABB) -> Bool {
        let fresh = pom.platform == nil
        pom.body.box.y = r.maxY; pom.body.vel.y = 0; pom.body.onGround = true; pom.body.groundTile = .solid
        pom.platform = index
        return fresh
    }
}
