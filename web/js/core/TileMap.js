// Port of Sources/Core/TileMap.swift. Tiles are their one-character codes.
import { Tuning } from './Tuning.js';
import { AABB } from './Math.js';

export const Tile = Object.freeze({ empty: '.', solid: '#', oneWay: '=', ice: 'I', breakable: 'B', spikes: '^', beltRight: '>', beltLeft: '<', frozen: 'F' });
const known = new Set(Object.values(Tile));
export const isBelt = t => t === '>' || t === '<';
export const isSolid = t => t === '#' || t === 'I' || t === 'B' || t === 'F' || t === '>' || t === '<';
/** How fast the surface carries whoever stands on it (px/s). */
export const drift = t => t === '>' ? Tuning.beltSpeed : (t === '<' ? -Tuning.beltSpeed : 0);
export const isSlippery = t => t === 'I';

/** Grid of tiles. Row 0 is the bottom row (the ASCII file's last line). */
export class TileMap {
  constructor(width, height, cells) { this.width = width; this.height = height; this.cells = cells; }
  static fromAscii(ascii) {
    const lines = ascii.split('\n').map(l => l.replace(/\r/g, ''));
    while (lines.length && lines[lines.length - 1] === '') lines.pop();
    if (!lines.length) throw new Error('empty map');
    const chars = lines.map(l => Array.from(l));
    const w = Math.max(0, ...chars.map(c => c.length)), h = lines.length;
    const cells = new Array(w * h).fill('.');
    chars.forEach((line, i) => {
      const row = h - 1 - i;
      line.forEach((ch, col) => { if (!known.has(ch)) throw new Error(`unknown tile ${ch} on line ${i + 1}`); cells[row * w + col] = ch; });
    });
    return new TileMap(w, h, cells);
  }
  copy() { return new TileMap(this.width, this.height, this.cells.slice()); }
  /** Outside left/right edges is solid wall; below and above is empty. */
  tile(col, row) {
    if (col < 0 || col >= this.width) return '#';
    if (row < 0 || row >= this.height) return '.';
    return this.cells[row * this.width + col];
  }
  set(col, row, t) {
    if (col < 0 || col >= this.width || row < 0 || row >= this.height) return;
    this.cells[row * this.width + col] = t;
  }
  cellRect(col, row) { return new AABB(col * Tuning.tile, row * Tuning.tile, Tuning.tile, Tuning.tile); }
  get pixelWidth() { return this.width * Tuning.tile; }
  get pixelHeight() { return this.height * Tuning.tile; }
}
