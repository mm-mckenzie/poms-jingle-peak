import Foundation

public enum PomState: Equatable {
    case normal
    case rolling(t: Double)
    case climbing(rope: Int)
    case swinging(rope: Int)
    case dead
}

public enum PomEvent: Equatable {
    case jumped, doubleJumped, wallJumped, landed, rolled, whipped, bounced, hurt, died, grabbedRope, releasedRope, loaded, fired
    case smashed(Int)
    /// Landed from a Jingle Boots dive.
    case stomped
}

/// Pom the snowman: movement, attacks, damage, ropes.
public struct Pom {
    public var body: Body
    public var state: PomState = .normal
    public var facing: Double = 1
    public var hearts: Int = Tuning.maxHearts
    public var invuln: Double = 0
    public var power: PowerKind? = nil
    /// Level testing only: nothing but falling out of the world can stop him.
    var invincible = false
    public var puffUsed = false
    public var whipTimer: Double = 0
    public var gliding = false
    /// Diving with the Jingle Boots.
    public var stomping = false
    /// Flying the little plane: the speed the screen moves on at. nil on foot.
    public var plane: Double? = nil
    /// Sticky Mittens: which side he is holding on to (-1 left, 1 right, 0 not at all).
    public private(set) var clinging = 0.0
    /// While positive he is still flying off the wall he sprang from.
    var wallLockTimer: Double = 0
    /// Set by the session for the current step; Pom never smashes on his own.
    var coyoteTimer: Double = 0
    var bufferTimer: Double = 0
    var rollCooldown: Double = 0
    var jumping = false
    var dropTimer: Double = 0
    var regrabTimer: Double = 0
    var lastRope: Int = -1
    /// While positive, the rope Pom just left can't be caught again from the long "reaching" distance.
    var noReachTimer: Double = 0
    var pending: [PomEvent] = []
    /// Index of the moving platform he is standing on (managed by Platforms).
    public var platform: Int? = nil
    /// Inside or just fired from a party-popper cannon.
    public struct Flight: Equatable { public var wait: Double; var t: Double; let vel: Vec2 }
    public internal(set) var flight: Flight? = nil
    var popperTimer: Double = 0
    var lastPopper = Vec2(x: -1, y: -1)
    static let fuse = 0.35

    public init(at bottomCenter: Vec2) {
        body = Body(box: AABB(x: bottomCenter.x - Tuning.pomSize.w / 2, y: bottomCenter.y,
                              w: Tuning.pomSize.w, h: Tuning.pomSize.h))
    }

    public var isAlive: Bool { state != .dead }
    public var isRolling: Bool { if case .rolling = state { return true }; return false }

    // MARK: - External interactions

    /// Returns false while invulnerable or dead.
    @discardableResult
    public mutating func hurt() -> Bool {
        guard invuln <= 0, state != .dead, flight == nil, !invincible else { return false }
        hearts -= 1
        invuln = Tuning.invuln
        pending.append(.hurt)
        if hearts <= 0 {
            hearts = 0; state = .dead; body.vel = .zero
            pending.append(.died)
        } else {
            if case .climbing = state { state = .normal }
            if case .swinging = state { state = .normal }
            body.vel.y = max(body.vel.y, 600)
            body.vel.x = -facing * 300
        }
        return true
    }

    /// Instant death (pits, avalanche).
    public mutating func kill(fell: Bool = false) {
        guard state != .dead, fell || !invincible else { return }
        hearts = 0; state = .dead; body.vel = .zero
        pending.append(.died)
    }

    public mutating func bounce(holdingJump: Bool) {
        body.vel.y = holdingJump ? Tuning.bounceHoldVel : Tuning.bounceVel
        if stomping { body.vel.y = max(body.vel.y, Tuning.stompBounceVel); stomping = false }
        puffUsed = false
        jumping = false
        pending.append(.bounced)
    }

    /// Thrown upward by a marshmallow.
    public mutating func launch(_ v: Double) {
        body.vel.y = v; puffUsed = false; jumping = false; coyoteTimer = 0; bufferTimer = 0
        pending.append(.bounced)
    }

