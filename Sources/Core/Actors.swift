import Foundation

public enum SessionEvent: Equatable {
    case pom(PomEvent)
    case collected(String)
    case ornament(Int)
    case checkpoint(Int)
    case powerGained(PowerKind)
    case powerLost
    case enemyDefeated(String)
    case jingle
    case levelComplete
    case bossHit(Int)
    case bossDefeated
    case bossSlam
    case healed
    case respawned
    case shatter
    case bell(Int)
    case gateOpened
}

/// What actors can see and do. Implemented by LevelSession.
public protocol ActorWorld: AnyObject {
    var map: TileMap { get set }
    var pom: Pom { get set }
    var jumpHeld: Bool { get }
    func emit(_ e: SessionEvent)
    func spawn(_ a: Actor)
    func grantPower(_ k: PowerKind)
    func reachCheckpoint(_ index: Int, at: Vec2)
    func reachGoal()
}

/// Base class for everything placed in a level besides tiles and ropes.
open class Actor {
    public let kind: String
    public var box: AABB
    public var vel: Vec2 = .zero
    public var alive = true
    public var facing = -1.0
    public var props: [String: Double]
    public var age = 0.0
    public let spawnBox: AABB
    public var onGround = false

    open class var size: (w: Double, h: Double) { (48, 48) }

    /// `at` is the bottom-center position in pixels.
    public required init(kind: String, at: Vec2, props: [String: Double]) {
        let s = type(of: self).size
        self.kind = kind
        self.props = props
        self.box = AABB(x: at.x - s.w / 2, y: at.y, w: s.w, h: s.h)
        self.spawnBox = box
        if let f = props["facing"] { facing = f >= 0 ? 1 : -1 }
    }

    open var isEnemy: Bool { false }
    /// Enemies that can be defeated by landing on them.
    open var stompable: Bool { true }
    /// Whether touching this actor counts as a hit to Pom.
    open var harmful: Bool { isEnemy }

    open func update(dt: Double, world: ActorWorld) { age += dt }
    open func pomTouched(world: ActorWorld, stomp: Bool) {
        guard harmful else { return }
        if stomp && stompable { defeat(world: world); world.pom.bounce(holdingJump: world.jumpHeld) }
        else { world.pom.hurt() }
    }
    open func whipped(world: ActorWorld) { if isEnemy { defeat(world: world) } }
    open func rolledInto(world: ActorWorld) { if isEnemy { defeat(world: world) } }
    open func defeat(world: ActorWorld) {
        guard alive else { return }
        alive = false
        world.emit(.enemyDefeated(kind))
    }
    /// Upward push on Pom (px/s²) while he is inside; `clock` is the level's own clock.
    open func lift(for box: AABB, clock: Double) -> Double { 0 }
    /// Sideways push on Pom (px/s) while he is inside.
    open func push(for box: AABB, clock: Double) -> Double { 0 }
    /// Restore spawn state (enemies after Pom respawns).
    open func reset() { box = spawnBox; vel = .zero; alive = true; age = 0; facing = props["facing"].map { $0 >= 0 ? 1 : -1 } ?? -1 }

    /// Shared ground-walker physics: gravity, collision, turn at walls and ledges.
    func walk(speed: Double, dt: Double, world: ActorWorld, turnAtLedges: Bool = true) {
        vel.x = facing * speed
        vel.y = max(-Tuning.maxFall, vel.y - Tuning.gravity * dt)
        var b = Body(box: box, vel: vel)
        let r = Collision.move(&b, dt: dt, map: &world.map)
        box = b.box; vel = b.vel; onGround = b.onGround
        if r.hitWall { facing = -facing }
        if let range = props["range"], abs(box.center.x - spawnBox.center.x) > range * Tuning.tile,
           (box.center.x - spawnBox.center.x) * facing > 0 { facing = -facing }
        if turnAtLedges && onGround {
            let footX = facing > 0 ? box.maxX + 2 : box.minX - 2
            let col = Int(floor(footX / Tuning.tile)), row = Int(floor((box.minY - 1) / Tuning.tile))
            let t = world.map.tile(col, row)
            if !(t.isSolid || t == .oneWay) { facing = -facing }
        }
    }
}

public enum ActorRegistry {
    nonisolated(unsafe) static var types: [String: Actor.Type] = [:]

