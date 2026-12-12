import Foundation

/// One frame of player intent, device-agnostic.
public struct InputState: Equatable {
    public var moveX = 0.0, moveY = 0.0
    public var jumpHeld = false, rollHeld = false, whipHeld = false, pauseHeld = false
    public var jumpPressed = false, rollPressed = false, whipPressed = false, pausePressed = false
    /// W/Up and S/Down: extra jump and roll keys. Pom decides when they count (on ropes holding Up climbs or hangs on; Down
    /// stays "drop through" on one-way platforms), and menus ignore them.
    public var altJumpHeld = false, altRollHeld = false
    public var altJumpPressed = false, altRollPressed = false
    public init() {}

    /// Combine two devices: the stronger axis wins, buttons OR together.
    public static func merged(_ a: InputState, _ b: InputState) -> InputState {
        var m = InputState()
        m.moveX = abs(a.moveX) >= abs(b.moveX) ? a.moveX : b.moveX
        m.moveY = abs(a.moveY) >= abs(b.moveY) ? a.moveY : b.moveY
        m.jumpHeld = a.jumpHeld || b.jumpHeld
        m.rollHeld = a.rollHeld || b.rollHeld
        m.whipHeld = a.whipHeld || b.whipHeld
        m.pauseHeld = a.pauseHeld || b.pauseHeld
        m.altJumpHeld = a.altJumpHeld || b.altJumpHeld
        m.altRollHeld = a.altRollHeld || b.altRollHeld
        return m
    }

    /// Fill the *Pressed flags from held-state transitions.
    public func withEdges(previous p: InputState) -> InputState {
        var s = self
        s.jumpPressed = jumpHeld && !p.jumpHeld
        s.rollPressed = rollHeld && !p.rollHeld
        s.whipPressed = whipHeld && !p.whipHeld
        s.pausePressed = pauseHeld && !p.pauseHeld
        s.altJumpPressed = altJumpHeld && !p.altJumpHeld
        s.altRollPressed = altRollHeld && !p.altRollHeld
        return s
    }
}
