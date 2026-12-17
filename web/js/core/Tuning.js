// Port of Sources/Core/Tuning.swift: every gameplay feel constant (pixels, seconds).
export const Tuning = Object.freeze({
  tile: 64.0, step: 1.0 / 120.0, maxFrameAccum: 0.25, gravity: 3600.0, maxFall: 1500.0,
  stompVel: 1500.0, planeView: 1280.0, planeSteer: 300.0, planeClimb: 420.0, stompBounceVel: 1400.0,
  runMax: 520.0, groundAccel: 4200.0, groundDecel: 5000.0, airAccel: 3000.0, iceAccel: 900.0, iceDecel: 300.0,
  jumpVel: 1250.0, jumpCutMul: 0.45, coyote: 0.10, jumpBuffer: 0.12, rollSpeed: 760.0, rollTime: 0.45,
  rollCooldown: 0.15, whipTime: 0.20, whipReach: 72.0, bounceVel: 1000.0, bounceHoldVel: 1350.0,
  marshmallowVel: 1550.0, marshmallowHoldVel: 1820.0, invuln: 1.2, maxHearts: 3,
  pomSize: Object.freeze({ w: 44.0, h: 96.0 }), pomRollSize: Object.freeze({ w: 56.0, h: 56.0 }),
  climbSpeed: 260.0, climbReach: 48.0, swingReach: 90.0, wakeTiles: 22.0, wakeRows: 14.0,
  clingSlide: 70.0, wallJumpX: 440.0, wallJumpY: 1180.0, wallLock: 0.12, swingPush: 3.0,
  scarfPuffVel: 1050.0, scarfGlideFall: 180.0, sledSpeed: 900.0, sledAccel: 6000.0, avalancheSpeed: 820.0,
  beltSpeed: 230.0, maxSubstepMove: 16.0,
});
