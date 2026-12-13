import Foundation

/// Whoever throws giant snowballs, and takes a hit when one comes back.
public protocol SnowballTarget: Actor { func hit(world: ActorWorld) }

/// Big rolling snowball. Whip it, roll into it or stomp it to send it flying back at whoever threw it.
public final class GiantSnowball: Actor {
    override public class var size: (w: Double, h: Double) { (96, 96) }
    public weak var owner: SnowballTarget?
    public var returning = false
    override public var isEnemy: Bool { true }
    override public var stompable: Bool { false }

    override public func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        if returning, let d = owner {
            let dir = d.box.center - box.center
            let len = max(dir.length, 1)
            vel = dir * (950 / len)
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
    override public func rolledInto(world: ActorWorld) { whipped(world: world) }
    override public func pomTouched(world: ActorWorld, stomp: Bool) {
        if returning { return }
        if stomp { whipped(world: world); world.pom.bounce(holdingJump: world.jumpHeld); return }
        if let d = owner, box.intersects(d.box) { hitOwner(world: world); return }
        world.pom.hurt()
    }
    override public func reset() { alive = false }
}

/// Old Drift, the sulky storm-cloud spirit. Five quick phases, one hit each, built from two lessons:
/// bounce his snowball back, and bonk him while he's dizzy from a belly-flop.
public final class OldDrift: Actor, SnowballTarget {
    override public class var size: (w: Double, h: Double) { (192, 144) }
    public static let maxHits = 5
    public enum Attack: Equatable { case icicles, snowball, swoop }
    /// What the player should do right now (shown on screen).
    public enum Hint: Equatable { case returnSnowball, dodgeFlop, bonk, dodgeIcicles }
    public enum Phase: Equatable {
        case idle(Double), tell(Attack, Double), swooping, dizzy(Double), rising, flinch(Double), defeated(Double), done
    }
    /// What he does in each phase, looped until he's hit.
    static let scripts: [[Attack]] = [
        [.snowball],                      // 1: send the snowball back
        [.swoop],                         // 2: dodge the belly-flop, then bonk him while he's dizzy
        [.icicles, .snowball],            // 3: the same two again, with icicles first
        [.icicles, .swoop],               // 4
        [.swoop, .icicles, .snowball],    // 5: the big finish
    ]
    static let tellTime = 0.9, lockTime = 0.4, dizzyTime = 3.2, swoopSpeed = 1250.0

    public var hits = 0
    public var phase: Phase = .idle(1.0)
    var step = 0
    public private(set) var target = Vec2.zero
    /// The wall his next snowball rolls in from: always the one further from Pom, so there's time to see it coming.
    public private(set) var ballFromLeft = false
    public private(set) var hint: Hint?
    override public var isEnemy: Bool { true }
    override public var stompable: Bool { false }
    public var isDizzy: Bool { if case .dizzy = phase { return true }; return false }
    public var isBeaten: Bool { hits >= OldDrift.maxHits }
    override public var harmful: Bool {
        switch phase {
        case .dizzy, .flinch, .rising, .defeated, .done: return false
        default: return !isBeaten
        }
    }
    public var speedMul: Double { 1 + 0.07 * Double(min(hits, 4)) }
    var floorY: Double { (props["floorY"] ?? 1) * Tuning.tile }

