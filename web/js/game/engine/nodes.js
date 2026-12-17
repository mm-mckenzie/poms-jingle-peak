// A small copy of the parts of SpriteKit the game uses: a y-up node tree drawn by global z (then tree order, as with
// ignoresSiblingOrder = false), sprites, labels, shapes, a crop node, particle emitters, a camera and actions.
import { Color } from './color.js';
import { CGPath } from './cg.js';
const R4 = (x, y, w, h) => ({ x, y, width: w, height: h });
const makeCanvas = (w, h) => { if (typeof document !== 'undefined') { const c = document.createElement('canvas'); c.width = w; c.height = h; return c; } return new OffscreenCanvas(w, h); };

let nextId = 1;
export class Node {
  constructor() {
    this.id = nextId++;
    this.position = { x: 0, y: 0 };
    this.zPosition = 0; this.zRotation = 0; this.xScale = 1; this.yScale = 1;
    this.alpha = 1; this.isHidden = false; this.name = null;
    this.children = []; this.parent = null; this.actions = []; this.speed = 1; this.isPaused = false;
  }
  setScale(s) { this.xScale = s; this.yScale = s; }
  addChild(n) { if (n.parent) n.removeFromParent(); n.parent = this; this.children.push(n); return n; }
  insertChild(n, i) { if (n.parent) n.removeFromParent(); n.parent = this; this.children.splice(i, 0, n); return n; }
  removeFromParent() { if (!this.parent) return; const c = this.parent.children, i = c.indexOf(this); if (i >= 0) c.splice(i, 1); this.parent = null; }
  removeAllChildren() { for (const c of this.children) c.parent = null; this.children = []; }
  childNode(name) {
    if (name.startsWith('//')) { const n = name.slice(2); const walk = node => { for (const c of node.children) { if (c.name === n) return c; const r = walk(c); if (r) return r; } return null; }; return walk(this); }
    return this.children.find(c => c.name === name) ?? null;
  }
  get scene() { let n = this; while (n.parent) n = n.parent; return n instanceof Scene ? n : null; }
  // actions
  run(action, key = null) { this.actions.push({ a: action.fresh(), key }); return this; }
  removeAllActions() { this.actions = []; }
  removeAction(key) { this.actions = this.actions.filter(x => x.key !== key); }
  hasActions() { return this.actions.length > 0; }
  /** The node's own transform as [a, b, c, d, tx, ty] (y-up). */
  localMatrix() {
    const c = Math.cos(this.zRotation), s = Math.sin(this.zRotation);
    return [c * this.xScale, s * this.xScale, -s * this.yScale, c * this.yScale, this.position.x, this.position.y];
  }
  /** Point conversions (SKNode.convert). */
  worldMatrix() { let m = this.localMatrix(), n = this.parent; while (n) { m = mul(n.localMatrix(), m); n = n.parent; } return m; }
  convertFrom(p, other) { const w = apply(other.worldMatrix(), p); return apply(invert(this.worldMatrix()), w); }
  convertTo(p, other) { const w = apply(this.worldMatrix(), p); return apply(invert(other.worldMatrix()), w); }
  /** Accumulated frame of what this node draws, in parent coordinates (approximate, for hit areas). */
  calculateAccumulatedFrame() {
    let minX = Infinity, minY = Infinity, maxX = -Infinity, maxY = -Infinity;
    const visit = (n, m) => {
      const b = n.ownBounds?.();
      if (b) for (const [x, y] of [[b.x, b.y], [b.x + b.w, b.y], [b.x, b.y + b.h], [b.x + b.w, b.y + b.h]]) { const p = apply(m, { x, y }); minX = Math.min(minX, p.x); maxX = Math.max(maxX, p.x); minY = Math.min(minY, p.y); maxY = Math.max(maxY, p.y); }
      for (const c of n.children) if (!c.isHidden) visit(c, mul(m, c.localMatrix()));
    };
    visit(this, this.localMatrix());
    return isFinite(minX) ? { x: minX, y: minY, w: maxX - minX, h: maxY - minY } : { x: this.position.x, y: this.position.y, w: 0, h: 0 };
  }
  get frame() { return this.calculateAccumulatedFrame(); }
  /** Runs actions (and emitters) for this subtree. */
  _advance(dt) {
    if (this.isPaused) return;
    const d = dt * this.speed;
    if (this.actions.length) {
      for (const x of [...this.actions]) {
        if (!this.actions.includes(x)) continue;
        if (x.a.step(this, d)) { const i = this.actions.indexOf(x); if (i >= 0) this.actions.splice(i, 1); }
      }
    }
    this.tickSelf?.(d);
    for (const c of [...this.children]) if (c.parent === this) c._advance(d);
  }
}

