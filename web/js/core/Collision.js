// Port of Sources/Core/Collision.swift.
import { Tuning } from './Tuning.js';
import { AABB, Vec2 } from './Math.js';
import { isSolid } from './TileMap.js';

export class Body {
  constructor(box, vel = Vec2.zero) { this.box = box; this.vel = vel; this.onGround = false; this.groundTile = null; }
  copy() { const b = new Body(this.box.copy(), this.vel.copy()); b.onGround = this.onGround; b.groundTile = this.groundTile; return b; }
}

export class CollisionResult {
  constructor() { this.landed = false; this.hitCeiling = false; this.hitWall = false; this.touchedSpikes = false; this.smashed = []; }
}

const eps = 1e-6;
export function cellRange(lo, hi) {
  const a = Math.floor(lo / Tuning.tile), b = Math.floor((hi - eps) / Tuning.tile);
  const out = []; for (let i = a; i <= Math.max(a, b); i++) out.push(i); return out;
}

export const Collision = {
  eps,
  cellRange,
  /** Moves a body through the tile map, resolving X then Y in small substeps. */
  move(b, dt, map, { dropThrough = false, smash = false, stomp = false } = {}) {
    const r = new CollisionResult();
    const maxMove = Math.max(Math.abs(b.vel.x), Math.abs(b.vel.y)) * dt;
    const n = Math.max(1, Math.trunc(Math.ceil(maxMove / Tuning.maxSubstepMove)));
    const sdt = dt / n;
    for (let k = 0; k < n; k++) {
      const sx = b.vel.x * sdt;
      if (sx !== 0) {
        b.box.x += sx;
        for (const row of cellRange(b.box.minY, b.box.maxY)) {
          for (const col of cellRange(b.box.minX, b.box.maxX)) {
            const t = map.tile(col, row);
            if (!isSolid(t)) continue;
            if (smash && t === 'B') { map.set(col, row, '.'); r.smashed.push([col, row]); continue; }
            const cell = map.cellRect(col, row);
            if (!b.box.intersects(cell)) continue;
            if (sx > 0) b.box.x = cell.minX - b.box.w; else b.box.x = cell.maxX;
            b.vel.x = 0; r.hitWall = true;
          }
        }
      }
      const sy = b.vel.y * sdt;
      if (sy !== 0) {
        const prevBottom = b.box.minY;
        b.box.y += sy;
        for (const row of cellRange(b.box.minY, b.box.maxY)) {
          for (const col of cellRange(b.box.minX, b.box.maxX)) {
            const t = map.tile(col, row);
            const cell = map.cellRect(col, row);
            if (!b.box.intersects(cell)) continue;
            let blocks = isSolid(t);
            if (t === '=' && sy < 0 && !dropThrough && prevBottom >= cell.maxY - eps) blocks = true;
            if (!blocks) continue;
            if ((smash && t === 'B') || (stomp && sy < 0 && t === 'F')) { map.set(col, row, '.'); r.smashed.push([col, row]); continue; }
            if (sy < 0) { b.box.y = cell.maxY; r.landed = true; } else { b.box.y = cell.minY - b.box.h; r.hitCeiling = true; }
            b.vel.y = 0;
          }
        }
      }
      if (Collision.touchesSpikes(b.box, map)) r.touchedSpikes = true;
    }
    Collision.probeGround(b, map, dropThrough);
    return r;
  },
  /** Spike hurtbox is the lower 60% of the spike tile. */
  touchesSpikes(box, map) {
    for (const row of cellRange(box.minY, box.maxY)) for (const col of cellRange(box.minX, box.maxX)) {
      if (map.tile(col, row) !== '^') continue;
      const c = map.cellRect(col, row);
      if (box.intersects(new AABB(c.x + 6, c.y, c.w - 12, c.h * 0.6))) return true;
    }
    return false;
  },
  probeGround(b, map, dropThrough) {
    b.onGround = false; b.groundTile = null;
    if (!(b.vel.y <= 0)) return;
    const probe = new AABB(b.box.x, b.box.y - 1, b.box.w, 1);
    const row = Math.floor((b.box.minY - 0.5) / Tuning.tile);
    for (const col of cellRange(probe.minX, probe.maxX)) {
      const t = map.tile(col, row), top = map.cellRect(col, row).maxY;
      if (!(Math.abs(b.box.minY - top) < 0.01)) continue;
      if (isSolid(t) || (t === '=' && !dropThrough)) {
        b.onGround = true;
        if (b.groundTile === null || t === '#') b.groundTile = t;
      }
    }
  },
};
