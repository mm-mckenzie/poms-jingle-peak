import Foundation

/// Upward gust column. `at` is its bottom-left tile; props w/h in tiles, lift in px/s².
final class WindZone: Actor {
    override class var size: (w: Double, h: Double) { (64, 64) }
    required init(kind: String, at: Vec2, props: [String: Double]) {
        super.init(kind: kind, at: at, props: props)
        let w = (props["w"] ?? 1) * Tuning.tile, h = (props["h"] ?? 4) * Tuning.tile
        box = AABB(x: at.x - Tuning.tile / 2, y: at.y, w: w, h: h)
    }
    override func lift(for b: AABB, clock: Double) -> Double { b.intersects(box) ? (props["lift"] ?? 5200) : 0 }
    override func reset() {}
}

/// Wall of snow and tumbling presents that chases Pom from startX to endX (tile columns).
final class Avalanche: Actor {
    override class var size: (w: Double, h: Double) { (64, 64) }
    var active = false
    /// Set once Pom gets past endX: the chase is over for good, even after later respawns.
    var escaped = false
    var front: Double = 0
    var startX: Double { (props["startX"] ?? 0) * Tuning.tile }
    var endX: Double { (props["endX"] ?? 0) * Tuning.tile }
    required init(kind: String, at: Vec2, props: [String: Double]) {
        super.init(kind: kind, at: at, props: props)
        reset()
    }
    override func reset() {
        if escaped { active = false; alive = false; return }
        active = false; alive = true
        front = startX - 7 * Tuning.tile
        box = AABB(x: front - 4000, y: -1000, w: 4000, h: 100_000)
    }
    override func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        if world.pom.isAlive && world.pom.body.box.center.x >= endX { escaped = true; active = false; alive = false; return }
        if !active && world.pom.body.box.center.x > startX { active = true }
        guard active else { return }
        front += (props["speed"] ?? Tuning.avalancheSpeed) * dt
        if front >= endX { front = endX; alive = false; return }
        box = AABB(x: front - 4000, y: -1000, w: 4000, h: 100_000)
    }
    override func pomTouched(world: ActorWorld, stomp: Bool) { if active { world.pom.kill() } }
}

/// Icicle that shakes when Pom is near, then drops. props boss=1: falls after a fixed telegraph.
final class FallingIcicle: Actor {
    override class var size: (w: Double, h: Double) { (32, 64) }
    enum Phase { case hanging, shaking(Double), falling }
    var phase: Phase = .hanging
    var hangY: Double = 0
    required init(kind: String, at: Vec2, props: [String: Double]) {
        super.init(kind: kind, at: at, props: props)
        // Hangs from the ceiling: `at` row is the tile it hangs below.
        box.y = at.y - box.h
        hangY = box.y
        if props["boss"] != nil { phase = .shaking(props["delay"] ?? 0.6) }
    }
    override var harmful: Bool { true }
    override var stompable: Bool { false }
    override func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        switch phase {
        case .hanging:
            let p = world.pom.body.box
            if abs(p.center.x - box.center.x) < 2 * Tuning.tile && p.maxY < box.maxY && box.maxY - p.maxY < 14 * Tuning.tile { phase = .shaking(0.4) }
        case .shaking(let t):
            phase = t - dt <= 0 ? .falling : .shaking(t - dt)
        case .falling:
            vel.y = max(-Tuning.maxFall, vel.y - Tuning.gravity * dt)
            var b = Body(box: box, vel: vel)
            let r = Collision.move(&b, dt: dt, map: &world.map)
            box = b.box; vel = b.vel
            if r.landed || box.maxY < -200 { alive = false; world.emit(.shatter) }
        }
    }
    override func pomTouched(world: ActorWorld, stomp: Bool) {
        world.pom.hurt()
        if case .falling = phase { alive = false; world.emit(.shatter) }
    }
    override func whipped(world: ActorWorld) {}
    override func reset() {
        guard props["boss"] == nil else { alive = false; return }
        box = spawnBox; box.y = hangY; vel = .zero; alive = true; phase = .hanging
    }
}