// ── matrices [a b c d tx ty] ──
export const mul = (m, n) => [m[0] * n[0] + m[2] * n[1], m[1] * n[0] + m[3] * n[1], m[0] * n[2] + m[2] * n[3], m[1] * n[2] + m[3] * n[3], m[0] * n[4] + m[2] * n[5] + m[4], m[1] * n[4] + m[3] * n[5] + m[5]];
export const apply = (m, p) => ({ x: m[0] * p.x + m[2] * p.y + m[4], y: m[1] * p.x + m[3] * p.y + m[5] });
export const invert = m => { const det = m[0] * m[3] - m[1] * m[2] || 1e-12; return [m[3] / det, -m[1] / det, -m[2] / det, m[0] / det, (m[2] * m[5] - m[3] * m[4]) / det, (m[1] * m[4] - m[0] * m[5]) / det]; };

// ── tinting (colorBlendFactor): mix(texture, color, f), keeping the texture's alpha ──
let tintCanvas = null;
function tinted(img, w, h, color, f) {
  if (!tintCanvas) tintCanvas = makeCanvas(1, 1);
  if (tintCanvas.width < w || tintCanvas.height < h) { tintCanvas.width = Math.max(tintCanvas.width, w); tintCanvas.height = Math.max(tintCanvas.height, h); }
  const t = tintCanvas.getContext('2d');
  t.setTransform(1, 0, 0, 1, 0, 0); t.globalCompositeOperation = 'source-over'; t.globalAlpha = 1;
  t.clearRect(0, 0, w, h); t.drawImage(img, 0, 0, w, h);
  t.globalCompositeOperation = 'source-atop'; t.globalAlpha = Math.max(0, Math.min(1, f)); t.fillStyle = color.withAlpha(1).css; t.fillRect(0, 0, w, h);
  t.globalCompositeOperation = 'source-over'; t.globalAlpha = 1;
  return tintCanvas;
}

export class SpriteNode extends Node {
  constructor({ texture = null, color = null, size = null, anchor = null } = {}) {
    super();
    this.texture = texture;
    this.color = color ?? Color.WHITE; this.colorBlendFactor = texture ? 0 : 1;
    this.size = size ? { width: size.width, height: size.height } : texture ? { width: texture.width, height: texture.height } : { width: 0, height: 0 };
    this.anchorPoint = anchor ?? { x: 0.5, y: 0.5 };
  }
  static color(color, width, height) { const s = new SpriteNode({ color, size: { width, height } }); return s; }
  ownBounds() { return { x: -this.anchorPoint.x * this.size.width, y: -this.anchorPoint.y * this.size.height, w: this.size.width, h: this.size.height }; }
  draw(ctx) {
    const w = this.size.width, h = this.size.height, x = -this.anchorPoint.x * w, y = -this.anchorPoint.y * h;
    if (!this.texture) { ctx.fillStyle = this.color.css; ctx.fillRect(x, y, w, h); return; }
    const img = this.texture.canvas;
    ctx.save(); ctx.translate(x, y + h); ctx.scale(1, -1);
    if (this.colorBlendFactor > 0) ctx.drawImage(tinted(img, img.width, img.height, this.color, this.colorBlendFactor), 0, 0, img.width, img.height, 0, 0, w, h);
    else ctx.drawImage(img, 0, 0, w, h);
    ctx.restore();
  }
}