    /// Climb into a cannon. False if he only just left this one or is already sitting in one.
    mutating func load(at c: Vec2, velocity: Vec2, time: Double) -> Bool {
        if state == .dead || (popperTimer > 0 && c == lastPopper) || (flight?.wait ?? 0) > 0 { return false }
        if isRolling { endRoll() }
        state = .normal; platform = nil; lastPopper = c
        body.box = AABB(x: c.x - Tuning.pomSize.w / 2, y: c.y - 35, w: Tuning.pomSize.w, h: Tuning.pomSize.h)
        body.vel = .zero; body.onGround = false; coyoteTimer = 0; bufferTimer = 0
        flight = Flight(wait: Pom.fuse, t: time, vel: velocity)
        if abs(velocity.x) > 1 { facing = velocity.x > 0 ? 1 : -1 }
        pending.append(.loaded)
        return true
    }

    /// The little plane: it flies on with the screen; Pom steers up, down, a little ahead or behind.
    /// Bumping into snow or ice costs a heart.
    mutating func stepPlane(_ scroll: Double, _ i: InputState, dt: Double, map: inout TileMap) {
        let up = i.moveY > 0.5 || i.jumpHeld || i.altJumpHeld, down = i.moveY < -0.5 || i.rollHeld || i.altRollHeld
        let mx = abs(i.moveX) < 0.2 ? 0 : max(-1, min(1, i.moveX))
        body.vel.x = approach(body.vel.x, scroll + mx * Tuning.planeSteer, 2400 * dt)
        body.vel.y = approach(body.vel.y, (up == down ? 0 : (up ? 1 : -1)) * Tuning.planeClimb, 3000 * dt)
        facing = 1
        let r = Collision.move(&body, dt: dt, map: &map)
        body.onGround = false
        if r.hitWall || r.hitCeiling || r.landed {
            hurt()
            if r.landed { body.vel.y = 260 } else if r.hitCeiling { body.vel.y = -260 }
        }
    }

    /// Straight-line cannon flight; ends on time, on hitting something, or when Jump is pressed.
    mutating func stepFlight(_ f: Flight, _ input: InputState, dt: Double, map: inout TileMap, ev: inout [PomEvent]) {
        var f = f
        if f.wait > 0 {
            f.wait -= dt; flight = f
            if f.wait <= 0 { ev.append(.fired); popperTimer = 0.5 }
            return
        }
        body.vel = f.vel
        let r = Collision.move(&body, dt: dt, map: &map)
        f.t -= dt
        puffUsed = false; jumping = false
        if f.t <= 0 || r.hitWall || r.hitCeiling || r.landed || input.jumpPressed || input.altJumpPressed {
            flight = nil; bufferTimer = 0
            if input.jumpPressed || input.altJumpPressed { body.vel.y = min(body.vel.y, 500) }
            popperTimer = 0.3
        } else { flight = f }
    }

    public func whipBox() -> AABB? {
        guard whipTimer > 0, state != .dead else { return nil }
        let b = body.box
        let x = facing > 0 ? b.maxX : b.minX - Tuning.whipReach
        return AABB(x: x, y: b.minY + 16, w: Tuning.whipReach, h: 64)
    }

    // MARK: - Step

    /// Folds the W/Up and S/Down keys into jump and roll where they don't already mean something else.
    func resolvingAltKeys(_ i: InputState) -> InputState {
        var r = i
        switch state {
        case .climbing, .dead:
            break                                   // Up climbs; stepClimb decides when a press means "jump off"
        case .swinging:
            r.jumpPressed = r.jumpPressed || i.altJumpPressed   // holding Up hangs on, a new press jumps off
        case .normal, .rolling:
            r.jumpPressed = r.jumpPressed || i.altJumpPressed
            r.jumpHeld = r.jumpHeld || i.altJumpHeld
            let onPlatform = body.onGround && body.groundTile == .oneWay
            if !onPlatform {                        // on a candy-cane platform Down means "drop through"
                r.rollPressed = r.rollPressed || i.altRollPressed
                r.rollHeld = r.rollHeld || i.altRollHeld
            }
        }
        return r
    }

