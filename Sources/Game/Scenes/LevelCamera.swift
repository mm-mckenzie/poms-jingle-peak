import CoreGraphics

/// Smooth follow with look-ahead, a vertical dead zone, and level-bounds clamping.
struct LevelCamera {
    var pos = CGPoint(x: 640, y: 360)
    var lookAhead: CGFloat = 0
    var initialized = false
    static let view = CGSize(width: 1280, height: 720)

    mutating func update(target: Vec2, facing: Double, sled: Bool, climb: Bool = false, bounds: CGSize, dt: Double) -> CGPoint {
        let desiredLook = CGFloat(facing) * (sled ? 360 : (climb ? 50 : 180))
        lookAhead += (desiredLook - lookAhead) * CGFloat(min(1, 3 * dt))
        var goal = CGPoint(x: CGFloat(target.x) + lookAhead, y: pos.y)
        let ty = CGFloat(target.y) + (climb ? 150 : 120)
        if ty > pos.y + 80 { goal.y = ty - 80 } else if ty < pos.y - 80 { goal.y = ty + 80 }
        if !initialized { pos = CGPoint(x: CGFloat(target.x), y: ty); initialized = true }
        let k = CGFloat(min(1, 8 * dt))
        pos.x += (goal.x - pos.x) * k
        pos.y += (goal.y - pos.y) * k
        let hw = LevelCamera.view.width / 2, hh = LevelCamera.view.height / 2
        pos.x = min(max(pos.x, hw), max(hw, bounds.width - hw))
        pos.y = min(max(pos.y, hh), max(hh, bounds.height + 128 - hh))
        return pos
    }
}
