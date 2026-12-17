// A Core Graphics look-alike over a canvas, shaped like the Swift calls so the art ports line for line:
// y points up; P/R/S values; labelled options (fill, stroke, width, color, alpha) in a trailing object.
import { Color } from './color.js';

let OUTLINE = new Color(0x2B / 255, 0x24 / 255, 0x40 / 255);
export const OUTLINE_WIDTH = 4;
const css = c => c?.css ?? c;

/** CGMutablePath. */
export class CGPath {
  constructor() { this.p = new Path2D(); this.dash = null; this.empty = true; this.minX = Infinity; this.minY = Infinity; this.maxX = -Infinity; this.maxY = -Infinity; this.cur = null; this.start = null; }
  _pt(x, y) { if (x < this.minX) this.minX = x; if (x > this.maxX) this.maxX = x; if (y < this.minY) this.minY = y; if (y > this.maxY) this.maxY = y; this.empty = false; }
  move(p) { this.p.moveTo(p.x, p.y); this._pt(p.x, p.y); this.cur = this.start = { x: p.x, y: p.y }; return this; }
  addLine(p) { if (!this.cur) return this.move(p); this.p.lineTo(p.x, p.y); this._pt(p.x, p.y); this.cur = { x: p.x, y: p.y }; return this; }
  addLines(pts) { pts.forEach((p, i) => i === 0 ? this.move(p) : this.addLine(p)); return this; }
  addQuadCurve(to, c) { if (!this.cur) this.move(c); this.p.quadraticCurveTo(c.x, c.y, to.x, to.y); this._pt(to.x, to.y); this._pt(c.x, c.y); this.cur = { x: to.x, y: to.y }; return this; }
  addCurve(to, c1, c2) { if (!this.cur) this.move(c1); this.p.bezierCurveTo(c1.x, c1.y, c2.x, c2.y, to.x, to.y); this._pt(to.x, to.y); this._pt(c1.x, c1.y); this._pt(c2.x, c2.y); this.cur = { x: to.x, y: to.y }; return this; }
  /** CG angles in the y-up frame; `clockwise` as in Core Graphics (which, y-up, is canvas's anticlockwise flag). */
  addArc(c, r, a0, a1, clockwise) {
    const sx = c.x + r * Math.cos(a0), sy = c.y + r * Math.sin(a0);
    if (!this.cur) this.move({ x: sx, y: sy }); else this.addLine({ x: sx, y: sy });
    this.p.arc(c.x, c.y, r, a0, a1, clockwise);
    this.cur = { x: c.x + r * Math.cos(a1), y: c.y + r * Math.sin(a1) };
    this._pt(c.x - r, c.y - r); this._pt(c.x + r, c.y + r); return this;
  }
  close() { this.p.closePath(); if (this.start) this.cur = { ...this.start }; return this; }
  addEllipse(r, t = null) {
    const q = new Path2D(); q.ellipse(r.x + r.width / 2, r.y + r.height / 2, Math.abs(r.width / 2), Math.abs(r.height / 2), 0, 0, Math.PI * 2); q.closePath();
    this._add(q, [r.x, r.y, r.x + r.width, r.y + r.height], t); return this;
  }
  addRect(r, t = null) { const q = new Path2D(); q.rect(r.x, r.y, r.width, r.height); this._add(q, [r.x, r.y, r.x + r.width, r.y + r.height], t); return this; }
  addRoundedRect(r, cw, ch = cw, t = null) { this._add(roundRectPath(r, cw, ch), [r.x, r.y, r.x + r.width, r.y + r.height], t); return this; }
  addPath(other, t = null) { if (!other.empty) this._add(other.p, [other.minX, other.minY, other.maxX, other.maxY], t); return this; }
  _add(q, [x0, y0, x1, y1], t) {
    const m = t?.m ?? t;
    if (m) { this.p.addPath(q, new DOMMatrix(m)); for (const [x, y] of [[x0, y0], [x1, y0], [x0, y1], [x1, y1]]) this._pt(m[0] * x + m[2] * y + m[4], m[1] * x + m[3] * y + m[5]); }
    else { this.p.addPath(q); this._pt(x0, y0); this._pt(x1, y1); }
  }
  /** copy(dashingWithPhase:lengths:) — kept as a dashed stroke. */
  copy(phase = 0, lengths = null) { const c = new CGPath(); c.addPath(this); if (lengths) c.dash = { phase, lengths }; return c; }
  get boundingBox() { return this.empty ? { x: 0, y: 0, width: 0, height: 0 } : { x: this.minX, y: this.minY, width: this.maxX - this.minX, height: this.maxY - this.minY }; }
  get bounds() { const b = this.boundingBox; return { x: b.x, y: b.y, w: b.width, h: b.height }; }
  static ellipseIn(r) { return new CGPath().addEllipse(r); }
  static roundedRect(r, cw, ch = cw) { return new CGPath().addRoundedRect(r, cw, ch); }
  static rectPath(r) { return new CGPath().addRect(r); }
}
function roundRectPath(r, rw, rh) {
  const x = Math.min(r.x, r.x + r.width), y = Math.min(r.y, r.y + r.height), w = Math.abs(r.width), h = Math.abs(r.height);
  rw = Math.max(0, Math.min(rw, w / 2)); rh = Math.max(0, Math.min(rh, h / 2));
  const p = new Path2D();
  if (rw === 0 || rh === 0) { p.rect(x, y, w, h); return p; }
  p.moveTo(x + rw, y);
  p.lineTo(x + w - rw, y); p.ellipse(x + w - rw, y + rh, rw, rh, 0, -Math.PI / 2, 0);
  p.lineTo(x + w, y + h - rh); p.ellipse(x + w - rw, y + h - rh, rw, rh, 0, 0, Math.PI / 2);
  p.lineTo(x + rw, y + h); p.ellipse(x + rw, y + h - rh, rw, rh, 0, Math.PI / 2, Math.PI);
  p.lineTo(x, y + rh); p.ellipse(x + rw, y + rh, rw, rh, 0, Math.PI, Math.PI * 1.5);
  p.closePath(); return p;
}