    public mutating func step(_ rawInput: InputState, dt: Double, map: inout TileMap, ropes: inout [Rope], windLift: Double) -> [PomEvent] {
        var ev = pending; pending = []
        if invuln > 0 { invuln -= dt }
        if whipTimer > 0 { whipTimer -= dt }
        if rollCooldown > 0 { rollCooldown -= dt }
        if dropTimer > 0 { dropTimer -= dt }
        if regrabTimer > 0 { regrabTimer -= dt }
        if noReachTimer > 0 { noReachTimer -= dt }
        if popperTimer > 0 { popperTimer -= dt }
        if wallLockTimer > 0 { wallLockTimer -= dt }
        clinging = 0
        if let f = flight, state != .dead { stepFlight(f, rawInput, dt: dt, map: &map, ev: &ev); return ev }
        if let s = plane, state != .dead { stepPlane(s, rawInput, dt: dt, map: &map); ev += pending; pending = []; return ev }
        let reaching = rawInput.moveY > 0.5            // holding W/Up: stretch out for nearby ropes
        // Up next to a rope grabs it straight from the ground instead of jumping.
        var raw = rawInput
        if case .normal = state, body.onGround, raw.altJumpPressed {
            tryGrab(&ropes, reaching: true, ev: &ev)
            if state != .normal { raw.altJumpPressed = false }   // that press grabbed the rope; it isn't also a jump
        }
        let input = resolvingAltKeys(raw)
        bufferTimer = input.jumpPressed ? Tuning.jumpBuffer : max(0, bufferTimer - dt)

        if input.whipPressed && whipTimer <= 0 && state != .dead {
            whipTimer = Tuning.whipTime
            ev.append(.whipped)
        }

        switch state {
        case .dead:
            return ev
        case .climbing(let i):
            stepClimb(input, dt: dt, rope: ropes[i], index: i, ev: &ev)
            return ev
        case .swinging(let i):
            stepSwing(input, dt: dt, ropes: &ropes, index: i, ev: &ev)
            return ev
        default:
            break
        }
        stepNormal(input, dt: dt, map: &map, windLift: windLift, ev: &ev)
        if case .normal = state, !body.onGround { tryGrab(&ropes, reaching: reaching, ev: &ev) }
        ev += pending; pending = []
        return ev
    }

