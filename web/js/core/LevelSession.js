// Port of Sources/Core/LevelSession.swift: a running level, Pom, actors, ropes, and the rules that tie them together.
import { Tuning } from './Tuning.js';
import { Vec2, AABB } from './Math.js';
import { Pom } from './Player.js';
import { Rope, Pendulum } from './Rope.js';
import { Interactions } from './Actors.js';
import { Platforms, Platform } from './Platforms.js';
import { Gusts, Plane } from './ActorsNorth.js';
import { Bell, Gate } from './ActorsMore.js';
import { ActorRegistry } from './Registry.js';
import { isSolid } from './TileMap.js';

export class LevelSession {
  static respawnDelay = 0.8;
  /** Climbing levels: dropping this many rows below the last checkpoint counts as falling into a pit. */
  static fallRows = 9.0;
  /** Tile coords (column center, row bottom) to pixels. */
  static tileToPx(t) { return new Vec2(((t[0] ?? 0) + 0.5) * Tuning.tile, (t.length > 1 ? t[1] : 0) * Tuning.tile); }

  constructor(def) {
    this.def = def;
    this.map = def.map.copy();
    const start = LevelSession.tileToPx(def.data.start);
    this.pom = new Pom(start);
    this.lastCheckpoint = start.copy();
    this.actors = []; this.ropes = []; this.platforms = [];
    this.time = 0; this.peppermints = 0; this.totalPeppermints = 0; this.ornaments = new Set();
    this.completed = false; this.activeSection = null; this.sectionPower = null; this.events = [];
    this.unknownActorKinds = []; this.jumpHeld = false; this.deathTimer = null; this.view = null;
    this._invincible = false; this.accumulator = 0; this.runtimeSpawned = new Set(); this.pendingSpawns = [];
    for (const spec of def.data.actors) {
      const a = ActorRegistry.make(spec.type, spec.at, spec.props);
      if (a) this.actors.push(a); else this.unknownActorKinds.push(spec.type);
    }
    def.data.checkpoints.forEach((c, i) => { const a = ActorRegistry.make('checkpoint', c, { index: i }); if (a) this.actors.push(a); });
    if (!def.data.boss) { const g = ActorRegistry.make('goal', def.data.goal, null); if (g) this.actors.push(g); }
    for (const g of this.actors) {
      if (!(g instanceof Gate)) continue;
      const bells = this.actors.filter(a => a instanceof Bell && a.props.id === g.props.id).length;
      g.total = Math.max(1, bells); g.waiting = g.total;
    }
    this.platforms = this.actors.filter(a => a instanceof Platform);
    this.ropes = def.data.ropes.map(r => Rope.fromSpec(r)).filter(Boolean);
    if (def.data.plane) {
      for (const a of this.actors) if (a.kind === 'checkpoint' || a.kind === 'goal') a.box = new AABB(a.box.x, 0, a.box.w, this.map.pixelHeight);
      this.takeOff();
    }
    this.totalPeppermints = this.actors.filter(a => a.kind === 'peppermint').length;
  }

  get isBoss() { return this.def.data.boss; }
  get invincible() { return this._invincible; }
  set invincible(v) { this._invincible = v; this.pom.invincible = v; }

  /** Level testing: start at a checkpoint, with every bell behind it already rung. */
  begin(i) {
    if (!(i >= 0 && i < this.def.data.checkpoints.length)) return;
    const p = LevelSession.tileToPx(this.def.data.checkpoints[i]);
    this.pom = new Pom(p); this.pom.invincible = this._invincible; this.lastCheckpoint = p.copy();
    for (const a of this.actors) if (a instanceof Bell && a.box.center.x < p.x) a.ring(this);
    if (this.def.data.climb) {
      const s = this.def.data.section(this.here);
      if (s !== null) { this.activeSection = s; this.sectionPower = this.def.data.power(this.here); this.pom.power = this.sectionPower; }
    }
    this.events = [];
  }

