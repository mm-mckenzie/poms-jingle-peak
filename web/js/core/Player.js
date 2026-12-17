// Port of Sources/Core/Player.swift. States are objects: {kind:'normal'|'rolling'|'climbing'|'swinging'|'dead', t?, rope?}.
// Events are strings ('jumped', 'smashed', …).
import { Tuning } from './Tuning.js';
import { Vec2, AABB } from './Math.js';
import { Body, Collision } from './Collision.js';
import { isSolid, drift as tileDrift } from './TileMap.js';

export const S = Object.freeze({
  normal: Object.freeze({ kind: 'normal' }), dead: Object.freeze({ kind: 'dead' }),
  rolling: t => ({ kind: 'rolling', t }), climbing: rope => ({ kind: 'climbing', rope }), swinging: rope => ({ kind: 'swinging', rope }),
});

export function approach(v, target, step) { return v < target ? Math.min(v + step, target) : Math.max(v - step, target); }
const clamp1 = v => Math.max(-1, Math.min(1, v));

/** Pom the snowman: movement, attacks, damage, ropes. */
export class Pom {
  constructor(bottomCenter) {
    this.body = new Body(new AABB(bottomCenter.x - Tuning.pomSize.w / 2, bottomCenter.y, Tuning.pomSize.w, Tuning.pomSize.h));
    this.state = S.normal; this.facing = 1; this.hearts = Tuning.maxHearts; this.invuln = 0; this.power = null;
    this.invincible = false; this.puffUsed = false; this.whipTimer = 0; this.gliding = false; this.stomping = false;
    this.plane = null; this.clinging = 0; this.wallLockTimer = 0; this.coyoteTimer = 0; this.bufferTimer = 0;
    this.rollCooldown = 0; this.jumping = false; this.dropTimer = 0; this.regrabTimer = 0; this.lastRope = -1;
    this.noReachTimer = 0; this.pending = []; this.platform = null; this.flight = null; this.popperTimer = 0;
    this.lastPopper = new Vec2(-1, -1);
  }
  static fuse = 0.35;

  get isAlive() { return this.state.kind !== 'dead'; }
  get isRolling() { return this.state.kind === 'rolling'; }

  /** Returns false while invulnerable or dead. */
  hurt() {
    if (!(this.invuln <= 0) || this.state.kind === 'dead' || this.flight !== null || this.invincible) return false;
    this.hearts -= 1; this.invuln = Tuning.invuln; this.pending.push('hurt');
    if (this.hearts <= 0) { this.hearts = 0; this.state = S.dead; this.body.vel = Vec2.zero; this.pending.push('died'); }
    else {
      if (this.state.kind === 'climbing' || this.state.kind === 'swinging') this.state = S.normal;
      this.body.vel.y = Math.max(this.body.vel.y, 600);
      this.body.vel.x = -this.facing * 300;
    }
    return true;
  }
  /** Instant death (pits, avalanche). */
  kill(fell = false) {
    if (this.state.kind === 'dead' || !(fell || !this.invincible)) return;
    this.hearts = 0; this.state = S.dead; this.body.vel = Vec2.zero; this.pending.push('died');
  }
  bounce(holdingJump) {
    this.body.vel.y = holdingJump ? Tuning.bounceHoldVel : Tuning.bounceVel;
    if (this.stomping) { this.body.vel.y = Math.max(this.body.vel.y, Tuning.stompBounceVel); this.stomping = false; }
    this.puffUsed = false; this.jumping = false; this.pending.push('bounced');
  }
  /** Thrown upward by a marshmallow. */
  launch(v) { this.body.vel.y = v; this.puffUsed = false; this.jumping = false; this.coyoteTimer = 0; this.bufferTimer = 0; this.pending.push('bounced'); }

