// Port of Sources/Core/Maker.swift. Share codes: "PJP1:" + base64url (no padding) of raw DEFLATE of the level JSON,
// the same bytes the Mac makes, so codes travel both ways. Coding and decoding are async (the browser's streams).
import { LevelData, LevelDefinition, powerFromGift } from './LevelData.js';
import { TileMap } from './TileMap.js';

export class MakerProblem extends Error { constructor(kind) { super(kind); this.kind = kind; } }

const L = {
  minWidth: 20, maxWidth: 400, minHeight: 12, maxHeight: 30,
  maxThings: 600, maxRopes: 100, maxOrnaments: 3, maxCode: 60000, maxName: 30,
};
const tileChars = new Set(['.', '#', 'I', '=', '^', 'F']);
const kinds = new Set(['peppermint', 'goldenOrnament', 'powerupGift', 'checkpoint', 'marshmallow', 'cocoa',
  'grumpyGift', 'hollyHedgehog', 'jingleBat', 'fruitcakeBlob', 'nutcracker', 'penguin', 'squirrel', 'gloomling', 'tangle',
  'seal', 'snowHare', 'toySoldier', 'tapeBug']);
const looks = ['village', 'caverns', 'woods', 'ridge', 'boughs', 'frost', 'lights', 'frozenSea', 'tundra', 'aurora', 'gates', 'wrapping', 'hangar'];
const tunes = ['village', 'caverns', 'woods', 'ridge', 'toyworks', 'summit', 'boughs', 'candles', 'hollow', 'lights', 'frost',
  'crown', 'frozenSea', 'tundra', 'aurora', 'flight', 'gates', 'wrapping', 'hangar'];
