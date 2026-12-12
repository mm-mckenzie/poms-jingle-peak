/// Geometry of a vertical menu: row i is centered at y = -i * spacing. Used for mouse hit-testing.
public struct MenuLayout {
    public let count: Int, spacing: Double, halfWidth: Double
    public init(count: Int, spacing: Double, halfWidth: Double) { self.count = count; self.spacing = spacing; self.halfWidth = halfWidth }

    /// The row under a point in the menu's own coordinates, or nil when it misses.
    public func row(x: Double, y: Double) -> Int? {
        guard abs(x) <= halfWidth else { return nil }
        let r = Int((-y / spacing).rounded())
        return r >= 0 && r < count && abs(-y - Double(r) * spacing) <= spacing / 2 ? r : nil
    }
}
