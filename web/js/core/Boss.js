// Port of Sources/Core/Boss.swift and CrookedStar.swift. Phases are objects {k, t?, a?}.
import { Tuning } from './Tuning.js';
import { Vec2, AABB } from './Math.js';
import { Body, Collision } from './Collision.js';
import { Actor } from './Actors.js';
import { approach } from './Player.js';
import { FallingIcicle } from './ActorsBasic.js';
import { Cocoa } from './ActorsMore.js';
import { isSolid } from './TileMap.js';

/** Big rolling snowball. Whip it, roll into it or stomp it to send it flying back at whoever threw it. */
export class GiantSnowball extends Actor {
  static size = { w: 96, h: 96 };
  owner = null;
  returning = false;
  get isEnemy() { return true; }
  get stompable() { return false; }
  update(dt, world) {
    super.update(dt, world);
    if (this.returning && this.owner) {
      const d = this.owner;
      const dir = d.box.center.sub(this.box.center);
      const len = Math.max(dir.length, 1);
      this.vel = dir.mul(950 / len);
      this.box = this.box.offsetBy(this.vel.mul(dt));
      if (this.box.intersects(d.box)) this.hitOwner(world);
      return;
    }
    this.vel.y = Math.max(-Tuning.maxFall, this.vel.y - Tuning.gravity * dt);
    const b = new Body(this.box.copy(), this.vel.copy());
    const r = Collision.move(b, dt, world.map);
    this.box = b.box; this.vel.y = b.vel.y;
    if (r.hitWall || this.box.maxY < -200) { this.alive = false; world.emit({ e: 'shatter' }); }
  }
  hitOwner(world) { if (!this.alive) return; this.alive = false; world.emit({ e: 'shatter' }); this.owner?.hit(world); }
  whipped(world) { if (this.returning) return; this.returning = true; }
  rolledInto(world) { this.whipped(world); }
  pomTouched(world, stomp) {
    if (this.returning) return;
    if (stomp) { this.whipped(world); world.pom.bounce(world.jumpHeld); return; }
    const d = this.owner;
    if (d && this.box.intersects(d.box)) { this.hitOwner(world); return; }
    world.pom.hurt();
  }
  reset() { this.alive = false; }
}

/** Old Drift, the sulky storm-cloud spirit. */
export class OldDrift extends Actor {
  static size = { w: 192, h: 144 };
  static maxHits = 5;
  static scripts = [['snowball'], ['swoop'], ['icicles', 'snowball'], ['icicles', 'swoop'], ['swoop', 'icicles', 'snowball']];
  static tellTime = 0.9; static lockTime = 0.4; static dizzyTime = 3.2; static swoopSpeed = 1250.0;
  hits = 0;
  phase = { k: 'idle', t: 1.0 };
  step = 0;
  target = Vec2.zero;
  ballFromLeft = false;
  hint = null;
  get isBeaten() { return this.hits >= OldDrift.maxHits; }
  get maxHits() { return OldDrift.maxHits; }
  get isEnemy() { return true; }
  get stompable() { return false; }
  get isDizzy() { return this.phase.k === 'dizzy'; }
  get harmful() {
    switch (this.phase.k) { case 'dizzy': case 'flinch': case 'rising': case 'defeated': case 'done': return false; default: return !this.isBeaten; }
  }
  get speedMul() { return 1 + 0.07 * Math.min(this.hits, 4); }
  get floorY() { return (this.props.floorY ?? 1) * Tuning.tile; }

