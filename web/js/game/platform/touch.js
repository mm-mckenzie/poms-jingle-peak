// The browser's touch controls (the Mac game has none): a floating stick on the left, Jump / Roll / Whip on the right,
// taps as clicks everywhere else, two fingers to move the maker's view, and "turn your phone sideways".
// They show only on touch screens, hide the moment a key or controller is used, and come back on the next touch.
import { InputState } from '../../core/Input.js';
import { Pom } from '../../core/Player.js';
import { Vec2 } from '../../core/Math.js';
import { Scene } from '../engine/nodes.js';
import { PomNode } from '../art/PomArt.js';
import { Scenes } from '../scenes/registry.js';

const STICK_ZONE = 0.4;        // the left 40% of the screen
const TAP_SLOP = 10;           // CSS px a finger may wander and still be a tap
const PRESS_WAIT = 90;         // ms before a still finger counts as a press (a second finger in time means "move the view")

const css = (el, s) => Object.assign(el.style, s);
function circle(label, z = 6) {
  const d = document.createElement('div');
  css(d, { position: 'fixed', borderRadius: '50%', display: 'none', alignItems: 'center', justifyContent: 'center', pointerEvents: 'none',
    font: '900 15px "Avenir Next", Avenir, Nunito, system-ui, sans-serif', color: 'rgba(255,255,255,0.95)', zIndex: String(z),
    background: 'rgba(20,24,60,0.35)', border: '3px solid rgba(255,255,255,0.6)', boxSizing: 'border-box', userSelect: 'none', webkitUserSelect: 'none' });
  d.textContent = label;
  document.body.appendChild(d);
  return d;
}

export class TouchControls {
  constructor(router, view) {
    this.router = router; this.view = view; this.input = router.input;
    this.state = new InputState();
    this.input.touch = this.state;
    this.stick = null;              // { id, ox, oy, x, y }
    this.held = new Map();          // pointer id → 'jump' | 'roll' | 'whip'
    this.pending = new Map();       // pointer id → a finger that may become a press, a tap, or half of a two-finger drag
    this.pressing = null;           // the pointer acting as the mouse's left button
    this.pan = null;                // { ids: [a, b], last: {x, y} }
    this.paused = false;
    this.buttons = { jump: circle('Jump'), roll: circle('Roll'), whip: circle('Whip') };
    this.base = circle('', 5); this.knob = circle('', 6);
    css(this.base, { background: 'rgba(20,24,60,0.25)', border: '3px dashed rgba(255,255,255,0.55)' });
    css(this.knob, { background: 'rgba(255,255,255,0.45)', border: '3px solid rgba(255,255,255,0.8)' });
    this.makeTurnHint();
    if (matchMedia?.('(pointer: coarse)').matches && !matchMedia('(pointer: fine)').matches) this.becomeTouch();
    this.input.onDeviceChange = () => this.refresh();
    const c = view.canvas;
    c.addEventListener('pointerdown', e => { if (e.pointerType === 'touch') this.down(e); }, { passive: false });
    c.addEventListener('pointermove', e => { if (e.pointerType === 'touch') this.move(e); }, { passive: false });
    for (const ev of ['pointerup', 'pointercancel']) c.addEventListener(ev, e => { if (e.pointerType === 'touch') this.up(e); });
    // Long presses and double taps shouldn't select, zoom or open menus.
    c.addEventListener('touchstart', e => e.preventDefault(), { passive: false });
    c.addEventListener('contextmenu', e => e.preventDefault());
    addEventListener('resize', () => { this.layout(); this.refresh(); });
    this.layout(); this.refresh();
  }

  becomeTouch() { globalThis.__pomTouch = true; this.input.setDevice('touch'); }
  get scene() { return this.view.scene; }
  /** Pom is being played: the stick and the buttons are wanted. */
  get playing() { const s = this.scene; return s instanceof Scenes.Level && !this.paused && !s.isPausedGame; }
  sceneChanged() { this.paused = false; this.releaseAll(); this.refresh(); }
  setPaused(on) { this.paused = on; if (on) this.releaseAll(); this.refresh(); }