/** SKLabelNode. Fonts are the Mac's Avenir where the device has it, then rounded heavy system fonts. */
export const fontFor = name => {
  const weight = /Black/.test(name) ? 900 : /Heavy/.test(name) ? 800 : /Medium/.test(name) ? 500 : 700;
  // The face by its own name first ("Avenir Heavy"): Chrome on a Mac picks Avenir Black for weight 800 and Heavy for 900.
  const face = name.replace('-', ' ');
  return { weight, family: `"${face}", "Avenir", "Avenir Next", "Nunito", "Segoe UI", "Roboto", "Hiragino Sans", "Apple Symbols", system-ui, sans-serif` };
};
let measureCtx = null;
export function measureText(text, font, size) {
  if (!measureCtx) measureCtx = makeCanvas(4, 4).getContext('2d');
  measureCtx.font = `${font.weight} ${size}px ${font.family}`;
  return measureCtx.measureText(text).width;
}
export class LabelNode extends Node {
  constructor(fontName = 'Avenir-Black', text = '') {
    super();
    this.fontName = fontName; this.text = text; this.fontSize = 32; this.fontColor = Color.WHITE;
    this.horizontalAlignmentMode = 'center'; this.verticalAlignmentMode = 'baseline';
    this.numberOfLines = 1; this.preferredMaxLayoutWidth = 0;
    /** Characters to show (the rest is laid out but unseen), or null for all. */
    this.reveal = null;
  }
  get font() { return fontFor(this.fontName); }
  lines() {
    const text = String(this.text ?? '');
    if (this.numberOfLines === 1 || !this.preferredMaxLayoutWidth) return text.split('\n').slice(0, this.numberOfLines === 1 ? 1 : undefined);
    const out = [];
    for (const para of text.split('\n')) {
      let line = '';
      for (const word of para.split(' ')) {
        const t = line ? line + ' ' + word : word;
        if (line && measureText(t, this.font, this.fontSize) > this.preferredMaxLayoutWidth) { out.push(line); line = word; } else line = t;
      }
      out.push(line);
    }
    return this.numberOfLines > 1 ? out.slice(0, this.numberOfLines) : out;
  }
  get lineHeight() { return this.fontSize * 1.366; }
  textWidth() { return Math.max(0, ...this.lines().map(l => measureText(l, this.font, this.fontSize))); }
  ownBounds() {
    const ls = this.lines(), w = this.textWidth(), lh = this.lineHeight, h = ls.length > 1 ? lh * ls.length : this.fontSize;
    const x = this.horizontalAlignmentMode === 'left' ? 0 : this.horizontalAlignmentMode === 'right' ? -w : -w / 2;
    const top = this.verticalAlignmentMode === 'top' ? 0 : this.verticalAlignmentMode === 'center' ? h / 2 : this.verticalAlignmentMode === 'bottom' ? h : this.fontSize * 0.75;
    return { x, y: top - h, w, h };
  }
  draw(ctx) {
    const ls = this.lines(); if (!ls.length || ls.every(l => !l)) return;
    const size = this.fontSize, lh = this.lineHeight, f = this.font;
    ctx.save(); ctx.scale(1, -1);
    ctx.font = `${f.weight} ${size}px ${f.family}`;
    ctx.fillStyle = this.fontColor.css;
    ctx.textAlign = this.horizontalAlignmentMode; ctx.textBaseline = 'alphabetic';
    // Avenir's ascent ≈ 0.75 em above the baseline, descent ≈ 0.25 em; one line's box is the font's ascent + descent.
    const asc = size * 0.73, desc = size * 0.27;
    const n = ls.length, block = n > 1 ? lh * (n - 1) + asc + desc : asc + desc;
    let firstBaseline;   // in screen space (y down) relative to the node
    switch (this.verticalAlignmentMode) {
      case 'top': firstBaseline = asc; break;
      case 'center': firstBaseline = -block / 2 + asc; break;
      case 'bottom': firstBaseline = -block + asc; break;
      default: firstBaseline = n > 1 ? -(n - 1) * lh : 0;
    }
    // SKLabelNode with several lines: the block is placed by the alignment mode, and each line starts at its left edge.
    let x = 0;
    if (n > 1) { const w = this.textWidth(); x = this.horizontalAlignmentMode === 'center' ? -w / 2 : (this.horizontalAlignmentMode === 'right' ? -w : 0); ctx.textAlign = 'left'; }
    if (this.reveal == null) ls.forEach((l, i) => ctx.fillText(l, x, firstBaseline + i * lh));
    else {
      let left = this.reveal;
      ls.forEach((l, i) => { const ch = [...l]; if (left > 0) ctx.fillText(ch.slice(0, left).join(''), x, firstBaseline + i * lh); left -= ch.length + 1; });
    }
    ctx.restore();
  }
}

