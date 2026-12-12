import Foundation

/// Walking present box with angry eyes.
final class GrumpyGift: Actor {
    override class var size: (w: Double, h: Double) { (52, 52) }
    override var isEnemy: Bool { true }
    override func update(dt: Double, world: ActorWorld) { super.update(dt: dt, world: world); walk(speed: 90, dt: dt, world: world) }
}

/// Spiky hedgehog of holly leaves: cannot be stomped, only rolled into or whipped.
final class HollyHedgehog: Actor {
    override class var size: (w: Double, h: Double) { (56, 44) }
    override var isEnemy: Bool { true }
    override var stompable: Bool { false }
    override func update(dt: Double, world: ActorWorld) { super.update(dt: dt, world: world); walk(speed: 70, dt: dt, world: world) }
    override func pomTouched(world: ActorWorld, stomp: Bool) {
        world.pom.hurt()
        if stomp { world.pom.body.vel.y = 700 }
    }
}

/// Bell-bodied bat that hovers, jingles, then swoops down in an arc.
final class JingleBat: Actor {
    override class var size: (w: Double, h: Double) { (48, 40) }
    override var isEnemy: Bool { true }
    var jingled = false
    var amp: Double { props["amp"] ?? 96 }
    var period: Double { props["period"] ?? 2.0 }
    static let diveTime = 1.0

    override func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        let cycle = period + JingleBat.diveTime
        let p = age.truncatingRemainder(dividingBy: cycle)
        if p < dt {
            jingled = false; facing = world.pom.body.box.center.x >= box.center.x ? 1 : -1
            // Never roam far from home, so bats don't pile up on Pom over a long level.
            let off = box.center.x - spawnBox.center.x
            if abs(off) > 3 * Tuning.tile { facing = off > 0 ? -1 : 1 }
        }
        if p < period {
            box.y = spawnBox.y + 10 * sin(age * 4)
            if !jingled && p >= period - 0.6 { jingled = true; world.emit(.jingle) }
        } else {
            let s = (p - period) / JingleBat.diveTime
            box.y = spawnBox.y - 2 * amp * sin(.pi * s)
            box.x += facing * 220 * dt
        }
    }
}

/// Hopping fruitcake that splits into two crumbs when first hit.
final class FruitcakeBlob: Actor {
    override class var size: (w: Double, h: Double) { (56, 48) }
    override var isEnemy: Bool { true }
    var hopTimer = 1.2
    override func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        hopTimer -= dt
        if onGround && hopTimer <= 0 {
            hopTimer = 1.2
            facing = world.pom.body.box.center.x >= box.center.x ? 1 : -1
            vel.y = 700
        }
        let speed = onGround ? 0.0 : 120.0
        let vy = vel.y
        walk(speed: speed, dt: dt, world: world, turnAtLedges: false)
        if vy > 0 && vel.y == 0 { vel.y = 0 }
    }
    override func defeat(world: ActorWorld) {
        guard alive else { return }
        alive = false
        world.emit(.enemyDefeated(kind))
        for dx in [-1.0, 1.0] {
            let c = FruitcakeCrumb(kind: "fruitcakeCrumb", at: Vec2(x: box.center.x + dx * 18, y: box.minY), props: [:])
            c.facing = dx; c.vel.y = 500
            world.spawn(c)
        }
    }
    override func reset() { super.reset(); hopTimer = 1.2 }
}

final class FruitcakeCrumb: Actor {
    override class var size: (w: Double, h: Double) { (28, 24) }
    override var isEnemy: Bool { true }
    override func update(dt: Double, world: ActorWorld) {
        super.update(dt: dt, world: world)
        walk(speed: 140, dt: dt, world: world)
    }
}
