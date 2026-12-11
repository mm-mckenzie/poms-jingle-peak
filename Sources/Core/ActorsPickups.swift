import Foundation

final class Peppermint: Actor {
    override class var size: (w: Double, h: Double) { (28, 28) }
    override func pomTouched(world: ActorWorld, stomp: Bool) {
        alive = false; world.emit(.collected("peppermint"))
    }
    /// Collected pickups stay collected across respawns.
    override func reset() {}
}

final class GoldenOrnament: Actor {
    override class var size: (w: Double, h: Double) { (40, 40) }
    var index: Int { Int(props["index"] ?? 0) }
    override func pomTouched(world: ActorWorld, stomp: Bool) {
        alive = false; world.emit(.ornament(index))
    }
    override func reset() {}
}

/// Glowing wrapped gift that grants a sectional power. Stays in place; touching again is harmless.
final class PowerupGift: Actor {
    override class var size: (w: Double, h: Double) { (56, 56) }
    var power: PowerKind { (props["power"] ?? 0) >= 1 ? .rocketSled : .gustScarf }
    override func pomTouched(world: ActorWorld, stomp: Bool) {
        if world.pom.power != power { world.grantPower(power) }
    }
    override func reset() {}
}

final class Checkpoint: Actor {
    override class var size: (w: Double, h: Double) { (40, 128) }
    var reached = false
    override func pomTouched(world: ActorWorld, stomp: Bool) {
        guard !reached else { return }
        reached = true
        world.reachCheckpoint(Int(props["index"] ?? 0), at: Vec2(x: box.center.x, y: box.minY))
    }
    override func reset() {}
}

final class Goal: Actor {
    override class var size: (w: Double, h: Double) { (96, 160) }
    var reached = false
    override func pomTouched(world: ActorWorld, stomp: Bool) {
        guard !reached else { return }
        reached = true; world.reachGoal()
    }
    override func reset() {}
}

/// Decorative candy-cane warning sign (telegraphs pits and hazards). Pom passes through it.
final class Sign: Actor {
    override class var size: (w: Double, h: Double) { (48, 96) }
    override func pomTouched(world: ActorWorld, stomp: Bool) {}
    override func reset() {}
}
