// SKColor: rgba in 0…1. Colours are values: withAlpha() makes a new one.
export class Color {
  constructor(r, g, b, a = 1) { this.r = r; this.g = g; this.b = b; this.a = a; }
  static hex(h, a = 1) { return new Color(((h >> 16) & 255) / 255, ((h >> 8) & 255) / 255, (h & 255) / 255, a); }
  static white(w, a = 1) { return new Color(w, w, w, a); }
  static rgb(r, g, b, a = 1) { return new Color(r, g, b, a); }
  withAlpha(a) { return new Color(this.r, this.g, this.b, a); }
  get css() { return `rgba(${Math.round(this.r * 255)},${Math.round(this.g * 255)},${Math.round(this.b * 255)},${this.a})`; }
  toString() { return this.css; }
  get description() { return this.css; }
  eq(o) { return !!o && this.r === o.r && this.g === o.g && this.b === o.b && this.a === o.a; }
  /** Mix towards another colour (t = 0 this one, 1 the other). */
  blend(o, t) { return new Color(this.r + (o.r - this.r) * t, this.g + (o.g - this.g) * t, this.b + (o.b - this.b) * t, this.a + (o.a - this.a) * t); }
}
Color.WHITE = new Color(1, 1, 1); Color.BLACK = new Color(0, 0, 0); Color.CLEAR = new Color(0, 0, 0, 0);
Color.yellow = new Color(1, 1, 0); Color.red = new Color(1, 0, 0); Color.gray = new Color(0.5, 0.5, 0.5);
