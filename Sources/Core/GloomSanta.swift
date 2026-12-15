import Foundation

/// Santa himself, filled with the gloom that blew north from the star. He isn't wicked: every gloomy present Pom
/// whips back knocks some gloom out of him. Three rounds of three, each a little quicker, then he's himself again.
public final class GloomSanta: Actor, Boss {
    override public class var size: (w: Double, h: Double) { (150, 170) }
    public static let maxHits = 9
    public enum Attack: Equatable { case toss, stamp }
    public enum Phase: Equatable { case idle(Double), tell(Attack, Double), resting(Double), freed(Double), done }
    static let patterns: [[Attack]] = [[.toss, .stamp], [.toss, .stamp, .toss], [.stamp, .toss, .stamp, .toss]]
    static let stampTell = 0.85, tossTell = 0.8, rest = 1.1, flight = 1.15

    public var hits = 0
    public private(set) var phase: Phase = .idle(1.5)
    var step = 0
    public var round: Int { hits / 3 }
    public var freed: Bool { isBeaten }
    /// Everything he does gets 15% quicker each round.
    public var speed: Double { 1 + 0.15 * Double(min(round, 2)) }
    var floorY: Double { spawnBox.minY }
    public var hand: Vec2 { Vec2(x: box.center.x - 52, y: box.minY + 118) }

    override public func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        let dx = world.pom.body.box.center.x - box.center.x; if abs(dx) > 30, !freed { facing = dx > 0 ? 1 : -1 }
        switch phase {
        case .idle(let t):
            if t - dt > 0 { phase = .idle(t - dt); break }
            let p = GloomSanta.patterns[min(round, 2)], a = p[step % p.count]; step += 1
            phase = .tell(a, a == .stamp ? GloomSanta.stampTell : GloomSanta.tossTell / speed)
        case .tell(let a, let t):
            if t - dt > 0 { phase = .tell(a, t - dt); break }
            perform(a, world: world); phase = .idle(GloomSanta.rest / speed)
        case .resting(let t): phase = t - dt > 0 ? .resting(t - dt) : .idle(0.6)
        case .freed(let t): if t - dt > 0 { phase = .freed(t - dt) } else { phase = .done; world.reachGoal() }
        case .done: break
        }
    }

    func perform(_ a: Attack, world: ActorWorld) {
        switch a {
        case .toss:
            let g = GloomPresent(kind: "gloomPresent", at: hand, props: [:]); g.santa = self
            let ft = GloomSanta.flight / speed, to = Vec2(x: world.pom.body.box.center.x, y: floorY + 24)
            g.vel = Vec2(x: (to.x - g.box.center.x) / ft, y: (to.y - g.box.center.y) / ft + 0.5 * GloomPresent.gravity * ft)
            world.spawn(g)
        case .stamp:
            world.spawn(Shockwave(kind: "shockwave", at: Vec2(x: box.minX - 10, y: floorY), props: ["speed": 430 * speed]))
            world.emit(.bossSlam)
        }
    }

    /// A present came back and knocked some gloom out of him.
    public func hit(world: ActorWorld) {
        guard !isBeaten else { return }
        hits += 1; step = 0
        world.emit(.bossHit(hits))
        if isBeaten { phase = .freed(3.4); world.emit(.bossDefeated); return }
        if hits % 3 == 0 {
            phase = .resting(2.2)
            world.spawn(ActorRegistry.make(kind: "cocoa", at: [8, floorY / Tuning.tile], props: nil)!)
        }
    }
    override public var isEnemy: Bool { false }
    override public func pomTouched(world: ActorWorld, stomp: Bool) {}
    /// After Pom melts, the round he was on starts again; rounds already won stay won.
    override public func reset() {
        if isBeaten { return }
        hits = round * 3; box = spawnBox; phase = .idle(1.5); step = 0; age = 0; alive = true
    }
}

/// A present full of gloom, tossed at Pom in an arc. Whip it and it flies straight back at Santa.
public final class GloomPresent: Actor {
    override public class var size: (w: Double, h: Double) { (46, 46) }
    static let gravity = 1500.0, back = 950.0
    public weak var santa: GloomSanta?
    public private(set) var returned = false
    var landed = 0.0
    override public var harmful: Bool { !returned }
    override public var stompable: Bool { false }
    override public func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        if returned, let s = santa {
            let to = s.box.center - box.center, d = to.length
            box = box.offsetBy(d < 1 ? .zero : to * (min(d, GloomPresent.back * dt) / d))
            if box.intersects(s.box) { alive = false; s.hit(world: world) }
            return
        }
        let floor = santa?.spawnBox.minY ?? Tuning.tile
        if box.minY > floor + 0.5 || vel.y > 0 {
            vel.y -= GloomPresent.gravity * dt; box = box.offsetBy(vel * dt)
            if box.minY <= floor { box.y = floor; vel = .zero }
        } else {
            landed += dt; if landed > 1.2 { poof(world) }
        }
        if age > 6 { poof(world) }
    }
    func poof(_ world: ActorWorld) { alive = false; world.emit(.shatter) }
    override public func pomTouched(world: ActorWorld, stomp: Bool) { if !returned { world.pom.hurt(); poof(world) } }
    override public func whipped(world: ActorWorld) { guard !returned else { return }; returned = true; vel = .zero; world.emit(.jingle) }
    override public func rolledInto(world: ActorWorld) { whipped(world: world) }
    override public func reset() { alive = false }
}

/// Santa's stamp sends a ripple of gloom rolling along the floor. Jump it.
public final class Shockwave: Actor {
    override public class var size: (w: Double, h: Double) { (56, 44) }
    override public var harmful: Bool { true }
    override public var stompable: Bool { false }
    override public func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        box = box.offsetBy(Vec2(x: -(props["speed"] ?? 430) * dt, y: 0))
        if age > 6 || world.map.tile(Int(floor(box.minX / Tuning.tile)), Int(floor((box.minY + 8) / Tuning.tile))).isSolid { alive = false }
    }
    override public func pomTouched(world: ActorWorld, stomp: Bool) { world.pom.hurt() }
    override public func whipped(world: ActorWorld) {}
    override public func reset() { alive = false }
}