    mutating func stepNormal(_ input: InputState, dt: Double, map: inout TileMap, windLift: Double, ev: inout [PomEvent]) {
        let wasGround = body.onGround
        let sled = power == .rocketSled
        let mx = abs(input.moveX) < 0.2 ? 0 : max(-1, min(1, input.moveX))

        // Roll start / continue
        if case .rolling(let t) = state {
            let nt = t - dt
            if nt <= 0 && canStand(map) {
                endRoll()
            } else {
                state = .rolling(t: nt)
                let spd = max(abs(body.vel.x), Tuning.rollSpeed)
                if body.onGround { body.vel.x = facing * spd }
            }
        } else if input.rollPressed && body.onGround && rollCooldown <= 0 && !sled {
            if mx != 0 { facing = mx > 0 ? 1 : -1 }
            startRoll()
            body.vel.x = facing * max(abs(body.vel.x), Tuning.rollSpeed)
            ev.append(.rolled)
        }

        // Horizontal
        if sled {
            facing = 1
            body.vel.x = min(Tuning.sledSpeed, body.vel.x + Tuning.sledAccel * dt)
        } else if !isRolling || !body.onGround {
            if mx != 0 && !isRolling && wallLockTimer <= 0 { facing = mx > 0 ? 1 : -1 }
            let target = (wallLockTimer > 0 ? facing : mx) * Tuning.runMax
            let ice = body.onGround && body.groundTile == .ice
            var accel: Double
            if !body.onGround { accel = Tuning.airAccel }
            else if ice { accel = mx == 0 ? Tuning.iceDecel : Tuning.iceAccel }
            else { accel = mx == 0 ? Tuning.groundDecel : Tuning.groundAccel }
            // Keep extra momentum (roll-jumps) in the air while holding the same direction.
            let keepMomentum = !body.onGround && mx != 0 && body.vel.x * mx > Tuning.runMax
            if !keepMomentum { body.vel.x = approach(body.vel.x, target, accel * dt) }
        }

        // Timers for jump forgiveness
        if body.onGround { coyoteTimer = Tuning.coyote; puffUsed = false } else { coyoteTimer = max(0, coyoteTimer - dt) }

        // Drop through one-way platforms: down + jump
        var dropThrough = dropTimer > 0
        if bufferTimer > 0 && body.onGround && body.groundTile == .oneWay && input.moveY < -0.5 {
            dropTimer = 0.2; dropThrough = true; bufferTimer = 0; coyoteTimer = 0
        }

        // Jumps
        if bufferTimer > 0 && (body.onGround || coyoteTimer > 0) {
            body.vel.y = Tuning.jumpVel
            jumping = true; bufferTimer = 0; coyoteTimer = 0
            ev.append(.jumped)
        } else if input.jumpPressed && !body.onGround && coyoteTimer <= 0 && power == .gustScarf && !puffUsed {
            body.vel.y = Tuning.scarfPuffVel
            puffUsed = true; jumping = true; bufferTimer = 0
            ev.append(.doubleJumped)
        }
        // Sticky Mittens: lean on a wall to hold on, jump to spring away from it
        if power == .stickyMittens && !body.onGround && !isRolling && wallLockTimer <= 0 {
            let side = wall(map, leaning: mx)
            if side != 0 && bufferTimer > 0 && coyoteTimer <= 0 {
                facing = -side; body.vel = Vec2(x: facing * Tuning.wallJumpX, y: Tuning.wallJumpY)
                wallLockTimer = Tuning.wallLock; jumping = true; bufferTimer = 0
                ev.append(.wallJumped)
            } else if side != 0 && mx * side > 0 && body.vel.y <= 0 { clinging = side }
        }
        if jumping && !input.jumpHeld && body.vel.y > 0 { body.vel.y *= Tuning.jumpCutMul; jumping = false }
        if body.vel.y <= 0 { jumping = false }

        // Gravity, wind, glide
        body.vel.y = max(-Tuning.maxFall, body.vel.y - Tuning.gravity * dt)
        if !body.onGround { body.vel.y += windLift * dt }
        if clinging != 0 { body.vel.y = max(body.vel.y, -Tuning.clingSlide) }
        gliding = false
        if power == .gustScarf && !body.onGround && input.jumpHeld && body.vel.y < -Tuning.scarfGlideFall {
            body.vel.y = -Tuning.scarfGlideFall; gliding = true
        } else if power == .gustScarf && !body.onGround && input.jumpHeld && body.vel.y <= 0 {
            gliding = true
        }

        // Jingle Boots: Down in the air dives straight down, smashing frozen blocks.
        if power != .jingleBoots || body.onGround || isRolling { stomping = false }
        else if !stomping && input.moveY < -0.5 && clinging == 0 { stomping = true; jumping = false }
        if stomping { body.vel.y = -Tuning.stompVel; gliding = false }

        let drift = body.onGround ? (body.groundTile?.drift ?? 0) : 0      // conveyor belts
        body.vel.x += drift
        let diving = stomping
        let r = Collision.move(&body, dt: dt, map: &map, dropThrough: dropThrough, smash: sled, stomp: diving)
        if !r.hitWall { body.vel.x -= drift }
        for _ in r.smashed { ev.append(.smashed(1)) }
        if r.landed && !wasGround { ev.append(.landed) }
        if r.landed && diving { stomping = false; ev.append(.stomped) }
        if r.touchedSpikes { hurt() }
    }

    /// The side with a wall within a hand's reach of his middle (the one he leans toward first), or 0.
    func wall(_ map: TileMap, leaning mx: Double) -> Double {
        for side in mx < 0 ? [-1.0, 1] : [1.0, -1] {
            let col = Int(floor((side > 0 ? body.box.maxX + 6 : body.box.minX - 6) / Tuning.tile))
            if col >= 0, col < map.width, map.tile(col, Int(floor(body.box.center.y / Tuning.tile))).isSolid { return side }
        }
        return 0
    }

    mutating func startRoll() {
        let b = body.box
        body.box = AABB(x: b.center.x - Tuning.pomRollSize.w / 2, y: b.minY, w: Tuning.pomRollSize.w, h: Tuning.pomRollSize.h)
        state = .rolling(t: Tuning.rollTime)
    }

    mutating func endRoll() {
        let b = body.box
        body.box = AABB(x: b.center.x - Tuning.pomSize.w / 2, y: b.minY, w: Tuning.pomSize.w, h: Tuning.pomSize.h)
        state = .normal
        rollCooldown = Tuning.rollCooldown
        if body.onGround { body.vel.x = facing * min(abs(body.vel.x), Tuning.runMax) }
    }

    func canStand(_ map: TileMap) -> Bool {
        let b = body.box
        let stand = AABB(x: b.center.x - Tuning.pomSize.w / 2, y: b.minY, w: Tuning.pomSize.w, h: Tuning.pomSize.h)
        for row in Collision.cellRange(stand.minY, stand.maxY) {
            for col in Collision.cellRange(stand.minX, stand.maxX) where map.tile(col, row).isSolid {
                if stand.intersects(map.cellRect(col, row)) { return false }
            }
        }
        return true
    }

