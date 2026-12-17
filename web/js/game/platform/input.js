// Ported from Sources/Game/InputManager.swift: keyboard + game controller (+ the browser's touch controls) → InputState.
import { InputState } from '../../core/Input.js';

const K = {
  left: ['ArrowLeft', 'KeyA'], right: ['ArrowRight', 'KeyD'], up: ['ArrowUp', 'KeyW'], down: ['ArrowDown', 'KeyS'],
  jump: ['Space', 'KeyZ'], roll: ['KeyX', 'ShiftLeft', 'ShiftRight'], whip: ['KeyC'], pause: ['Escape', 'KeyP'], confirm: ['Enter', 'NumpadEnter'],
};
const GAME_KEYS = new Set(Object.values(K).flat());

export class InputManager {
  constructor() {
    this.keys = new Set(); this.tapped = new Set(); this.previous = new InputState();
    this.typed = []; this.undoTapped = false; this.forced = null;
    this.onControllerDisconnected = null; this.onFocusLost = null;
    this.confirmPressed = false; this.backPressed = false; this.letterAPressed = false;
    this.confirmHeld = false; this.confirmPadHeld = false; this.confirmPrev = false; this.backPrev = false; this.letterAPrev = false;
    this.hasController = false;
    /** The touch controls' state (set by TouchControls). */
    this.touch = new InputState();
    /** Touch buttons ('jump', 'roll', 'whip') touched since the last poll: quick taps between frames aren't lost. */
    this.touchTaps = new Set();
    /** Last way the player used: 'keys', 'pad' or 'touch' (the touch buttons hide for the other two). */
    this.lastDevice = 'keys';
    this.onDeviceChange = null;
    this.typingTarget = null;   // an <input> taking text: keys go to it, not the game
    addEventListener('keydown', e => {
      if (this.typingTarget) return;
      if ((e.metaKey || e.ctrlKey) && e.code === 'KeyZ') { this.undoTapped = true; e.preventDefault(); return; }
      if (e.metaKey || e.ctrlKey || e.altKey) return;
      if (!e.repeat) this.tapped.add(e.code);
      if (e.key === 'Backspace') this.typed.push('\b');
      else if (e.key.length === 1) this.typed.push(e.key);
      if (this.typed.length > 64) this.typed.splice(0, this.typed.length - 64);
      this.keys.add(e.code);
      this.setDevice('keys');
      if (GAME_KEYS.has(e.code) || e.key === 'Backspace' || e.key === ' ') e.preventDefault();
    });
    addEventListener('keyup', e => { this.keys.delete(e.code); });
    // Switching away: releases never arrive, so forget held keys (and pause the level).
    const lost = () => { this.keys.clear(); this.tapped.clear(); this.touchTaps.clear(); this.onFocusLost?.(); };
    addEventListener('blur', lost);
    document.addEventListener('visibilitychange', () => { if (document.hidden) lost(); });
    addEventListener('gamepaddisconnected', () => this.onControllerDisconnected?.());
  }
  tapTouch(button) { this.touchTaps.add(button); }
  takeUndo() { const u = this.undoTapped; this.undoTapped = false; return u; }
  takeTyped() { const t = this.typed; this.typed = []; return t; }
  setDevice(d) { if (this.lastDevice !== d) { this.lastDevice = d; this.onDeviceChange?.(d); } }

  /** The connected controller with the standard button layout, if any. */
  static gamepad() {
    const pads = navigator.getGamepads?.() ?? [];
    for (const p of pads) if (p && p.connected && p.mapping === 'standard') return p;
    for (const p of pads) if (p && p.connected) return p;
    return null;
  }

  /** Call once per rendered frame. */
  poll() {
    const keys = new Set([...this.keys, ...this.tapped]); this.tapped.clear();
    const has = list => list.some(k => keys.has(k));
    const kb = new InputState();
    const l = has(K.left), r = has(K.right), u = has(K.up), dn = has(K.down);
    kb.moveX = (r ? 1 : 0) - (l ? 1 : 0);
    kb.moveY = (u ? 1 : 0) - (dn ? 1 : 0);
    kb.jumpHeld = has(K.jump);
    kb.rollHeld = has(K.roll);
    kb.whipHeld = has(K.whip);
    kb.altJumpHeld = u;                      // W / Up also jump
    kb.altRollHeld = dn;                     // S / Down also roll
    kb.pauseHeld = has(K.pause);
    this.confirmHeld = has(K.confirm);

    const pad = new InputState();
    const gp = InputManager.gamepad();
    this.hasController = gp != null;
    let padB = false;
    if (gp) {
      const btn = i => !!gp.buttons[i]?.pressed;
      const sx = gp.axes[0] ?? 0, sy = -(gp.axes[1] ?? 0);
      const dx = (btn(15) ? 1 : 0) - (btn(14) ? 1 : 0), dy = (btn(12) ? 1 : 0) - (btn(13) ? 1 : 0);
      pad.moveX = Math.abs(dx) > Math.abs(sx) ? dx : (Math.abs(sx) > 0.25 ? sx : 0);
      pad.moveY = Math.abs(dy) > Math.abs(sy) ? dy : (Math.abs(sy) > 0.35 ? sy : 0);
      pad.jumpHeld = btn(0);
      pad.rollHeld = btn(2) || btn(5);
      pad.whipHeld = btn(1) || btn(4);
      pad.pauseHeld = btn(9);
      this.confirmPadHeld = btn(0);
      padB = btn(1);
      if (pad.moveX || pad.moveY || gp.buttons.some(b => b.pressed)) this.setDevice('pad');
    } else this.confirmPadHeld = false;

    // A touch button touched since the last frame counts as held for this one, even if the finger is already off.
    const touch = this.touch.copy();
    for (const b of this.touchTaps) touch[`${b}Held`] = true;
    this.touchTaps.clear();
    let now = InputState.merged(InputState.merged(kb, pad), touch);
    if (this.forced) now = InputState.merged(now, this.forced);
    const out = now.withEdges(this.previous);
    this.previous = now;
    const c = this.confirmHeld || this.confirmPadHeld;
    this.confirmPressed = c && !this.confirmPrev; this.confirmPrev = c;
    const la = keys.has('KeyA');
    this.letterAPressed = la && !this.letterAPrev; this.letterAPrev = la;
    const b = keys.has('Escape') || padB;
    this.backPressed = b && !this.backPrev; this.backPrev = b;
    return out;
  }
}