    public static func register(_ kind: String, _ type: Actor.Type) { types[kind] = type }

    /// `at` is in tiles: x = column (actor centered on it), y = row it stands on top of.
    public static func make(kind: String, at tile: [Double], props: [String: Double]?) -> Actor? {
        guard let t = types[kind], tile.count >= 2 else { return nil }
        return t.init(kind: kind, at: Vec2(x: (tile[0] + 0.5) * Tuning.tile, y: tile[1] * Tuning.tile), props: props ?? [:])
    }

    public static func registerDefaults() {
        register("grumpyGift", GrumpyGift.self)
        register("hollyHedgehog", HollyHedgehog.self)
        register("jingleBat", JingleBat.self)
        register("fruitcakeBlob", FruitcakeBlob.self)
        register("fruitcakeCrumb", FruitcakeCrumb.self)
        register("peppermint", Peppermint.self)
        register("goldenOrnament", GoldenOrnament.self)
        register("powerupGift", PowerupGift.self)
        register("checkpoint", Checkpoint.self)
        register("goal", Goal.self)
        register("sign", Sign.self)
        register("windZone", WindZone.self)
        register("avalanche", Avalanche.self)
        register("fallingIcicle", FallingIcicle.self)
        register("giantSnowball", GiantSnowball.self)
        register("oldDrift", OldDrift.self)
        register("marshmallow", Marshmallow.self)
        register("cocoa", Cocoa.self)
        register("nutcracker", Nutcracker.self)
        register("candyShot", CandyShot.self)
        register("crumble", CrumbleStep.self)
        register("gondola", Gondola.self)
        register("twinkle", Twinkle.self)
        register("rideStar", Ride.self)
        register("toyTrain", Ride.self)
        register("cableCar", Ride.self)
        register("popper", Popper.self)
        register("bell", Bell.self)
        register("gate", Gate.self)
        register("snowLauncher", SnowLauncher.self)
        register("slush", Slush.self)
        register("penguin", Penguin.self)
        register("bauble", Bauble.self)
        register("candle", Candle.self)
        register("skyLantern", Ride.self)
        register("fairyLight", Twinkle.self)
        register("squirrel", Squirrel.self)
        register("pinecone", Pinecone.self)
        register("tangle", Tangle.self)
        register("gloomling", Gloomling.self)
        register("gloomTide", Slush.self)
        register("crookedStar", CrookedStar.self)
        register("starBulb", StarBulb.self)
        register("gloomShard", GloomShard.self)
        register("gloomBeam", GloomBeam.self)
        register("iceFloe", IceFloe.self)
        register("seal", Seal.self)
        register("gust", Gust.self)
        register("snowHare", SnowHare.self)
        register("auroraBridge", AuroraBridge.self)
        register("toyPress", ToyPress.self)
        register("lever", Lever.self)
        register("toySoldier", ToySoldier.self)
        register("ribbon", Ride.self)
        register("paperRolls", PaperRolls.self)
        register("paperRoll", PaperRoll.self)
        register("tapeBug", TapeBug.self)
        register("gloomCloud", GloomCloud.self)
        register("icicleStorm", IcicleStorm.self)
        register("gloomSanta", GloomSanta.self)
        register("gloomPresent", GloomPresent.self)
        register("shockwave", Shockwave.self)
    }

    public static var registeredKinds: Set<String> { Set(types.keys) }
}

/// Contact rules between Pom and actors, run once per fixed step after movement.
public enum Interactions {
    public static func resolve(world: ActorWorld, actors: [Actor], prevPomBottom: Double) {
        guard world.pom.isAlive else { return }
        let whip = world.pom.whipBox()
        for a in actors where a.alive {
            if let w = whip, w.intersects(a.box) { a.whipped(world: world); if !a.alive { continue } }
            guard world.pom.isAlive, world.pom.body.box.intersects(a.box) else { continue }
            if world.pom.isRolling && a.isEnemy {
                a.rolledInto(world: world)
                if a.alive { a.pomTouched(world: world, stomp: false) }
                continue
            }
            let stomp = world.pom.body.vel.y <= 0 && prevPomBottom >= a.box.maxY - 14
            a.pomTouched(world: world, stomp: stomp)
        }
    }
}