    // MARK: - Ropes

    mutating func tryGrab(_ ropes: inout [Rope], reaching: Bool, ev: inout [PomEvent]) {
        let c = body.box.center
        for (i, rope) in ropes.enumerated() {
            if regrabTimer > 0 && i == lastRope { continue }
            let far = reaching && !(noReachTimer > 0 && i == lastRope)
            switch rope.kind {
            case .climb:
                let bottom = rope.anchor.y - rope.length
                if abs(c.x - rope.anchor.x) <= (far ? Tuning.climbReach : 20) && body.box.maxY > bottom && body.box.minY < rope.anchor.y {
                    state = .climbing(rope: i); lastRope = i
                    body.vel = .zero
                    body.box.x = rope.anchor.x - body.box.w / 2
                    body.box.y = max(body.box.y, bottom + 24 - body.box.h)   // never hang below the rope's end
                    ev.append(.grabbedRope); return
                }
            case .swing:
                let tip = rope.pendulum.tip(anchor: rope.anchor)
                let hand = Vec2(x: c.x, y: body.box.maxY - 10)
                if (hand - tip).length <= (far ? Tuning.swingReach : 40) {
                    state = .swinging(rope: i); lastRope = i
                    let rel = hand - rope.anchor
                    ropes[i].pendulum.angle = atan2(rel.x, -rel.y)
                    ropes[i].pendulum.angVel = body.vel.x / rope.length
                    body.vel = .zero
                    ev.append(.grabbedRope); return
                }
            }
        }
    }

    mutating func release(_ index: Int, ev: inout [PomEvent]) {
        state = .normal; lastRope = index; regrabTimer = 0.25; noReachTimer = 0.7
        jumping = true; puffUsed = false
        ev.append(.releasedRope)
    }

    mutating func stepClimb(_ input: InputState, dt: Double, rope: Rope, index: Int, ev: inout [PomEvent]) {
        let bottom = rope.anchor.y - rope.length
        let my = abs(input.moveY) < 0.3 ? 0 : input.moveY
        body.box.y += my * Tuning.climbSpeed * dt
        body.box.y = min(body.box.y, rope.anchor.y - body.box.h)
        if body.box.maxY < bottom + 20 { release(index, ev: &ev); return }
        if abs(input.moveX) > 0.2 { facing = input.moveX > 0 ? 1 : -1 }
        // Up climbs, so it only jumps off when steering away from the rope or when there's no rope left to climb.
        let steering = abs(input.moveX) > 0.2, atTop = body.box.maxY >= rope.anchor.y - 1
        let upJump = (input.altJumpPressed && (steering || atTop)) || (input.altJumpHeld && steering && atTop)
        if input.jumpPressed || upJump {
            body.vel = Vec2(x: (abs(input.moveX) > 0.2 ? facing : 0) * Tuning.runMax, y: Tuning.jumpVel * 0.8)
            release(index, ev: &ev)
        }
    }

    mutating func stepSwing(_ input: InputState, dt: Double, ropes: inout [Rope], index: Int, ev: inout [PomEvent]) {
        let push = abs(input.moveX) < 0.2 ? 0 : input.moveX
        if push != 0 { facing = push > 0 ? 1 : -1 }
        ropes[index].pendulum.step(dt: dt, push: push)
        let tip = ropes[index].pendulum.tip(anchor: ropes[index].anchor)
        body.box.x = tip.x - body.box.w / 2
        body.box.y = tip.y + 10 - body.box.h
        if input.jumpPressed {
            let v = ropes[index].pendulum.tipVelocity
            body.vel = Vec2(x: v.x, y: max(v.y, 0) + Tuning.jumpVel * 0.6)
            release(index, ev: &ev)
        } else if input.altRollPressed {
            body.vel = ropes[index].pendulum.tipVelocity     // Down: just let go
            release(index, ev: &ev)
        }
    }
}

func approach(_ v: Double, _ target: Double, _ step: Double) -> Double {
    v < target ? min(v + step, target) : max(v - step, target)
}

extension Pom {
    /// Events queued by hurt()/bounce()/kill() outside of step().
    public mutating func drainPending() -> [PomEvent] { let p = pending; pending = []; return p }
}
