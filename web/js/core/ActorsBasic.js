// Port of Sources/Core/ActorsEnemies.swift, ActorsHazards.swift and ActorsPickups.swift.
import { Tuning } from './Tuning.js';
import { Vec2, AABB } from './Math.js';
import { Body, Collision } from './Collision.js';
import { Actor } from './Actors.js';
import { powerFromGift } from './LevelData.js';

// --- Enemies ---

/** Walking present box with angry eyes. */
export class GrumpyGift extends Actor {
  static size = { w: 52, h: 52 };
  get isEnemy() { return true; }
  update(dt, world) { super.update(dt, world); this.walk(90, dt, world); }
}

/** Spiky hedgehog of holly leaves: cannot be stomped, only rolled into or whipped. */
export class HollyHedgehog extends Actor {
  static size = { w: 56, h: 44 };
  get isEnemy() { return true; }
  get stompable() { return false; }
  update(dt, world) { super.update(dt, world); this.walk(70, dt, world); }
  pomTouched(world, stomp) { world.pom.hurt(); if (stomp) world.pom.body.vel.y = 700; }
}

/** Bell-bodied bat that hovers, jingles, then swoops down in an arc. */
export class JingleBat extends Actor {
  static size = { w: 48, h: 40 };
  static diveTime = 1.0;
  jingled = false;
  get isEnemy() { return true; }
  get amp() { return this.props.amp ?? 96; }
  get period() { return this.props.period ?? 2.0; }
  update(dt, world) {
    super.update(dt, world);
    const cycle = this.period + JingleBat.diveTime;
    const p = this.age % cycle;
    if (p < dt) {
      this.jingled = false; this.facing = world.pom.body.box.center.x >= this.box.center.x ? 1 : -1;
      const off = this.box.center.x - this.spawnBox.center.x;
      if (Math.abs(off) > 3 * Tuning.tile) this.facing = off > 0 ? -1 : 1;
    }
    if (p < this.period) {
      this.box.y = this.spawnBox.y + 10 * Math.sin(this.age * 4);
      if (!this.jingled && p >= this.period - 0.6) { this.jingled = true; world.emit({ e: 'jingle' }); }
    } else {
      const s = (p - this.period) / JingleBat.diveTime;
      this.box.y = this.spawnBox.y - 2 * this.amp * Math.sin(Math.PI * s);
      this.box.x += this.facing * 220 * dt;
    }
  }
}

/** Hopping fruitcake that splits into two crumbs when first hit. */
export class FruitcakeBlob extends Actor {
  static size = { w: 56, h: 48 };
  hopTimer = 1.2;
  get isEnemy() { return true; }
  update(dt, world) {
    super.update(dt, world);
    this.hopTimer -= dt;
    if (this.onGround && this.hopTimer <= 0) {
      this.hopTimer = 1.2;
      this.facing = world.pom.body.box.center.x >= this.box.center.x ? 1 : -1;
      this.vel.y = 700;
    }
    const speed = this.onGround ? 0.0 : 120.0;
    const vy = this.vel.y;
    this.walk(speed, dt, world, false);
    if (vy > 0 && this.vel.y === 0) this.vel.y = 0;
  }
  defeat(world) {
    if (!this.alive) return;
    this.alive = false;
    world.emit({ e: 'enemyDefeated', kind: this.kind });
    for (const dx of [-1.0, 1.0]) {
      const c = new FruitcakeCrumb('fruitcakeCrumb', new Vec2(this.box.center.x + dx * 18, this.box.minY), {});
      c.facing = dx; c.vel.y = 500;
      world.spawn(c);
    }
  }
  reset() { super.reset(); this.hopTimer = 1.2; }
}

export class FruitcakeCrumb extends Actor {
  static size = { w: 28, h: 24 };
  get isEnemy() { return true; }
  update(dt, world) { super.update(dt, world); this.walk(140, dt, world); }
}

// --- Hazards ---

/** Upward gust column. `at` is its bottom-left tile; props w/h in tiles, lift in px/s². */
export class WindZone extends Actor {
  static size = { w: 64, h: 64 };
  constructor(kind, at, props) {
    super(kind, at, props);
    const w = (props.w ?? 1) * Tuning.tile, h = (props.h ?? 4) * Tuning.tile;
    this.box = new AABB(at.x - Tuning.tile / 2, at.y, w, h);
  }
  lift(b, clock) { return b.intersects(this.box) ? (this.props.lift ?? 5200) : 0; }
  reset() {}
}

