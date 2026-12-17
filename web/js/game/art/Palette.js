// Ported from Sources/Game/Art/Palette.swift (and hash2 from Theme.swift).
import { Color } from '../engine/color.js';
import { setOutline } from '../engine/cg.js';

export const hex = (h, a = 1) => Color.hex(h, a);

/** The festive colour set every piece of art draws from. */
export const Palette = Object.freeze({
  snowWhite: hex(0xF6FBFF), snowShadow: hex(0xC9DDF2), outline: hex(0x2B2440), pomRed: hex(0xE23B3B), scarfWhite: hex(0xFFF4E6),
  carrot: hex(0xFF8A2B), coal: hex(0x2E2A33), gold: hex(0xFFC83D), pine: hex(0x1F7A4D), holly: hex(0x2FA35A), candyRed: hex(0xE8414E),
  nightSky: hex(0x1B2A5C), dusk: hex(0x3D4C8F), windowGlow: hex(0xFFD27A), ice: hex(0x9FD8F5), iceDeep: hex(0x5BA8D8),
  gingerbread: hex(0xB86B3A), icing: hex(0xFFFFFF), wood: hex(0x7A4A2A), mint: hex(0x7FE0C0), cloud: hex(0x8FA3C7),
  cloudDark: hex(0x5D6F96), berry: hex(0xC8102E), navy: hex(0x24305E), cake: hex(0x7B4A2A),
});
setOutline(Palette.outline);

/** Deterministic pseudo-random from integers (stable decorations): the Swift function, bit for bit. */
const M64 = (1n << 64n) - 1n;
const wrap32x = v => BigInt.asIntN(64, BigInt(v));
export function hash2(a, b, salt = 0) {
  // Swift: Int64 wrapping multiplies, then XOR, as UInt64.
  const x = BigInt.asIntN(64, wrap32x(a) * 73856093n) ^ BigInt.asIntN(64, wrap32x(b) * 19349663n) ^ BigInt.asIntN(64, wrap32x(salt) * 83492791n);
  let h = BigInt.asUintN(64, x);
  h ^= h >> 33n; h = (h * 0xff51afd7ed558ccdn) & M64; h ^= h >> 33n; h = (h * 0xc4ceb9fe1a85ec53n) & M64; h ^= h >> 33n;
  return Number(h % 10000n) / 10000;
}
