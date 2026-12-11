import Foundation

/// Big rolling snowball thrown by Old Drift. Whip it to send it flying back at him.
public final class GiantSnowball: Actor {
    override public class var size: (w: Double, h: Double) { (96, 96) }
    public weak var owner: OldDrift?
    public var returning = false
    override public var isEnemy: Bool { true }
    override public var stompable: Bool { false }

    override public func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        if returning, let d = owner {
            let dir = d.box.center - box.center
            let len = max(dir.length, 1)
            vel = dir * (700 / len)
            box = box.offsetBy(vel * dt)
            if box.intersects(d.box) { hitOwner(world: world) }
            return
        }
        vel.y = max(-Tuning.maxFall, vel.y - Tuning.gravity * dt)
        var b = Body(box: box, vel: vel)
        let r = Collision.move(&b, dt: dt, map: &world.map)
        box = b.box; vel.y = b.vel.y
        if r.hitWall || box.maxY < -200 { alive = false; world.emit(.shatter) }
    }

    func hitOwner(world: ActorWorld) {
        guard alive else { return }
        alive = false
        world.emit(.shatter)
        owner?.hit(world: world)
    }

    override public func whipped(world: ActorWorld) {
        guard !returning else { return }
        returning = true
    }
    override public func rolledInto(world: ActorWorld) {}
    override public func pomTouched(world: ActorWorld, stomp: Bool) {
        if returning { return }
        if let d = owner, box.intersects(d.box) { hitOwner(world: world); return }
        world.pom.hurt()
    }
    override public func reset() { alive = false }
}

/// Old Drift, the sulky storm-cloud spirit. Drops icicles, rolls giant snowballs, and
/// is beaten by bouncing his own snowballs back at him three times.
public final class OldDrift: Actor {
    override public class var size: (w: Double, h: Double) { (192, 144) }
    public enum Phase: Equatable {
        case idle(Double), iciclesTell(Double), snowballTell(Double), flinch(Double), defeated(Double), done
    }
    public var hits = 0
    public var phase: Phase = .idle(1.5)
    var nextAttackIsIcicles = true
    override public var isEnemy: Bool { true }
    override public var stompable: Bool { false }
    override public var harmful: Bool { hits < 3 }

    public var speedMul: Double { [1.0, 1.25, 1.5][min(hits, 2)] }

    override public func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        if case .defeated = phase {} else if case .done = phase {} else {
            box.x = spawnBox.x + 220 * sin(age * 0.6 * speedMul)
        }
        let m = speedMul
        switch phase {
        case .idle(let t):
            if t - dt * m > 0 { phase = .idle(t - dt * m) }
            else { phase = nextAttackIsIcicles ? .iciclesTell(0.6) : .snowballTell(0.6) }
        case .iciclesTell(let t):
            if t - dt * m > 0 { phase = .iciclesTell(t - dt * m); break }
            let top = world.map.pixelHeight
            let px = world.pom.body.box.center.x
            for dx in [-110.0, 0, 110] {
                world.spawn(FallingIcicle(kind: "fallingIcicle", at: Vec2(x: px + dx, y: top), props: ["boss": 1]))
            }
            nextAttackIsIcicles = false
            phase = .idle(1.0)
        case .snowballTell(let t):
            if t - dt * m > 0 { phase = .snowballTell(t - dt * m); break }
            let floorY = (props["floorY"] ?? 1) * Tuning.tile
            let sb = GiantSnowball(kind: "giantSnowball", at: Vec2(x: box.center.x, y: floorY), props: [:])
            sb.owner = self
            sb.vel.x = (world.pom.body.box.center.x >= box.center.x ? 1 : -1) * 380 * m
            world.spawn(sb)
            nextAttackIsIcicles = true
            phase = .idle(1.6)
        case .flinch(let t):
            phase = t - dt > 0 ? .flinch(t - dt) : .idle(0.8)
        case .defeated(let t):
            if t - dt > 0 { phase = .defeated(t - dt) } else { phase = .done; world.reachGoal() }
        case .done:
            break
        }
    }

    public func hit(world: ActorWorld) {
        if case .defeated = phase { return }
        if case .done = phase { return }
        hits += 1
        world.emit(.bossHit(hits))
        if hits >= 3 { phase = .defeated(2.5); world.emit(.bossDefeated) }
        else { phase = .flinch(1.5) }
    }

    override public func pomTouched(world: ActorWorld, stomp: Bool) { if harmful { world.pom.hurt() } }
    override public func whipped(world: ActorWorld) {}
    override public func rolledInto(world: ActorWorld) {}
    override public func reset() {
        if hits >= 3 { return }   // once beaten, stays beaten even if Pom dies during the celebration
        box = spawnBox; hits = 0; phase = .idle(1.5); nextAttackIsIcicles = true; age = 0; alive = true
    }
}