  update(dt, world) {
    super.update(dt, world);
    const m = this.speedMul;
    const pomX = world.pom.body.box.center.x, width = world.map.pixelWidth;
    if (this.phase.k === 'tell') {
      const { a, t } = this.phase;
      if (a === 'snowball') this.ballFromLeft = pomX > width / 2;
      if (a === 'swoop' && t > OldDrift.lockTime) this.target = new Vec2(Math.min(Math.max(pomX, this.box.w / 2), width - this.box.w / 2), this.floorY);
    }
    if (this.isDizzy) this.hint = 'bonk';
    else if (this.isBeaten) this.hint = null;
    else if (this.phase.k === 'tell') { const a = this.phase.a; this.hint = a === 'snowball' ? 'returnSnowball' : (a === 'swoop' ? 'dodgeFlop' : 'dodgeIcicles'); }
    else if (this.phase.k === 'flinch') this.hint = null;
    const ph = this.phase;
    switch (ph.k) {
      case 'idle': {
        this.hover(dt);
        if (ph.t - dt * m > 0) { this.phase = { k: 'idle', t: ph.t - dt * m }; break; }
        const script = OldDrift.scripts[Math.min(this.hits, OldDrift.scripts.length - 1)];
        this.phase = { k: 'tell', a: script[this.step % script.length], t: OldDrift.tellTime }; this.step += 1;
        break;
      }
      case 'tell':
        if (ph.a !== 'swoop') this.hover(dt);
        if (ph.t - dt * m > 0) { this.phase = { k: 'tell', a: ph.a, t: ph.t - dt * m }; break; }
        this.perform(ph.a, pomX, world);
        break;
      case 'swooping': {
        const to = this.target.sub(new Vec2(this.box.center.x, this.box.minY));
        const move = OldDrift.swoopSpeed * m * dt;
        if (to.length <= move) {
          this.box.x = this.target.x - this.box.w / 2; this.box.y = this.target.y;
          this.phase = { k: 'dizzy', t: OldDrift.dizzyTime }; world.emit({ e: 'bossSlam' });
        } else this.box = this.box.offsetBy(to.mul(move / to.length));
        break;
      }
      case 'dizzy': this.phase = ph.t - dt > 0 ? { k: 'dizzy', t: ph.t - dt } : { k: 'rising' }; break;
      case 'rising':
        this.box.y = approach(this.box.y, this.spawnBox.y, 800 * dt);
        if (this.box.y === this.spawnBox.y) this.phase = { k: 'idle', t: 0.35 };
        break;
      case 'flinch': this.phase = ph.t - dt > 0 ? { k: 'flinch', t: ph.t - dt } : { k: 'rising' }; break;
      case 'defeated':
        if (ph.t - dt > 0) this.phase = { k: 'defeated', t: ph.t - dt }; else { this.phase = { k: 'done' }; world.reachGoal(); }
        break;
      case 'done': break;
    }
  }
  hover(dt) { this.box.x = approach(this.box.x, this.spawnBox.x + 260 * Math.sin(this.age * 0.8 * this.speedMul), 500 * dt); }
  perform(a, pomX, world) {
    const top = world.map.pixelHeight, width = world.map.pixelWidth;
    const icicle = (x, delay) => world.spawn(new FallingIcicle('fallingIcicle', new Vec2(x, top), { boss: 1, delay }));
    const ball = (x, dir) => {
      const sb = new GiantSnowball('giantSnowball', new Vec2(x, this.floorY), {});
      sb.owner = this; sb.vel.x = dir * 400 * this.speedMul; world.spawn(sb);
    };
    switch (a) {
      case 'icicles': for (const dx of [-110.0, 0, 110]) icicle(pomX + dx, 0.8); this.phase = { k: 'idle', t: 1.0 }; break;
      case 'snowball': ball(this.ballFromLeft ? 60 : width - 60, this.ballFromLeft ? 1 : -1); this.phase = { k: 'idle', t: 2.4 }; break;
      case 'swoop': this.phase = { k: 'swooping' }; break;
    }
  }
  hit(world) {
    if (this.phase.k === 'flinch' || this.phase.k === 'defeated' || this.phase.k === 'done') return;
    this.hits += 1; this.step = 0;
    world.emit({ e: 'bossHit', n: this.hits });
    if (this.isBeaten) { this.phase = { k: 'defeated', t: 2.5 }; world.emit({ e: 'bossDefeated' }); return; }
    this.phase = { k: 'flinch', t: 0.7 };
    if (this.hits === 2) world.spawn(new Cocoa('cocoa', new Vec2(world.map.pixelWidth / 2, this.floorY), {}));
  }
  pomTouched(world, stomp) {
    if (this.isDizzy) { if (stomp) { this.hit(world); world.pom.bounce(world.jumpHeld); } }
    else if (this.harmful) world.pom.hurt();
  }
  whipped(world) { if (this.isDizzy) this.hit(world); }
  rolledInto(world) { if (this.isDizzy) this.hit(world); }
  reset() {
    if (this.isBeaten) return;
    this.box = this.spawnBox.copy(); this.phase = { k: 'idle', t: 1.0 }; this.step = 0; this.age = 0; this.alive = true;
  }
}

