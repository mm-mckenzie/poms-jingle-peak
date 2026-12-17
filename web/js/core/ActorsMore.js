// Port of Sources/Core/ActorsToys.swift, ActorsTree.swift and ActorsPatch2.swift.
import { Tuning } from './Tuning.js';
import { Vec2, AABB } from './Math.js';
import { Body, Collision } from './Collision.js';
import { Actor } from './Actors.js';
import { Pom } from './Player.js';

// --- Toys ---

/** Springy marshmallow: land on it to be flung high (higher while holding jump). */
export class Marshmallow extends Actor {
  static size = { w: 80, h: 44 };
  squash = 9.0;
  update(dt, world) { super.update(dt, world); this.squash += dt; }
  pomTouched(world, stomp) {
    if (!stomp) return;
    this.squash = 0;
    world.pom.launch(world.jumpHeld ? Tuning.marshmallowHoldVel : Tuning.marshmallowVel);
  }
  reset() {}
}

/** Mug of cocoa: gives one heart back. Left alone while Pom is at full health. */
export class Cocoa extends Actor {
  static size = { w: 44, h: 48 };
  pomTouched(world, stomp) {
    if (!(world.pom.hearts < Tuning.maxHearts)) return;
    world.pom.hearts += 1; this.alive = false; world.emit({ e: 'healed' });
  }
}

/** Toy soldier that stands guard and lobs candy at Pom. */
export class Nutcracker extends Actor {
  static size = { w: 52, h: 84 };
  static period = 2.2; static windUp = 0.45; static range = 10.0;
  timer = 1.0;
  get isEnemy() { return true; }
  get windingUp() { return this.timer < Nutcracker.windUp; }
  update(dt, world) {
    super.update(dt, world);
    const dx = world.pom.body.box.center.x - this.box.center.x;
    this.facing = dx >= 0 ? 1 : -1;
    if (!(Math.abs(dx) < Nutcracker.range * Tuning.tile)) { this.timer = Math.max(this.timer, 1.0); return; }
    this.timer -= dt;
    if (this.timer <= 0) {
      this.timer = Nutcracker.period;
      const c = new CandyShot('candyShot', new Vec2(this.box.center.x + this.facing * 30, this.box.minY + 60), {});
      c.vel = new Vec2(this.facing * Math.min(420, Math.max(180, Math.abs(dx) * 0.9)), 560);
      world.spawn(c);
    }
  }
  reset() { super.reset(); this.timer = 1.0; }
}

/** Lobbed candy ball. Whip it out of the air or dodge it. */
export class CandyShot extends Actor {
  static size = { w: 28, h: 28 };
  get harmful() { return true; }
  get stompable() { return false; }
  update(dt, world) {
    super.update(dt, world);
    this.vel.y = Math.max(-900, this.vel.y - 1300 * dt);
    const b = new Body(this.box.copy(), this.vel.copy());
    const r = Collision.move(b, dt, world.map);
    this.box = b.box; this.vel = b.vel;
    if (r.landed || r.hitWall || this.box.maxY < -200 || this.age > 5) { this.alive = false; world.emit({ e: 'shatter' }); }
  }
  pomTouched(world, stomp) { world.pom.hurt(); this.alive = false; world.emit({ e: 'shatter' }); }
  whipped(world) { this.alive = false; world.emit({ e: 'shatter' }); }
  reset() { this.alive = false; }
}

/** Gingerbread step that cracks under Pom, falls away, then grows back. */
export class CrumbleStep extends Actor {
  static size = { w: 64, h: 64 };
  static hold = 0.5; static away = 2.2;
  phase = { k: 'whole' };
  placed = false;
  get col() { return Math.trunc(this.spawnBox.center.x / Tuning.tile); }
  get row() { return Math.trunc(this.spawnBox.center.y / Tuning.tile); }
  update(dt, world) {
    super.update(dt, world);
    if (!this.placed) { world.map.set(this.col, this.row, '='); this.placed = true; }
    const ph = this.phase;
    switch (ph.k) {
      case 'whole': {
        const p = world.pom.body;
        if (p.onGround && Math.abs(p.box.minY - this.box.maxY) < 1 && p.box.maxX > this.box.minX && p.box.minX < this.box.maxX) this.phase = { k: 'shaking', t: CrumbleStep.hold };
        break;
      }
      case 'shaking':
        if (ph.t - dt > 0) this.phase = { k: 'shaking', t: ph.t - dt };
        else { this.phase = { k: 'gone', t: CrumbleStep.away }; world.map.set(this.col, this.row, '.'); world.emit({ e: 'shatter' }); }
        break;
      case 'gone':
        if (ph.t - dt > 0) this.phase = { k: 'gone', t: ph.t - dt }; else { this.phase = { k: 'whole' }; world.map.set(this.col, this.row, '='); }
    }
  }
  pomTouched(world, stomp) {}
  reset() { this.phase = { k: 'whole' }; this.placed = false; }
}