export class ShapeNode extends Node {
  constructor(path = null) {
    super(); this.path = path; this.fillColor = Color.CLEAR; this.strokeColor = Color.WHITE; this.lineWidth = 1; this.glowWidth = 0; this.lineCap = 'butt'; this.lineJoin = 'miter';
  }
  /** SKShapeNode(rectOf:cornerRadius:) */
  static rectOf(size, r = 0) { const w = size.width, h = size.height; return new ShapeNode(r > 0 ? CGPath.roundedRect(R4(-w / 2, -h / 2, w, h), r) : CGPath.rectPath(R4(-w / 2, -h / 2, w, h))); }
  /** SKShapeNode(rect:cornerRadius:) */
  static rect(rect, r = 0) { return new ShapeNode(r > 0 ? CGPath.roundedRect(rect, r) : CGPath.rectPath(rect)); }
  static circle(r) { return new ShapeNode(CGPath.ellipseIn(R4(-r, -r, 2 * r, 2 * r))); }
  static ellipseOf(size) { const w = size.width, h = size.height; return new ShapeNode(CGPath.ellipseIn(R4(-w / 2, -h / 2, w, h))); }
  ownBounds() { const b = this.path?.bounds; if (!b) return null; const e = this.lineWidth / 2; return { x: b.x - e, y: b.y - e, w: b.w + 2 * e, h: b.h + 2 * e }; }
  draw(ctx) {
    if (!this.path) return;
    const p = this.path.p;
    if (this.fillColor.a > 0) { ctx.fillStyle = this.fillColor.css; ctx.fill(p); }
    if (this.strokeColor.a > 0 && this.lineWidth > 0) {
      ctx.strokeStyle = this.strokeColor.css; ctx.lineWidth = this.lineWidth; ctx.lineCap = this.lineCap; ctx.lineJoin = this.lineJoin;
      if (this.path.dash) { ctx.setLineDash(this.path.dash.lengths); ctx.lineDashOffset = this.path.dash.phase; }
      if (this.glowWidth > 0) { ctx.shadowColor = this.strokeColor.css; ctx.shadowBlur = this.glowWidth * 2 * (ctx.getTransform().a || 1); }
      ctx.stroke(p);
      ctx.setLineDash([]); ctx.shadowBlur = 0;
    }
    if (this.glowWidth > 0 && this.fillColor.a > 0) {   // SpriteKit glows in the stroke colour around the whole shape
      ctx.save(); ctx.shadowColor = this.strokeColor.a > 0 ? this.strokeColor.css : this.fillColor.css; ctx.shadowBlur = this.glowWidth * 2 * Math.abs(ctx.getTransform().a || 1);
      ctx.globalCompositeOperation = 'destination-over'; ctx.fillStyle = this.fillColor.css; ctx.fill(p); ctx.restore();
    }
  }
}

/** SKCropNode with a sprite (rectangle) mask: children are clipped to the mask's frame. */
export class CropNode extends Node {
  constructor() { super(); this.maskNode = null; }
  clipRect() { const m = this.maskNode; if (!m) return null; const b = m.ownBounds(); return { x: b.x * m.xScale + m.position.x, y: b.y * m.yScale + m.position.y, w: b.w * m.xScale, h: b.h * m.yScale }; }
}

export class CameraNode extends Node {}

// ── particles (SKEmitterNode, as far as the game uses it) ──
const rand = () => Math.random();
const spread = r => (rand() - 0.5) * r;
export class EmitterNode extends Node {
  constructor() {
    super();
    Object.assign(this, {
      particleTexture: null, particleBirthRate: 0, numParticlesToEmit: 0, particleLifetime: 1, particleLifetimeRange: 0,
      particlePositionRange: { dx: 0, dy: 0 }, emissionAngle: 0, emissionAngleRange: 0, particleSpeed: 0, particleSpeedRange: 0,
      xAcceleration: 0, yAcceleration: 0, particleScale: 1, particleScaleRange: 0, particleScaleSpeed: 0,
      particleAlpha: 1, particleAlphaRange: 0, particleAlphaSpeed: 0, particleRotation: 0, particleRotationRange: 0, particleRotationSpeed: 0,
      particleColor: Color.WHITE, particleColorBlendFactor: 0,
    });
    this.particles = []; this.carry = 0;
  }
  advanceSimulationTime(t) { const step = 1 / 30; for (let s = 0; s < t; s += step) this.simulate(step); }
  resetSimulation() { this.particles = []; this.carry = 0; }
  simulate(dt) {
    for (const p of this.particles) {
      p.age += dt; p.vx += this.xAcceleration * dt; p.vy += this.yAcceleration * dt;
      p.x += p.vx * dt; p.y += p.vy * dt; p.alpha += p.alphaSpeed * dt; p.scale += this.particleScaleSpeed * dt; p.rot += this.particleRotationSpeed * dt;
    }
    this.particles = this.particles.filter(p => p.age < p.life && p.alpha > 0 && p.scale > 0);
    this.carry += this.particleBirthRate * dt;
    const n = Math.floor(this.carry); this.carry -= n;
    for (let i = 0; i < n && this.particles.length < 2000; i++) {
      const a = this.emissionAngle + spread(this.emissionAngleRange), v = this.particleSpeed + spread(this.particleSpeedRange);
      this.particles.push({
        x: spread(this.particlePositionRange.dx), y: spread(this.particlePositionRange.dy), vx: Math.cos(a) * v, vy: Math.sin(a) * v,
        age: 0, life: Math.max(0.01, this.particleLifetime + spread(this.particleLifetimeRange)),
        scale: this.particleScale + spread(this.particleScaleRange), alpha: this.particleAlpha + spread(this.particleAlphaRange), alphaSpeed: this.particleAlphaSpeed,
        rot: this.particleRotation + spread(this.particleRotationRange),
      });
    }
  }
  tickSelf(dt) { this.simulate(dt); }
  draw(ctx) {
    const t = this.particleTexture; if (!t || !this.particles.length) return;
    const img = this.particleColorBlendFactor > 0 ? null : t.canvas, w = t.width, h = t.height;
    const base = ctx.globalAlpha;
    let src = img;
    if (!src) { src = makeCanvas(w, h); const c = src.getContext('2d'); c.drawImage(t.canvas, 0, 0); c.globalCompositeOperation = 'source-atop'; c.globalAlpha = this.particleColorBlendFactor; c.fillStyle = this.particleColor.withAlpha(1).css; c.fillRect(0, 0, w, h); }
    for (const p of this.particles) {
      const a = Math.max(0, Math.min(1, p.alpha)); if (a <= 0) continue;
      ctx.globalAlpha = base * a;
      const sw = w * p.scale, sh = h * p.scale;
      if (p.rot) { ctx.save(); ctx.translate(p.x, p.y); ctx.rotate(p.rot); ctx.scale(1, -1); ctx.drawImage(src, -sw / 2, -sh / 2, sw, sh); ctx.restore(); }
      else { ctx.save(); ctx.translate(p.x, p.y); ctx.scale(1, -1); ctx.drawImage(src, -sw / 2, -sh / 2, sw, sh); ctx.restore(); }
    }
    ctx.globalAlpha = base;
  }
}

