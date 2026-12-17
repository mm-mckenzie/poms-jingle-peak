// Ported from Sources/Game/Audio/Synth.swift: a tiny offline synthesizer that renders mono Float32 samples.
// Pure (no Web Audio), so it runs in the audio worker and in Node tests alike.
export const Synth = {
  sr: 44100,
  midiHz: m => 440 * Math.pow(2, (m - 69) / 12),
  osc(w, phase) {
    const p = phase - Math.floor(phase);
    switch (w) {
    case 'sine': return Math.sin(2 * Math.PI * p);
    case 'square': return p < 0.5 ? 0.6 : -0.6;
    case 'triangle': return 4 * Math.abs(p - 0.5) - 1;
    case 'saw': return 2 * p - 1;
    default: return Math.random() * 2 - 1;
    }
  },
  /** Attack/decay envelope over `len` seconds with exponential tail. */
  env(t, attack, len, release) {
    if (t < 0) return 0;
    if (t < attack) return t / attack;
    if (t < len) return 1 - 0.3 * (t - attack) / Math.max(len - attack, 0.0001);
    const r = t - len;
    return r > release ? 0 : 0.7 * Math.exp(-5 * r / release);
  },
  /** Adds a tone into `buf` starting at sample `start`. freq sweeps from f0 to f1. */
  tone(buf, start, { dur, f0, f1 = null, wave, amp, attack = 0.005, release = 0.08 }) {
    const sr = Synth.sr, total = Math.trunc((dur + release) * sr), fEnd = f1 ?? f0;
    let phase = 0;
    for (let i = 0; i < total; i++) {
      const idx = start + i;
      if (idx < 0 || idx >= buf.length) continue;
      const t = i / sr, k = Math.min(1, t / dur);
      phase += f0 * Math.pow(fEnd / f0, k) / sr;
      buf[idx] += Synth.osc(wave, phase) * amp * Synth.env(t, attack, dur, release);
    }
  },
  /** Bell: a few inharmonic sine partials with a long exponential decay. */
  bell(buf, start, { freq, amp, decay = 1.2 }) {
    const sr = Synth.sr, total = Math.trunc(decay * 1.6 * sr);
    const P = [[1, 1], [2.76, 0.45], [5.4, 0.25], [8.93, 0.1]];
    for (let i = 0; i < total; i++) {
      const idx = start + i;
      if (idx < 0 || idx >= buf.length) continue;
      const t = i / sr;
      let v = 0;
      for (const [m, a] of P) v += Math.sin(2 * Math.PI * freq * m * t) * a * Math.exp(-t * (3 + m) / decay);
      buf[idx] += v * amp * Math.min(1, t / 0.002);
    }
  },
  /** Sleigh-bell shake: bright filtered noise burst. */
  shaker(buf, start, { amp, len = 0.07 }) {
    const sr = Synth.sr, total = Math.trunc(len * sr);
    let prev = 0;
    for (let i = 0; i < total; i++) {
      const idx = start + i;
      if (idx < 0 || idx >= buf.length) continue;
      const t = i / sr, n = Math.random() * 2 - 1, hp = n - prev; prev = n;
      const shimmer = Math.sin(2 * Math.PI * 6200 * t) * 0.3 + Math.sin(2 * Math.PI * 8100 * t) * 0.2;
      buf[idx] += (hp * 0.6 + shimmer) * amp * Math.exp(-t / (len * 0.35)) * Math.min(1, t / 0.002);
    }
  },
  noiseBurst(buf, start, { dur, amp, lowpass = 0.2 }) {
    const sr = Synth.sr, total = Math.trunc(dur * sr);
    let y = 0;
    for (let i = 0; i < total; i++) {
      const idx = start + i;
      if (idx < 0 || idx >= buf.length) continue;
      const t = i / sr;
      y += lowpass * (Math.random() * 2 - 1 - y);
      buf[idx] += y * amp * Math.exp(-3 * t / dur) * Math.min(1, t / 0.003);
    }
  },
  /** Clamped to -1…1, like Synth.pcm. */
  clamp(buf) { for (let i = 0; i < buf.length; i++) buf[i] = Math.max(-1, Math.min(1, buf[i])); return buf; },
};