  /** Climb into a cannon. False if he only just left this one or is already sitting in one. */
  load(c, velocity, time) {
    if (this.state.kind === 'dead' || (this.popperTimer > 0 && c.eq(this.lastPopper)) || (this.flight?.wait ?? 0) > 0) return false;
    if (this.isRolling) this.endRoll();
    this.state = S.normal; this.platform = null; this.lastPopper = c.copy();
    this.body.box = new AABB(c.x - Tuning.pomSize.w / 2, c.y - 35, Tuning.pomSize.w, Tuning.pomSize.h);
    this.body.vel = Vec2.zero; this.body.onGround = false; this.coyoteTimer = 0; this.bufferTimer = 0;
    this.flight = { wait: Pom.fuse, t: time, vel: velocity.copy() };
    if (Math.abs(velocity.x) > 1) this.facing = velocity.x > 0 ? 1 : -1;
    this.pending.push('loaded');
    return true;
  }

  stepPlane(scroll, i, dt, map) {
    const up = i.moveY > 0.5 || i.jumpHeld || i.altJumpHeld, down = i.moveY < -0.5 || i.rollHeld || i.altRollHeld;
    const mx = Math.abs(i.moveX) < 0.2 ? 0 : clamp1(i.moveX);
    this.body.vel.x = approach(this.body.vel.x, scroll + mx * Tuning.planeSteer, 2400 * dt);
    this.body.vel.y = approach(this.body.vel.y, (up === down ? 0 : (up ? 1 : -1)) * Tuning.planeClimb, 3000 * dt);
    this.facing = 1;
    const r = Collision.move(this.body, dt, map);
    this.body.onGround = false;
    if (r.hitWall || r.hitCeiling || r.landed) {
      this.hurt();
      if (r.landed) this.body.vel.y = 260; else if (r.hitCeiling) this.body.vel.y = -260;
    }
  }

  stepFlight(f0, input, dt, map, ev) {
    const f = { ...f0 };
    if (f.wait > 0) {
      f.wait -= dt; this.flight = f;
      if (f.wait <= 0) { ev.push('fired'); this.popperTimer = 0.5; }
      return;
    }
    this.body.vel = f.vel.copy();
    const r = Collision.move(this.body, dt, map);
    f.t -= dt;
    this.puffUsed = false; this.jumping = false;
    if (f.t <= 0 || r.hitWall || r.hitCeiling || r.landed || input.jumpPressed || input.altJumpPressed) {
      this.flight = null; this.bufferTimer = 0;
      if (input.jumpPressed || input.altJumpPressed) this.body.vel.y = Math.min(this.body.vel.y, 500);
      this.popperTimer = 0.3;
    } else this.flight = f;
  }

  whipBox() {
    if (!(this.whipTimer > 0) || this.state.kind === 'dead') return null;
    const b = this.body.box;
    const x = this.facing > 0 ? b.maxX : b.minX - Tuning.whipReach;
    return new AABB(x, b.minY + 16, Tuning.whipReach, 64);
  }

  resolvingAltKeys(i) {
    const r = i.copy();
    switch (this.state.kind) {
      case 'climbing': case 'dead': break;
      case 'swinging': r.jumpPressed = r.jumpPressed || i.altJumpPressed; break;
      default: {
        r.jumpPressed = r.jumpPressed || i.altJumpPressed;
        r.jumpHeld = r.jumpHeld || i.altJumpHeld;
        const onPlatform = this.body.onGround && this.body.groundTile === '=';
        if (!onPlatform) { r.rollPressed = r.rollPressed || i.altRollPressed; r.rollHeld = r.rollHeld || i.altRollHeld; }
      }
    }
    return r;
  }

