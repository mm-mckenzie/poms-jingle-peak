import Foundation

/// Simple damped pendulum. angle 0 = hanging straight down, positive = swung right.
public struct Pendulum: Equatable {
    public var angle: Double
    public var angVel: Double
    public let length: Double
    public init(angle: Double, angVel: Double, length: Double) {
        self.angle = angle; self.angVel = angVel; self.length = length
    }

    /// `push` is player input in -1...1; Tuning.swingPush is an angular acceleration (rad/s²).
    public mutating func step(dt: Double, push: Double) {
        let acc = -(Tuning.gravity / length) * sin(angle) + push * Tuning.swingPush * cos(angle)
        angVel += acc * dt
        angVel *= max(0, 1 - 0.2 * dt)
        angle += angVel * dt
        angle = min(max(angle, -1.35), 1.35)
    }

    public func tip(anchor: Vec2) -> Vec2 {
        Vec2(x: anchor.x + length * sin(angle), y: anchor.y - length * cos(angle))
    }

    /// Linear velocity of the tip.
    public var tipVelocity: Vec2 { Vec2(x: length * angVel * cos(angle), y: length * angVel * sin(angle)) }
}

public struct Rope {
    public enum Kind: String { case climb, swing }
    public let kind: Kind
    /// Top end of the rope, in pixels.
    public let anchor: Vec2
    public let length: Double
    public var pendulum: Pendulum

    public init(kind: Kind, anchor: Vec2, length: Double) {
        self.kind = kind; self.anchor = anchor; self.length = length
        self.pendulum = Pendulum(angle: 0, angVel: 0, length: length)
    }

    /// Ropes from level data (tile units) to pixels: `at` is the top tile; anchor at its top-center.
    public init?(spec: LevelData.RopeSpec) {
        guard let k = Kind(rawValue: spec.kind), spec.at.count >= 2 else { return nil }
        self.init(kind: k,
                  anchor: Vec2(x: (spec.at[0] + 0.5) * Tuning.tile, y: (spec.at[1] + 1) * Tuning.tile),
                  length: spec.length * Tuning.tile)
    }
}
