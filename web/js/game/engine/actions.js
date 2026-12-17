// SKAction, as far as the game uses it.
const ease = { linear: t => t, easeIn: t => t * t, easeOut: t => 1 - (1 - t) * (1 - t), easeInEaseOut: t => t < 0.5 ? 2 * t * t : 1 - 2 * (1 - t) * (1 - t) };

export class Action {
  constructor(duration, make) { this.duration = duration; this.make = make; this.timingMode = 'linear'; }
  /** A runnable copy: state lives in the copy so one action can run on several nodes. */
  fresh() { return new Running(this); }
  ease(mode) { this.timingMode = mode; return this; }
}
class Running {
  constructor(a) { this.a = a; this.t = 0; this.state = null; }
  /** Advances; returns true when done. */
  step(node, dt) {
    const a = this.a;
    if (a.kind === 'sequence') {
      this.i ??= 0; this.cur ??= a.items[0]?.fresh();
      let left = dt;
      while (this.cur) {
        const before = this.cur.t;
        if (!this.cur.step(node, left)) return false;
        left = Math.max(0, left - Math.max(0, (this.cur.a.duration ?? 0) - before));
        this.i++; this.cur = a.items[this.i]?.fresh();
        if (!this.cur) return true;
        if (left <= 0 && (this.cur.a.duration ?? 0) > 0) return false;
      }
      return true;
    }
    if (a.kind === 'group') {
      this.runs ??= a.items.map(x => x.fresh()); this.done ??= a.items.map(() => false);
      this.runs.forEach((r, i) => { if (!this.done[i]) this.done[i] = r.step(node, dt); });
      return this.done.every(Boolean);
    }
    if (a.kind === 'forever') {
      this.cur ??= a.inner.fresh();
      let left = dt, guard = 0;
      while (guard++ < 100) {
        const before = this.cur.t;
        if (!this.cur.step(node, left)) return false;
        left = Math.max(0, left - Math.max(0, (this.cur.a.duration ?? 0) - before));
        this.cur = a.inner.fresh();
        if (left <= 0) return false;
      }
      return false;
    }
    if (a.kind === 'instant') { a.fn(node); return true; }
    if (!this.state) this.state = a.make(node);
    this.t += dt;
    const d = a.duration, raw = d > 0 ? Math.min(1, this.t / d) : 1;
    this.state(ease[a.timingMode](raw));
    return raw >= 1;
  }
}
const lerp = (a, b, t) => a + (b - a) * t;
const prop = (d, read, write) => new Action(d, node => { const from = read(node); return t => write(node, from, t); });

export const A = {
  wait: d => new Action(d, () => () => {}),
  moveBy: (dx, dy, d) => new Action(d, node => { let done = 0; return t => { const k = t - done; node.position.x += dx * k; node.position.y += dy * k; done = t; }; }),
  moveTo: (x, y, d) => new Action(d, node => { const fx = node.position.x, fy = node.position.y; return t => { node.position.x = lerp(fx, x, t); node.position.y = lerp(fy, y, t); }; }),
  moveToX: (x, d) => new Action(d, node => { const f = node.position.x; return t => { node.position.x = lerp(f, x, t); }; }),
  moveToY: (y, d) => new Action(d, node => { const f = node.position.y; return t => { node.position.y = lerp(f, y, t); }; }),
  scaleTo: (s, d) => new Action(d, node => { const fx = node.xScale, fy = node.yScale; return t => { node.xScale = lerp(fx, s, t); node.yScale = lerp(fy, s, t); }; }),
  scaleXTo: (s, d) => prop(d, n => n.xScale, (n, f, t) => { n.xScale = lerp(f, s, t); }),
  scaleYTo: (s, d) => prop(d, n => n.yScale, (n, f, t) => { n.yScale = lerp(f, s, t); }),
  fadeAlphaTo: (a, d) => prop(d, n => n.alpha, (n, f, t) => { n.alpha = lerp(f, a, t); }),
  fadeIn: d => A.fadeAlphaTo(1, d),
  fadeOut: d => A.fadeAlphaTo(0, d),
  rotateBy: (r, d) => new Action(d, node => { let done = 0; return t => { node.zRotation += r * (t - done); done = t; }; }),
  rotateTo: (r, d) => prop(d, n => n.zRotation, (n, f, t) => { n.zRotation = lerp(f, r, t); }),
  run: fn => Object.assign(new Action(0), { kind: 'instant', fn: () => fn() }),
  removeFromParent: () => Object.assign(new Action(0), { kind: 'instant', fn: n => n.removeFromParent() }),
  sequence: items => Object.assign(new Action(items.reduce((s, x) => s + (x.duration ?? 0), 0)), { kind: 'sequence', items }),
  group: items => Object.assign(new Action(Math.max(0, ...items.map(x => x.duration ?? 0))), { kind: 'group', items }),
  repeatForever: inner => Object.assign(new Action(Infinity), { kind: 'forever', inner }),
};
