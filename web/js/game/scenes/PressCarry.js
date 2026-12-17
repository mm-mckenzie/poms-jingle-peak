// The Mac draws at most 120 frames a second, so every frame runs at least one 1/120 s game step and no press is lost.
// A browser on a faster screen (144, 240 Hz) has refreshes that run no step: a press that lands on one is kept
// here and handed to the next refresh that does step, so the rules see it exactly once.
import { Tuning } from '../../core/Tuning.js';

const PRESSES = ['jumpPressed', 'rollPressed', 'whipPressed', 'altJumpPressed', 'altRollPressed'];

export class PressCarry {
  constructor() { this.pending = new Set(); }
  /** The input to give LevelSession.step(input, dt) when its accumulator holds `accumulator`. */
  feed(input, dt, accumulator) {
    const steps = accumulator + Math.min(Math.max(dt, 0), Tuning.maxFrameAccum) >= Tuning.step - 1e-12;
    if (!steps) { for (const k of PRESSES) if (input[k]) this.pending.add(k); return input; }
    if (!this.pending.size) return input;
    const out = input.copy();
    for (const k of this.pending) out[k] = true;
    this.pending.clear();
    return out;
  }
  clear() { this.pending.clear(); }
}
