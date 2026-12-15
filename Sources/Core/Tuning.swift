import Foundation

/// Every gameplay feel constant lives here (pixels, seconds).
public enum Tuning {
    public static let tile = 64.0
    public static let step = 1.0 / 120.0
    public static let maxFrameAccum = 0.25
    public static let gravity = 3600.0
    public static let maxFall = 1500.0
    /// Jingle Boots: the dive, and the spring off an enemy stomped that way.
    public static let stompVel = 1500.0
    /// The little plane: how wide the screen it must stay on is, and how quickly it steers.
    public static let planeView = 1280.0
    public static let planeSteer = 300.0
    public static let planeClimb = 420.0
    public static let stompBounceVel = 1400.0
    public static let runMax = 520.0
    public static let groundAccel = 4200.0
    public static let groundDecel = 5000.0
    public static let airAccel = 3000.0
    public static let iceAccel = 900.0
    public static let iceDecel = 300.0
    public static let jumpVel = 1250.0
    public static let jumpCutMul = 0.45
    public static let coyote = 0.10
    public static let jumpBuffer = 0.12
    public static let rollSpeed = 760.0
    public static let rollTime = 0.45
    public static let rollCooldown = 0.15
    public static let whipTime = 0.20
    public static let whipReach = 72.0
    public static let bounceVel = 1000.0
    public static let bounceHoldVel = 1350.0
    public static let marshmallowVel = 1550.0
    public static let marshmallowHoldVel = 1820.0
    public static let invuln = 1.2
    public static let maxHearts = 3
    public static let pomSize = (w: 44.0, h: 96.0)
    public static let pomRollSize = (w: 56.0, h: 56.0)
    public static let climbSpeed = 260.0
    public static let climbReach = 48.0
    public static let swingReach = 90.0
    /// Enemies further than this from Pom stand still until he gets near.
    public static let wakeTiles = 22.0
    public static let wakeRows = 14.0
    /// Sticky Mittens: how fast Pom slides while holding on, and the spring off a wall.
    public static let clingSlide = 70.0
    public static let wallJumpX = 440.0
    public static let wallJumpY = 1180.0
    public static let wallLock = 0.12
    public static let swingPush = 3.0
    public static let scarfPuffVel = 1050.0
    public static let scarfGlideFall = 180.0
    public static let sledSpeed = 900.0
    public static let sledAccel = 6000.0
    public static let avalancheSpeed = 820.0
    public static let beltSpeed = 230.0
    public static let maxSubstepMove = 16.0
}
