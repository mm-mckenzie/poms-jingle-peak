// Port of Sources/Core/Platforms.swift.
import { Tuning } from './Tuning.js';
import { Vec2, AABB } from './Math.js';
import { Body, Collision } from './Collision.js';
import { Actor } from './Actors.js';

const p = (a, k, d) => (a.props[k] ?? d);

/** Something Pom can stand on that isn't a tile. */
export class Platform extends Actor {
  static thickness = 28.0;
  static cycle = 12.0;
  constructor(kind, at, props) {
    super(kind, at, props);
    const w = (props.w ?? 3) * Tuning.tile;
    this.home = new AABB(at.x - Tuning.tile / 2, at.y - Platform.thickness, w, Platform.thickness);
    this.box = this.home.copy();
    this.rideTime = null;
  }
  rect(clock, ride) { return this.home.copy(); }
  get timed() { return true; }
  get rideLength() { return null; }
  trackPoint(s) {
    const wave = p(this, 'wave', 0) * Math.sin(s * Math.PI * 2 * p(this, 'waves', 1));
    return this.moved(p(this, 'dx', 0) * s, p(this, 'dy', 0) * s + wave).center;
  }
  get sweep() {
    const dx = p(this, 'dx', 0) * Tuning.tile, dy = p(this, 'dy', 0) * Tuning.tile, wave = Math.abs(p(this, 'wave', 0)) * Tuning.tile;
    return new AABB(this.home.x + Math.min(0, dx), this.home.y + Math.min(0, dy) - wave, this.home.w + Math.abs(dx), this.home.h + Math.abs(dy) + 2 * wave);
  }
  moved(dx, dy) { return new AABB(this.home.x + dx * Tuning.tile, this.home.y + dy * Tuning.tile, this.home.w, this.home.h); }
  pomTouched(world, stomp) {}
  reset() { this.rideTime = null; this.box = this.home.copy(); }
}

/** Cable car gliding back and forth. props w, dx, dy (tiles), period, phase (0–1). */
export class Gondola extends Platform {
  rect(clock, ride) {
    const per = p(this, 'period', 6);
    const s = (1 - Math.cos(2 * Math.PI * (clock / per + p(this, 'phase', 0)))) / 2;
    return this.moved(p(this, 'dx', 0) * s, p(this, 'dy', 0) * s);
  }
}

/** Glass bauble on a long string: swings like a pendulum, always in time. */
export class Bauble extends Platform {
  get length() { return p(this, 'len', 6) * Tuning.tile; }
  get reach() { return Math.min(0.95, p(this, 'swing', 2) / p(this, 'len', 6)); }
  angle(clock) { return Math.asin(this.reach) * Math.sin(2 * Math.PI * (clock / p(this, 'period', 4) + p(this, 'phase', 0))); }
  get hook() { return new Vec2(this.home.center.x, this.home.maxY + this.length); }
  rect(clock, ride) {
    const a = this.angle(clock);
    return new AABB(this.home.x + this.length * Math.sin(a), this.home.y + this.length * (1 - Math.cos(a)), this.home.w, this.home.h);
  }
  trackPoint(s) { return this.home.center; }
  get sweep() { const d = this.reach * this.length; return new AABB(this.home.x - d, this.home.y, this.home.w + 2 * d, this.home.h + d); }
}

/** Music-box block: lit for almost two thirds of each period. */
export class Twinkle extends Platform {
  static litShare = 0.64;
  share(clock) { const v = clock / p(this, 'period', 4) + p(this, 'group', 0) / 2 + p(this, 'phase', 0); return v - Math.floor(v); }
  rect(clock, ride) { return this.share(clock) < Twinkle.litShare ? this.home.copy() : null; }
  glow(clock) {
    const s = this.share(clock), left = (Twinkle.litShare - s) * p(this, 'period', 4);
    return s >= Twinkle.litShare ? 0 : (left < 0.6 ? (Math.trunc(left * 14) % 2 === 0 ? 0.5 : 1) : 1);
  }
}

/** Shooting star or toy train: waits for Pom, carries him along its track, then returns to the start. */
export class Ride extends Platform {
  static ease = 0.5; static rest = 1.2; static away = 1.0;
  get speed() { return p(this, 'speed', 7); }
  get length() { return Math.max(1, Math.hypot(p(this, 'dx', 0), p(this, 'dy', 0))); }
  get travel() { return this.length / this.speed + Ride.ease / 2; }
  get timed() { return false; }
  get rideLength() { return this.travel + Ride.rest + Ride.away; }
  rect(clock, ride) {
    if (ride === null || ride === undefined) return this.home.copy();
    const t = ride;
    if (t > this.travel + Ride.rest) return null;
    const d = t < Ride.ease ? this.speed * t * t / (2 * Ride.ease) : this.speed * (t - Ride.ease / 2);
    const s = Math.min(1, d / this.length);
    return this.moved(p(this, 'dx', 0) * s, p(this, 'dy', 0) * s + p(this, 'wave', 0) * Math.sin(s * Math.PI * 2 * p(this, 'waves', 1)));
  }
}

/** Shared by LevelSession: carrying Pom and landing him on platforms. */
export const Platforms = {
  carry(pom, from, to, map) {
    if (!from || !to) { pom.platform = null; pom.body.onGround = false; return; }
    pom.body.box.y = to.maxY;
    if (to.x === from.x) return;
    const ghost = new Body(pom.body.box.copy(), new Vec2((to.x - from.x) / Tuning.step, 0));
    Collision.move(ghost, Tuning.step, map);
    pom.body.box.x = ghost.box.x;
  },
  lands(pom, prevBottom, from, to) {
    if (pom.flight !== null || !(pom.dropTimer <= 0) || !(pom.body.vel.y <= 0)) return false;
    if (pom.state.kind !== 'normal' && pom.state.kind !== 'rolling') return false;
    const b = pom.body.box;
    return b.maxX > to.minX && b.minX < to.maxX && prevBottom >= from.maxY - 2 && b.minY <= to.maxY + 0.5 && b.minY > to.maxY - 60;
  },
  settle(pom, index, r) {
    const fresh = pom.platform === null;
    pom.body.box.y = r.maxY; pom.body.vel.y = 0; pom.body.onGround = true; pom.body.groundTile = '#';
    pom.platform = index;
    return fresh;
  },
};