// --- The Great Tree ---

/** Big candle: warm air rises off it and carries Pom up. */
export class Candle extends Actor {
  static burnShare = 0.6; static warn = 0.5;
  constructor(kind, at, props) {
    super(kind, at, props);
    this.box = new AABB(at.x - Tuning.tile / 2, at.y, (props.w ?? 2) * Tuning.tile, (props.h ?? 8) * Tuning.tile);
  }
  glow(clock) {
    const p = this.props.period;
    if (p === undefined) return 1;
    const v = clock / p + (this.props.phase ?? 0), s = v - Math.floor(v);
    if (s >= Candle.burnShare) return 0;
    return (Candle.burnShare - s) * p < Candle.warn ? (Math.trunc(s * p * 14) % 2 === 0 ? 0.5 : 1) : 1;
  }
  lift(b, clock) { return b.intersects(this.box) && this.glow(clock) > 0 ? (this.props.lift ?? 5000) : 0; }
  pomTouched(world, stomp) {}
  reset() {}
}

/** Squirrel on a bough: when Pom is underneath it holds up a pinecone, then lets go. */
export class Squirrel extends Actor {
  static size = { w: 56, h: 60 };
  static aim = 0.55; static rest = 1.5; static rows = 10.0;
  aiming = null;
  timer = 0.0;
  get isEnemy() { return true; }
  update(dt, world) {
    super.update(dt, world);
    const p = world.pom.body.box, dx = p.center.x - this.box.center.x;
    if (Math.abs(dx) > 20) this.facing = dx > 0 ? 1 : -1;
    this.timer = Math.max(0, this.timer - dt);
    if (this.aiming !== null) {
      const a = this.aiming;
      if (a - dt > 0) { this.aiming = a - dt; return; }
      this.aiming = null; this.timer = Squirrel.rest;
      world.spawn(new Pinecone('pinecone', new Vec2(this.box.center.x, this.box.minY - Tuning.tile - 30), {}));
    } else if (this.timer <= 0 && world.pom.isAlive && Math.abs(dx) < 1.6 * Tuning.tile && p.maxY < this.box.minY && this.box.minY - p.maxY < Squirrel.rows * Tuning.tile) this.aiming = Squirrel.aim;
  }
  reset() { super.reset(); this.aiming = null; this.timer = 0; }
}

/** Falls straight down, through candy-cane platforms, and breaks on anything solid. */
export class Pinecone extends Actor {
  static size = { w: 34, h: 40 };
  get harmful() { return true; }
  get stompable() { return false; }
  update(dt, world) {
    super.update(dt, world);
    this.vel.y = Math.max(-700, this.vel.y - 1500 * dt);
    const b = new Body(this.box.copy(), this.vel.copy());
    const r = Collision.move(b, dt, world.map, { dropThrough: true });
    this.box = b.box; this.vel = b.vel;
    if (r.landed || this.age > 4) this.smash(world);
  }
  smash(world) { this.alive = false; world.emit({ e: 'shatter' }); }
  pomTouched(world, stomp) { world.pom.hurt(); this.smash(world); }
  whipped(world) { this.smash(world); }
  rolledInto(world) { this.smash(world); }
  reset() { this.alive = false; }
}

/** A grumpy knot of fairy lights that rolls about. Safe to jump on while dark. */
export class Tangle extends Actor {
  static size = { w: 58, h: 52 };
  static period = 2.6; static litShare = 0.5;
  get isEnemy() { return true; }
  get share() { const v = this.age / Tangle.period + (this.props.phase ?? 0); return v - Math.floor(v); }
  get lit() { return this.share < Tangle.litShare; }
  get warming() { return this.share > 0.82; }
  get stompable() { return !this.lit; }
  update(dt, world) { super.update(dt, world); this.walk(65, dt, world); }
}

