import Foundation

/// What the two boss fights have in common.
public protocol Boss: Actor {
    static var maxHits: Int { get }
    var hits: Int { get set }
    func hit(world: ActorWorld)
}
public extension Boss { var isBeaten: Bool { hits >= Self.maxHits }; var maxHits: Int { Self.maxHits } }
extension OldDrift: Boss {}

/// The treetop star, cracked and full of gloom. It isn't wicked, only hurt, so Pom doesn't fight it: he lights every
/// bulb on the branches, and each full set heals one of its five points.
public final class CrookedStar: Actor, Boss {
    override public class var size: (w: Double, h: Double) { (130, 130) }
    public static let maxHits = 5
    public enum Attack: Equatable { case shard, fan, beam, beams }
    public enum Phase: Equatable { case idle(Double), tell(Attack, Double), healing(Double), defeated(Double), done }
    /// For each point: which bulbs must be lit (column, row) and what the star does meanwhile, over and over.
    static let sets: [(bulbs: [(Double, Double)], attacks: [Attack])] = [
        ([(2, 1), (17, 1)], [.shard]),                                              // run from side to side
        ([(3, 4), (16, 4), (9.5, 1)], [.beam]),                                     // up on the side boughs
        ([(6.5, 7), (12.5, 7), (2, 1)], [.shard, .beam]),                           // both, and the high perches
        ([(3, 4), (12.5, 7), (17, 1), (9.5, 1)], [.fan, .beam]),
        ([(2, 1), (3, 4), (6.5, 7), (12.5, 7), (16, 4)], [.beams, .shard, .fan]),   // one for every point
    ]
    static let tellTime = 0.95, lockTime = 0.4, rest = 0.9

    public var hits = 0
    public private(set) var phase: Phase = .idle(1.2)
    var step = 0
    /// Where the next beams will come down (pixels).
    public private(set) var aims: [Double] = []
    private var placed = false
    public private(set) var bulbs: [StarBulb] = []
    public var left: Int { bulbs.filter { !$0.lit }.count }
    override public var isEnemy: Bool { false }
    var floorY: Double { (props["floorY"] ?? 1) * Tuning.tile }

    override public func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        if !isBeaten { box.x = spawnBox.x + 46 * sin(age * 0.7); box.y = spawnBox.y + 10 * sin(age * 1.9) }
        if case .healing = phase {} else if !isBeaten && !placed { place(world) }
        if placed && !bulbs.isEmpty && left == 0 { hit(world: world); return }
        let pomX = world.pom.body.box.center.x
        switch phase {
        case .idle(let t):
            if t - dt > 0 { phase = .idle(t - dt); break }
            let a = CrookedStar.sets[min(hits, 4)].attacks
            phase = .tell(a[step % a.count], CrookedStar.tellTime); step += 1
        case .tell(let a, let t):
            if t > CrookedStar.lockTime {                                           // then it's locked: move!
                switch a {
                case .beam: aims = [pomX]
                case .beams: aims = [pomX, pomX - 5 * Tuning.tile, pomX + 5 * Tuning.tile]
                default: aims = []
                }
            }
            if t - dt > 0 { phase = .tell(a, t - dt); break }
            perform(a, world: world); phase = .idle(CrookedStar.rest)
        case .healing(let t): phase = t - dt > 0 ? .healing(t - dt) : .idle(0.8)
        case .defeated(let t):
            box.x = approach(box.x, world.map.pixelWidth / 2 - box.w / 2, 200 * dt); box.y = approach(box.y, floorY + 2.6 * Tuning.tile, 130 * dt)
            if t - dt > 0 { phase = .defeated(t - dt) } else { phase = .done; world.reachGoal() }
        case .done: break
        }
    }

    private func place(_ world: ActorWorld) {
        placed = true
        bulbs = CrookedStar.sets[hits].bulbs.map { StarBulb(kind: "starBulb", at: Vec2(x: ($0.0 + 0.5) * Tuning.tile, y: $0.1 * Tuning.tile), props: [:]) }
        for b in bulbs { world.spawn(b) }
    }

    func perform(_ a: Attack, world: ActorWorld) {
        switch a {
        case .shard, .fan:
            let to = world.pom.body.box.center - box.center, base = atan2(to.y, to.x)
            for off in a == .fan ? [-0.38, 0, 0.38] : [0] {
                let s = GloomShard(kind: "gloomShard", at: Vec2(x: box.center.x, y: box.center.y - 17), props: [:])
                s.vel = Vec2(x: cos(base + off), y: sin(base + off)) * (390 + 20 * Double(hits)); world.spawn(s)
            }
        case .beam, .beams:
            for x in aims { world.spawn(GloomBeam(kind: "gloomBeam", at: Vec2(x: x, y: floorY), props: [:])) }
            world.emit(.bossSlam)
        }
        aims = []
    }

    /// One more point is healed.
    public func hit(world: ActorWorld) {
        guard !isBeaten else { return }
        for b in bulbs { b.alive = false }
        hits += 1; step = 0; placed = false; bulbs = []; aims = []
        world.emit(.bossHit(hits))
        if isBeaten { phase = .defeated(3.4); world.emit(.bossDefeated); return }
        phase = .healing(1.1)
        if hits == 2 || hits == 4 { world.spawn(ActorRegistry.make(kind: "cocoa", at: [9.5, 1], props: nil)!) }
    }
    override public func pomTouched(world: ActorWorld, stomp: Bool) {}
    /// After Pom melts, the set he was lighting starts again; healed points stay healed.
    override public func reset() {
        if isBeaten { return }
        box = spawnBox; phase = .idle(1.2); step = 0; age = 0; alive = true; placed = false; bulbs = []; aims = []
    }
}

/// Big dark bulb on a branch. Touch it or whip it and it lights.
public final class StarBulb: Actor {
    override public class var size: (w: Double, h: Double) { (56, 76) }
    public private(set) var lit = false
    func light(_ world: ActorWorld) { guard !lit else { return }; lit = true; world.emit(.bell(-1)) }
    override public func pomTouched(world: ActorWorld, stomp: Bool) { light(world) }
    override public func whipped(world: ActorWorld) { light(world) }
    override public func reset() { alive = false }
}

/// Splinter of gloom: flies in a straight line. Whip it or keep out of its way.
public final class GloomShard: Actor {
    override public class var size: (w: Double, h: Double) { (30, 34) }
    override public var harmful: Bool { true }
    override public var stompable: Bool { false }
    override public func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        box = box.offsetBy(vel * dt)
        let c = box.center
        if age > 5 || world.map.tile(Int(floor(c.x / Tuning.tile)), Int(floor(c.y / Tuning.tile))).isSolid { alive = false; world.emit(.shatter) }
    }
    override public func pomTouched(world: ActorWorld, stomp: Bool) { world.pom.hurt(); alive = false; world.emit(.shatter) }
    override public func whipped(world: ActorWorld) { alive = false; world.emit(.shatter) }
    override public func reset() { alive = false }
}

/// Column of crooked light, from the sky down to the branch. Harmful while it shines.
public final class GloomBeam: Actor {
    static let time = 0.55
    public required init(kind: String, at: Vec2, props: [String: Double]) {
        super.init(kind: kind, at: at, props: props); box = AABB(x: at.x - 44, y: at.y, w: 88, h: 14 * Tuning.tile)
    }
    override public func update(dt: Double, world: ActorWorld) { super.update(dt: dt, world: world); if age > GloomBeam.time { alive = false } }
    override public func pomTouched(world: ActorWorld, stomp: Bool) { world.pom.hurt() }
    override public func reset() { alive = false }
}
