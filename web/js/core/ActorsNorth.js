// Port of Sources/Core/ActorsNorth.swift and Flight.swift.
import { Tuning } from './Tuning.js';
import { Vec2, AABB } from './Math.js';
import { Body, Collision } from './Collision.js';
import { Actor } from './Actors.js';
import { Platform } from './Platforms.js';
import { Bell } from './ActorsMore.js';

/** Repeating timer shared by the timed hazards: how far through its period it is (0–1). */
export function cycleShare(t, props, period) { const v = t / (props.period ?? period) + (props.phase ?? 0); return v - Math.floor(v); }

/** Gravity and the tile map, keeping whatever sideways speed it has. */
export function fall(a, dt, world) {
  a.vel.y = Math.max(-Tuning.maxFall, a.vel.y - Tuning.gravity * dt);
  const b = new Body(a.box.copy(), a.vel.copy());
  const r = Collision.move(b, dt, world.map);
  a.box = b.box; a.vel = b.vel; a.onGround = b.onGround;
  return r;
}

/** Ice floe on the open sea: sinks after Pom lands, bobs back up later. */
export class IceFloe extends Platform {
  static hold = 0.4; static sink = 1.2; static under = 2.0;
  get timed() { return false; }
  get rideLength() { return IceFloe.hold + IceFloe.sink + IceFloe.under; }
  rect(clock, ride) {
    if (ride === null || ride === undefined) return this.home.copy();
    if (ride < IceFloe.hold) return this.home.copy();
    const s = (ride - IceFloe.hold) / IceFloe.sink;
    return s >= 1 ? null : this.moved(0, -s);
  }
  sunk(ride) { if (ride === null || ride === undefined) return 0; return Math.min(1, Math.max(0, (ride - IceFloe.hold) / IceFloe.sink)); }
}

/** Seal in an ice hole: only dangerous (and only stompable) while up. */
export class Seal extends Actor {
  static size = { w: 62, h: 50 };
  static upShare = 0.45;
  get isEnemy() { return true; }
  get share() { return cycleShare(this.age, this.props, 3); }
  get up() { return this.share < Seal.upShare; }
  get surfacing() { return this.share > 0.85; }
  get harmful() { return this.up; }
  get stompable() { return this.up; }
  update(dt, world) {
    super.update(dt, world);
    const dx = world.pom.body.box.center.x - this.box.center.x; if (Math.abs(dx) > 10) this.facing = dx > 0 ? 1 : -1;
  }
  whipped(world) { if (this.up) this.defeat(world); }
  rolledInto(world) { if (this.up) this.defeat(world); }
  pomTouched(world, stomp) { if (this.up) super.pomTouched(world, stomp); }
}

/** Tundra gust: blows sideways across its area in bursts. */
export class Gust extends Actor {
  static blowShare = 0.5; static warn = 1.0;
  constructor(kind, at, props) {
    super(kind, at, props);
    this.box = new AABB(at.x - Tuning.tile / 2, at.y, (props.w ?? 10) * Tuning.tile, (props.h ?? 6) * Tuning.tile);
  }
  get strength() { return this.props.push ?? -300; }
  blowing(clock) { return cycleShare(clock, this.props, 4) < Gust.blowShare; }
  warning(clock) { return !this.blowing(clock) && (1 - cycleShare(clock, this.props, 4)) * (this.props.period ?? 4) < Gust.warn; }
  push(b, clock) { return b.intersects(this.box) && this.blowing(clock) ? this.strength : 0; }
  pomTouched(world, stomp) {}
  reset() {}
}

/** Snow hare: sits still, then leaps at Pom. */
export class SnowHare extends Actor {
  static size = { w: 50, h: 46 };
  rest = 0.4;
  get isEnemy() { return true; }
  update(dt, world) {
    super.update(dt, world);
    const dx = world.pom.body.box.center.x - this.box.center.x;
    if (this.onGround) {
      this.vel.x = 0; this.rest -= dt;
      if (this.rest <= 0 && world.pom.isAlive && Math.abs(dx) < 9 * Tuning.tile) {
        this.facing = dx > 0 ? 1 : -1; this.vel = new Vec2(this.facing * 260, 820); this.rest = 1.3;
      }
    }
    fall(this, dt, world);
  }
  reset() { super.reset(); this.rest = 0.4; }
}

/** A bridge of light, only there while its colour is lit. */
export class AuroraBridge extends Platform {
  static litShare = 0.5; static grow = 0.3;
  since(clock) {
    const p = this.props.period ?? 6;
    let s = cycleShare(clock, this.props, 6) - (this.props.color ?? 0) / 3; s -= Math.floor(s);
    return s < AuroraBridge.litShare ? s * p : null;
  }
  rect(clock, ride) {
    const t = this.since(clock);
    if (t === null) return null;
    const w = this.home.w * Math.min(1, t / AuroraBridge.grow);
    return w < 8 ? null : new AABB(this.home.x, this.home.y, w, this.home.h);
  }
  glow(clock) {
    const t = this.since(clock);
    if (t === null) return 0;
    const left = AuroraBridge.litShare * (this.props.period ?? 6) - t;
    return left < 0.5 ? (Math.trunc(left * 14) % 2 === 0 ? 0.45 : 1) : 1;
  }
}

