import SpriteKit

/// Per-level look: sky, ground colors, and decoration set.
struct Theme {
    let id: String
    let skyTop: SKColor, skyBottom: SKColor
    let ground: SKColor, groundDark: SKColor, groundDetail: SKColor
    let far: SKColor, mid: SKColor, near: SKColor
    let glow: SKColor

    static func named(_ id: String) -> Theme {
        switch id {
        case "caverns":
            return Theme(id: id, skyTop: SKColor(hex: 0x1A1440), skyBottom: SKColor(hex: 0x3B2466),
                         ground: SKColor(hex: 0xF3D7E6), groundDark: SKColor(hex: 0xD98CB0), groundDetail: Palette.candyRed,
                         far: SKColor(hex: 0x2A1E55), mid: SKColor(hex: 0x3E2B74), near: SKColor(hex: 0x553C8E), glow: Palette.mint)
        case "ridge":
            return Theme(id: id, skyTop: SKColor(hex: 0x0E1838), skyBottom: SKColor(hex: 0x3D4C8F),
                         ground: SKColor(hex: 0x6F7FA8), groundDark: SKColor(hex: 0x4E5C82), groundDetail: SKColor(hex: 0x8D9CC2),
                         far: SKColor(hex: 0x27345F), mid: SKColor(hex: 0x1E4A45), near: SKColor(hex: 0xBFD3EE), glow: Palette.windowGlow)
        case "woods":
            return Theme(id: id, skyTop: SKColor(hex: 0x10243F), skyBottom: SKColor(hex: 0x3A6E7C),
                         ground: SKColor(hex: 0x4C8A78), groundDark: SKColor(hex: 0x2F6657), groundDetail: SKColor(hex: 0x74B39B),
                         far: SKColor(hex: 0x1F4457), mid: SKColor(hex: 0x1B5147), near: SKColor(hex: 0xC8EBE2), glow: Palette.mint)
        case "toyworks":
            return Theme(id: id, skyTop: SKColor(hex: 0x2A1230), skyBottom: SKColor(hex: 0x8A3F45),
                         ground: SKColor(hex: 0xB5493F), groundDark: SKColor(hex: 0x86302E), groundDetail: Palette.gold,
                         far: SKColor(hex: 0x4A2145), mid: SKColor(hex: 0x6B3150), near: SKColor(hex: 0x3B1B38), glow: Palette.windowGlow)
        case "summit":
            return Theme(id: id, skyTop: SKColor(hex: 0x081026), skyBottom: SKColor(hex: 0x2B5C8A),
                         ground: SKColor(hex: 0x8296C4), groundDark: SKColor(hex: 0x5A6C9C), groundDetail: SKColor(hex: 0xA9BCE4),
                         far: SKColor(hex: 0x1C2F5C), mid: SKColor(hex: 0x1C4560), near: SKColor(hex: 0xD6E6FA), glow: Palette.ice)
        case "treetop":
            return Theme(id: id, skyTop: SKColor(hex: 0x070B22), skyBottom: SKColor(hex: 0x1B2A5C),
                         ground: SKColor(hex: 0x2F7D4F), groundDark: SKColor(hex: 0x1D5A37), groundDetail: Palette.gold,
                         far: SKColor(hex: 0x14224A), mid: SKColor(hex: 0x1F5C3E), near: SKColor(hex: 0x2A6E4A), glow: Palette.gold)
        case "boughs":
            return Theme(id: id, skyTop: SKColor(hex: 0x16305A), skyBottom: SKColor(hex: 0x3F7C86),
                         ground: SKColor(hex: 0x2E8455), groundDark: SKColor(hex: 0x1D5E3B), groundDetail: SKColor(hex: 0x57B77F),
                         far: SKColor(hex: 0x1F5260), mid: SKColor(hex: 0x5A4038), near: SKColor(hex: 0x1F6B4C), glow: Palette.windowGlow)
        case "candles":
            return Theme(id: id, skyTop: SKColor(hex: 0x2B1A3E), skyBottom: SKColor(hex: 0xA3583F),
                         ground: SKColor(hex: 0x3B7F4A), groundDark: SKColor(hex: 0x285A35), groundDetail: SKColor(hex: 0x6FB06A),
                         far: SKColor(hex: 0x5B3145), mid: SKColor(hex: 0x5E3A30), near: SKColor(hex: 0x3B5A35), glow: Palette.windowGlow)
        case "hollow":
            return Theme(id: id, skyTop: SKColor(hex: 0x22130F), skyBottom: SKColor(hex: 0x4A2C1E),
                         ground: SKColor(hex: 0x94613A), groundDark: SKColor(hex: 0x6B4227), groundDetail: SKColor(hex: 0xC08A58),
                         far: SKColor(hex: 0x3A2118), mid: SKColor(hex: 0x55351F), near: SKColor(hex: 0x6B4527), glow: Palette.mint)
        case "lights":
            return Theme(id: id, skyTop: SKColor(hex: 0x0B1034), skyBottom: SKColor(hex: 0x3A2C78),
                         ground: SKColor(hex: 0x27705A), groundDark: SKColor(hex: 0x184C40), groundDetail: SKColor(hex: 0x4DA98A),
                         far: SKColor(hex: 0x1E2560), mid: SKColor(hex: 0x43344F), near: SKColor(hex: 0x1B5350), glow: Palette.gold)
        case "frost":
            return Theme(id: id, skyTop: SKColor(hex: 0x0F2A4A), skyBottom: SKColor(hex: 0x79B4D6),
                         ground: SKColor(hex: 0x5E9FA8), groundDark: SKColor(hex: 0x3E7784), groundDetail: SKColor(hex: 0xA6DDE2),
                         far: SKColor(hex: 0x3A6C92), mid: SKColor(hex: 0x5B6A86), near: SKColor(hex: 0x6FA9B5), glow: Palette.ice)
        case "crown":
            return Theme(id: id, skyTop: SKColor(hex: 0x060920), skyBottom: SKColor(hex: 0x35246B),
                         ground: SKColor(hex: 0x2C7A52), groundDark: SKColor(hex: 0x1A5338), groundDetail: SKColor(hex: 0x5FC08A),
                         far: SKColor(hex: 0x1A1E52), mid: SKColor(hex: 0x3D2E48), near: SKColor(hex: 0x1D5A45), glow: Palette.gold)
        case "crooked":
            return Theme(id: id, skyTop: SKColor(hex: 0x12062A), skyBottom: SKColor(hex: 0x4B2378),
                         ground: SKColor(hex: 0x2A6650), groundDark: SKColor(hex: 0x183F36), groundDetail: SKColor(hex: 0x7FC7A0),
                         far: SKColor(hex: 0x24103F), mid: SKColor(hex: 0x2D4A4A), near: SKColor(hex: 0x2A5A48), glow: TreeArt.gloomGlow)
        // World 3, the road north.
        case "frozenSea":
            return Theme(id: id, skyTop: SKColor(hex: 0x0B1E3D), skyBottom: SKColor(hex: 0x6C9CC8),
                         ground: SKColor(hex: 0xDDEFFA), groundDark: SKColor(hex: 0x8FC1DE), groundDetail: SKColor(hex: 0x5C93BE),
                         far: SKColor(hex: 0x2B4E7A), mid: SKColor(hex: 0x1D5D86), near: SKColor(hex: 0xBFE2F5), glow: Palette.ice)
        case "tundra":
            return Theme(id: id, skyTop: SKColor(hex: 0x1E2440), skyBottom: SKColor(hex: 0x8E93B0),
                         ground: SKColor(hex: 0xEDEFF5), groundDark: SKColor(hex: 0xA9AEC6), groundDetail: SKColor(hex: 0x7C8263),
                         far: SKColor(hex: 0x4A5276), mid: SKColor(hex: 0x6A6F8F), near: SKColor(hex: 0xD3D7E6), glow: Palette.windowGlow)
        case "aurora":
            return Theme(id: id, skyTop: SKColor(hex: 0x030A1F), skyBottom: SKColor(hex: 0x123A4E),
                         ground: SKColor(hex: 0xCFE6F2), groundDark: SKColor(hex: 0x7FA8C4), groundDetail: SKColor(hex: 0x58E0B0),
                         far: SKColor(hex: 0x0E2A3E), mid: SKColor(hex: 0x173F54), near: SKColor(hex: 0x9EC6DA), glow: Palette.mint)
        case "flight":
            return Theme(id: id, skyTop: SKColor(hex: 0x10245A), skyBottom: SKColor(hex: 0xE59A7A),
                         ground: SKColor(hex: 0xF2F6FB), groundDark: SKColor(hex: 0xB7C6DE), groundDetail: SKColor(hex: 0x8FA4C6),
                         far: SKColor(hex: 0x56628F), mid: SKColor(hex: 0x8C7FA6), near: SKColor(hex: 0xF5F0F4), glow: Palette.gold)
        case "gates":
            return Theme(id: id, skyTop: SKColor(hex: 0x1A0F24), skyBottom: SKColor(hex: 0x5B2A3A),
                         ground: SKColor(hex: 0xB0412E), groundDark: SKColor(hex: 0x7A2A20), groundDetail: SKColor(hex: 0xE8C170),
                         far: SKColor(hex: 0x3A1D2E), mid: SKColor(hex: 0x5A2E2A), near: SKColor(hex: 0x7B4A2E), glow: Palette.windowGlow)
        case "wrapping":
            return Theme(id: id, skyTop: SKColor(hex: 0x2A1238), skyBottom: SKColor(hex: 0x7A3A6A),
                         ground: SKColor(hex: 0x3E8E6A), groundDark: SKColor(hex: 0x276249), groundDetail: SKColor(hex: 0xF2C14E),
                         far: SKColor(hex: 0x4A2050), mid: SKColor(hex: 0x6B2F55), near: SKColor(hex: 0xC94F6D), glow: Palette.gold)
        case "hangar":
            return Theme(id: id, skyTop: SKColor(hex: 0x0D1424), skyBottom: SKColor(hex: 0x3C4A66),
                         ground: SKColor(hex: 0x8A5A3A), groundDark: SKColor(hex: 0x5E3C26), groundDetail: SKColor(hex: 0xC9A36B),
                         far: SKColor(hex: 0x222E46), mid: SKColor(hex: 0x3A4560), near: SKColor(hex: 0x9C2F2F), glow: Palette.windowGlow)
        case "santa":
            return Theme(id: id, skyTop: SKColor(hex: 0x1C0B1A), skyBottom: SKColor(hex: 0x6E2A2A),
                         ground: SKColor(hex: 0x9C6B44), groundDark: SKColor(hex: 0x6B4529), groundDetail: SKColor(hex: 0xE3B66A),
                         far: SKColor(hex: 0x3B1626), mid: SKColor(hex: 0x5E2230), near: SKColor(hex: 0x2F6B45), glow: Palette.gold)
        default:
            return Theme(id: "village", skyTop: SKColor(hex: 0x1B2A5C), skyBottom: SKColor(hex: 0x6A5A9E),
                         ground: SKColor(hex: 0xA0673E), groundDark: SKColor(hex: 0x7A4A2A), groundDetail: SKColor(hex: 0xC98A55),
                         far: SKColor(hex: 0x34407A), mid: SKColor(hex: 0x4A3B6E), near: SKColor(hex: 0xDCE8F7), glow: Palette.windowGlow)
        }
    }
}

/// Deterministic pseudo-random from integers (stable decorations).
func hash2(_ a: Int, _ b: Int, _ salt: Int = 0) -> Double {
    var h = UInt64(bitPattern: Int64(a &* 73856093 ^ b &* 19349663 ^ salt &* 83492791))
    h ^= h >> 33; h = h &* 0xff51afd7ed558ccd; h ^= h >> 33; h = h &* 0xc4ceb9fe1a85ec53; h ^= h >> 33
    return Double(h % 10_000) / 10_000
}
