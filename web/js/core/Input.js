// Port of Sources/Core/Input.swift: one frame of player intent, device-agnostic.
export class InputState {
  constructor() {
    this.moveX = 0; this.moveY = 0;
    this.jumpHeld = false; this.rollHeld = false; this.whipHeld = false; this.pauseHeld = false;
    this.jumpPressed = false; this.rollPressed = false; this.whipPressed = false; this.pausePressed = false;
    this.altJumpHeld = false; this.altRollHeld = false; this.altJumpPressed = false; this.altRollPressed = false;
  }
  copy() { return Object.assign(new InputState(), this); }
  eq(o) { for (const k of Object.keys(this)) if (this[k] !== o[k]) return false; return true; }

  /** Combine two devices: the stronger axis wins, buttons OR together. */
  static merged(a, b) {
    const m = new InputState();
    m.moveX = Math.abs(a.moveX) >= Math.abs(b.moveX) ? a.moveX : b.moveX;
    m.moveY = Math.abs(a.moveY) >= Math.abs(b.moveY) ? a.moveY : b.moveY;
    m.jumpHeld = a.jumpHeld || b.jumpHeld; m.rollHeld = a.rollHeld || b.rollHeld;
    m.whipHeld = a.whipHeld || b.whipHeld; m.pauseHeld = a.pauseHeld || b.pauseHeld;
    m.altJumpHeld = a.altJumpHeld || b.altJumpHeld; m.altRollHeld = a.altRollHeld || b.altRollHeld;
    return m;
  }

  /** Fill the *Pressed flags from held-state transitions. */
  withEdges(p) {
    const s = this.copy();
    s.jumpPressed = this.jumpHeld && !p.jumpHeld; s.rollPressed = this.rollHeld && !p.rollHeld;
    s.whipPressed = this.whipHeld && !p.whipHeld; s.pausePressed = this.pauseHeld && !p.pauseHeld;
    s.altJumpPressed = this.altJumpHeld && !p.altJumpHeld; s.altRollPressed = this.altRollHeld && !p.altRollHeld;
    return s;
  }
}