/** CGGradient(colors, locations). */
export class CGGradient { constructor(colors, locations = null) { this.colors = colors; this.locations = locations ?? colors.map((_, i) => i / Math.max(1, colors.length - 1)); } }

/** CGContext over a canvas `w`×`h` points at `scale`, y up. */
export class CG {
  constructor(canvas, w, h, scale) {
    this.canvas = canvas; this.w = w; this.h = h; this.scale = scale;
    const ctx = this.ctx = canvas.getContext('2d');
    ctx.setTransform(scale, 0, 0, -scale, 0, h * scale);
    ctx.lineJoin = 'round'; ctx.lineCap = 'round';
    ctx.fillStyle = '#000'; ctx.strokeStyle = '#000';
    this.cur = new CGPath();
  }
  saveGState() { this.ctx.save(); }
  restoreGState() { this.ctx.restore(); }
  translateBy(x, y) { this.ctx.translate(x, y); }
  rotate(a) { this.ctx.rotate(a); }
  scaleBy(x, y) { this.ctx.scale(x, y); }
  setFillColor(c) { this.ctx.fillStyle = css(c); }
  setStrokeColor(c) { this.ctx.strokeStyle = css(c); }
  setLineWidth(w) { this.ctx.lineWidth = w; }
  setLineCap(c) { this.ctx.lineCap = c; }
  setLineJoin(j) { this.ctx.lineJoin = j; }
  setLineDash(phase, lengths) { this.ctx.setLineDash(lengths ?? []); this.ctx.lineDashOffset = phase ?? 0; }
  setAlpha(a) { this.ctx.globalAlpha = a; }
  // the current path
  addPath(p) { this.cur.addPath(p); }
  move(p) { this.cur.move(p); }
  addLine(p) { this.cur.addLine(p); }
  addLines(pts) { this.cur.addLines(pts); }
  addQuadCurve(to, c) { this.cur.addQuadCurve(to, c); }
  addCurve(to, c1, c2) { this.cur.addCurve(to, c1, c2); }
  addArc(c, r, a0, a1, cw) { this.cur.addArc(c, r, a0, a1, cw); }
  addEllipse(r) { this.cur.addEllipse(r); }
  addRect(r) { this.cur.addRect(r); }
  closePath() { this.cur.close(); }
  fillPath() { this.ctx.fill(this.cur.p); this.cur = new CGPath(); }
  eoFillPath() { this.ctx.fill(this.cur.p, 'evenodd'); this.cur = new CGPath(); }
  strokePath() { this.ctx.stroke(this.cur.p); this.cur = new CGPath(); }
  /** clip() to the current path, or clip(to: rect). */
  clip(r = null) {
    if (r) { const q = new Path2D(); q.rect(r.x, r.y, r.width, r.height); this.ctx.clip(q); return; }
    this.ctx.clip(this.cur.p); this.cur = new CGPath();
  }
  fill(r) { this.ctx.fillRect(r.x, r.y, r.width, r.height); }
  fillEllipse(r) { const q = new Path2D(); q.ellipse(r.x + r.width / 2, r.y + r.height / 2, Math.abs(r.width / 2), Math.abs(r.height / 2), 0, 0, Math.PI * 2); this.ctx.fill(q); }
  strokeEllipse(r) { const q = new Path2D(); q.ellipse(r.x + r.width / 2, r.y + r.height / 2, Math.abs(r.width / 2), Math.abs(r.height / 2), 0, 0, Math.PI * 2); this.ctx.stroke(q); }
  stroke(r) { this.ctx.strokeRect(r.x, r.y, r.width, r.height); }
  // thick-outline cartoon helpers (TextureCache.swift)
  fillStroke(path, { fill, stroke = OUTLINE, width = OUTLINE_WIDTH } = {}) {
    const ctx = this.ctx;
    ctx.fillStyle = css(fill); ctx.fill(path.p);
    if (width > 0) { ctx.strokeStyle = css(stroke); ctx.lineWidth = width; ctx.stroke(path.p); }
    this.cur = new CGPath();
  }
  circle(c, r, o = {}) { this.fillStroke(CGPath.ellipseIn({ x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r }), o); }
  ellipse(rect, o = {}) { this.fillStroke(CGPath.ellipseIn(rect), o); }
  roundRect(rect, r, o = {}) { this.fillStroke(CGPath.roundedRect(rect, r, r), o); }
  poly(pts, o = {}) { const p = new CGPath(); p.addLines(pts); p.close(); this.fillStroke(p, o); }
  line(a, b, { color, width }) {
    const q = new Path2D(); q.moveTo(a.x, a.y); q.lineTo(b.x, b.y);
    this.ctx.strokeStyle = css(color); this.ctx.lineWidth = width; this.ctx.stroke(q); this.cur = new CGPath();
  }
  glow(c, r, { color, alpha = 0.6 }) {
    if (!(r > 0)) return;
    const g = this.ctx.createRadialGradient(c.x, c.y, 0, c.x, c.y, r);
    g.addColorStop(0, color.withAlpha(alpha).css); g.addColorStop(1, color.withAlpha(0).css);
    const q = new Path2D(); q.arc(c.x, c.y, r, 0, Math.PI * 2);
    const old = this.ctx.fillStyle; this.ctx.fillStyle = g; this.ctx.fill(q); this.ctx.fillStyle = old;
  }
  /** options: [] / 'drawsAfterEndLocation' / ['drawsBeforeStartLocation', 'drawsAfterEndLocation'] */
  drawRadialGradient(grad, c0, r0, c1, r1, options = []) {
    const opts = [].concat(options ?? []), after = opts.some(o => /After/.test(o)), before = opts.some(o => /Before/.test(o));
    const g = this.ctx.createRadialGradient(c0.x, c0.y, r0, c1.x, c1.y, r1);
    grad.colors.forEach((c, i) => g.addColorStop(grad.locations[i], css(c)));
    const old = this.ctx.fillStyle; this.ctx.fillStyle = g;
    if (after) { this.ctx.save(); this.ctx.resetTransform(); this.ctx.fillRect(0, 0, this.canvas.width, this.canvas.height); this.ctx.restore(); }
    else { const q = new Path2D(); q.arc(c1.x, c1.y, r1, 0, Math.PI * 2); if (r0 > 0 && !before) { q.arc(c0.x, c0.y, r0, 0, Math.PI * 2, true); } this.ctx.fill(q, 'evenodd'); }
    this.ctx.fillStyle = old;
  }
  drawLinearGradient(grad, a, b, options = []) {
    const opts = [].concat(options ?? []), after = opts.some(o => /After/.test(o)), before = opts.some(o => /Before/.test(o));
    const ctx = this.ctx, g = ctx.createLinearGradient(a.x, a.y, b.x, b.y);
    grad.colors.forEach((c, i) => g.addColorStop(grad.locations[i], css(c)));
    ctx.save();
    const dx = b.x - a.x, dy = b.y - a.y, len = Math.hypot(dx, dy) || 1, ux = dx / len, uy = dy / len, big = 1e5;
    const s0 = before ? -big : 0, s1 = after ? len + big : len;
    const q = new Path2D();
    q.moveTo(a.x + ux * s0 - uy * big, a.y + uy * s0 + ux * big); q.lineTo(a.x + ux * s1 - uy * big, a.y + uy * s1 + ux * big);
    q.lineTo(a.x + ux * s1 + uy * big, a.y + uy * s1 - ux * big); q.lineTo(a.x + ux * s0 + uy * big, a.y + uy * s0 - ux * big); q.closePath();
    ctx.fillStyle = g; ctx.fill(q);
    ctx.restore();
  }
}
export function setOutline(c) { OUTLINE = c; }
