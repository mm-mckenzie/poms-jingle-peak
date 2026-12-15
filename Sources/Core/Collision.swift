import Foundation

public struct Body {
    public var box: AABB
    public var vel: Vec2
    public var onGround = false
    public var groundTile: Tile? = nil
    public init(box: AABB, vel: Vec2 = .zero) { self.box = box; self.vel = vel }
}

public struct CollisionResult {
    public var landed = false, hitCeiling = false, hitWall = false, touchedSpikes = false
    public var smashed: [(Int, Int)] = []
    public init() {}
}

public enum Collision {
    static let eps = 1e-6

    static func cellRange(_ lo: Double, _ hi: Double) -> ClosedRange<Int> {
        let a = Int(floor(lo / Tuning.tile))
        let b = Int(floor((hi - eps) / Tuning.tile))
        return a...max(a, b)
    }

    /// Moves a body through the tile map, resolving X then Y in small substeps
    /// so fast bodies never tunnel through one-tile walls or floors.
    @discardableResult
    public static func move(_ b: inout Body, dt: Double, map: inout TileMap,
                            dropThrough: Bool = false, smash: Bool = false, stomp: Bool = false) -> CollisionResult {
        var r = CollisionResult()
        let maxMove = max(abs(b.vel.x), abs(b.vel.y)) * dt
        let n = max(1, Int(ceil(maxMove / Tuning.maxSubstepMove)))
        let sdt = dt / Double(n)
        for _ in 0..<n {
            // X axis
            let sx = b.vel.x * sdt
            if sx != 0 {
                b.box.x += sx
                for row in cellRange(b.box.minY, b.box.maxY) {
                    for col in cellRange(b.box.minX, b.box.maxX) {
                        let t = map.tile(col, row)
                        guard t.isSolid else { continue }
                        if smash && t == .breakable {
                            map.set(col, row, .empty); r.smashed.append((col, row)); continue
                        }
                        let cell = map.cellRect(col, row)
                        guard b.box.intersects(cell) else { continue }
                        if sx > 0 { b.box.x = cell.minX - b.box.w } else { b.box.x = cell.maxX }
                        b.vel.x = 0; r.hitWall = true
                    }
                }
            }
            // Y axis
            let sy = b.vel.y * sdt
            if sy != 0 {
                let prevBottom = b.box.minY
                b.box.y += sy
                for row in cellRange(b.box.minY, b.box.maxY) {
                    for col in cellRange(b.box.minX, b.box.maxX) {
                        let t = map.tile(col, row)
                        let cell = map.cellRect(col, row)
                        guard b.box.intersects(cell) else { continue }
                        var blocks = t.isSolid
                        if t == .oneWay && sy < 0 && !dropThrough && prevBottom >= cell.maxY - eps { blocks = true }
                        guard blocks else { continue }
                        if (smash && t == .breakable) || (stomp && sy < 0 && t == .frozen) {
                            map.set(col, row, .empty); r.smashed.append((col, row)); continue
                        }
                        if sy < 0 {
                            b.box.y = cell.maxY; r.landed = true
                        } else {
                            b.box.y = cell.minY - b.box.h; r.hitCeiling = true
                        }
                        b.vel.y = 0
                    }
                }
            }
            if touchesSpikes(b.box, map: map) { r.touchedSpikes = true }
        }
        probeGround(&b, map: map, dropThrough: dropThrough)
        return r
    }

    /// Spike hurtbox is the lower 60% of the spike tile.
    static func touchesSpikes(_ box: AABB, map: TileMap) -> Bool {
        for row in cellRange(box.minY, box.maxY) {
            for col in cellRange(box.minX, box.maxX) where map.tile(col, row) == .spikes {
                let c = map.cellRect(col, row)
                if box.intersects(AABB(x: c.x + 6, y: c.y, w: c.w - 12, h: c.h * 0.6)) { return true }
            }
        }
        return false
    }

    static func probeGround(_ b: inout Body, map: TileMap, dropThrough: Bool) {
        b.onGround = false; b.groundTile = nil
        guard b.vel.y <= 0 else { return }
        let probe = AABB(x: b.box.x, y: b.box.y - 1, w: b.box.w, h: 1)
        let row = Int(floor((b.box.minY - 0.5) / Tuning.tile))
        for col in cellRange(probe.minX, probe.maxX) {
            let t = map.tile(col, row)
            let top = map.cellRect(col, row).maxY
            guard abs(b.box.minY - top) < 0.01 else { continue }
            if t.isSolid || (t == .oneWay && !dropThrough) {
                b.onGround = true
                if b.groundTile == nil || t == .solid { b.groundTile = t }
            }
        }
    }
}