  // ── layout ──
  get unit() { return Math.max(0.8, Math.min(1.6, Math.min(innerWidth, innerHeight) / 390)); }
  layout() {
    const u = this.unit;
    this.spots = {
      jump: { r: 46 * u, right: 22 * u, bottom: 22 * u },
      roll: { r: 34 * u, right: 128 * u, bottom: 16 * u },
      whip: { r: 34 * u, right: 34 * u, bottom: 128 * u },
    };
    for (const [k, s] of Object.entries(this.spots)) {
      s.cx = innerWidth - s.right - s.r; s.cy = innerHeight - s.bottom - s.r;
      css(this.buttons[k], { width: `${2 * s.r}px`, height: `${2 * s.r}px`, left: `${s.cx - s.r}px`, top: `${s.cy - s.r}px`, fontSize: `${Math.round(15 * u)}px` });
    }
    this.stickR = 56 * u;          // a drag of about one thumb-width gives full speed
  }
  refresh() {
    const show = this.input.lastDevice === 'touch' && this.playing;
    for (const b of Object.values(this.buttons)) b.style.display = show ? 'flex' : 'none';
    if (!show) { this.base.style.display = 'none'; this.knob.style.display = 'none'; }
    this.turnCheck();
  }
  buttonAt(x, y) {
    for (const [k, s] of Object.entries(this.spots)) if (Math.hypot(x - s.cx, y - s.cy) < s.r + 12 * this.unit) return k;
    return null;
  }

  // ── fingers ──
  down(e) {
    e.preventDefault();
    this.view.canvas.setPointerCapture?.(e.pointerId);
    const wasTouch = this.input.lastDevice === 'touch';
    this.becomeTouch();
    if (!wasTouch) this.refresh();
    const x = e.clientX, y = e.clientY;
    if (this.playing) {
      const b = this.buttonAt(x, y);
      if (b) { this.held.set(e.pointerId, b); this.press(b, true); this.sync(); return; }
      if (!this.stick && x < innerWidth * STICK_ZONE) {
        this.stick = { id: e.pointerId, ox: x, oy: y, x, y, t: performance.now() };
        this.drawStick(); this.sync(); return;
      }
    }
    // Everything else is a tap / press, like the mouse.
    this.pending.set(e.pointerId, { x, y, sx: x, sy: y, t: performance.now() });
    if (this.pending.size === 2 && typeof this.scene?.panBy === 'function' && !this.pressing) {
      const [a, b] = [...this.pending.entries()];
      this.pan = { ids: [a[0], b[0]], last: this.mid(a[1], b[1]) };
      for (const id of this.pan.ids) clearTimeout(this.pending.get(id).timer);
      return;
    }
    const p = this.pending.get(e.pointerId);
    p.timer = setTimeout(() => this.commit(e.pointerId), PRESS_WAIT);
  }
  move(e) {
    e.preventDefault();
    const x = e.clientX, y = e.clientY;
    if (this.stick?.id === e.pointerId) { this.stick.x = x; this.stick.y = y; this.drawStick(); this.sync(); return; }
    if (this.held.has(e.pointerId)) {        // sliding from one button to another works
      const b = this.buttonAt(x, y), was = this.held.get(e.pointerId);
      if (b && b !== was) { this.held.set(e.pointerId, b); this.press(b, true); this.sync(); }
      return;
    }
    const p = this.pending.get(e.pointerId);
    if (!p) return;
    p.x = x; p.y = y;
    if (this.pan && this.pan.ids.includes(e.pointerId)) {
      const [a, b] = this.pan.ids.map(id => this.pending.get(id));
      if (!a || !b) return;
      const m = this.mid(a, b), k = 1 / (this.view.scale / this.view.dpr);
      this.scene?.panBy?.((m.x - this.pan.last.x) * k, -(m.y - this.pan.last.y) * k);
      this.pan.last = m;
      return;
    }
    if (this.pressing === e.pointerId) { this.pointerTo(x, y); return; }
    if (!p.committed && Math.hypot(x - p.sx, y - p.sy) > TAP_SLOP) { clearTimeout(p.timer); this.commit(e.pointerId); this.pointerTo(x, y); }
  }
  up(e) {
    const id = e.pointerId;
    if (this.stick?.id === id) { this.stick = null; this.drawStick(); this.sync(); return; }
    if (this.held.has(id)) { this.held.delete(id); this.sync(); return; }
    const p = this.pending.get(id);
    if (!p) return;
    clearTimeout(p.timer);
    if (this.pan?.ids.includes(id)) { this.pending.delete(id); if (![...this.pan.ids].some(i => this.pending.has(i))) this.pan = null; return; }
    if (!p.committed) this.commit(id);       // a quick tap
    if (this.pressing === id) { const s = this.scene; if (s) s.leftHeld = false; this.pressing = null; }
    this.pending.delete(id);
  }
  /** The finger becomes the mouse's left button, pressed where it first landed. */
  commit(id) {
    const p = this.pending.get(id), s = this.scene;
    if (!p || p.committed || !s) return;
    if (this.pan?.ids.includes(id)) return;
    p.committed = true;
    const at = this.view.toScene(p.sx, p.sy);
    if (this.pressing == null) { this.pressing = id; s.leftHeld = true; }
    s.pointer = at; s.lastPointer = at;
    s.queueClick?.(at);
  }
  pointerTo(x, y) { const s = this.scene; if (!s) return; const at = this.view.toScene(x, y); s.pointer = at; s.lastPointer = at; }
  mid(a, b) { return { x: (a.x + b.x) / 2, y: (a.y + b.y) / 2 }; }