  step(rawInput, dt, map, ropes, windLift) {
    let ev = this.pending; this.pending = [];
    if (this.invuln > 0) this.invuln -= dt;
    if (this.whipTimer > 0) this.whipTimer -= dt;
    if (this.rollCooldown > 0) this.rollCooldown -= dt;
    if (this.dropTimer > 0) this.dropTimer -= dt;
    if (this.regrabTimer > 0) this.regrabTimer -= dt;
    if (this.noReachTimer > 0) this.noReachTimer -= dt;
    if (this.popperTimer > 0) this.popperTimer -= dt;
    if (this.wallLockTimer > 0) this.wallLockTimer -= dt;
    this.clinging = 0;
    if (this.flight !== null && this.state.kind !== 'dead') { this.stepFlight(this.flight, rawInput, dt, map, ev); return ev; }
    if (this.plane !== null && this.state.kind !== 'dead') { this.stepPlane(this.plane, rawInput, dt, map); ev = ev.concat(this.pending); this.pending = []; return ev; }
    const reaching = rawInput.moveY > 0.5;
    const raw = rawInput.copy();
    if (this.state.kind === 'normal' && this.body.onGround && raw.altJumpPressed) {
      this.tryGrab(ropes, true, ev);
      if (this.state.kind !== 'normal') raw.altJumpPressed = false;
    }
    const input = this.resolvingAltKeys(raw);
    this.bufferTimer = input.jumpPressed ? Tuning.jumpBuffer : Math.max(0, this.bufferTimer - dt);
    if (input.whipPressed && this.whipTimer <= 0 && this.state.kind !== 'dead') { this.whipTimer = Tuning.whipTime; ev.push('whipped'); }
    switch (this.state.kind) {
      case 'dead': return ev;
      case 'climbing': { const i = this.state.rope; this.stepClimb(input, dt, ropes[i], i, ev); return ev; }
      case 'swinging': this.stepSwing(input, dt, ropes, this.state.rope, ev); return ev;
    }
    this.stepNormal(input, dt, map, windLift, ev);
    if (this.state.kind === 'normal' && !this.body.onGround) this.tryGrab(ropes, reaching, ev);
    ev = ev.concat(this.pending); this.pending = [];
    return ev;
  }

  stepNormal(input, dt, map, windLift, ev) {
    const body = this.body;
    const wasGround = body.onGround;
    const sled = this.power === 'rocketSled';
    const mx = Math.abs(input.moveX) < 0.2 ? 0 : clamp1(input.moveX);

    if (this.state.kind === 'rolling') {
      const nt = this.state.t - dt;
      if (nt <= 0 && this.canStand(map)) this.endRoll();
      else {
        this.state = S.rolling(nt);
        const spd = Math.max(Math.abs(body.vel.x), Tuning.rollSpeed);
        if (body.onGround) body.vel.x = this.facing * spd;
      }
    } else if (input.rollPressed && body.onGround && this.rollCooldown <= 0 && !sled) {
      if (mx !== 0) this.facing = mx > 0 ? 1 : -1;
      this.startRoll();
      this.body.vel.x = this.facing * Math.max(Math.abs(this.body.vel.x), Tuning.rollSpeed);
      ev.push('rolled');
    }

    if (sled) {
      this.facing = 1;
      this.body.vel.x = Math.min(Tuning.sledSpeed, this.body.vel.x + Tuning.sledAccel * dt);
    } else if (!this.isRolling || !this.body.onGround) {
      if (mx !== 0 && !this.isRolling && this.wallLockTimer <= 0) this.facing = mx > 0 ? 1 : -1;
      const target = (this.wallLockTimer > 0 ? this.facing : mx) * Tuning.runMax;
      const ice = this.body.onGround && this.body.groundTile === 'I';
      let accel;
      if (!this.body.onGround) accel = Tuning.airAccel;
      else if (ice) accel = mx === 0 ? Tuning.iceDecel : Tuning.iceAccel;
      else accel = mx === 0 ? Tuning.groundDecel : Tuning.groundAccel;
      const keepMomentum = !this.body.onGround && mx !== 0 && this.body.vel.x * mx > Tuning.runMax;
      if (!keepMomentum) this.body.vel.x = approach(this.body.vel.x, target, accel * dt);
    }

    if (this.body.onGround) { this.coyoteTimer = Tuning.coyote; this.puffUsed = false; } else this.coyoteTimer = Math.max(0, this.coyoteTimer - dt);

    let dropThrough = this.dropTimer > 0;
    if (this.bufferTimer > 0 && this.body.onGround && this.body.groundTile === '=' && input.moveY < -0.5) {
      this.dropTimer = 0.2; dropThrough = true; this.bufferTimer = 0; this.coyoteTimer = 0;
    }

    if (this.bufferTimer > 0 && (this.body.onGround || this.coyoteTimer > 0)) {
      this.body.vel.y = Tuning.jumpVel; this.jumping = true; this.bufferTimer = 0; this.coyoteTimer = 0; ev.push('jumped');
    } else if (input.jumpPressed && !this.body.onGround && this.coyoteTimer <= 0 && this.power === 'gustScarf' && !this.puffUsed) {
      this.body.vel.y = Tuning.scarfPuffVel; this.puffUsed = true; this.jumping = true; this.bufferTimer = 0; ev.push('doubleJumped');
    }
    if (this.power === 'stickyMittens' && !this.body.onGround && !this.isRolling && this.wallLockTimer <= 0) {
      const side = this.wall(map, mx);
      if (side !== 0 && this.bufferTimer > 0 && this.coyoteTimer <= 0) {
        this.facing = -side; this.body.vel = new Vec2(this.facing * Tuning.wallJumpX, Tuning.wallJumpY);
        this.wallLockTimer = Tuning.wallLock; this.jumping = true; this.bufferTimer = 0; ev.push('wallJumped');
      } else if (side !== 0 && mx * side > 0 && this.body.vel.y <= 0) this.clinging = side;
    }
    if (this.jumping && !input.jumpHeld && this.body.vel.y > 0) { this.body.vel.y *= Tuning.jumpCutMul; this.jumping = false; }
    if (this.body.vel.y <= 0) this.jumping = false;

    this.body.vel.y = Math.max(-Tuning.maxFall, this.body.vel.y - Tuning.gravity * dt);
    if (!this.body.onGround) this.body.vel.y += windLift * dt;
    if (this.clinging !== 0) this.body.vel.y = Math.max(this.body.vel.y, -Tuning.clingSlide);
    this.gliding = false;
    if (this.power === 'gustScarf' && !this.body.onGround && input.jumpHeld && this.body.vel.y < -Tuning.scarfGlideFall) {
      this.body.vel.y = -Tuning.scarfGlideFall; this.gliding = true;
    } else if (this.power === 'gustScarf' && !this.body.onGround && input.jumpHeld && this.body.vel.y <= 0) this.gliding = true;

    if (this.power !== 'jingleBoots' || this.body.onGround || this.isRolling) this.stomping = false;
    else if (!this.stomping && input.moveY < -0.5 && this.clinging === 0) { this.stomping = true; this.jumping = false; }
    if (this.stomping) { this.body.vel.y = -Tuning.stompVel; this.gliding = false; }

    const d = this.body.onGround ? (this.body.groundTile !== null ? tileDrift(this.body.groundTile) : 0) : 0;
    this.body.vel.x += d;
    const diving = this.stomping;
    const r = Collision.move(this.body, dt, map, { dropThrough, smash: sled, stomp: diving });
    if (!r.hitWall) this.body.vel.x -= d;
    for (const _ of r.smashed) ev.push('smashed');
    if (r.landed && !wasGround) ev.push('landed');
    if (r.landed && diving) { this.stomping = false; ev.push('stomped'); }
    if (r.touchedSpikes) this.hurt();
  }