    override public func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        let m = speedMul
        let pomX = world.pom.body.box.center.x, width = world.map.pixelWidth
        if case .tell(let a, let t) = phase {
            if a == .snowball { ballFromLeft = pomX > width / 2 }
            if a == .swoop && t > OldDrift.lockTime { target = Vec2(x: min(max(pomX, box.w / 2), width - box.w / 2), y: floorY) }   // then it's locked: move!
        }
        if isDizzy { hint = .bonk }
        else if isBeaten { hint = nil }
        else if case .tell(let a, _) = phase { hint = a == .snowball ? .returnSnowball : (a == .swoop ? .dodgeFlop : .dodgeIcicles) }
        else if case .flinch = phase { hint = nil }
        switch phase {
        case .idle(let t):
            hover(dt)
            if t - dt * m > 0 { phase = .idle(t - dt * m); break }
            let script = OldDrift.scripts[min(hits, OldDrift.scripts.count - 1)]
            phase = .tell(script[step % script.count], OldDrift.tellTime); step += 1
        case .tell(let a, let t):
            // Before a belly-flop he hangs still, shaking; otherwise he keeps drifting.
            if a != .swoop { hover(dt) }
            if t - dt * m > 0 { phase = .tell(a, t - dt * m); break }
            perform(a, pomX: pomX, world: world)
        case .swooping:
            let to = target - Vec2(x: box.center.x, y: box.minY)
            let move = OldDrift.swoopSpeed * m * dt
            if to.length <= move {
                box.x = target.x - box.w / 2; box.y = target.y
                phase = .dizzy(OldDrift.dizzyTime); world.emit(.bossSlam)
            } else { box = box.offsetBy(to * (move / to.length)) }
        case .dizzy(let t):
            phase = t - dt > 0 ? .dizzy(t - dt) : .rising
        case .rising:
            box.y = approach(box.y, spawnBox.y, 800 * dt)
            if box.y == spawnBox.y { phase = .idle(0.35) }
        case .flinch(let t):
            phase = t - dt > 0 ? .flinch(t - dt) : .rising
        case .defeated(let t):
            if t - dt > 0 { phase = .defeated(t - dt) } else { phase = .done; world.reachGoal() }
        case .done:
            break
        }
    }

    func hover(_ dt: Double) {
        box.x = approach(box.x, spawnBox.x + 260 * sin(age * 0.8 * speedMul), 500 * dt)
    }

    func perform(_ a: Attack, pomX: Double, world: ActorWorld) {
        let top = world.map.pixelHeight, width = world.map.pixelWidth
        func icicle(_ x: Double, _ delay: Double) {
            world.spawn(FallingIcicle(kind: "fallingIcicle", at: Vec2(x: x, y: top), props: ["boss": 1, "delay": delay]))
        }
        func ball(fromX x: Double, dir: Double) {
            let sb = GiantSnowball(kind: "giantSnowball", at: Vec2(x: x, y: floorY), props: [:])
            sb.owner = self; sb.vel.x = dir * 400 * speedMul
            world.spawn(sb)
        }
        switch a {
        case .icicles:
            for dx in [-110.0, 0, 110] { icicle(pomX + dx, 0.8) }
            phase = .idle(1.0)
        case .snowball:
            ball(fromX: ballFromLeft ? 60 : width - 60, dir: ballFromLeft ? 1 : -1)
            phase = .idle(2.4)
        case .swoop:
            phase = .swooping
        }
    }

    public func hit(world: ActorWorld) {
        switch phase { case .flinch, .defeated, .done: return; default: break }
        hits += 1; step = 0
        world.emit(.bossHit(hits))
        if isBeaten { phase = .defeated(2.5); world.emit(.bossDefeated); return }
        phase = .flinch(0.7)
        // Halfway through, a mug of cocoa to keep the fight friendly.
        if hits == 2 { world.spawn(Cocoa(kind: "cocoa", at: Vec2(x: world.map.pixelWidth / 2, y: floorY), props: [:])) }
    }

    override public func pomTouched(world: ActorWorld, stomp: Bool) {
        if isDizzy { if stomp { hit(world: world); world.pom.bounce(holdingJump: world.jumpHeld) } }
        else if harmful { world.pom.hurt() }
    }
    override public func whipped(world: ActorWorld) { if isDizzy { hit(world: world) } }
    override public func rolledInto(world: ActorWorld) { if isDizzy { hit(world: world) } }
    /// After Pom melts, the fight resumes at the phase he'd reached (and once beaten, stays beaten).
    override public func reset() {
        if isBeaten { return }
        box = spawnBox; phase = .idle(1.0); step = 0; age = 0; alive = true
    }
}
