// Port of Sources/Core/Actors.swift (the base class and contact rules; the registry is Registry.js).
// Session events are objects: {e:'pom', p:'jumped'}, {e:'collected', kind}, {e:'ornament', i}, … (see LevelSession.js).
import { Tuning } from './Tuning.js';
import { Vec2, AABB } from './Math.js';
import { Body, Collision } from './Collision.js';
import { isSolid } from './TileMap.js';

export const pd = (props, k, d) => (props[k] ?? d);

/** Base class for everything placed in a level besides tiles and ropes. */
export class Actor {
  static size = { w: 48, h: 48 };
  /** `at` is the bottom-center position in pixels. */
  constructor(kind, at, props) {
    const s = this.constructor.size;
    this.kind = kind; this.props = props; this.vel = Vec2.zero; this.alive = true; this.facing = -1; this.age = 0; this.onGround = false;
    this.box = new AABB(at.x - s.w / 2, at.y, s.w, s.h);
    this.spawnBox = this.box.copy();
    if (props.facing !== undefined) this.facing = props.facing >= 0 ? 1 : -1;
  }
  get isEnemy() { return false; }
  get stompable() { return true; }
  get harmful() { return this.isEnemy; }
  update(dt, world) { this.age += dt; }
  pomTouched(world, stomp) {
    if (!this.harmful) return;
    if (stomp && this.stompable) { this.defeat(world); world.pom.bounce(world.jumpHeld); }
    else world.pom.hurt();
  }
  whipped(world) { if (this.isEnemy) this.defeat(world); }
  rolledInto(world) { if (this.isEnemy) this.defeat(world); }
  defeat(world) { if (!this.alive) return; this.alive = false; world.emit({ e: 'enemyDefeated', kind: this.kind }); }
  lift(box, clock) { return 0; }
  push(box, clock) { return 0; }
  reset() { this.box = this.spawnBox.copy(); this.vel = Vec2.zero; this.alive = true; this.age = 0; this.facing = this.props.facing !== undefined ? (this.props.facing >= 0 ? 1 : -1) : -1; }

  /** Shared ground-walker physics: gravity, collision, turn at walls and ledges. */
  walk(speed, dt, world, turnAtLedges = true) {
    this.vel.x = this.facing * speed;
    this.vel.y = Math.max(-Tuning.maxFall, this.vel.y - Tuning.gravity * dt);
    const b = new Body(this.box.copy(), this.vel.copy());
    const r = Collision.move(b, dt, world.map);
    this.box = b.box; this.vel = b.vel; this.onGround = b.onGround;
    if (r.hitWall) this.facing = -this.facing;
    const range = this.props.range;
    if (range !== undefined && Math.abs(this.box.center.x - this.spawnBox.center.x) > range * Tuning.tile &&
        (this.box.center.x - this.spawnBox.center.x) * this.facing > 0) this.facing = -this.facing;
    if (turnAtLedges && this.onGround) {
      const footX = this.facing > 0 ? this.box.maxX + 2 : this.box.minX - 2;
      const col = Math.floor(footX / Tuning.tile), row = Math.floor((this.box.minY - 1) / Tuning.tile);
      const t = world.map.tile(col, row);
      if (!(isSolid(t) || t === '=')) this.facing = -this.facing;
    }
  }
}

/** Contact rules between Pom and actors, run once per fixed step after movement. */
export const Interactions = {
  resolve(world, actors, prevPomBottom) {
    if (!world.pom.isAlive) return;
    const whip = world.pom.whipBox();
    for (const a of actors) {
      if (!a.alive) continue;
      if (whip && whip.intersects(a.box)) { a.whipped(world); if (!a.alive) continue; }
      if (!world.pom.isAlive || !world.pom.body.box.intersects(a.box)) continue;
      if (world.pom.isRolling && a.isEnemy) {
        a.rolledInto(world);
        if (a.alive) a.pomTouched(world, false);
        continue;
      }
      const stomp = world.pom.body.vel.y <= 0 && prevPomBottom >= a.box.maxY - 14;
      a.pomTouched(world, stomp);
    }
  },
};