  /** The side with a wall within a hand's reach of his middle (the one he leans toward first), or 0. */
  wall(map, mx) {
    for (const side of mx < 0 ? [-1, 1] : [1, -1]) {
      const col = Math.floor((side > 0 ? this.body.box.maxX + 6 : this.body.box.minX - 6) / Tuning.tile);
      if (col >= 0 && col < map.width && isSolid(map.tile(col, Math.floor(this.body.box.center.y / Tuning.tile)))) return side;
    }
    return 0;
  }
  startRoll() {
    const b = this.body.box;
    this.body.box = new AABB(b.center.x - Tuning.pomRollSize.w / 2, b.minY, Tuning.pomRollSize.w, Tuning.pomRollSize.h);
    this.state = S.rolling(Tuning.rollTime);
  }
  endRoll() {
    const b = this.body.box;
    this.body.box = new AABB(b.center.x - Tuning.pomSize.w / 2, b.minY, Tuning.pomSize.w, Tuning.pomSize.h);
    this.state = S.normal; this.rollCooldown = Tuning.rollCooldown;
    if (this.body.onGround) this.body.vel.x = this.facing * Math.min(Math.abs(this.body.vel.x), Tuning.runMax);
  }
  canStand(map) {
    const b = this.body.box;
    const stand = new AABB(b.center.x - Tuning.pomSize.w / 2, b.minY, Tuning.pomSize.w, Tuning.pomSize.h);
    for (const row of Collision.cellRange(stand.minY, stand.maxY)) for (const col of Collision.cellRange(stand.minX, stand.maxX)) {
      if (isSolid(map.tile(col, row)) && stand.intersects(map.cellRect(col, row))) return false;
    }
    return true;
  }