/** Little ghost of gloom from the crooked star. Drifts round and round one spot. */
export class Gloomling extends Actor {
  static size = { w: 52, h: 52 };
  get isEnemy() { return true; }
  update(dt, world) {
    super.update(dt, world);
    const a = 2 * Math.PI * (this.age / (this.props.period ?? 4) + (this.props.phase ?? 0)), r = (this.props.r ?? 1.5) * Tuning.tile;
    this.box.x = this.spawnBox.x + r * Math.cos(a); this.box.y = this.spawnBox.y + r * 0.7 * Math.sin(a);
    this.facing = world.pom.body.box.center.x >= this.box.center.x ? 1 : -1;
  }
}

// --- Patch 2 ---

/** Party-popper cannon: Pom hops in and is fired in a straight line. */
export class Popper extends Actor {
  static size = { w: 72, h: 72 };
  sinceFired = 9.0;
  get angle() { return (this.props.angle ?? 45) * Math.PI / 180; }
  get velocity() { const v = this.props.speed ?? 1000; return new Vec2(Math.cos(this.angle) * v, Math.sin(this.angle) * v); }
  load(pom) { return pom.load(this.box.center, this.velocity, this.props.time ?? 1); }
  update(dt, world) { super.update(dt, world); this.sinceFired += dt; }
  pomTouched(world, stomp) { if (this.load(world.pom)) this.sinceFired = -Pom.fuse; }
  reset() {}
}

/** Village bell: touch or whip it. */
export class Bell extends Actor {
  static size = { w: 52, h: 64 };
  rung = false;
  ring(world) { if (this.rung) return; this.rung = true; world.emit({ e: 'bell', id: Math.trunc(this.props.id ?? 0) }); }
  pomTouched(world, stomp) { this.ring(world); }
  whipped(world) { this.ring(world); }
  reset() {}
}

/** Candy-striped gate `h` tiles tall, standing on row at[1]. */
export class Gate extends Actor {
  waiting = 1; total = 1; open = false; placed = false;
  get height() { return Math.trunc(this.props.h ?? 4); }
  get col() { return Math.trunc(this.spawnBox.center.x / Tuning.tile); }
  get row() { return Math.trunc(this.spawnBox.minY / Tuning.tile); }
  setTiles(map, t) { for (let r = this.row; r < this.row + this.height; r++) map.set(this.col, r, t); }
  update(dt, world) {
    super.update(dt, world);
    if (!this.placed) { this.placed = true; this.setTiles(world.map, '#'); }
    if (this.waiting <= 0 && !this.open) { this.open = true; this.setTiles(world.map, '.'); world.emit({ e: 'gateOpened' }); }
  }
  pomTouched(world, stomp) {}
  reset() {}
}

/** Peppermint slush that floods a shaft from below once Pom steps in. */
export class Slush extends Actor {
  constructor(kind, at, props) { super(kind, at, props); this.active = false; this.escaped = false; this.front = 0; this.reset(); }
  get row() { return this.spawnBox.minY / Tuning.tile; }
  get left() { return this.spawnBox.center.x - Tuning.tile / 2; }
  get width() { return (this.props.w ?? 10) * Tuning.tile; }
  get top() { return (this.props.top ?? 20) * Tuning.tile; }
  get runUp() { return this.kind === 'gloomTide' ? 5 : 3; }
  get climbTime() { return ((this.props.top ?? 20) - this.row + this.runUp) / (this.props.speed ?? 2); }
  update(dt, world) {
    super.update(dt, world);
    if (this.escaped) return;
    const p = world.pom.body.box, inside = p.center.x > this.left && p.center.x < this.left + this.width;
    if (!this.active) { this.active = inside && p.minY > this.spawnBox.minY - 8 && p.minY < this.top - 2 * Tuning.tile && world.pom.isAlive; return; }
    if (p.minY >= this.top - 1 && (world.pom.body.onGround || !inside)) { this.escaped = true; this.active = false; this.alive = false; return; }
    this.front = Math.min(this.top - Tuning.tile, this.front + (this.props.speed ?? 2) * Tuning.tile * dt);
    if (inside && this.front > p.minY + 24) world.pom.kill();
  }
  pomTouched(world, stomp) {}
  reset() { if (this.escaped) { this.alive = false; return; } this.active = false; this.alive = true; this.front = this.spawnBox.minY - this.runUp * Tuning.tile; }
}

/** Belly-sliding penguin: quick, turns at walls and ledges. */
export class Penguin extends Actor {
  static size = { w: 64, h: 44 };
  get isEnemy() { return true; }
  update(dt, world) { super.update(dt, world); this.walk(this.props.speed ?? 290, dt, world); }
}