/** The treetop star, cracked and full of gloom: Pom lights every bulb on the branches to heal it. */
export class CrookedStar extends Actor {
  static size = { w: 130, h: 130 };
  static maxHits = 5;
  static sets = [
    { bulbs: [[2, 1], [17, 1]], attacks: ['shard'] },
    { bulbs: [[3, 4], [16, 4], [9.5, 1]], attacks: ['beam'] },
    { bulbs: [[6.5, 7], [12.5, 7], [2, 1]], attacks: ['shard', 'beam'] },
    { bulbs: [[3, 4], [12.5, 7], [17, 1], [9.5, 1]], attacks: ['fan', 'beam'] },
    { bulbs: [[2, 1], [3, 4], [6.5, 7], [12.5, 7], [16, 4]], attacks: ['beams', 'shard', 'fan'] },
  ];
  static tellTime = 0.95; static lockTime = 0.4; static rest = 0.9;
  hits = 0;
  phase = { k: 'idle', t: 1.2 };
  step = 0;
  aims = [];
  placed = false;
  bulbs = [];
  get isBeaten() { return this.hits >= CrookedStar.maxHits; }
  get maxHits() { return CrookedStar.maxHits; }
  get left() { return this.bulbs.filter(b => !b.lit).length; }
  get isEnemy() { return false; }
  get floorY() { return (this.props.floorY ?? 1) * Tuning.tile; }

