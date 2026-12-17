// The parts of Sources/Core/Update.swift the browser needs: version numbers and the repository.
export const repo = 'mm-mckenzie/poms-jingle-peak';
/** "1.2", "v1.2.0"… compared number by number. */
export class Version {
  constructor(parts) { this.parts = parts; }
  static parse(s) {
    if (typeof s !== 'string') return null;
    const bits = (s.startsWith('v') ? s.slice(1) : s).split('.');
    if (!bits.length || bits.length > 4 || !bits.every(b => /^[+-]?\d+$/.test(b) && Number(b) >= 0)) return null;
    return new Version(bits.map(Number));
  }
  at(i) { return i < this.parts.length ? this.parts[i] : 0; }
  eq(b) { for (let i = 0; i < 4; i++) if (this.at(i) !== b.at(i)) return false; return true; }
  lt(b) { for (let i = 0; i < 4; i++) if (this.at(i) !== b.at(i)) return this.at(i) < b.at(i); return false; }
  toString() { return this.parts.join('.'); }
}
