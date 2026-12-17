// Port of Sources/Core/MenuLayout.swift (and Swift's .rounded(), which rounds halves away from zero).
export const roundHalfAway = v => Math.sign(v) * Math.round(Math.abs(v));
/** Geometry of a vertical menu: row i is centered at y = -i * spacing. Used for pointer hit-testing. */
export class MenuLayout {
  constructor(count, spacing, halfWidth) { this.count = count; this.spacing = spacing; this.halfWidth = halfWidth; }
  row(x, y) {
    if (!(Math.abs(x) <= this.halfWidth)) return null;
    const r = Math.trunc(roundHalfAway(-y / this.spacing));
    return r >= 0 && r < this.count && Math.abs(-y - r * this.spacing) <= this.spacing / 2 ? r : null;
  }
}
