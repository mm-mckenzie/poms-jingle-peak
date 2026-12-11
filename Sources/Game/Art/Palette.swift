import SpriteKit

extension SKColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                  blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
    }
}

/// The festive color set every piece of art draws from.
enum Palette {
    static let snowWhite = SKColor(hex: 0xF6FBFF)
    static let snowShadow = SKColor(hex: 0xC9DDF2)
    static let outline = SKColor(hex: 0x2B2440)
    static let pomRed = SKColor(hex: 0xE23B3B)
    static let scarfWhite = SKColor(hex: 0xFFF4E6)
    static let carrot = SKColor(hex: 0xFF8A2B)
    static let coal = SKColor(hex: 0x2E2A33)
    static let gold = SKColor(hex: 0xFFC83D)
    static let pine = SKColor(hex: 0x1F7A4D)
    static let holly = SKColor(hex: 0x2FA35A)
    static let candyRed = SKColor(hex: 0xE8414E)
    static let nightSky = SKColor(hex: 0x1B2A5C)
    static let dusk = SKColor(hex: 0x3D4C8F)
    static let windowGlow = SKColor(hex: 0xFFD27A)
    static let ice = SKColor(hex: 0x9FD8F5)
    static let iceDeep = SKColor(hex: 0x5BA8D8)
    static let gingerbread = SKColor(hex: 0xB86B3A)
    static let icing = SKColor(hex: 0xFFFFFF)
    static let wood = SKColor(hex: 0x7A4A2A)
    static let mint = SKColor(hex: 0x7FE0C0)
    static let cloud = SKColor(hex: 0x8FA3C7)
    static let cloudDark = SKColor(hex: 0x5D6F96)
    static let berry = SKColor(hex: 0xC8102E)
    static let navy = SKColor(hex: 0x24305E)
    static let cake = SKColor(hex: 0x7B4A2A)
}
