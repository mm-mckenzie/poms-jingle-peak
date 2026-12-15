import Foundation

// Flight North: the little plane, the screen that moves on by itself, and what's in the sky.

/// Keeping the plane on the moving screen. Shared by LevelSession and the Pathfinder.
public enum Plane {
    /// Where the screen's left edge starts when flying from `x`.
    public static func viewStart(_ x: Double) -> Double { max(0, x - 3 * Tuning.tile) }
    /// Pushes the plane back onto the screen. False when a wall has squeezed it off the left edge.
    public static func keep(_ pom: inout Pom, view: Double, map: inout TileMap) -> Bool {
        let b = pom.body.box
        if b.maxX > view + Tuning.planeView { pom.body.box.x = view + Tuning.planeView - b.w }
        if b.maxY > map.pixelHeight { pom.body.box.y = map.pixelHeight - b.h; pom.body.vel.y = min(0, pom.body.vel.y) }
        if pom.body.box.minX < view {
            var ghost = Body(box: pom.body.box, vel: Vec2(x: (view - pom.body.box.minX) / Tuning.step, y: 0))
            Collision.move(&ghost, dt: Tuning.step, map: &map)
            pom.body.box.x = ghost.box.x
            if pom.body.box.minX < view - 24 { return false }
        }
        return true
    }
}

/// A gloomy storm cloud drifting slowly up and down. Don't fly into it. props dy (tiles), period, phase.
public final class GloomCloud: Actor {
    override public class var size: (w: Double, h: Double) { (124, 84) }
    override public var harmful: Bool { true }
    override public var stompable: Bool { false }
    override public func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        let s = sin(2 * .pi * cycleShare(age, props, period: 4))
        box = AABB(x: spawnBox.x, y: spawnBox.y + s * (props["dy"] ?? 0) * Tuning.tile, w: spawnBox.w, h: spawnBox.h)
    }
    override public func pomTouched(world: ActorWorld, stomp: Bool) { world.pom.hurt() }
    override public func whipped(world: ActorWorld) {}
}

/// A column of falling icicles: a quarter of each period it rumbles (with ice dust), the next quarter it falls.
/// `at` is the column and the bottom row; props rows (how tall), period, phase.
public final class IcicleStorm: Actor {
    public required init(kind: String, at: Vec2, props: [String: Double]) {
        super.init(kind: kind, at: at, props: props)
        box = AABB(x: at.x - Tuning.tile * 0.6, y: at.y, w: Tuning.tile * 1.2, h: (props["rows"] ?? 11) * Tuning.tile)
    }
    public func warning(_ t: Double) -> Bool { let s = cycleShare(t, props, period: 4); return s >= 0.25 && s < 0.5 }
    public func falling(_ t: Double) -> Bool { let s = cycleShare(t, props, period: 4); return s >= 0.5 && s < 0.75 }
    override public var harmful: Bool { falling(age) }
    override public var stompable: Bool { false }
    override public func pomTouched(world: ActorWorld, stomp: Bool) { if falling(age) { world.pom.hurt() } }
    override public func whipped(world: ActorWorld) {}
    override public func reset() { age = 0 }
}