/** Wall of snow and tumbling presents that chases Pom from startX to endX (tile columns). */
export class Avalanche extends Actor {
  static size = { w: 64, h: 64 };
  constructor(kind, at, props) {
    super(kind, at, props);
    this.active = false; this.escaped = false; this.front = 0;
    this.reset();
  }
  get startX() { return (this.props.startX ?? 0) * Tuning.tile; }
  get endX() { return (this.props.endX ?? 0) * Tuning.tile; }
  reset() {
    if (this.escaped) { this.active = false; this.alive = false; return; }
    this.active = false; this.alive = true;
    this.front = this.startX - 7 * Tuning.tile;
    this.box = new AABB(this.front - 4000, -1000, 4000, 100000);
  }
  update(dt, world) {
    super.update(dt, world);
    if (world.pom.isAlive && world.pom.body.box.center.x >= this.endX) { this.escaped = true; this.active = false; this.alive = false; return; }
    if (!this.active && world.pom.body.box.center.x > this.startX) this.active = true;
    if (!this.active) return;
    this.front += (this.props.speed ?? Tuning.avalancheSpeed) * dt;
    if (this.front >= this.endX) { this.front = this.endX; this.alive = false; return; }
    this.box = new AABB(this.front - 4000, -1000, 4000, 100000);
  }
  pomTouched(world, stomp) { if (this.active) world.pom.kill(); }
}

/** Icicle that shakes when Pom is near, then drops. props boss=1: falls after a fixed telegraph. */
export class FallingIcicle extends Actor {
  static size = { w: 32, h: 64 };
  constructor(kind, at, props) {
    super(kind, at, props);
    this.phase = { k: 'hanging' };
    this.box.y = at.y - this.box.h;
    this.hangY = this.box.y;
    if (props.boss !== undefined) this.phase = { k: 'shaking', t: props.delay ?? 0.6 };
  }
  get harmful() { return true; }
  get stompable() { return false; }
  update(dt, world) {
    super.update(dt, world);
    switch (this.phase.k) {
      case 'hanging': {
        const p = world.pom.body.box;
        if (Math.abs(p.center.x - this.box.center.x) < 2 * Tuning.tile && p.maxY < this.box.maxY && this.box.maxY - p.maxY < 14 * Tuning.tile) this.phase = { k: 'shaking', t: 0.4 };
        break;
      }
      case 'shaking': { const t = this.phase.t; this.phase = t - dt <= 0 ? { k: 'falling' } : { k: 'shaking', t: t - dt }; break; }
      case 'falling': {
        this.vel.y = Math.max(-Tuning.maxFall, this.vel.y - Tuning.gravity * dt);
        const b = new Body(this.box.copy(), this.vel.copy());
        const r = Collision.move(b, dt, world.map);
        this.box = b.box; this.vel = b.vel;
        if (r.landed || this.box.maxY < -200) { this.alive = false; world.emit({ e: 'shatter' }); }
      }
    }
  }
  pomTouched(world, stomp) { world.pom.hurt(); if (this.phase.k === 'falling') { this.alive = false; world.emit({ e: 'shatter' }); } }
  whipped(world) {}
  reset() {
    if (this.props.boss !== undefined) { this.alive = false; return; }
    this.box = this.spawnBox.copy(); this.box.y = this.hangY; this.vel = Vec2.zero; this.alive = true; this.phase = { k: 'hanging' };
  }
}

// --- Pickups ---

export class Peppermint extends Actor {
  static size = { w: 28, h: 28 };
  pomTouched(world, stomp) { this.alive = false; world.emit({ e: 'collected', kind: 'peppermint' }); }
  reset() {}
}

export class GoldenOrnament extends Actor {
  static size = { w: 40, h: 40 };
  get index() { return Math.trunc(this.props.index ?? 0); }
  pomTouched(world, stomp) { this.alive = false; world.emit({ e: 'ornament', i: this.index }); }
  reset() {}
}

/** Glowing wrapped gift that grants a sectional power. */
export class PowerupGift extends Actor {
  static size = { w: 64, h: 448 };
  constructor(kind, at, props) {
    super(kind, at, props);
    const d = (props.reach ?? 0) * Tuning.tile; this.box = new AABB(this.box.x - d, this.box.y, this.box.w + 2 * d, this.box.h);
  }
  get power() { return powerFromGift(this.props.power); }
  pomTouched(world, stomp) { if (world.pom.power !== this.power) world.grantPower(this.power); }
  reset() {}
}

export class Checkpoint extends Actor {
  static size = { w: 100, h: 128 };
  reached = false;
  pomTouched(world, stomp) {
    if (this.reached) return;
    this.reached = true;
    world.reachCheckpoint(Math.trunc(this.props.index ?? 0), new Vec2(this.box.center.x, this.box.minY));
  }
  reset() {}
}

export class Goal extends Actor {
  static size = { w: 96, h: 160 };
  reached = false;
  pomTouched(world, stomp) { if (this.reached) return; this.reached = true; world.reachGoal(); }
  reset() {}
}

/** Decorative candy-cane warning sign. Pom passes through it. */
export class Sign extends Actor {
  static size = { w: 48, h: 96 };
  pomTouched(world, stomp) {}
  reset() {}
}