  tryGrab(ropes, reaching, ev) {
    const c = this.body.box.center;
    for (let i = 0; i < ropes.length; i++) {
      const rope = ropes[i];
      if (this.regrabTimer > 0 && i === this.lastRope) continue;
      const far = reaching && !(this.noReachTimer > 0 && i === this.lastRope);
      if (rope.kind === 'climb') {
        const bottom = rope.anchor.y - rope.length;
        if (Math.abs(c.x - rope.anchor.x) <= (far ? Tuning.climbReach : 20) && this.body.box.maxY > bottom && this.body.box.minY < rope.anchor.y) {
          this.state = S.climbing(i); this.lastRope = i; this.body.vel = Vec2.zero;
          this.body.box.x = rope.anchor.x - this.body.box.w / 2;
          this.body.box.y = Math.max(this.body.box.y, bottom + 24 - this.body.box.h);
          ev.push('grabbedRope'); return;
        }
      } else {
        const tip = rope.pendulum.tip(rope.anchor);
        const hand = new Vec2(c.x, this.body.box.maxY - 10);
        if (hand.sub(tip).length <= (far ? Tuning.swingReach : 40)) {
          this.state = S.swinging(i); this.lastRope = i;
          const rel = hand.sub(rope.anchor);
          ropes[i].pendulum.angle = Math.atan2(rel.x, -rel.y);
          ropes[i].pendulum.angVel = this.body.vel.x / rope.length;
          this.body.vel = Vec2.zero;
          ev.push('grabbedRope'); return;
        }
      }
    }
  }
  release(index, ev) {
    this.state = S.normal; this.lastRope = index; this.regrabTimer = 0.25; this.noReachTimer = 0.7;
    this.jumping = true; this.puffUsed = false; ev.push('releasedRope');
  }
  stepClimb(input, dt, rope, index, ev) {
    const bottom = rope.anchor.y - rope.length;
    const my = Math.abs(input.moveY) < 0.3 ? 0 : input.moveY;
    this.body.box.y += my * Tuning.climbSpeed * dt;
    this.body.box.y = Math.min(this.body.box.y, rope.anchor.y - this.body.box.h);
    if (this.body.box.maxY < bottom + 20) { this.release(index, ev); return; }
    if (Math.abs(input.moveX) > 0.2) this.facing = input.moveX > 0 ? 1 : -1;
    const steering = Math.abs(input.moveX) > 0.2, atTop = this.body.box.maxY >= rope.anchor.y - 1;
    const upJump = (input.altJumpPressed && (steering || atTop)) || (input.altJumpHeld && steering && atTop);
    if (input.jumpPressed || upJump) {
      this.body.vel = new Vec2((Math.abs(input.moveX) > 0.2 ? this.facing : 0) * Tuning.runMax, Tuning.jumpVel * 0.8);
      this.release(index, ev);
    }
  }
  stepSwing(input, dt, ropes, index, ev) {
    const push = Math.abs(input.moveX) < 0.2 ? 0 : input.moveX;
    if (push !== 0) this.facing = push > 0 ? 1 : -1;
    ropes[index].pendulum.step(dt, push);
    const tip = ropes[index].pendulum.tip(ropes[index].anchor);
    this.body.box.x = tip.x - this.body.box.w / 2;
    this.body.box.y = tip.y + 10 - this.body.box.h;
    if (input.jumpPressed) {
      const v = ropes[index].pendulum.tipVelocity;
      this.body.vel = new Vec2(v.x, Math.max(v.y, 0) + Tuning.jumpVel * 0.6);
      this.release(index, ev);
    } else if (input.altRollPressed) {
      this.body.vel = ropes[index].pendulum.tipVelocity;
      this.release(index, ev);
    }
  }
  /** Events queued by hurt()/bounce()/kill() outside of step(). */
  drainPending() { const p = this.pending; this.pending = []; return p; }
}
