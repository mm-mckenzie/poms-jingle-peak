// Port of Sources/Core/GloomSanta.swift.
import { Tuning } from './Tuning.js';
import { Vec2 } from './Math.js';
import { Actor } from './Actors.js';
import { Cocoa } from './ActorsMore.js';
import { isSolid } from './TileMap.js';

/** Santa himself, filled with gloom. Three rounds of three, each a little quicker. */
export class GloomSanta extends Actor {
  static size = { w: 150, h: 170 };
  static maxHits = 9;
  static patterns = [['toss', 'stamp'], ['toss', 'stamp', 'toss'], ['stamp', 'toss', 'stamp', 'toss']];
  static stampTell = 0.85; static tossTell = 0.8; static rest = 1.1; static flight = 1.15;
  hits = 0;
  phase = { k: 'idle', t: 1.5 };
  step = 0;
  get isBeaten() { return this.hits >= GloomSanta.maxHits; }
  get maxHits() { return GloomSanta.maxHits; }
  get round() { return Math.trunc(this.hits / 3); }
  get freed() { return this.isBeaten; }
  get speed() { return 1 + 0.15 * Math.min(this.round, 2); }
  get floorY() { return this.spawnBox.minY; }
  get hand() { return new Vec2(this.box.center.x - 52, this.box.minY + 118); }
  get isEnemy() { return false; }

  update(dt, world) {
    super.update(dt, world);
    const dx = world.pom.body.box.center.x - this.box.center.x; if (Math.abs(dx) > 30 && !this.freed) this.facing = dx > 0 ? 1 : -1;
    const ph = this.phase;
    switch (ph.k) {
      case 'idle': {
        if (ph.t - dt > 0) { this.phase = { k: 'idle', t: ph.t - dt }; break; }
        const p = GloomSanta.patterns[Math.min(this.round, 2)], a = p[this.step % p.length]; this.step += 1;
        this.phase = { k: 'tell', a, t: a === 'stamp' ? GloomSanta.stampTell : GloomSanta.tossTell / this.speed };
        break;
      }
      case 'tell':
        if (ph.t - dt > 0) { this.phase = { k: 'tell', a: ph.a, t: ph.t - dt }; break; }
        this.perform(ph.a, world); this.phase = { k: 'idle', t: GloomSanta.rest / this.speed };
        break;
      case 'resting': this.phase = ph.t - dt > 0 ? { k: 'resting', t: ph.t - dt } : { k: 'idle', t: 0.6 }; break;
      case 'freed': if (ph.t - dt > 0) this.phase = { k: 'freed', t: ph.t - dt }; else { this.phase = { k: 'done' }; world.reachGoal(); } break;
      case 'done': break;
    }
  }
  perform(a, world) {
    if (a === 'toss') {
      const g = new GloomPresent('gloomPresent', this.hand, {}); g.santa = this;
      const ft = GloomSanta.flight / this.speed, to = new Vec2(world.pom.body.box.center.x, this.floorY + 24);
      g.vel = new Vec2((to.x - g.box.center.x) / ft, (to.y - g.box.center.y) / ft + 0.5 * GloomPresent.gravity * ft);
      world.spawn(g);
    } else {
      world.spawn(new Shockwave('shockwave', new Vec2(this.box.minX - 10, this.floorY), { speed: 430 * this.speed }));
      world.emit({ e: 'bossSlam' });
    }
  }
  hit(world) {
    if (this.isBeaten) return;
    this.hits += 1; this.step = 0;
    world.emit({ e: 'bossHit', n: this.hits });
    if (this.isBeaten) { this.phase = { k: 'freed', t: 3.4 }; world.emit({ e: 'bossDefeated' }); return; }
    if (this.hits % 3 === 0) {
      this.phase = { k: 'resting', t: 2.2 };
      world.spawn(new Cocoa('cocoa', new Vec2((8 + 0.5) * Tuning.tile, (this.floorY / Tuning.tile) * Tuning.tile), {}));
    }
  }
  pomTouched(world, stomp) {}
  reset() {
    if (this.isBeaten) return;
    this.hits = this.round * 3; this.box = this.spawnBox.copy(); this.phase = { k: 'idle', t: 1.5 }; this.step = 0; this.age = 0; this.alive = true;
  }
}

/** A present full of gloom, tossed at Pom in an arc. Whip it and it flies straight back at Santa. */
export class GloomPresent extends Actor {
  static size = { w: 46, h: 46 };
  static gravity = 1500.0; static back = 950.0;
  santa = null; returned = false; landed = 0.0;
  get harmful() { return !this.returned; }
  get stompable() { return false; }
  update(dt, world) {
    super.update(dt, world);
    const s = this.santa;
    if (this.returned && s) {
      const to = s.box.center.sub(this.box.center), d = to.length;
      this.box = this.box.offsetBy(d < 1 ? Vec2.zero : to.mul(Math.min(d, GloomPresent.back * dt) / d));
      if (this.box.intersects(s.box)) { this.alive = false; s.hit(world); }
      return;
    }
    const floor = s ? s.spawnBox.minY : Tuning.tile;
    if (this.box.minY > floor + 0.5 || this.vel.y > 0) {
      this.vel.y -= GloomPresent.gravity * dt; this.box = this.box.offsetBy(this.vel.mul(dt));
      if (this.box.minY <= floor) { this.box.y = floor; this.vel = Vec2.zero; }
    } else { this.landed += dt; if (this.landed > 1.2) this.poof(world); }
    if (this.age > 6) this.poof(world);
  }
  poof(world) { this.alive = false; world.emit({ e: 'shatter' }); }
  pomTouched(world, stomp) { if (!this.returned) { world.pom.hurt(); this.poof(world); } }
  whipped(world) { if (this.returned) return; this.returned = true; this.vel = Vec2.zero; world.emit({ e: 'jingle' }); }
  rolledInto(world) { this.whipped(world); }
  reset() { this.alive = false; }
}

/** Santa's stamp sends a ripple of gloom rolling along the floor. Jump it. */
export class Shockwave extends Actor {
  static size = { w: 56, h: 44 };
  get harmful() { return true; }
  get stompable() { return false; }
  update(dt, world) {
    super.update(dt, world);
    this.box = this.box.offsetBy(new Vec2(-(this.props.speed ?? 430) * dt, 0));
    if (this.age > 6 || isSolid(world.map.tile(Math.floor(this.box.minX / Tuning.tile), Math.floor((this.box.minY + 8) / Tuning.tile)))) this.alive = false;
  }
  pomTouched(world, stomp) { world.pom.hurt(); }
  whipped(world) {}
  reset() { this.alive = false; }
}