  press(b, on) { if (on) { this.input.tapTouch?.(b); navigator.vibrate?.(0); } }
  sync() {
    const t = this.state, held = new Set(this.held.values());
    t.jumpHeld = held.has('jump'); t.rollHeld = held.has('roll'); t.whipHeld = held.has('whip');
    t.moveX = 0; t.moveY = 0;
    if (this.stick) {
      const R = this.stickR, dx = (this.stick.x - this.stick.ox) / R, dy = -(this.stick.y - this.stick.oy) / R;
      const len = Math.hypot(dx, dy), k = len > 1 ? 1 / len : 1;
      const sx = dx * k, sy = dy * k;
      // Like the Mac controller's stick: a small dead zone across, a larger one up and down.
      t.moveX = Math.abs(sx) > 0.2 ? Math.max(-1, Math.min(1, (sx - Math.sign(sx) * 0.2) / 0.6)) : 0;
      t.moveY = Math.abs(sy) > 0.35 ? sy : 0;
    }
  }
  releaseAll() {
    this.held.clear(); this.stick = null; this.drawStick();
    for (const p of this.pending.values()) clearTimeout(p.timer);
    this.pending.clear(); this.pan = null;
    if (this.pressing != null && this.scene) this.scene.leftHeld = false;
    this.pressing = null;
    this.sync();
  }
  drawStick() {
    const st = this.stick, show = !!st && this.input.lastDevice === 'touch';
    this.base.style.display = show ? 'block' : 'none'; this.knob.style.display = show ? 'block' : 'none';
    if (!show) return;
    const R = this.stickR, kr = R * 0.45;
    let dx = st.x - st.ox, dy = st.y - st.oy; const len = Math.hypot(dx, dy);
    if (len > R) { dx *= R / len; dy *= R / len; }
    css(this.base, { width: `${2 * R}px`, height: `${2 * R}px`, left: `${st.ox - R}px`, top: `${st.oy - R}px` });
    css(this.knob, { width: `${2 * kr}px`, height: `${2 * kr}px`, left: `${st.ox + dx - kr}px`, top: `${st.oy + dy - kr}px` });
  }

  // ── a phone held upright ──
  makeTurnHint() {
    const d = document.createElement('div');
    css(d, { position: 'fixed', inset: '0', display: 'none', flexDirection: 'column', alignItems: 'center', justifyContent: 'center', gap: '18px',
      background: '#1E2452', color: '#FFF4E6', zIndex: '30', font: '900 24px "Avenir Next", Avenir, Nunito, system-ui, sans-serif', textAlign: 'center', padding: '24px' });
    const c = document.createElement('canvas'); c.width = 240; c.height = 280; css(c, { width: '120px', height: '140px' });
    const t = document.createElement('div'); t.textContent = 'Turn your phone sideways to play';
    const g = document.createElement('div'); g.textContent = '⟲'; css(g, { fontSize: '44px', color: '#F2C14E' });
    d.append(c, t, g); document.body.appendChild(d);
    this.hint = d; this.hintCanvas = c; this.hintDrawn = false;
  }
  turnCheck() {
    const phone = globalThis.__pomTouch === true && Math.min(innerWidth, innerHeight) < 600;
    const upright = phone && innerHeight > innerWidth;
    if (upright && !this.hintDrawn) this.drawHintPom();
    this.hint.style.display = upright ? 'flex' : 'none';
    if (upright) { const s = this.scene; if (s instanceof Scenes.Level && s.completeTimer == null && s.victoryT == null) s.setPaused?.(true); }
  }
  drawHintPom() {
    try {
      const sc = new Scene(240, 280), p = new PomNode(), st = new Pom(Vec2.zero);
      st.body.onGround = true; p.sync(st, [], 0); p.setScale(1.6); p.position = { x: 120, y: 20 }; sc.addChild(p);
      const ctx = this.hintCanvas.getContext('2d');
      ctx.setTransform(1, 0, 0, -1, 0, 280); sc.render(ctx);
      this.hintDrawn = true;
    } catch { /* the words are enough */ }
  }
}

export function attach(router, view) { router.touch = new TouchControls(router, view); }
