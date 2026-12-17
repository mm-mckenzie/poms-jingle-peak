// Port of Sources/Core/Math.swift. Vec2 and AABB are values in Swift: copy with .copy() before changing a shared one.
export class Vec2 {
  constructor(x = 0, y = 0) { this.x = x; this.y = y; }
  static get zero() { return new Vec2(0, 0); }
  add(b) { return new Vec2(this.x + b.x, this.y + b.y); }
  sub(b) { return new Vec2(this.x - b.x, this.y - b.y); }
  mul(s) { return new Vec2(this.x * s, this.y * s); }
  get length() { return Math.sqrt(this.x * this.x + this.y * this.y); }
  copy() { return new Vec2(this.x, this.y); }
  eq(o) { return this.x === o.x && this.y === o.y; }
}

export class AABB {
  constructor(x, y, w, h) { this.x = x; this.y = y; this.w = w; this.h = h; }
  get minX() { return this.x; }
  get maxX() { return this.x + this.w; }
  get minY() { return this.y; }
  get maxY() { return this.y + this.h; }
  get center() { return new Vec2(this.x + this.w / 2, this.y + this.h / 2); }
  /** Strict overlap; boxes that only touch edges do not intersect. */
  intersects(o) { return this.minX < o.maxX && this.maxX > o.minX && this.minY < o.maxY && this.maxY > o.minY; }
  offsetBy(d) { return new AABB(this.x + d.x, this.y + d.y, this.w, this.h); }
  copy() { return new AABB(this.x, this.y, this.w, this.h); }
  eq(o) { return !!o && this.x === o.x && this.y === o.y && this.w === o.w && this.h === o.h; }
}