/** Toy press in the workshop: rests up high, shakes, slams down, waits and rises again. */
export class ToyPress extends Actor {
  static size = { w: 100, h: 64 };
  static shake = 0.37; static slam = 0.5; static down = 0.53; static rise = 0.7;
  get floorY() { return this.spawnBox.minY; }
  get restH() { return (this.props.h ?? 3) * Tuning.tile; }
  share(t) { return cycleShare(t, this.props, 3); }
  warning(t) { const s = this.share(t); return s >= ToyPress.shake && s < ToyPress.slam; }
  headBottom(t) {
    const s = this.share(t);
    if (s < ToyPress.slam) return this.floorY + this.restH;
    if (s < ToyPress.down) return this.floorY + this.restH * (1 - (s - ToyPress.slam) / (ToyPress.down - ToyPress.slam));
    if (s < ToyPress.rise) return this.floorY;
    return this.floorY + this.restH * (s - ToyPress.rise) / (1 - ToyPress.rise);
  }
  get crushing() { const s = this.share(this.age); return s >= ToyPress.slam && s < ToyPress.rise; }
  get harmful() { return this.crushing; }
  get stompable() { return false; }
  update(dt, world) { super.update(dt, world); this.box = new AABB(this.spawnBox.minX, this.headBottom(this.age), this.spawnBox.w, this.spawnBox.h); }
  pomTouched(world, stomp) { if (this.crushing) world.pom.hurt(); }
  whipped(world) {}
  reset() {}
}

/** Workshop lever: works just like a bell. */
export class Lever extends Bell { static size = { w: 44, h: 64 }; }

export class ToySoldier extends Actor {
  static size = { w: 46, h: 70 };
  get isEnemy() { return true; }
  update(dt, world) { super.update(dt, world); this.walk(95, dt, world); }
}

export class TapeBug extends Actor {
  static size = { w: 52, h: 34 };
  get isEnemy() { return true; }
  update(dt, world) { super.update(dt, world); this.walk(150, dt, world); }
}

/** Sends a wrapping-paper roll rolling out every `period` seconds while Pom is near. */
export class PaperRolls extends Actor {
  static size = { w: 64, h: 64 };
  timer = 0.0;
  update(dt, world) {
    super.update(dt, world);
    if (!(Math.abs(world.pom.body.box.center.x - this.box.center.x) < 16 * Tuning.tile) || !world.pom.isAlive) return;
    this.timer -= dt;
    if (this.timer <= 0) {
      this.timer = this.props.period ?? 3;
      world.spawn(new PaperRoll('paperRoll', new Vec2(this.box.center.x, this.box.minY), { facing: this.props.dir ?? -1 }));
    }
  }
  pomTouched(world, stomp) {}
  reset() { this.timer = this.props.phase ?? 0; }
}

/** A roll of wrapping paper bowling along the floor. */
export class PaperRoll extends Actor {
  static size = { w: 56, h: 56 };
  get harmful() { return true; }
  get stompable() { return false; }
  update(dt, world) {
    super.update(dt, world);
    this.vel.x = this.facing * 300;
    const r = fall(this, dt, world);
    if (r.hitWall || this.age > 14 || this.box.maxY < -100) this.alive = false;
  }
  pomTouched(world, stomp) { world.pom.hurt(); }
  whipped(world) { this.alive = false; world.emit({ e: 'shatter' }); }
  reset() { this.alive = false; }
}

/** Sideways pushes (tundra gusts). */
export const Gusts = {
  blow(pom, push, map) {
    if (push === 0 || !pom.isAlive || pom.platform !== null) return;
    if (pom.state.kind !== 'normal' && pom.state.kind !== 'rolling') return;
    const ghost = new Body(pom.body.box.copy(), new Vec2(push, 0));
    Collision.move(ghost, Tuning.step, map);
    pom.body.box.x = ghost.box.x;
  },
};

// --- Flight North ---

export const Plane = {
  viewStart(x) { return Math.max(0, x - 3 * Tuning.tile); },
  keep(pom, view, map) {
    const b = pom.body.box;
    if (b.maxX > view + Tuning.planeView) pom.body.box.x = view + Tuning.planeView - b.w;
    if (b.maxY > map.pixelHeight) { pom.body.box.y = map.pixelHeight - b.h; pom.body.vel.y = Math.min(0, pom.body.vel.y); }
    if (pom.body.box.minX < view) {
      const ghost = new Body(pom.body.box.copy(), new Vec2((view - pom.body.box.minX) / Tuning.step, 0));
      Collision.move(ghost, Tuning.step, map);
      pom.body.box.x = ghost.box.x;
      if (pom.body.box.minX < view - 24) return false;
    }
    return true;
  },
};

/** A gloomy storm cloud drifting slowly up and down. */
export class GloomCloud extends Actor {
  static size = { w: 124, h: 84 };
  get harmful() { return true; }
  get stompable() { return false; }
  update(dt, world) {
    super.update(dt, world);
    const s = Math.sin(2 * Math.PI * cycleShare(this.age, this.props, 4));
    this.box = new AABB(this.spawnBox.x, this.spawnBox.y + s * (this.props.dy ?? 0) * Tuning.tile, this.spawnBox.w, this.spawnBox.h);
  }
  pomTouched(world, stomp) { world.pom.hurt(); }
  whipped(world) {}
}

/** A column of falling icicles. */
export class IcicleStorm extends Actor {
  constructor(kind, at, props) {
    super(kind, at, props);
    this.box = new AABB(at.x - Tuning.tile * 0.6, at.y, Tuning.tile * 1.2, (props.rows ?? 11) * Tuning.tile);
  }
  warning(t) { const s = cycleShare(t, this.props, 4); return s >= 0.25 && s < 0.5; }
  falling(t) { const s = cycleShare(t, this.props, 4); return s >= 0.5 && s < 0.75; }
  get harmful() { return this.falling(this.age); }
  get stompable() { return false; }
  pomTouched(world, stomp) { if (this.falling(this.age)) world.pom.hurt(); }
  whipped(world) {}
  reset() { this.age = 0; }
}
