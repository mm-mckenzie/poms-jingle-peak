import Foundation

/// 2D vector in world pixels (y up).
public struct Vec2: Equatable, Codable {
    public var x: Double
    public var y: Double
    public init(x: Double, y: Double) { self.x = x; self.y = y }
    public static let zero = Vec2(x: 0, y: 0)
    public static func + (a: Vec2, b: Vec2) -> Vec2 { Vec2(x: a.x + b.x, y: a.y + b.y) }
    public static func - (a: Vec2, b: Vec2) -> Vec2 { Vec2(x: a.x - b.x, y: a.y - b.y) }
    public static func * (a: Vec2, s: Double) -> Vec2 { Vec2(x: a.x * s, y: a.y * s) }
    public var length: Double { (x * x + y * y).squareRoot() }
}

/// Axis-aligned box, bottom-left origin.
public struct AABB: Equatable {
    public var x: Double, y: Double, w: Double, h: Double
    public init(x: Double, y: Double, w: Double, h: Double) { self.x = x; self.y = y; self.w = w; self.h = h }
    public var minX: Double { x }
    public var maxX: Double { x + w }
    public var minY: Double { y }
    public var maxY: Double { y + h }
    public var center: Vec2 { Vec2(x: x + w / 2, y: y + h / 2) }
    /// Strict overlap; boxes that only touch edges do not intersect.
    public func intersects(_ o: AABB) -> Bool {
        minX < o.maxX && maxX > o.minX && minY < o.maxY && maxY > o.minY
    }
    public func offsetBy(_ d: Vec2) -> AABB { AABB(x: x + d.x, y: y + d.y, w: w, h: h) }
}