  /** "Back to Checkpoint" in the pause menu. */
  giveUp() { if (!this.completed) this.pom.kill(true); }
  sectionEnd(i) {
    const d = this.def.data, s = d.sections[i];
    if (d.climb) return LevelSession.tileToPx([s.endX, d.end(s)]);
    return this.groundPoint(Math.trunc(s.endX), s.start[1] * Tuning.tile + 3 * Tuning.tile);
  }
  /** How much of the power-up stretch is behind him (0…1), while he holds the power. */
  get powerProgress() {
    if (this.activeSection === null || this.pom.power === null) return null;
    const d = this.def.data, s = d.sections[this.activeSection], a = d.progressAt(s.start), b = d.end(s);
    return Math.min(1, Math.max(0, (this.here - a) / (b - a)));
  }
  get here() { return this.def.data.progressP(new Vec2(this.pom.body.box.center.x, this.pom.body.box.minY)); }

  // ActorWorld
  emit(e) {
    switch (e.e) {
      case 'collected': if (e.kind === 'peppermint') this.peppermints += 1; break;
      case 'ornament': this.ornaments.add(e.i); break;
      case 'bell': for (const a of this.actors) if (a instanceof Gate && Math.trunc(a.props.id ?? 0) === e.id) a.waiting -= 1; break;
    }
    this.events.push(e);
  }
  spawn(a) { this.pendingSpawns.push(a); this.runtimeSpawned.add(a); }
  grantPower(k) {
    const switching = this.activeSection !== null && this.sectionPower !== null && this.sectionPower !== k;
    this.pom.power = k;
    const i = this.activeSection === null ? this.def.data.section(this.here) : null;
    if (this.activeSection === null && i !== null) {
      this.activeSection = i;
      this.setRespawn(LevelSession.tileToPx(this.def.data.sections[i].start));
    } else if (switching) {
      this.setRespawn(this.groundPoint(Math.trunc(this.pom.body.box.center.x / Tuning.tile), this.pom.body.box.minY));
    }
    if (this.activeSection !== null) this.sectionPower = k;
    this.emit({ e: 'powerGained', power: k });
  }
  /** The respawn point only ever moves forward. */
  setRespawn(p) { if (this.def.data.progressP(p) >= this.def.data.progressP(this.lastCheckpoint)) this.lastCheckpoint = p.copy(); }
  takeOff() {
    this.pom.plane = this.def.data.scroll; this.pom.body.vel.x = this.def.data.scroll;
    this.view = Plane.viewStart(this.pom.body.box.center.x);
  }
  reachCheckpoint(index, at) {
    const d = this.def.data;
    const p = d.plane && index >= 0 && index < d.checkpoints.length ? LevelSession.tileToPx(d.checkpoints[index]) : at;
    if (this.activeSection === null || d.climb) this.setRespawn(p);
    this.emit({ e: 'checkpoint', i: index });
  }
  reachGoal() { if (this.completed) return; this.completed = true; this.emit({ e: 'levelComplete' }); }

  /** Advance by a real frame time; runs fixed sub-steps and clamps long frames. */
  step(input, dt) {
    this.events = [];
    this.accumulator += Math.min(Math.max(dt, 0), Tuning.maxFrameAccum);
    const i = input.copy();
    while (this.accumulator >= Tuning.step - 1e-12) {
      this.accumulator -= Tuning.step;
      this.fixedStep(i);
      i.jumpPressed = false; i.rollPressed = false; i.whipPressed = false; i.pausePressed = false;
      i.altJumpPressed = false; i.altRollPressed = false;
    }
  }