const propKeys = new Set(['power', 'index', 'facing', 'range']);
const prefix = 'PJP1:';
const sameCell = (a, b) => !!a && !!b && a.length === b.length && a.every((v, i) => v === b[i]);
const inRange = (v, lo, hi) => v >= lo && v <= hi;
const scalars = s => [...s];
const nameChar = /^[\p{L}\p{N} '!?.,\-&]$/u;

export class MakerLevel {
  static limits = L; static tileChars = tileChars; static kinds = kinds; static looks = looks; static tunes = tunes; static prefix = prefix;
  constructor({ name, theme, music, width, height, tiles, things = [], ropes = [], start = null, goal = null, beaten = false }) {
    Object.assign(this, { name, theme, music, width, height, tiles, things, ropes, start, goal, beaten });
  }
  copy() { return MakerLevel.fromJSON(JSON.parse(JSON.stringify(this.toJSON()))); }
  /** An empty level with two rows of ground along the bottom. */
  static blank(width = 60, height = 14) {
    const w = Math.min(Math.max(width, L.minWidth), L.maxWidth), h = Math.min(Math.max(height, L.minHeight), L.maxHeight);
    const rows = Array.from({ length: h }, (_, i) => (i >= h - 2 ? '#' : '.').repeat(w));
    return new MakerLevel({ name: 'New Level', theme: 'village', music: 'village', width: w, height: h, tiles: rows });
  }
  tile(c, r) {
    if (!(c >= 0 && c < this.width && r >= 0 && r < this.height)) return '.';
    return scalars(this.tiles[this.height - 1 - r])[c];
  }
  setTile(c, r, ch) {
    if (!(c >= 0 && c < this.width && r >= 0 && r < this.height) || !tileChars.has(ch) || this.tile(c, r) === ch) return;
    const row = scalars(this.tiles[this.height - 1 - r]); row[c] = ch; this.tiles[this.height - 1 - r] = row.join('');
    this.beaten = false;
  }
  /** Puts something in a cell, in place of whatever was there. "start" and "goal" move the start and the finish. */
  place(t) {
    const c = t.at[0], r = t.at[1];
    if (!(c >= 0 && c < this.width && r >= 0 && r < this.height)) return;
    const cell = [c, r];
    switch (t.type) {
      case 'start': this.start = cell; break;
      case 'goal': this.goal = cell; break;
      case 'rope':
        if (this.ropes.length >= L.maxRopes && !this.ropes.some(x => sameCell(x.at, cell))) return;
        this.ropes = this.ropes.filter(x => !sameCell(x.at, cell)); this.ropes.push({ kind: 'climb', at: cell, length: t.props?.length ?? 4 });
        break;
      default:
        if (!kinds.has(t.type)) return;
        if (t.type === 'goldenOrnament' && this.things.filter(x => x.type === 'goldenOrnament' && !sameCell(x.at, cell)).length >= L.maxOrnaments) return;
        if (this.things.length >= L.maxThings && !this.things.some(x => sameCell(x.at, cell))) return;
        this.things = this.things.filter(x => !sameCell(x.at, cell)); this.things.push(t);
    }
    this.beaten = false;
  }
  /** Clears a cell: a thing, rope, start or finish there if any, otherwise its tile. */
  erase(c, r) {
    const cell = [c, r], before = [this.things.length, this.ropes.length, this.start, this.goal];
    this.things = this.things.filter(x => !sameCell(x.at, cell)); this.ropes = this.ropes.filter(x => !sameCell(x.at, cell));
    if (sameCell(this.start, cell)) this.start = null;
    if (sameCell(this.goal, cell)) this.goal = null;
    if (before[0] === this.things.length && before[1] === this.ropes.length && before[2] === this.start && before[3] === this.goal) this.setTile(c, r, '.');
    else this.beaten = false;
  }
  /** Changes the size, keeping everything where it is. Refuses (false, nothing changed) if anything would be cut off. */
  resize(w, h) {
    if (!inRange(w, L.minWidth, L.maxWidth) || !inRange(h, L.minHeight, L.maxHeight)) return false;
    const fits = a => a[0] < w && a[1] < h;
    if (!this.things.every(t => fits(t.at)) || !this.ropes.every(t => fits(t.at)) || (this.start && !fits(this.start)) || (this.goal && !fits(this.goal))) return false;
    for (let r = 0; r < this.height; r++) for (let c = 0; c < this.width; c++) {
      if (!((c >= w || r >= h) && this.tile(c, r) !== '.')) continue;
      if (r < 2 && c >= w && this.tile(c, 0) === '#' && this.tile(c, 1) === '#' && h >= 2) continue;
      return false;
    }
    if (w === this.width && h === this.height) return true;
    const rows = [];
    for (let r = h - 1; r >= 0; r--) {
      let s = '';
      for (let c = 0; c < w; c++) {
        if (c < this.width && r < this.height) s += this.tile(c, r);
        else s += r < 2 && c >= this.width && this.tile(this.width - 1, r) === '#' ? '#' : '.';
      }
      rows.push(s);
    }
    this.tiles = rows; this.width = w; this.height = h; this.beaten = false;
    return true;
  }

  static nameOK(n) {
    if (typeof n !== 'string') return false;
    const sc = scalars(n);
    return n.trim() !== '' && sc.length <= L.maxName && sc.every(ch => nameChar.test(ch));
  }
  /** A typed name with anything not allowed taken out. */
  static cleanName(n) { return scalars(n).filter(ch => nameChar.test(ch)).slice(0, L.maxName).join(''); }
  get wellFormed() {
    return inRange(this.width, L.minWidth, L.maxWidth) && inRange(this.height, L.minHeight, L.maxHeight)
      && this.tiles.length === this.height && this.tiles.every(row => scalars(row).length === this.width && scalars(row).every(ch => tileChars.has(ch)))
      && this.things.length <= L.maxThings && this.ropes.length <= L.maxRopes;
  }
  problems(forSharing) {
    const p = [];
    if (!this.start) p.push('noStart');
    if (!this.goal) p.push('noGoal');
    if (!MakerLevel.nameOK(this.name)) p.push('badName');
    if (!inRange(this.width, L.minWidth, L.maxWidth) || !inRange(this.height, L.minHeight, L.maxHeight)) p.push('tooBig');
    if (this.things.length > L.maxThings || this.ropes.length > L.maxRopes) p.push('tooMany');
    if (forSharing && !this.beaten) p.push('notBeaten');
    return p;
  }
  /** Everything a code from someone else must satisfy before it is played. */
  valid() {
    const w = this.width, h = this.height;
    const inside = a => Array.isArray(a) && a.length === 2 && a.every(Number.isFinite) && a[0] >= 0 && a[0] < w && a[1] >= 0 && a[1] < h;
    if (!(this.wellFormed && this.things.filter(t => t.type === 'goldenOrnament').length <= L.maxOrnaments
      && MakerLevel.nameOK(this.name) && looks.includes(this.theme) && tunes.includes(this.music)
      && (this.start === null || inside(this.start)) && (this.goal === null || inside(this.goal)))) return false;
    for (const t of this.things) {
      if (!kinds.has(t.type) || !inside(t.at)) return false;
      for (const [k, v] of Object.entries(t.props ?? {})) if (!propKeys.has(k) || !Number.isFinite(v) || Math.abs(v) > 1000) return false;
    }
    for (const r of this.ropes) if (r.kind !== 'climb' || !inside(r.at) || !Number.isFinite(r.length) || !(r.length >= 1 && r.length <= h)) return false;
    return true;
  }

  /** The JSON the Mac writes (keys sorted, nothing for a missing start or finish). */
  toJSON() {
    const o = { beaten: this.beaten };
    if (this.goal) o.goal = this.goal;
    Object.assign(o, { height: this.height, music: this.music, name: this.name,
      ropes: this.ropes.map(r => ({ at: r.at, kind: r.kind, length: r.length })) });
    if (this.start) o.start = this.start;
    Object.assign(o, { theme: this.theme,
      things: this.things.map(t => { const x = { at: t.at }; if (t.props) x.props = Object.fromEntries(Object.keys(t.props).sort().map(k => [k, t.props[k]])); x.type = t.type; return x; }),
      tiles: this.tiles, width: this.width });
    return o;
  }
  /** Strict like Swift's decoder: a field of the wrong type throws. */
  static fromJSON(j) {
    const bad = () => { throw new MakerProblem('badCode'); };
    if (!j || typeof j !== 'object' || Array.isArray(j)) bad();
    const str = v => typeof v === 'string' ? v : bad(), int = v => Number.isInteger(v) ? v : bad(), bool = v => typeof v === 'boolean' ? v : bad();
    const nums = v => Array.isArray(v) && v.every(x => typeof x === 'number') ? v : bad();
    const opt = (v, f) => v === undefined || v === null ? null : f(v);
    const list = (v, f) => Array.isArray(v) ? v.map(f) : bad();
    const obj = v => v && typeof v === 'object' && !Array.isArray(v) ? v : bad();
    return new MakerLevel({
      name: str(j.name), theme: str(j.theme), music: str(j.music), width: int(j.width), height: int(j.height),
      tiles: list(j.tiles, str),
      things: list(j.things, t => { obj(t); const p = opt(t.props, v => { obj(v); for (const x of Object.values(v)) if (typeof x !== 'number') bad(); return { ...v }; }); return p ? { type: str(t.type), at: nums(t.at), props: p } : { type: str(t.type), at: nums(t.at) }; }),
      ropes: list(j.ropes, r => { obj(r); return { kind: str(r.kind), at: nums(r.at), length: typeof r.length === 'number' ? r.length : bad() }; }),
      start: opt(j.start, nums), goal: opt(j.goal, nums), beaten: bool(j.beaten),
    });
  }

  async shareCode() {
    const json = new TextEncoder().encode(JSON.stringify(this.toJSON()));
    const packed = await pipe(json, new CompressionStream('deflate-raw'), Infinity);
    return prefix + toBase64(packed).replace(/\+/g, '-').replace(/\//g, '_').replace(/=/g, '');
  }
  static async from(raw) {
    const code = String(raw).trim();
    if (code.length > L.maxCode || !code.startsWith(prefix)) throw new MakerProblem('badCode');
    let b64 = code.slice(prefix.length).replace(/-/g, '+').replace(/_/g, '/');
    if (!/^[A-Za-z0-9+/]*$/.test(b64)) throw new MakerProblem('badCode');
    while (b64.length % 4 !== 0) b64 += '=';
    let level;
    try {
      const packed = fromBase64(b64);
      const json = await pipe(packed, new DecompressionStream('deflate-raw'), 2_000_000);
      level = MakerLevel.fromJSON(JSON.parse(new TextDecoder('utf-8', { fatal: true }).decode(json)));
    } catch { throw new MakerProblem('badCode'); }
    if (!level.valid()) throw new MakerProblem('badCode');
    return level;
  }

  /** The level as the game plays it. */
  definition() {
    const s = this.start, g = this.goal;
    if (!s || !g) throw new MakerProblem('noStart');
    let ornament = 0;
    const actors = this.things.filter(t => t.type !== 'checkpoint').slice()
      .sort((a, b) => a.at[0] - b.at[0] || a.at[1] - b.at[1])
      .map(t => {
        if (t.type !== 'goldenOrnament') return t;
        const i = ornament++;
        return i < L.maxOrnaments ? { type: t.type, at: [t.at[0] + 0.5, t.at[1] + 0.5], props: { index: i } } : null;
      }).filter(Boolean);
    const gifts = this.things.filter(t => t.type === 'powerupGift').slice().sort((a, b) => a.at[0] - b.at[0]);
    const sections = gifts.map((gft, i) => ({ power: powerFromGift(gft.props?.power), start: gft.at, endX: i + 1 < gifts.length ? gifts[i + 1].at[0] - 1 : this.width - 1 }));
    const data = new LevelData({ id: 'maker', name: this.name, theme: this.theme, music: this.music, snow: 0.5, start: s, goal: g,
      checkpoints: this.things.filter(t => t.type === 'checkpoint').map(t => t.at).sort((a, b) => a[0] - b[0]),
      actors: actors.map(a => ({ type: a.type, at: a.at, props: a.props ?? null })), ropes: this.ropes, sections });
    return new LevelDefinition(data, TileMap.fromAscii(this.tiles.join('\n')));
  }
}

async function pipe(bytes, stream, limit) {
  const w = stream.writable.getWriter();
  w.write(bytes).catch(() => {}); w.close().catch(() => {});
  const r = stream.readable.getReader(), parts = []; let n = 0;
  for (;;) {
    const { done, value } = await r.read();
    if (done) break;
    n += value.length; if (n > limit) { r.cancel().catch(() => {}); throw new Error('too big'); }
    parts.push(value);
  }
  const out = new Uint8Array(n); let o = 0; for (const p of parts) { out.set(p, o); o += p.length; }
  return out;
}
function toBase64(bytes) { let s = ''; for (let i = 0; i < bytes.length; i += 0x8000) s += String.fromCharCode(...bytes.subarray(i, i + 0x8000)); return btoa(s); }
function fromBase64(b64) { const s = atob(b64); const out = new Uint8Array(s.length); for (let i = 0; i < s.length; i++) out[i] = s.charCodeAt(i); return out; }

/** The 8 maker slots, kept as one JSON list in storage. Written on every change. */
export class MakerShelf {
  static count = 8;
  constructor(storage, key = 'poms-jingle-peak.maker') {
    this.storage = storage; this.key = key;
    let read = [];
    try { const raw = storage?.getItem(key); const j = raw ? JSON.parse(raw) : []; if (Array.isArray(j)) read = j; } catch { read = []; }
    this.slots = Array.from({ length: MakerShelf.count }, (_, i) => {
      if (i >= read.length || read[i] === null) return null;
      try { const l = MakerLevel.fromJSON(read[i]); return l.wellFormed ? l : null; } catch { return null; }
    });
  }
  save(level, slot) {
    if (!(slot >= 0 && slot < this.slots.length)) return false;
    this.slots[slot] = level;
    try { this.storage?.setItem(this.key, JSON.stringify(this.slots.map(s => s ? s.toJSON() : null))); return true; } catch { return false; }
  }
}