  update(dt, world) {
    super.update(dt, world);
    if (!this.isBeaten) { this.box.x = this.spawnBox.x + 46 * Math.sin(this.age * 0.7); this.box.y = this.spawnBox.y + 10 * Math.sin(this.age * 1.9); }
    if (this.phase.k !== 'healing' && !this.isBeaten && !this.placed) this.place(world);
    if (this.placed && this.bulbs.length && this.left === 0) { this.hit(world); return; }
    const pomX = world.pom.body.box.center.x;
    const ph = this.phase;
    switch (ph.k) {
      case 'idle': {
        if (ph.t - dt > 0) { this.phase = { k: 'idle', t: ph.t - dt }; break; }
        const a = CrookedStar.sets[Math.min(this.hits, 4)].attacks;
        this.phase = { k: 'tell', a: a[this.step % a.length], t: CrookedStar.tellTime }; this.step += 1;
        break;
      }
      case 'tell':
        if (ph.t > CrookedStar.lockTime) {
          if (ph.a === 'beam') this.aims = [pomX];
          else if (ph.a === 'beams') this.aims = [pomX, pomX - 5 * Tuning.tile, pomX + 5 * Tuning.tile];
          else this.aims = [];
        }
        if (ph.t - dt > 0) { this.phase = { k: 'tell', a: ph.a, t: ph.t - dt }; break; }
        this.perform(ph.a, world); this.phase = { k: 'idle', t: CrookedStar.rest };
        break;
      case 'healing': this.phase = ph.t - dt > 0 ? { k: 'healing', t: ph.t - dt } : { k: 'idle', t: 0.8 }; break;
      case 'defeated':
        this.box.x = approach(this.box.x, world.map.pixelWidth / 2 - this.box.w / 2, 200 * dt);
        this.box.y = approach(this.box.y, this.floorY + 2.6 * Tuning.tile, 130 * dt);
        if (ph.t - dt > 0) this.phase = { k: 'defeated', t: ph.t - dt }; else { this.phase = { k: 'done' }; world.reachGoal(); }
        break;
      case 'done': break;
    }
  }
  place(world) {
    this.placed = true;
    this.bulbs = CrookedStar.sets[this.hits].bulbs.map(([c, r]) => new StarBulb('starBulb', new Vec2((c + 0.5) * Tuning.tile, r * Tuning.tile), {}));
    for (const b of this.bulbs) world.spawn(b);
  }
  perform(a, world) {
    if (a === 'shard' || a === 'fan') {
      const to = world.pom.body.box.center.sub(this.box.center), base = Math.atan2(to.y, to.x);
      for (const off of a === 'fan' ? [-0.38, 0, 0.38] : [0]) {
        const s = new GloomShard('gloomShard', new Vec2(this.box.center.x, this.box.center.y - 17), {});
        s.vel = new Vec2(Math.cos(base + off), Math.sin(base + off)).mul(390 + 20 * this.hits); world.spawn(s);
      }
    } else {
      for (const x of this.aims) world.spawn(new GloomBeam('gloomBeam', new Vec2(x, this.floorY), {}));
      world.emit({ e: 'bossSlam' });
    }
    this.aims = [];
  }
  hit(world) {
    if (this.isBeaten) return;
    for (const b of this.bulbs) b.alive = false;
    this.hits += 1; this.step = 0; this.placed = false; this.bulbs = []; this.aims = [];
    world.emit({ e: 'bossHit', n: this.hits });
    if (this.isBeaten) { this.phase = { k: 'defeated', t: 3.4 }; world.emit({ e: 'bossDefeated' }); return; }
    this.phase = { k: 'healing', t: 1.1 };
    if (this.hits === 2 || this.hits === 4) world.spawn(new Cocoa('cocoa', new Vec2((9.5 + 0.5) * Tuning.tile, 1 * Tuning.tile), {}));
  }
  pomTouched(world, stomp) {}
  reset() {
    if (this.isBeaten) return;
    this.box = this.spawnBox.copy(); this.phase = { k: 'idle', t: 1.2 }; this.step = 0; this.age = 0; this.alive = true;
    this.placed = false; this.bulbs = []; this.aims = [];
  }
}

/** Big dark bulb on a branch. Touch it or whip it and it lights. */
export class StarBulb extends Actor {
  static size = { w: 56, h: 76 };
  lit = false;
  light(world) { if (this.lit) return; this.lit = true; world.emit({ e: 'bell', id: -1 }); }
  pomTouched(world, stomp) { this.light(world); }
  whipped(world) { this.light(world); }
  reset() { this.alive = false; }
}

/** Splinter of gloom: flies in a straight line. */
export class GloomShard extends Actor {
  static size = { w: 30, h: 34 };
  get harmful() { return true; }
  get stompable() { return false; }
  update(dt, world) {
    super.update(dt, world);
    this.box = this.box.offsetBy(this.vel.mul(dt));
    const c = this.box.center;
    if (this.age > 5 || isSolid(world.map.tile(Math.floor(c.x / Tuning.tile), Math.floor(c.y / Tuning.tile)))) { this.alive = false; world.emit({ e: 'shatter' }); }
  }
  pomTouched(world, stomp) { world.pom.hurt(); this.alive = false; world.emit({ e: 'shatter' }); }
  whipped(world) { this.alive = false; world.emit({ e: 'shatter' }); }
  reset() { this.alive = false; }
}

/** Column of crooked light, from the sky down to the branch. Harmful while it shines. */
export class GloomBeam extends Actor {
  static time = 0.55;
  constructor(kind, at, props) { super(kind, at, props); this.box = new AABB(at.x - 44, at.y, 88, 14 * Tuning.tile); }
  update(dt, world) { super.update(dt, world); if (this.age > GloomBeam.time) this.alive = false; }
  pomTouched(world, stomp) { world.pom.hurt(); }
  reset() { this.alive = false; }
}
