import Foundation

public enum Tile: Character {
    case empty = ".", solid = "#", oneWay = "=", ice = "I", breakable = "B", spikes = "^", beltRight = ">", beltLeft = "<"
    /// Frozen block: solid until a Jingle Boots stomp smashes it.
    case frozen = "F"
    public var isSolid: Bool { self == .solid || self == .ice || self == .breakable || self == .frozen || isBelt }
    public var isBelt: Bool { self == .beltRight || self == .beltLeft }
    /// How fast the surface carries whoever stands on it (px/s).
    public var drift: Double { self == .beltRight ? Tuning.beltSpeed : (self == .beltLeft ? -Tuning.beltSpeed : 0) }
    public var isSlippery: Bool { self == .ice }
}

public enum TileMapError: Error, Equatable {
    case unknownChar(Character, line: Int)
    case empty
}

/// Grid of tiles. Row 0 is the bottom row (the ASCII file's last line).
public struct TileMap {
    public let width: Int
    public let height: Int
    private var cells: [Tile]   // row-major, row 0 = bottom

    public init(ascii: String) throws {
        var lines = ascii.split(separator: "\n", omittingEmptySubsequences: false).map { String($0).replacingOccurrences(of: "\r", with: "") }
        while let last = lines.last, last.isEmpty { lines.removeLast() }
        guard !lines.isEmpty else { throw TileMapError.empty }
        let w = lines.map { $0.count }.max() ?? 0
        let h = lines.count
        var cells = [Tile](repeating: .empty, count: w * h)
        for (i, line) in lines.enumerated() {
            let row = h - 1 - i
            for (col, ch) in line.enumerated() {
                guard let t = Tile(rawValue: ch) else { throw TileMapError.unknownChar(ch, line: i + 1) }
                cells[row * w + col] = t
            }
        }
        self.width = w; self.height = h; self.cells = cells
    }

    /// Outside left/right edges is solid wall; below and above is empty.
    public func tile(_ col: Int, _ row: Int) -> Tile {
        if col < 0 || col >= width { return .solid }
        if row < 0 || row >= height { return .empty }
        return cells[row * width + col]
    }

    public mutating func set(_ col: Int, _ row: Int, _ t: Tile) {
        guard col >= 0, col < width, row >= 0, row < height else { return }
        cells[row * width + col] = t
    }

    public func cellRect(_ col: Int, _ row: Int) -> AABB {
        AABB(x: Double(col) * Tuning.tile, y: Double(row) * Tuning.tile, w: Tuning.tile, h: Tuning.tile)
    }

    public var pixelWidth: Double { Double(width) * Tuning.tile }
    public var pixelHeight: Double { Double(height) * Tuning.tile }
}
