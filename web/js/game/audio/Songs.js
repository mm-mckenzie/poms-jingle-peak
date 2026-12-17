// Ported from Sources/Game/Audio/Songs.swift: original festive loops. Melodies are generated from each song's chord
// progression with a fixed seed and fixed rhythm cells, so the notes are the same as the Mac game's.
import { Synth } from './Synth.js';
import { hash2 } from '../art/Palette.js';

export const specs = {
  title: { key: 60, chords: [[0, false], [7, false], [9, true], [5, false], [0, false], [5, false], [7, false], [0, false]], bpm: 116, seed: 11, sleigh: true, drums: false, density: 1 },
  map: { key: 65, chords: [[0, false], [2, true], [5, false], [7, false], [0, false], [9, true], [5, false], [7, false]], bpm: 108, seed: 23, sleigh: true, drums: false, density: 0 },
  village: { key: 60, chords: [[0, false], [9, true], [5, false], [7, false], [0, false], [4, true], [5, false], [7, false]], bpm: 132, seed: 37, sleigh: true, drums: true, density: 2 },
  caverns: { key: 57, chords: [[0, true], [8, false], [3, false], [10, false], [0, true], [5, true], [8, false], [7, false]], bpm: 96, seed: 41, sleigh: false, drums: false, density: 0 },
  ridge: { key: 62, chords: [[0, false], [9, true], [7, false], [9, false], [0, false], [4, true], [7, false], [9, false]], bpm: 140, seed: 53, sleigh: true, drums: true, density: 2 },
  woods: { key: 67, chords: [[0, false], [5, false], [9, true], [7, false], [0, false], [2, true], [5, false], [7, false]], bpm: 120, seed: 89, sleigh: true, drums: true, density: 1 },
  toyworks: { key: 62, chords: [[0, true], [5, true], [10, false], [3, false], [8, false], [5, true], [7, false], [0, true]], bpm: 126, seed: 97, sleigh: false, drums: true, density: 2 },
  summit: { key: 64, chords: [[0, false], [7, false], [9, true], [4, true], [5, false], [0, false], [5, false], [7, false]], bpm: 148, seed: 103, sleigh: true, drums: true, density: 2 },
  boss: { key: 64, chords: [[0, true], [8, false], [10, false], [7, false], [0, true], [8, false], [5, true], [7, false]], bpm: 152, seed: 67, sleigh: true, drums: true, density: 2 },
  boughs: { key: 65, chords: [[0, false], [5, false], [2, true], [7, false], [0, false], [9, true], [2, true], [7, false]], bpm: 124, seed: 211, sleigh: true, drums: true, density: 1 },
  candles: { key: 62, chords: [[0, true], [3, false], [10, false], [5, false], [0, true], [8, false], [3, false], [7, false]], bpm: 112, seed: 223, sleigh: true, drums: false, density: 2 },
  hollow: { key: 55, chords: [[0, true], [5, true], [8, false], [3, false], [0, true], [10, false], [8, false], [7, false]], bpm: 100, seed: 227, sleigh: false, drums: true, density: 1 },
  lights: { key: 69, chords: [[0, false], [4, true], [5, false], [7, false], [9, true], [5, false], [2, true], [7, false]], bpm: 138, seed: 229, sleigh: true, drums: true, density: 2 },
  frost: { key: 64, chords: [[0, true], [10, false], [8, false], [10, false], [0, true], [3, false], [5, true], [7, false]], bpm: 132, seed: 233, sleigh: true, drums: true, density: 1 },
  crown: { key: 67, chords: [[0, false], [9, true], [5, false], [2, true], [4, true], [9, true], [5, false], [7, false]], bpm: 150, seed: 239, sleigh: true, drums: true, density: 2 },
  crooked: { key: 61, chords: [[0, true], [1, false], [8, false], [7, false], [0, true], [5, true], [1, false], [7, false]], bpm: 144, seed: 241, sleigh: false, drums: true, density: 2 },
  frozenSea: { key: 62, chords: [[0, false], [7, false], [5, false], [7, false], [9, true], [5, false], [2, true], [7, false]], bpm: 112, seed: 307, sleigh: true, drums: false, density: 1 },
  tundra: { key: 57, chords: [[0, true], [7, true], [8, false], [10, false], [0, true], [5, true], [3, false], [7, false]], bpm: 134, seed: 311, sleigh: false, drums: true, density: 2 },
  aurora: { key: 66, chords: [[0, false], [4, true], [9, true], [5, false], [0, false], [2, true], [7, false], [5, false]], bpm: 104, seed: 313, sleigh: true, drums: false, density: 0 },
  flight: { key: 65, chords: [[0, false], [7, false], [9, true], [5, false], [0, false], [7, false], [5, false], [7, false]], bpm: 156, seed: 317, sleigh: true, drums: true, density: 2 },
  gates: { key: 60, chords: [[0, true], [8, false], [3, false], [7, false], [0, true], [10, false], [8, false], [7, false]], bpm: 128, seed: 331, sleigh: false, drums: true, density: 2 },
  wrapping: { key: 67, chords: [[0, false], [9, true], [2, true], [7, false], [0, false], [5, false], [2, true], [7, false]], bpm: 136, seed: 337, sleigh: true, drums: true, density: 2 },
  hangar: { key: 63, chords: [[0, false], [5, false], [8, false], [10, false], [0, false], [3, true], [5, false], [10, false]], bpm: 144, seed: 347, sleigh: true, drums: true, density: 2 },
  santa: { key: 59, chords: [[0, true], [5, true], [10, false], [3, false], [8, false], [1, false], [7, false], [7, false]], bpm: 154, seed: 349, sleigh: true, drums: true, density: 2 },
  ending: { key: 60, chords: [[0, false], [5, false], [7, false], [0, false], [9, true], [5, false], [7, false], [0, false]], bpm: 100, seed: 79, sleigh: true, drums: false, density: 1 },
};

