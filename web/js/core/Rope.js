// Port of Sources/Core/Rope.swift.
import { Tuning } from './Tuning.js';
import { Vec2 } from './Math.js';

/** Simple damped pendulum. angle 0 = hanging straight down, positive = swung right. */
export class Pendulum {
  constructor(angle, angVel, length) { this.angle = angle; this.angVel = angVel; this.length = length; }
  copy() { return new Pendulum(this.angle, this.angVel, this.length); }
  eq(o) { return !!o && this.angle === o.angle && this.angVel === o.angVel && this.length === o.length; }
  step(dt, push) {
    const acc = -(Tuning.gravity / this.length) * Math.sin(this.angle) + push * Tuning.swingPush * Math.cos(this.angle);
    this.angVel += acc * dt;
    this.angVel *= Math.max(0, 1 - 0.2 * dt);
    this.angle += this.angVel * dt;
    this.angle = Math.min(Math.max(this.angle, -1.35), 1.35);
  }
  tip(anchor) { return new Vec2(anchor.x + this.length * Math.sin(this.angle), anchor.y - this.length * Math.cos(this.angle)); }
  get tipVelocity() { return new Vec2(this.length * this.angVel * Math.cos(this.angle), this.length * this.angVel * Math.sin(this.angle)); }
}

export class Rope {
  constructor(kind, anchor, length) { this.kind = kind; this.anchor = anchor; this.length = length; this.pendulum = new Pendulum(0, 0, length); }
  copy() { const r = new Rope(this.kind, this.anchor, this.length); r.pendulum = this.pendulum.copy(); return r; }
  /** Ropes from level data (tile units) to pixels: `at` is the top tile; anchor at its top-center. */
  static fromSpec(spec) {
    if ((spec.kind !== 'climb' && spec.kind !== 'swing') || !spec.at || spec.at.length < 2) return null;
    return new Rope(spec.kind, new Vec2((spec.at[0] + 0.5) * Tuning.tile, (spec.at[1] + 1) * Tuning.tile), spec.length * Tuning.tile);
  }
}
