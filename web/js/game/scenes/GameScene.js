// Ported from GameScene in Sources/Game/GameView.swift: base class for every scene, logical 1280×720, fed input once per frame.
import { Scene } from '../engine/nodes.js';

export class GameScene extends Scene {
  constructor(router) {
    super(1280, 720);
    this.router = router;
    this.lastTime = null;
    /** Where the mouse last moved to / clicked (a tap on a touch screen counts as a click), in scene coordinates. Cleared after each tick. */
    this.pointer = null; this.click = null;
    /** Mouse buttons held down, and where the mouse was last seen while dragging (kept between frames). */
    this.leftHeld = false; this.rightHeld = false; this.lastPointer = null;
    /** Clicks (and taps) not yet seen by tick: one is handed over per frame, so quick presses between frames aren't lost. */
    this.queuedClicks = [];
  }
  queueClick(p) { if (this.queuedClicks.length < 8) this.queuedClicks.push(p); }
  _update(currentTime) {
    const dt = this.lastTime != null ? currentTime - this.lastTime : 1 / 60;
    this.lastTime = currentTime;
    const input = this.router.input.poll();
    const c = this.router.debugClick?.() ?? this.queuedClicks.shift(); if (c) { this.pointer = c; this.click = c; }
    this.tick(input, Math.min(Math.max(dt, 0), 0.25));
    this.pointer = null; this.click = null;
    // SpriteKit evaluates actions after update(_:)
    this._advance(Math.min(Math.max(dt, 0), 0.25));
    this.router.frameRendered();
  }
  /** "Press Enter or A" screens: Enter, Space, controller Ⓐ, the A key, or a click (tap) anywhere. */
  anyConfirm(input) {
    const i = this.router.input;
    return i.confirmPressed || i.letterAPressed || input.jumpPressed || this.click != null;
  }
  /** Override in subclasses. */
  tick(input, dt) {}
}