/** Rhythm cells (beat offsets, durations) for one 4-beat bar. */
const cells = [
  [[0, 1], [1, 0.5], [1.5, 0.5], [2, 1.5], [3.5, 0.5]],
  [[0, 0.5], [0.5, 0.5], [1, 1], [2, 0.5], [2.5, 0.5], [3, 1]],
  [[0, 1.5], [1.5, 0.5], [2, 2]],
  [[0, 0.75], [0.75, 0.75], [1.5, 0.5], [2, 0.5], [2.5, 0.5], [3, 0.5], [3.5, 0.5]],
  [[0, 2], [2, 1], [3, 1]],
];
const rand = (seed, a, b) => hash2(seed * 7 + a, b, seed);
const scale = (key, minor) => { const steps = minor ? [0, 2, 3, 5, 7, 8, 10] : [0, 2, 4, 5, 7, 9, 11]; return [0, 1, 2].flatMap(o => steps.map(s => key + s + 12 * o)); };
const N = (beat, midi, len) => ({ beat, midi, len });

export function build(s) {
  const bars = s.chords.length * 2;  // phrase A then a varied repeat
  const lead = [], bass = [], bells = [];
  let last = s.key + 12 + 4;
  for (let bar = 0; bar < bars; bar++) {
    const [root, minor] = s.chords[bar % s.chords.length];
    const triad = [0, minor ? 3 : 4, 7].map(x => s.key + root + x);
    const base = bar * 4, low = root > 6 ? -12 : 0;
    // Bass: root on 1 and 3, fifth on 2.5 for busier songs.
    bass.push(N(base, s.key + root - 24 + low + 12, 1.5));
    bass.push(N(base + 2, s.key + root - 12 + low, 1.5));
    if (s.density >= 2) bass.push(N(base + 3.5, s.key + root - 12 + 7 + low, 0.5));
    // Bells: arpeggio on off-beats, an octave up.
    [0.5, 1.5, 2.5, 3.5].forEach((off, i) => { if (s.density > 0 || i % 2 === 0) bells.push(N(base + off, triad[i % 3] + 12, 0.4)); });
    // Lead: rhythm cell per bar; second half reuses first-half cells with a variation.
    const half = Math.trunc(bar / s.chords.length);
    const cellIndex = Math.trunc(rand(s.seed, bar % s.chords.length, 1) * cells.length) % cells.length;
    const cell = (half === 1 && bar % 4 === 3) ? cells[2] : cells[cellIndex];
    const chordTones = [...triad, ...triad.map(x => x + 12)].map(x => x + 12);
    cell.forEach(([off, len], k) => {
      const strong = off === 0 || off === 2;
      let candidates = strong ? [...chordTones] : scale(s.key + 12, s.chords[0][1]).filter(m => Math.abs(m - last) <= 4);
      if (!candidates.length) candidates = [...chordTones];
      candidates.sort((a, b) => Math.abs(a - last) - Math.abs(b - last));
      const pick = Math.trunc(rand(s.seed, bar * 10 + k, half) * Math.min(3, candidates.length));
      let m = candidates[Math.min(pick, candidates.length - 1)];
      if (m > s.key + 31) m -= 12; if (m < s.key + 9) m += 12;
      lead.push(N(base + off, m, len * 0.9));
      last = m;
    });
  }
  // Resolve the loop on the tonic.
  if (lead.length) { const l = lead[lead.length - 1]; lead[lead.length - 1] = N(l.beat, s.key + 12 + 12, l.len); }
  return { bpm: s.bpm, lead, bass, bells, loopBeats: bars * 4, sleigh: s.sleigh, drums: s.drums };
}

export function renderSong(id) {
  const spec = specs[id];
  if (!spec) return null;
  const song = build(spec), spb = 60 / song.bpm, sr = Synth.sr, hz = Synth.midiHz;
  const b = new Float32Array(Math.trunc(song.loopBeats * spb * sr));
  const at = beat => Math.trunc(beat * spb * sr);
  for (const n of song.lead) {
    Synth.tone(b, at(n.beat), { dur: n.len * spb, f0: hz(n.midi), wave: 'square', amp: 0.075, attack: 0.01, release: 0.12 });
    Synth.tone(b, at(n.beat), { dur: n.len * spb, f0: hz(n.midi) * 1.003, wave: 'triangle', amp: 0.09, attack: 0.01, release: 0.15 });
  }
  for (const n of song.bass) Synth.tone(b, at(n.beat), { dur: n.len * spb * 0.8, f0: hz(n.midi), wave: 'triangle', amp: 0.22, attack: 0.008, release: 0.06 });
  for (const n of song.bells) Synth.bell(b, at(n.beat), { freq: hz(n.midi), amp: 0.05, decay: 0.5 });
  const eighths = song.loopBeats * 2;
  for (let i = 0; i < eighths; i++) {
    if (song.sleigh) Synth.shaker(b, at(i * 0.5), { amp: i % 2 === 0 ? 0.05 : 0.03 });
    if (song.drums && i % 2 === 0) Synth.tone(b, at(i * 0.5), { dur: 0.06, f0: 150, f1: 50, wave: 'sine', amp: i % 4 === 0 ? 0.35 : 0.18, release: 0.05 });
  }
  return Synth.clamp(b);
}
