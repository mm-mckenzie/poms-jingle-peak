// The browser's stand-in for GameView (SKView): one canvas filling the window, the current 1280×720 scene drawn
// aspect-fit at the screen's own sharpness, with the scene carrying on past its edges instead of black bars, mouse and touch mapped into scene coordinates, and the
// fade between scenes (SKTransition.fade).
import { Color } from '../engine/color.js';
import { TileQuality } from '../art/TileArt.js';
import { ViewExtent, EmitterNode } from '../engine/nodes.js';

export class GameView {
  constructor(canvas) {
    this.canvas = canvas; this.ctx = canvas.getContext('2d');
    this.scene = null; this.transition = null;
    this.scale = 1; this.ox = 0; this.oy = 0;
    this.resize(); addEventListener('resize', () => this.resize());
    this.onFrame = null;
    // Mouse → current scene, in scene coordinates.
    canvas.addEventListener('contextmenu', e => e.preventDefault());
    canvas.addEventListener('pointerdown', e => {
      if (e.pointerType === 'touch') return;   // touches go through the touch controls (or tap = click below)
      const p = this.scenePoint(e); const s = this.scene; if (!s || !p) return;
      s.pointer = p; s.lastPointer = p;
      if (e.button === 2) s.rightHeld = true; else { s.queueClick(p); s.leftHeld = true; }
      canvas.setPointerCapture?.(e.pointerId);
    });
    canvas.addEventListener('pointermove', e => {
      if (e.pointerType === 'touch') return;
      const p = this.scenePoint(e); const s = this.scene; if (!s || !p) return;
      s.pointer = p; s.lastPointer = p;
    });
    canvas.addEventListener('pointerup', e => {
      if (e.pointerType === 'touch') return;
      const s = this.scene; if (!s) return;
      if (e.button === 2) s.rightHeld = false; else s.leftHeld = false;
    });
  }
  resize() {
    const dpr = Math.min(devicePixelRatio || 1, 3), w = innerWidth, h = innerHeight;
    this.canvas.width = Math.round(w * dpr); this.canvas.height = Math.round(h * dpr);
    this.canvas.style.width = w + 'px'; this.canvas.style.height = h + 'px';
    this.dpr = dpr;
    this.scale = Math.min(this.canvas.width / 1280, this.canvas.height / 720);
    this.ox = (this.canvas.width - 1280 * this.scale) / 2; this.oy = this.canvas.height - 720 * this.scale;   // extra height goes on top
    TileQuality.scale = TileQuality.fit(this.scale);
    ViewExtent.x = this.ox / this.scale; ViewExtent.top = this.oy / this.scale;
    if (this.scene) GameView.refit(this.scene);
  }
  /** After a resize: snow falls from the top of the (new) screen. */
  static refit(node) {
    if (node instanceof EmitterNode && node.userData?.snowTop != null) node.position.y = node.userData.snowTop + ViewExtent.top;
    for (const c of node.children) GameView.refit(c);
  }
  /** Page (CSS) coordinates → scene coordinates (y up, through the scene's camera, like a mouse event's location(in: scene)). */
  toScene(clientX, clientY) {
    const r = this.canvas.getBoundingClientRect();
    const x = ((clientX - r.left) * this.dpr - this.ox) / this.scale, y = 720 - ((clientY - r.top) * this.dpr - this.oy) / this.scale;
    return this.scene?.convertPointFromView?.({ x, y }) ?? { x, y };
  }
  scenePoint(e) { return this.toScene(e.clientX, e.clientY); }

  presentScene(scene, fade = null) {
    if (fade && this.scene) this.transition = { from: this.scene, to: scene, color: fade.color, duration: fade.duration, t: 0 };
    else this.transition = null;
    this.scene = scene;
    scene.view = this;
    scene.didMove?.();
  }

  /** One frame: update the scene (unless a transition holds it), run its actions, draw. */
  frame(now) {
    const tr = this.transition;
    if (tr) {
      tr.t += Math.min(0.1, (now - (this.lastNow ?? now)) / 1000);
      if (tr.t >= tr.duration) this.transition = null;
    }
    this.lastNow = now;
    const s = this.scene;
    if (s && !this.transition) s._update(now / 1000);
    this.onFrame?.();
    this.draw();
  }
  draw() {
    const c = this.ctx, tr = this.transition;
    const shown = tr ? (tr.t < tr.duration / 2 ? tr.from : tr.to) : this.scene;
    c.setTransform(1, 0, 0, 1, 0, 0);
    c.fillStyle = '#000'; c.fillRect(0, 0, this.canvas.width, this.canvas.height);
    if (!shown) return;
    c.save();
    c.fillStyle = shown.backgroundColor.css; c.fillRect(0, 0, this.canvas.width, this.canvas.height);
    // y-up scene space
    c.setTransform(this.scale, 0, 0, -this.scale, this.ox, this.oy + 720 * this.scale);
    shown.render(c);
    c.restore();
    if (tr) {
      const half = tr.duration / 2, k = tr.t < half ? tr.t / half : 1 - (tr.t - half) / half;
      c.setTransform(1, 0, 0, 1, 0, 0);
      c.fillStyle = tr.color.withAlpha(Math.max(0, Math.min(1, k))).css;
      c.fillRect(0, 0, this.canvas.width, this.canvas.height);
    }
  }
}