  fixedStep(input) {
    const dt = Tuning.step, d = this.def.data;
    this.time += dt;
    this.jumpHeld = input.jumpHeld || input.altJumpHeld;
    if (this.deathTimer !== null) {
      this.deathTimer = this.deathTimer - dt;
      if (this.deathTimer <= 0) this.respawn();
      return;
    }
    if (this.completed) return;

    let lift = 0, push = 0;
    for (const a of this.actors) if (a.alive) { lift += a.lift(this.pom.body.box, this.time); push += a.push(this.pom.body.box, this.time); }
    const feet = this.pom.body.box.minY;
    const before = this.platforms.map(p => p.rect(this.time - dt, p.rideTime));
    for (const p of this.platforms) {
      const t = p.rideTime, len = p.rideLength;
      if (t === null || len === null) continue;
      p.rideTime = t + dt >= len ? null : t + dt;
    }
    const now = this.platforms.map(p => p.rect(this.time, p.rideTime));
    if (this.pom.platform !== null) { const i = this.pom.platform; Platforms.carry(this.pom, before[i], now[i], this.map); }
    const prevBottom = this.pom.body.box.minY;
    for (const e of this.pom.step(input, dt, this.map, this.ropes, lift)) this.emit({ e: 'pom', p: e });
    Gusts.blow(this.pom, push, this.map);
    if (this.view !== null && this.pom.isAlive) {
      const nv = Math.min(this.view + d.scroll * dt, Math.max(0, this.map.pixelWidth - Tuning.planeView)); this.view = nv;
      if (!Plane.keep(this.pom, nv, this.map)) this.pom.kill(true);
    }
    const standing = this.pom.platform;
    let held = null;
    this.platforms.forEach((p, i) => {
      if (now[i]) p.box = now[i];
      const a = before[i], b = now[i];
      if (!a || !b || held !== null ||
          !Platforms.lands(this.pom, i === standing ? prevBottom : feet, i === standing ? b : a, b)) return;
      held = i;
      if (Platforms.settle(this.pom, i, b)) this.emit({ e: 'pom', p: 'landed' });
      if (p.rideLength !== null && p.rideTime === null) p.rideTime = 0;
    });
    if (held === null) this.pom.platform = null;

    const px = this.pom.body.box.center.x, py = this.pom.body.box.center.y, wake = Tuning.wakeTiles * Tuning.tile;
    for (const a of this.actors) {
      if (!a.alive) continue;
      if (!a.isEnemy || this.isBoss || (Math.abs(a.box.center.x - px) < wake && (!d.climb || Math.abs(a.box.center.y - py) < Tuning.wakeRows * Tuning.tile))) a.update(dt, this);
    }
    Interactions.resolve(this, this.actors, prevBottom);
    if (this.pendingSpawns.length) { this.actors.push(...this.pendingSpawns); this.pendingSpawns = []; }
    for (const e of this.pom.drainPending()) this.emit({ e: 'pom', p: e });

    if (this.activeSection !== null && this.pom.isAlive && this.here >= d.end(d.sections[this.activeSection])) {
      const s = this.activeSection;
      this.activeSection = null; this.sectionPower = null; this.pom.power = null; this.pom.gliding = false;
      this.emit({ e: 'powerLost' });
      this.setRespawn(d.climb ? this.sectionEnd(s) : this.groundPoint(Math.trunc(d.sections[s].endX), this.pom.body.box.minY));
    }

    const pit = d.climb ? this.lastCheckpoint.y - LevelSession.fallRows * Tuning.tile : -2 * Tuning.tile;
    if (this.pom.isAlive && this.pom.body.box.maxY < pit) { this.pom.kill(true); this.emit({ e: 'pom', p: 'died' }); }
    if (!this.pom.isAlive && this.deathTimer === null) this.deathTimer = LevelSession.respawnDelay;
  }

  /** Top surface at a column, searching down from a height (fallback: that height). */
  groundPoint(column, y) {
    let row = Math.floor(y / Tuning.tile) + 1;
    while (row >= 0) {
      const t = this.map.tile(column, row - 1), here = this.map.tile(column, row), above = this.map.tile(column, row + 1);
      if ((isSolid(t) || t === '=') && !isSolid(here) && !isSolid(above)) return new Vec2((column + 0.5) * Tuning.tile, row * Tuning.tile);
      row -= 1;
    }
    return new Vec2((column + 0.5) * Tuning.tile, y);
  }

  respawn() {
    this.deathTimer = null;
    this.pom = new Pom(this.lastCheckpoint.copy()); this.pom.invincible = this._invincible;
    if (this.def.data.plane) this.takeOff();
    if (this.activeSection !== null) this.pom.power = this.sectionPower ?? this.def.data.sections[this.activeSection].power;
    this.actors = this.actors.filter(a => !this.runtimeSpawned.has(a));
    this.runtimeSpawned.clear();
    for (const a of this.actors) a.reset();
    this.actors = this.actors.filter(a => !(!a.alive && a.props.boss !== undefined));
    for (const r of this.ropes) r.pendulum = new Pendulum(0, 0, r.length);
    this.emit({ e: 'respawned' });
  }
}
