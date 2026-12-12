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
