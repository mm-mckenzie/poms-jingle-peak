// Swift-shaped values for the ported art and scene code: CGPoint P(x, y), CGSize S(w, h), CGRect R(x, y, w, h), CGVector V(dx, dy).
export class Rect {
  constructor(x, y, width, height) { this.x = x; this.y = y; this.width = width; this.height = height; }
  get minX() { return Math.min(this.x, this.x + this.width); } get maxX() { return Math.max(this.x, this.x + this.width); }
  get minY() { return Math.min(this.y, this.y + this.height); } get maxY() { return Math.max(this.y, this.y + this.height); }
  get midX() { return this.x + this.width / 2; } get midY() { return this.y + this.height / 2; }
  get origin() { return { x: this.x, y: this.y }; } get size() { return { width: this.width, height: this.height }; }
  contains(p) { return p.x >= this.minX && p.x < this.maxX && p.y >= this.minY && p.y < this.maxY; }
  insetBy(dx, dy) { return new Rect(this.x + dx, this.y + dy, this.width - 2 * dx, this.height - 2 * dy); }
  offsetBy(dx, dy) { return new Rect(this.x + dx, this.y + dy, this.width, this.height); }
}
export const P = (x, y) => ({ x, y });
export const S = (width, height) => ({ width, height });
export const R = (x, y, width, height) => new Rect(x, y, width, height);
export const V = (dx, dy) => ({ dx, dy });
/** Double.random(in: a...b) / CGFloat.random */
export const rnd = (a, b) => a + Math.random() * (b - a);
export const rndInt = (a, b) => a + Math.floor(Math.random() * (b - a + 1));
export const range = (a, b) => Array.from({ length: Math.max(0, b - a) }, (_, i) => a + i);
/** CGAffineTransform(translationX:y:), .rotated(by:), .scaledBy(x:y:) as [a, b, c, d, tx, ty]. */
export class Affine {
  constructor(m = [1, 0, 0, 1, 0, 0]) { this.m = m; }
  rotated(r) { const c = Math.cos(r), s = Math.sin(r), m = this.m; return new Affine([m[0] * c + m[2] * s, m[1] * c + m[3] * s, -m[0] * s + m[2] * c, -m[1] * s + m[3] * c, m[4], m[5]]); }
  scaledBy(x, y) { const m = this.m; return new Affine([m[0] * x, m[1] * x, m[2] * y, m[3] * y, m[4], m[5]]); }
  translatedBy(x, y) { const m = this.m; return new Affine([m[0], m[1], m[2], m[3], m[0] * x + m[2] * y + m[4], m[1] * x + m[3] * y + m[5]]); }
}
export const CGAffineTransform = (tx = 0, ty = 0) => new Affine([1, 0, 0, 1, tx, ty]);
