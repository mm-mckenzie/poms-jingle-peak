// Ported from Sources/Game/Art/Theme.swift.
import { Palette, hex } from './Palette.js';
import { TreeArt } from './TreeArt.js';

/** Per-level look: sky, ground colours, and decoration set. */
export const Theme = {
  named(id) {
    switch (id) {
      case "caverns":
        return { id, ...{ skyTop: hex(0x1A1440), skyBottom: hex(0x3B2466), ground: hex(0xF3D7E6), groundDark: hex(0xD98CB0), groundDetail: Palette.candyRed, far: hex(0x2A1E55), mid: hex(0x3E2B74), near: hex(0x553C8E), glow: Palette.mint } };
      case "ridge":
        return { id, ...{ skyTop: hex(0x0E1838), skyBottom: hex(0x3D4C8F), ground: hex(0x6F7FA8), groundDark: hex(0x4E5C82), groundDetail: hex(0x8D9CC2), far: hex(0x27345F), mid: hex(0x1E4A45), near: hex(0xBFD3EE), glow: Palette.windowGlow } };
      case "woods":
        return { id, ...{ skyTop: hex(0x10243F), skyBottom: hex(0x3A6E7C), ground: hex(0x4C8A78), groundDark: hex(0x2F6657), groundDetail: hex(0x74B39B), far: hex(0x1F4457), mid: hex(0x1B5147), near: hex(0xC8EBE2), glow: Palette.mint } };
      case "toyworks":
        return { id, ...{ skyTop: hex(0x2A1230), skyBottom: hex(0x8A3F45), ground: hex(0xB5493F), groundDark: hex(0x86302E), groundDetail: Palette.gold, far: hex(0x4A2145), mid: hex(0x6B3150), near: hex(0x3B1B38), glow: Palette.windowGlow } };
      case "summit":
        return { id, ...{ skyTop: hex(0x081026), skyBottom: hex(0x2B5C8A), ground: hex(0x8296C4), groundDark: hex(0x5A6C9C), groundDetail: hex(0xA9BCE4), far: hex(0x1C2F5C), mid: hex(0x1C4560), near: hex(0xD6E6FA), glow: Palette.ice } };
      case "treetop":
        return { id, ...{ skyTop: hex(0x070B22), skyBottom: hex(0x1B2A5C), ground: hex(0x2F7D4F), groundDark: hex(0x1D5A37), groundDetail: Palette.gold, far: hex(0x14224A), mid: hex(0x1F5C3E), near: hex(0x2A6E4A), glow: Palette.gold } };
      case "boughs":
        return { id, ...{ skyTop: hex(0x16305A), skyBottom: hex(0x3F7C86), ground: hex(0x2E8455), groundDark: hex(0x1D5E3B), groundDetail: hex(0x57B77F), far: hex(0x1F5260), mid: hex(0x5A4038), near: hex(0x1F6B4C), glow: Palette.windowGlow } };
      case "candles":
        return { id, ...{ skyTop: hex(0x2B1A3E), skyBottom: hex(0xA3583F), ground: hex(0x3B7F4A), groundDark: hex(0x285A35), groundDetail: hex(0x6FB06A), far: hex(0x5B3145), mid: hex(0x5E3A30), near: hex(0x3B5A35), glow: Palette.windowGlow } };
      case "hollow":
        return { id, ...{ skyTop: hex(0x22130F), skyBottom: hex(0x4A2C1E), ground: hex(0x94613A), groundDark: hex(0x6B4227), groundDetail: hex(0xC08A58), far: hex(0x3A2118), mid: hex(0x55351F), near: hex(0x6B4527), glow: Palette.mint } };
      case "lights":
        return { id, ...{ skyTop: hex(0x0B1034), skyBottom: hex(0x3A2C78), ground: hex(0x27705A), groundDark: hex(0x184C40), groundDetail: hex(0x4DA98A), far: hex(0x1E2560), mid: hex(0x43344F), near: hex(0x1B5350), glow: Palette.gold } };
      case "frost":
        return { id, ...{ skyTop: hex(0x0F2A4A), skyBottom: hex(0x79B4D6), ground: hex(0x5E9FA8), groundDark: hex(0x3E7784), groundDetail: hex(0xA6DDE2), far: hex(0x3A6C92), mid: hex(0x5B6A86), near: hex(0x6FA9B5), glow: Palette.ice } };
      case "crown":
        return { id, ...{ skyTop: hex(0x060920), skyBottom: hex(0x35246B), ground: hex(0x2C7A52), groundDark: hex(0x1A5338), groundDetail: hex(0x5FC08A), far: hex(0x1A1E52), mid: hex(0x3D2E48), near: hex(0x1D5A45), glow: Palette.gold } };
      case "crooked":
        return { id, ...{ skyTop: hex(0x12062A), skyBottom: hex(0x4B2378), ground: hex(0x2A6650), groundDark: hex(0x183F36), groundDetail: hex(0x7FC7A0), far: hex(0x24103F), mid: hex(0x2D4A4A), near: hex(0x2A5A48), glow: TreeArt.gloomGlow } };
      case "frozenSea":
        return { id, ...{ skyTop: hex(0x0B1E3D), skyBottom: hex(0x6C9CC8), ground: hex(0xDDEFFA), groundDark: hex(0x8FC1DE), groundDetail: hex(0x5C93BE), far: hex(0x2B4E7A), mid: hex(0x1D5D86), near: hex(0xBFE2F5), glow: Palette.ice } };
      case "tundra":
        return { id, ...{ skyTop: hex(0x1E2440), skyBottom: hex(0x8E93B0), ground: hex(0xEDEFF5), groundDark: hex(0xA9AEC6), groundDetail: hex(0x7C8263), far: hex(0x4A5276), mid: hex(0x6A6F8F), near: hex(0xD3D7E6), glow: Palette.windowGlow } };
      case "aurora":
        return { id, ...{ skyTop: hex(0x030A1F), skyBottom: hex(0x123A4E), ground: hex(0xCFE6F2), groundDark: hex(0x7FA8C4), groundDetail: hex(0x58E0B0), far: hex(0x0E2A3E), mid: hex(0x173F54), near: hex(0x9EC6DA), glow: Palette.mint } };
      case "flight":
        return { id, ...{ skyTop: hex(0x10245A), skyBottom: hex(0xE59A7A), ground: hex(0xF2F6FB), groundDark: hex(0xB7C6DE), groundDetail: hex(0x8FA4C6), far: hex(0x56628F), mid: hex(0x8C7FA6), near: hex(0xF5F0F4), glow: Palette.gold } };
      case "gates":
        return { id, ...{ skyTop: hex(0x1A0F24), skyBottom: hex(0x5B2A3A), ground: hex(0xB0412E), groundDark: hex(0x7A2A20), groundDetail: hex(0xE8C170), far: hex(0x3A1D2E), mid: hex(0x5A2E2A), near: hex(0x7B4A2E), glow: Palette.windowGlow } };
      case "wrapping":
        return { id, ...{ skyTop: hex(0x2A1238), skyBottom: hex(0x7A3A6A), ground: hex(0x3E8E6A), groundDark: hex(0x276249), groundDetail: hex(0xF2C14E), far: hex(0x4A2050), mid: hex(0x6B2F55), near: hex(0xC94F6D), glow: Palette.gold } };
      case "hangar":
        return { id, ...{ skyTop: hex(0x0D1424), skyBottom: hex(0x3C4A66), ground: hex(0x8A5A3A), groundDark: hex(0x5E3C26), groundDetail: hex(0xC9A36B), far: hex(0x222E46), mid: hex(0x3A4560), near: hex(0x9C2F2F), glow: Palette.windowGlow } };
      case "santa":
        return { id, ...{ skyTop: hex(0x1C0B1A), skyBottom: hex(0x6E2A2A), ground: hex(0x9C6B44), groundDark: hex(0x6B4529), groundDetail: hex(0xE3B66A), far: hex(0x3B1626), mid: hex(0x5E2230), near: hex(0x2F6B45), glow: Palette.gold } };
      default: return { id: "village", ...{ skyTop: hex(0x1B2A5C), skyBottom: hex(0x6A5A9E), ground: hex(0xA0673E), groundDark: hex(0x7A4A2A), groundDetail: hex(0xC98A55), far: hex(0x34407A), mid: hex(0x4A3B6E), near: hex(0xDCE8F7), glow: Palette.windowGlow } };
    }
  },
};