/** How far the screen shows past the Mac's 1280×720 picture, in scene points: `x` on the left and on the right, `top`
 *  above it. The browser fills any window shape: on a wide screen the 16:9 picture sits in the middle, on a tall one
 *  at the bottom (the ground stays at the bottom of the screen), and the rest shows more of the scene instead of
 *  black bars. Set by GameView on every resize. */
export const ViewExtent = { x: 0, top: 0 };

// ── scenes and drawing ──
export class Scene extends Node {
  constructor(width = 1280, height = 720) { super(); this.size = { width, height }; this.backgroundColor = Color.white(0.15); this.camera = null; }
  /** View transform (y-up scene → y-up view of size w×h, before the canvas flip). */
  viewMatrix() {
    if (!this.camera) return [1, 0, 0, 1, 0, 0];
    const c = this.camera;
    return mul([1, 0, 0, 1, this.size.width / 2, this.size.height / 2], invert(c.localMatrix()));
  }
  /** A point in the view (0…1280 × 0…720, y up) → scene coordinates, through the camera (SKScene.convertPoint(fromView:)). */
  convertPointFromView(p) { return this.camera ? apply(invert(this.viewMatrix()), p) : p; }
  render(ctx) {
    const items = [];
    const walk = (n, m, z, alpha, clip) => {
      if (n.isHidden || alpha <= 0) return;
      if (n.draw) items.push({ n, m, z, alpha, clip, o: items.length });
      let childClip = clip;
      if (n instanceof CropNode && n.maskNode) childClip = { m, r: n.clipRect(), parent: clip };
      for (const c of n.children) walk(c, mul(m, c.localMatrix()), z + c.zPosition, alpha * c.alpha, childClip);
    };
    const base = this.viewMatrix();
    for (const c of this.children) walk(c, mul(base, c.localMatrix()), c.zPosition, c.alpha, null);
    items.sort((a, b) => a.z - b.z || a.o - b.o);
    const root = ctx.getTransform();
    for (const it of items) {
      ctx.save();
      for (let cl = it.clip; cl; cl = cl.parent) { ctx.setTransform(root); ctx.transform(...cl.m); ctx.beginPath(); ctx.rect(cl.r.x, cl.r.y, cl.r.w, cl.r.h); ctx.clip(); }
      ctx.setTransform(root); ctx.transform(...it.m);
      ctx.globalAlpha = it.alpha;
      it.n.draw(ctx);
      ctx.restore();
    }
  }
}

/** SKSpriteNode(texture:size:) as sprite(texture, { size, anchor }), or SKSpriteNode(color:size:) as sprite({ color, size }). */
export function sprite(a, o = {}) {
  if (a && !a.canvas && (a.color || a.size)) return new SpriteNode({ color: a.color, size: a.size, anchor: a.anchor });
  return new SpriteNode({ texture: a, size: o.size, anchor: o.anchor, color: o.color });
}
