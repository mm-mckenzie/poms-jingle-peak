// SKTexture drawn once with the Core Graphics look-alike at 2× and cached by key (TextureCache.swift).
import { CG } from './cg.js';
import { SpriteNode } from './nodes.js';

const SCALE = 2;
export const makeCanvas = (w, h) => {
  if (typeof document !== 'undefined') { const c = document.createElement('canvas'); c.width = w; c.height = h; return c; }
  return new OffscreenCanvas(w, h);
};

export class Texture {
  /** Like an SKTexture made from a CGImage, its size is in pixels (twice its drawing size in points). */
  constructor(canvas) { this.canvas = canvas; }
  get width() { return this.canvas.width; }
  get height() { return this.canvas.height; }
  size() { return { width: this.canvas.width, height: this.canvas.height }; }
}

class Cache {
  constructor() { this.map = new Map(); }
  texture(key, { size }, draw) {
    const hit = this.map.get(key); if (hit) return hit;
    const pw = Math.max(1, Math.ceil(size.width * SCALE)), ph = Math.max(1, Math.ceil(size.height * SCALE));
    const canvas = makeCanvas(pw, ph);
    draw(new CG(canvas, pw / SCALE, ph / SCALE, SCALE));
    const t = new Texture(canvas);
    this.map.set(key, t);
    return t;
  }
  /** Sprite sized to `size` points, drawn by `draw` in a size-sized space (y up). */
  sprite(key, { size, anchor = { x: 0.5, y: 0.5 } }, draw) {
    return new SpriteNode({ texture: this.texture(key, { size }, draw), size: { width: size.width, height: size.height }, anchor: { x: anchor.x, y: anchor.y } });
  }
}
export const TextureCache = new Cache();
export const tc = TextureCache;
