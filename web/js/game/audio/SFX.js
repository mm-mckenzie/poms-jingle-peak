// Ported from Sources/Game/Audio/SFX.swift: every sound effect, rendered from the synthesizer.
import { Synth } from './Synth.js';

export const SFXIds = ['jump', 'doubleJump', 'land', 'roll', 'whip', 'bounce', 'hurt', 'die', 'peppermint', 'ornament', 'powerGet', 'powerLose',
  'checkpoint', 'smash', 'jingle', 'bossHit', 'bossDefeat', 'menuMove', 'menuSelect', 'shatter', 'pop', 'bell'];

export function renderSFX(id) {
  const sr = Synth.sr, buf = s => new Float32Array(Math.trunc(s * sr)), at = s => Math.trunc(s * sr), hz = Synth.midiHz;
  const { tone, bell, shaker, noiseBurst } = Synth;
  let b;
  switch (id) {
  case 'jump': b = buf(0.25); tone(b, 0, { dur: 0.12, f0: 380, f1: 760, wave: 'square', amp: 0.45 }); break;
  case 'doubleJump': b = buf(0.4); tone(b, 0, { dur: 0.14, f0: 600, f1: 1300, wave: 'triangle', amp: 0.35 }); noiseBurst(b, 0, { dur: 0.25, amp: 0.25, lowpass: 0.6 }); break;
  case 'land': b = buf(0.15); noiseBurst(b, 0, { dur: 0.1, amp: 1.6, lowpass: 0.08 }); break;
  case 'roll': b = buf(0.35); noiseBurst(b, 0, { dur: 0.3, amp: 0.35, lowpass: 0.15 }); tone(b, 0, { dur: 0.25, f0: 140, f1: 90, wave: 'triangle', amp: 0.3 }); break;
  case 'whip': b = buf(0.2); noiseBurst(b, 0, { dur: 0.14, amp: 0.4, lowpass: 0.7 }); tone(b, 0, { dur: 0.08, f0: 900, f1: 1800, wave: 'sine', amp: 0.15 }); break;
  case 'bounce': b = buf(0.3); tone(b, 0, { dur: 0.18, f0: 260, f1: 880, wave: 'sine', amp: 0.5 }); break;
  case 'hurt': b = buf(0.4); tone(b, 0, { dur: 0.25, f0: 520, f1: 180, wave: 'square', amp: 0.28 }); noiseBurst(b, 0, { dur: 0.15, amp: 0.3, lowpass: 0.3 }); break;
  case 'die': b = buf(1.0); [72, 67, 64, 60].forEach((m, i) => tone(b, at(i * 0.14), { dur: 0.12, f0: hz(m), wave: 'triangle', amp: 0.35 })); break;
  case 'peppermint': b = buf(0.3); bell(b, 0, { freq: hz(88), amp: 0.25, decay: 0.25 }); bell(b, at(0.05), { freq: hz(93), amp: 0.25, decay: 0.3 }); break;
  case 'ornament': b = buf(1.4); [84, 88, 91, 96].forEach((m, i) => bell(b, at(i * 0.09), { freq: hz(m), amp: 0.3, decay: 0.7 })); break;
  case 'powerGet': b = buf(1.0); [72, 76, 79, 84, 88].forEach((m, i) => tone(b, at(i * 0.06), { dur: 0.08, f0: hz(m), wave: 'square', amp: 0.2 })); shaker(b, 0, { amp: 0.3, len: 0.5 }); break;
  case 'powerLose': b = buf(0.5); noiseBurst(b, 0, { dur: 0.35, amp: 0.4, lowpass: 0.5 }); tone(b, 0, { dur: 0.3, f0: 700, f1: 300, wave: 'sine', amp: 0.2 }); break;
  case 'checkpoint': b = buf(1.2); bell(b, 0, { freq: hz(79), amp: 0.35, decay: 0.6 }); bell(b, at(0.12), { freq: hz(84), amp: 0.35, decay: 0.8 }); break;
  case 'smash': b = buf(0.5); noiseBurst(b, 0, { dur: 0.35, amp: 0.6, lowpass: 0.5 }); for (let i = 0; i < 5; i++) bell(b, at(i * 0.03), { freq: 2000 + i * 430, amp: 0.08, decay: 0.15 }); break;
  case 'shatter': b = buf(0.35); for (let i = 0; i < 4; i++) bell(b, at(i * 0.025), { freq: 2600 + i * 520, amp: 0.1, decay: 0.12 }); break;
  case 'pop': b = buf(0.5); noiseBurst(b, 0, { dur: 0.18, amp: 0.8, lowpass: 0.3 }); tone(b, 0, { dur: 0.2, f0: 220, f1: 900, wave: 'triangle', amp: 0.4 });
    for (let i = 0; i < 4; i++) bell(b, at(i * 0.05), { freq: 1500 + i * 380, amp: 0.07, decay: 0.2 }); break;
  case 'bell': b = buf(1.8); [67, 72, 67].forEach((m, i) => bell(b, at(i * 0.18), { freq: hz(m), amp: 0.35, decay: 0.9 })); break;
  case 'jingle': b = buf(0.6); for (let i = 0; i < 5; i++) shaker(b, at(i * 0.09), { amp: 0.35 }); break;
  case 'bossHit': b = buf(0.9); tone(b, 0, { dur: 0.2, f0: 160, f1: 60, wave: 'sine', amp: 0.5 }); bell(b, 0, { freq: hz(76), amp: 0.3, decay: 0.6 }); break;
  case 'bossDefeat': b = buf(2.2); [60, 64, 67, 72, 76, 79, 84].forEach((m, i) => bell(b, at(i * 0.12), { freq: hz(m + 12), amp: 0.3, decay: 1.0 })); shaker(b, 0, { amp: 0.2, len: 1.2 }); break;
  case 'menuMove': b = buf(0.1); tone(b, 0, { dur: 0.03, f0: 1200, wave: 'sine', amp: 0.2 }); break;
  case 'menuSelect': b = buf(0.6); bell(b, 0, { freq: hz(84), amp: 0.3, decay: 0.4 }); bell(b, at(0.07), { freq: hz(91), amp: 0.3, decay: 0.5 }); break;
  default: return null;
  }
  return Synth.clamp(b);
}
