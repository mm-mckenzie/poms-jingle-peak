# Pom's Jingle Peak Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the festive snowman platformer "Pom's Jingle Peak" (4 levels, 2 sectional powerups, 1 boss) as a native macOS app and ship it as a drag-to-install `.dmg`.

**Architecture:** Two layers. `Sources/Core` is a pure-Swift (Foundation only) simulation — tile maps, level data, physics, Pom, actors, powerups, boss, session rules, saves — fully unit-tested headlessly. `Sources/Game` is the AppKit + SpriteKit + GameController + AVFoundation shell that reads Core state each frame and draws it, plays audio, and feeds input. Content (worlds, levels) is data in `Resources/`, and actors are created by string id through a registry, so new worlds are added as files.

**Tech Stack:** Swift 6.4 (`swiftc`, Swift 5 language mode), SpriteKit, AppKit, GameController, AVFoundation; bash scripts; `iconutil`, `codesign`, `hdiutil`. No Xcode project, no SwiftPM, no downloads.

**Spec:** `docs/superpowers/specs/2026-12-10-poms-jingle-peak-design.md`

## Global Constraints

- Nothing is downloaded or installed. Only Command Line Tools binaries already on the Mac (`swiftc`, `lipo`, `codesign`, `iconutil`, `hdiutil`, `sips`, `screencapture`).
- `swift test`, XCTest and Swift Testing do **not** work here (verified). Tests are a plain executable built by `test.sh` from `Sources/Core` + `Tests/`.
- Minimum macOS 13. Universal binary arm64 + x86_64 (verified that x86_64 links; the `libswiftCompatibilityPacks` warning is harmless).
- App name exactly `Pom's Jingle Peak`; bundle id `local.pomsjinglepeak`; executable `PomsJinglePeak`.
- Save path `~/Library/Application Support/PomsJinglePeak/save.json`, schema version `1`.
- Logical resolution 1280×720, aspect-fit, resizable, fullscreen. Tile size 64 px. Fixed simulation step 1/120 s.
- `Sources/Core` imports only Foundation. No SpriteKit/AppKit there.
- All art drawn in code; all audio synthesized in code; no image/audio asset files except the generated `.icns`.
- Every gameplay screen and menu shows falling snow.
- Originality: no Donkey Kong elements (apes, barrels, bananas, letter collectibles, frozen-island-invasion story). Pom has no black top hat, no pipe. Old Drift is not a green Christmas thief. Music melodies are original — do not quote any existing song, including public-domain carols.
- Difficulty "fair but tough": checkpoints every 30–60 s of play plus at every powerup section start; Golden Ornaments gate hard jumps, progress never does.
- Keyboard: Arrows/WASD move; Space/Z jump; X/Shift roll; C whip; Esc/P pause; Enter confirm. Controller: stick/d-pad move, A jump, X roll, B whip, Menu pause.

## Review Focus

1. **Frame hitch / huge dt** (app un-hidden, window dragged): the sim must clamp accumulated time to 0.25 s and never tunnel Pom or the Rocket Sled through a 1-tile wall or floor. Test in Task 3 (`testHugeDtNoTunnel`, `testSledSpeedNoTunnel`).
2. **Corrupt, empty, or newer-version save file**: game starts with a fresh save, keeps the bad file as `save.json.bad`, never crashes. Test in Task 7 (`testCorruptSaveRecovers`, `testFutureVersionSaveRecovers`).
3. **Death inside vs. after a powerup section**: dying in-section respawns at section start *with* the power; dying after the end marker respawns at the latest checkpoint *without* it. Test in Task 6 (`testPitInSectionRestoresPower`, `testDeathAfterSectionNoPower`).
4. **Controller disconnects mid-level**: game pauses and keyboard keeps working; both devices held at once merge sanely (stronger axis wins, buttons OR). Test in Task 2 (`testInputMerge`); pause-on-disconnect in Task 9.
5. **Launched straight from the mounted read-only DMG / translocated path**: resources load via `Bundle.main`, saves go to Application Support, nothing writes next to the app. Verified in Task 18 by launching from the mounted image.

---

## File Structure

```
build.sh                 compile universal app bundle into build/
test.sh                  compile + run Core tests
package.sh               icon, codesign, dmg into dist/
tools/MakeIcon.swift     renders Pom face PNGs → .iconset
tools/LevelCheck.swift   CLI: runs Reachability on every level, prints report
Resources/worlds.json
Resources/levels/w1-1.txt, w1-1.json … w1-4.txt, w1-4.json
Sources/Core/
  Math.swift             Vec2, AABB
  Tuning.swift           all movement/powerup constants
  TileMap.swift          Tile, TileMap (ASCII parse, queries)
  LevelData.swift        LevelData/WorldManifest Codable, LevelLoader
  Input.swift            InputState (+ merge, edge detection)
  Collision.swift        Body, moveAndCollide
  Rope.swift             Rope, Pendulum
  Player.swift           Pom state machine
  Actors.swift           Actor base class, ActorRegistry
  ActorsEnemies.swift    GrumpyGift, HollyHedgehog, JingleBat, FruitcakeBlob
  ActorsPickups.swift    Peppermint, GoldenOrnament, PowerupGift, Checkpoint, Goal
  ActorsHazards.swift    Avalanche, WindZone, FallingIcicle, GiantSnowball
  Boss.swift             OldDrift brain
  LevelSession.swift     the whole running level: player, actors, rules, events
  SaveData.swift         SaveData, SaveStore
  Reachability.swift     static completability checker
Sources/Game/
  main.swift, AppDelegate.swift, GameView.swift (SKView + fixed-step driver)
  InputManager.swift     keyboard + GCController → InputState
  SceneRouter.swift      switches scenes, owns SaveStore, AudioSystem
  Art/Palette.swift, Art/TextureCache.swift, Art/PomArt.swift, Art/EnemyArt.swift,
  Art/TileArt.swift, Art/PropArt.swift, Art/BackdropArt.swift, Art/Snow.swift, Art/UIArt.swift
  Audio/Synth.swift, Audio/SFX.swift, Audio/Music.swift, Audio/Songs.swift
  Scenes/TitleScene.swift, Scenes/IntroScene.swift, Scenes/MapScene.swift,
  Scenes/LevelScene.swift, Scenes/LevelCamera.swift, Scenes/HUD.swift,
  Scenes/PauseOverlay.swift, Scenes/ResultsScene.swift, Scenes/EndingScene.swift
  Views/ActorViews.swift  kind → SKNode factory + per-frame sync
  Debug.swift             --level / --screenshot / --frames launch flags
Tests/
  main.swift, Harness.swift, MathTests.swift, TileMapTests.swift, LevelDataTests.swift,
  InputTests.swift, CollisionTests.swift, PlayerTests.swift, RopeTests.swift,
  ActorTests.swift, PowerupTests.swift, SessionTests.swift, BossTests.swift,
  SaveTests.swift, ReachabilityTests.swift, ContentTests.swift
```

Coordinates everywhere in Core: world units = pixels, **y up**, origin bottom-left of the level. Tile `(col,row)` has `row 0` at the bottom; the ASCII file's **last line is row 0**.

---

### Task 1: Project scaffold, test harness, math

**Files:**
- Create: `.gitignore` (`build/`, `dist/`, `.DS_Store`), `test.sh`, `Tests/main.swift`, `Tests/Harness.swift`, `Sources/Core/Math.swift`, `Sources/Core/Tuning.swift`, `Tests/MathTests.swift`

**Interfaces:**
- Produces:
  - `func test(_ name: String, _ body: () throws -> Void)`, `func expect(_ c: Bool, _ msg: @autoclosure () -> String = "", file: StaticString = #file, line: UInt = #line)`, `func expectClose(_ a: Double, _ b: Double, tol: Double = 1e-6, …)`; runner prints `PASS n / FAIL n` and exits 1 on any failure.
  - `struct Vec2: Equatable, Codable { var x, y: Double }` with `+ - *(Double)`, `static let zero`.
  - `struct AABB: Equatable { var x, y, w, h: Double }` (bottom-left origin) with `minX maxX minY maxY center`, `intersects(_:) -> Bool` (touching edges = false), `offsetBy(_ d: Vec2) -> AABB`.
  - `enum Tuning` static constants (exact values):
    `tile 64, step 1/120, maxFrameAccum 0.25, gravity 3600, maxFall 1500, runMax 520, groundAccel 4200, groundDecel 5000, airAccel 3000, iceAccel 900, iceDecel 300, jumpVel 1250, jumpCutMul 0.45, coyote 0.10, jumpBuffer 0.12, rollSpeed 760, rollTime 0.45, rollCooldown 0.15, whipTime 0.20, whipReach 72, bounceVel 1000, bounceHoldVel 1350, invuln 1.2, maxHearts 3, pomSize (44,96), pomRollSize (56,56), climbSpeed 260, swingPush 3.0, scarfPuffVel 1050, scarfGlideFall 180, sledSpeed 900, sledAccel 6000, avalancheSpeed 820, maxSubstepMove 16`.

- [ ] **Step 1:** `git init`, add `.gitignore`.
- [ ] **Step 2: Write failing tests** in `Tests/MathTests.swift` as `func runMathTests()` (called from `Tests/main.swift`):
  ```swift
  test("aabbIntersects") {
    let a = AABB(x: 0, y: 0, w: 10, h: 10)
    expect(a.intersects(AABB(x: 5, y: 5, w: 10, h: 10)))
    expect(!a.intersects(AABB(x: 10, y: 0, w: 5, h: 5)))   // touching edge
  }
  test("vecOps") { expect(Vec2(x: 1, y: 2) + Vec2(x: 3, y: 4) == Vec2(x: 4, y: 6)) }
  ```
- [ ] **Step 3:** Write `test.sh`: `mkdir -p build && swiftc -O -o build/tests $(find Sources/Core Tests -name '*.swift') && build/tests`. Run `./test.sh` → expect compile FAIL (types missing).
- [ ] **Step 4:** Implement `Harness.swift`, `Math.swift`, `Tuning.swift`.
- [ ] **Step 5:** `./test.sh` → `PASS 2 / FAIL 0`, exit 0.
- [ ] **Step 6:** Commit `chore: scaffold project, test harness, math`.

### Task 2: Tile map, level data, input state

**Files:**
- Create: `Sources/Core/TileMap.swift`, `Sources/Core/LevelData.swift`, `Sources/Core/Input.swift`; tests `TileMapTests.swift`, `LevelDataTests.swift`, `InputTests.swift`

**Interfaces:**
- Produces:
  - `enum Tile: Character { case empty = ".", solid = "#", oneWay = "=", ice = "I", breakable = "B", spikes = "^" }`; `var isSolid: Bool` (solid, ice, breakable), `var isSlippery: Bool` (ice).
  - `struct TileMap { let width, height: Int; init(ascii: String) throws; func tile(_ col: Int, _ row: Int) -> Tile; mutating func set(_ col: Int, _ row: Int, _ t: Tile); func cellRect(_ col: Int, _ row: Int) -> AABB; var pixelWidth: Double; var pixelHeight: Double }`. Out of bounds: `col < 0 || col >= width` → `.solid` (side walls); `row < 0` or `row >= height` → `.empty` (pits / open sky). Lines shorter than the longest are right-padded with `.`. Unknown char → `TileMapError.unknownChar(Character, line: Int)`.
  - `struct LevelData: Codable` — exactly this JSON schema (tile coords, y from bottom):
    ```json
    { "id": "w1-1", "name": "Gingerbread Village", "theme": "village", "music": "village",
      "snow": 0.6, "start": [2, 3], "goal": [180, 3],
      "checkpoints": [[40, 3]],
      "actors": [{ "type": "grumpyGift", "at": [20, 3], "props": { "range": 4 } }],
      "ropes": [{ "kind": "climb", "at": [30, 10], "length": 5 }, { "kind": "swing", "at": [50, 12], "length": 4 }],
      "sections": [{ "power": "gustScarf", "start": [70, 4], "endX": 110 }],
      "boss": false }
    ```
    `props` is `[String: Double]?`; `ropes`, `sections`, `checkpoints`, `actors` default to `[]` when missing.
  - `struct WorldManifest: Codable { struct Level: Codable { let id: String; let map: [Double] } ; struct World: Codable { let id, name: String; let levels: [Level] }; let worlds: [World] }`.
  - `struct LevelDefinition { let data: LevelData; var map: TileMap }`; `enum LevelLoader { static func load(id: String, dir: URL) throws -> LevelDefinition; static func manifest(dir: URL) throws -> WorldManifest }` reading `dir/levels/<id>.txt|.json`, `dir/worlds.json`.
  - `struct InputState: Equatable { var moveX = 0.0, moveY = 0.0; var jumpHeld = false, rollHeld = false, whipHeld = false, pauseHeld = false; var jumpPressed = false, rollPressed = false, whipPressed = false, pausePressed = false }`; `static func merged(_ a: InputState, _ b: InputState) -> InputState` (axis with larger magnitude wins; bools OR); `func withEdges(previous: InputState) -> InputState` (sets `*Pressed` = held now && not held before).
- [ ] **Step 1: Failing tests:**
  ```swift
  test("asciiBottomRowIsZero") { let m = try TileMap(ascii: "..\n#="); expect(m.tile(0,0) == .solid); expect(m.tile(1,0) == .oneWay); expect(m.tile(0,1) == .empty) }
  test("outOfBounds") { let m = try TileMap(ascii: "#"); expect(m.tile(-1,0) == .solid); expect(m.tile(0,-1) == .empty) }
  test("unknownCharThrows") { do { _ = try TileMap(ascii: "x"); expect(false) } catch {} }
  test("levelJsonDefaults") { /* decode {"id":"a","name":"A","theme":"village","music":"village","snow":1,"start":[0,0],"goal":[1,0],"boss":false} → ropes/sections/actors/checkpoints empty */ }
  test("testInputMerge") { var a = InputState(); a.moveX = -0.3; a.jumpHeld = true; var b = InputState(); b.moveX = 0.9
    let m = InputState.merged(a, b); expect(m.moveX == 0.9); expect(m.jumpHeld) }
  test("edges") { var p = InputState(); p.jumpHeld = true; var n = InputState(); n.jumpHeld = true; expect(!n.withEdges(previous: p).jumpPressed); expect(n.withEdges(previous: InputState()).jumpPressed) }
  ```
- [ ] **Step 2:** `./test.sh` → FAIL (missing types).
- [ ] **Step 3:** Implement the three files.
- [ ] **Step 4:** `./test.sh` → all PASS.
- [ ] **Step 5:** Commit `feat(core): tile map, level data, input state`.

### Task 3: Collision

**Files:** Create `Sources/Core/Collision.swift`, `Tests/CollisionTests.swift`

**Interfaces:**
- Consumes: `TileMap`, `AABB`, `Vec2`, `Tuning`.
- Produces:
  - `struct Body { var box: AABB; var vel: Vec2; var onGround = false; var groundTile: Tile? = nil }`
  - `struct CollisionResult { var landed = false, hitCeiling = false, hitWall = false, touchedSpikes = false; var smashed: [(Int, Int)] = [] }`
  - `enum Collision { static func move(_ b: inout Body, dt: Double, map: inout TileMap, dropThrough: Bool = false, smash: Bool = false) -> CollisionResult }`
- Rules: substep so no substep moves more than `Tuning.maxSubstepMove` px on either axis; resolve X then Y per substep. One-way tiles block only when moving down and the body's previous bottom was ≥ tile top, and not when `dropThrough`. `smash == true` turns `.breakable` tiles touched horizontally or vertically into `.empty` (recorded in `smashed`) instead of blocking. Spikes are non-solid but set `touchedSpikes` on overlap. `onGround`/`groundTile` set from a 1-px probe below after the move.
- [ ] **Step 1: Failing tests:** `testLandsOnFloor` (body falling at −500 onto `#` row lands with `box.minY == 64`, `onGround`, `landed`); `testOneWayFromBelow` (moving up passes through `=`); `testOneWayDropThrough`; `testWallStops`; `testHugeDtNoTunnel` (vel.y −1500, dt 0.25, floor 1 tile thick → still on top of floor); `testSledSpeedNoTunnel` (vel.x 900·4, dt 0.25, 1-tile wall → stopped at wall, `hitWall`); `testSmashBreakable` (smash true, wall of `B` → `smashed.count == 1`, map tile now `.empty`); `testIceGroundTile` (`groundTile == .ice`).
- [ ] **Step 2:** `./test.sh` → FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** `./test.sh` → PASS.
- [ ] **Step 5:** Commit `feat(core): tile collision with substeps, one-way, ice, breakables`.

### Task 4: Pom — movement, roll, whip, hurt, ropes

**Files:** Create `Sources/Core/Rope.swift`, `Sources/Core/Player.swift`, `Tests/PlayerTests.swift`, `Tests/RopeTests.swift`

**Interfaces:**
- Consumes: `Collision.move`, `InputState`, `Tuning`, `LevelData.ropes`.
- Produces:
  - `struct Rope { enum Kind: String { case climb, swing }; let kind: Kind; let anchor: Vec2 /*px, top end*/; let length: Double /*px*/; var pendulum: Pendulum }`
  - `struct Pendulum { var angle: Double /*rad, 0 = straight down*/; var angVel: Double; let length: Double; mutating func step(dt: Double, push: Double); func tip(anchor: Vec2) -> Vec2 }` — `angAcc = -(gravity/length)·sin(angle) + push·Tuning.swingPush/length·cos(angle)`, light damping 0.2/s.
  - `enum PowerKind: String, Codable { case gustScarf, rocketSled }`
  - `enum PomState: Equatable { case normal, rolling(t: Double), climbing(rope: Int), swinging(rope: Int), dead }`
  - `enum PomEvent: Equatable { case jumped, doubleJumped, landed, rolled, whipped, bounced, hurt, died, grabbedRope, releasedRope, smashed(Int) }`
  - `struct Pom { var body: Body; var state: PomState; var facing: Double /*±1*/; var hearts: Int; var invuln: Double; var power: PowerKind?; var puffUsed: Bool; var whipTimer: Double; var gliding: Bool; mutating func step(_ input: InputState, dt: Double, map: inout TileMap, ropes: inout [Rope], windLift: Double) -> [PomEvent]; func whipBox() -> AABB?; mutating func bounce(holdingJump: Bool); mutating func hurt() -> Bool /*false while invuln*/; init(at: Vec2) }`
  - Rope grab: in `.normal` and airborne, overlapping a climb rope's line (±20 px) → `.climbing`; touching a swing rope's tip (within 40 px) → `.swinging` (Pendulum angle set from Pom's position, angVel from Pom's vel.x / length). Jump from swinging launches with the tip's tangential velocity + `jumpVel·0.6` upward. Cannot re-grab the same rope for 0.25 s.
- [ ] **Step 1: Failing tests** (each builds a small ASCII map with floor):
  `testRunAccelCapped` (hold right 2 s → vel.x == 520), `testIceSlides` (on `I`, release input, still moving after 0.5 s; on `#` stopped), `testJumpApexAbout3Tiles` (tap-hold jump; max rise between 200 and 225 px), `testJumpCut` (release after 0.05 s → rise < 120 px), `testCoyote` (walk off ledge, press jump at 0.08 s → `.jumped`; at 0.15 s → no jump), `testJumpBuffer` (press jump 0.1 s before landing → jumps on landing), `testRollSpeedAndHitbox` (`.rolling`, |vel.x| ≥ 760, box size 56×56), `testRollJumpLonger` (roll then jump travels farther horizontally than a standing jump at run speed), `testWhipBoxFacing`, `testHurtInvuln` (hurt → hearts 2, second hurt within 1.2 s returns false), `testThreeHitsDies` (→ `.dead`, `.died` event), `testSpikesHurt`, `testClimbRope` (grab, hold up → y increases at 260 px/s), `testSwingReleaseCarriesMomentum` (swing with push for 1 s, jump → |vel.x| > 300), and in `RopeTests`: `testPendulumSwingsAndDamps`.
- [ ] **Step 2:** `./test.sh` → FAIL.
- [ ] **Step 3:** Implement. Gravity ×0.5 while rising with jump held is **not** used; variable height comes from `jumpCutMul` on release only.
- [ ] **Step 4:** `./test.sh` → PASS.
- [ ] **Step 5:** Commit `feat(core): Pom movement, roll, whip, damage, ropes`.

### Task 5: Actors — registry, enemies, pickups, hazards

**Files:** Create `Sources/Core/Actors.swift`, `ActorsEnemies.swift`, `ActorsPickups.swift`, `ActorsHazards.swift`, `Tests/ActorTests.swift`

**Interfaces:**
- Consumes: `Pom`, `Collision`, `TileMap`, `LevelData.actors`.
- Produces:
  - `protocol ActorWorld: AnyObject { var map: TileMap { get set }; var pom: Pom { get set }; func emit(_ e: SessionEvent); func spawn(_ a: Actor) }` (implemented by `LevelSession` in Task 6).
  - `class Actor { let kind: String; var box: AABB; var vel: Vec2 = .zero; var alive = true; var facing = -1.0; var props: [String: Double]; required init(kind: String, at: Vec2, props: [String: Double]); func update(dt: Double, world: ActorWorld) {}; func pomTouched(world: ActorWorld, stomp: Bool) {}; func whipped(world: ActorWorld) {}; func rolledInto(world: ActorWorld) {}; var isEnemy: Bool { false } }`
  - `enum ActorRegistry { static func register(_ kind: String, _ type: Actor.Type); static func make(kind: String, at tile: [Double], props: [String: Double]?) -> Actor?; static func registerDefaults() }` — tile coords → px; `make` returns nil for unknown kinds (session logs and skips).
  - Kinds (string ids used in level JSON): `grumpyGift` (walks, turns at walls/ledges, props `range` optional; stomp/roll/whip kill), `hollyHedgehog` (walks; stomp hurts Pom, roll/whip kill), `jingleBat` (sine swoop, props `amp` default 96, `period` 2.0; emits `.jingle` 0.6 s before each dive), `fruitcakeBlob` (hops every 1.2 s; first hit spawns two `fruitcakeCrumb` that die in one hit), `peppermint`, `goldenOrnament` (props `index` 0–2), `powerupGift` (props `power` 0 = gustScarf, 1 = rocketSled), `checkpoint`, `goal`, `windZone` (props `w`,`h` tiles, `lift` px/s² default 5200; Pom inside gets that upward accel — only matters when gliding/airborne), `avalanche` (wall at props `startX`, moves at `Tuning.avalancheSpeed` once Pom passes `startX`, until `endX`; touching = instant death), `fallingIcicle` (hangs; drops when Pom is within 2 tiles horizontally, after 0.4 s shake; hurts), `giantSnowball` (boss projectile; Task 8).
  - `enum SessionEvent: Equatable { case pom(PomEvent), collected(String), ornament(Int), checkpoint(Int), powerGained(PowerKind), powerLost, enemyDefeated(String), jingle, levelComplete, bossHit(Int), bossDefeated, respawned }`
- [ ] **Step 1: Failing tests** using a stub `ActorWorld`: `testRegistryUnknownIsNil`, `testGiftTurnsAtLedge`, `testStompGiftBouncesPom` (Pom falling onto gift → gift dead, Pom vel.y ≥ 1000), `testStompHedgehogHurts`, `testRollKillsHedgehog`, `testBlobSplits` (whip blob → 2 crumbs spawned), `testBatJingleBeforeDive`, `testWindZoneLifts`, `testAvalancheKills`, `testIcicleDropsWhenNear`.
- [ ] **Step 2:** FAIL. **Step 3:** Implement. **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(core): actor registry, enemies, pickups, hazards`.

### Task 6: Level session — rules, checkpoints, powerup sections

**Files:** Create `Sources/Core/LevelSession.swift`, `Tests/SessionTests.swift`, `Tests/PowerupTests.swift`

**Interfaces:**
- Consumes: everything above.
- Produces:
  - `final class LevelSession: ActorWorld { init(def: LevelDefinition); var map: TileMap; var pom: Pom; var actors: [Actor]; var ropes: [Rope]; var time: Double; var peppermints: Int; var ornaments: Set<Int>; var completed: Bool; var lastCheckpoint: Vec2; var activeSection: Int?; var events: [SessionEvent] /* cleared at start of each step */; func step(_ input: InputState, dt: Double) }`
  - `step` runs fixed sub-steps of `Tuning.step`, carrying remainder, clamping the accumulated dt to `Tuning.maxFrameAccum`.
  - Section rules: entering x ≥ `section.start.x` while Pom touches that section's `powerupGift` grants power and sets `activeSection`; the section start position becomes the respawn point. Crossing `endX` → `power = nil`, `.powerLost`, respawn point = `endX` column's ground (treated as checkpoint). Rocket Sled: Pom auto-moves right at `sledSpeed`, `smash: true` in collision, roll disabled. Gust Scarf: one `scarfPuffVel` double jump per airtime; holding jump while falling caps fall speed at `scarfGlideFall`.
  - Death (`.dead`, pit below row 0 −2 tiles, avalanche): after 0.8 s, respawn at the current respawn point, hearts full, power restored iff respawning into an active section; actors whose `kind` is an enemy reset to their spawn state; collected peppermints/ornaments stay collected.
  - Reaching `goal` → `completed = true`, `.levelComplete`.
- [ ] **Step 1: Failing tests:** `testCheckpointSetsRespawn`, `testDeathRespawnsFullHearts`, `testGiftGrantsPower`, `testPitInSectionRestoresPower`, `testHitInSectionKeepsPower`, `testDeathAfterSectionNoPower`, `testScarfDoubleJumpOncePerAir`, `testScarfGlideCapsFall`, `testSledAutoRunsAndSmashes`, `testOrnamentKeptAfterDeath`, `testGoalCompletes`, `testClampLongFrame` (step dt 2.0 advances `time` by ≤ 0.25).
- [ ] **Step 2:** FAIL. **Step 3:** Implement. **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(core): level session rules and sectional powerups`.

### Task 7: Boss brain and save data

**Files:** Create `Sources/Core/Boss.swift`, `Sources/Core/SaveData.swift`, `Tests/BossTests.swift`, `Tests/SaveTests.swift`

**Interfaces:**
- Produces:
  - `final class OldDrift: Actor` registered as `oldDrift`. Phases loop: `.icicles` (3 `fallingIcicle` spawned above Pom-relative positions with 0.6 s telegraph) → `.idle(1.0)` → `.snowball` (spawns `giantSnowball` rolling toward Pom along the floor at 380 px/s) → `.idle(1.0)`. `hits: Int`, speed multiplier `[1.0, 1.25, 1.5][hits]`. `giantSnowball` touching Pom hurts; when whipped it reverses at 700 px/s and becomes `returning`; a returning snowball overlapping Old Drift → `hits += 1`, `.bossHit(hits)`, 1.5 s flinch (no attacks). `hits == 3` → `.bossDefeated` then session `completed` after 2.5 s.
  - Boss death rule: Pom death in a level with `"boss": true` restarts the fight (`hits = 0`).
  - `struct SaveData: Codable, Equatable { static let currentVersion = 1; var version = 1; var levels: [String: LevelRecord] = [:]; var settings = Settings(); var seenIntro = false; struct LevelRecord: Codable, Equatable { var cleared = false; var ornaments: [Int] = []; var bestPeppermints = 0 }; struct Settings: Codable, Equatable { var music = 0.7; var sfx = 0.9; var fullscreen = false } }` — decoding tolerates missing keys (custom `init(from:)` using `decodeIfPresent`).
  - `final class SaveStore { init(dir: URL); private(set) var data: SaveData; func save(); func recordClear(level: String, ornaments: Set<Int>, peppermints: Int); func isUnlocked(_ id: String, manifest: WorldManifest) -> Bool /* first level always; else previous in list cleared */ }` — corrupt/empty file or `version > currentVersion` → rename to `save.json.bad`, start fresh. Writes atomically.
- [ ] **Step 1: Failing tests:** `testBossCycleSpawnsIcicles`, `testWhippedSnowballHitsBoss`, `testBossSpeedsUp`, `testThreeHitsDefeats`, `testPomDeathResetsBoss`; `testSaveRoundTrip`, `testCorruptSaveRecovers` (write `"{{"` → fresh data, `save.json.bad` exists), `testFutureVersionSaveRecovers` (version 99), `testMissingKeysTolerated` (`{"version":1}` decodes), `testUnlockOrder`, `testRecordClearKeepsBest` (merges ornaments, keeps max peppermints).
- [ ] **Step 2:** FAIL. **Step 3:** Implement. **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(core): Old Drift boss and versioned save store`.

### Task 8: Reachability checker

**Files:** Create `Sources/Core/Reachability.swift`, `tools/LevelCheck.swift`, `Tests/ReachabilityTests.swift`

**Interfaces:**
- Produces: `struct ReachReport { var goalReachable: Bool; var unreachableOrnaments: [Int]; var unreachablePeppermintCount: Int }`; `enum Reachability { static func check(_ def: LevelDefinition) -> ReachReport }`.
- Algorithm (approximate, not a simulation): nodes = standable cells (empty with 2 empty above-ish for Pom's 96 px, and a solid/oneWay/ice tile below) plus each rope tip/segment. Edges from a standable cell: walk to adjacent standable; jump to any standable cell with `dy ≤ 3` rows and `|dx| ≤ reach(dy)` where `reach` = `{3:2, 2:4, 1:5, 0:5, -1:6, -2:6, ≤-3:7}` cells, with roll-jump adding +1; drop to any cell below within `|dx| ≤ 2 + rowsFallen/2`. Inside a `gustScarf` section: `dy ≤ 6`, reach +5, and wind zone columns connect to any cell up to the zone top. Inside a `rocketSled` section: treat `B` as empty; reach +3. Climb ropes connect every cell along them; swing ropes connect the anchor's reach area to cells within `length + 5` tiles horizontally at the same or lower height. An item is reachable if a reachable node is within 1 cell of it. Start node = `start`.
- `tools/LevelCheck.swift` prints one line per level: `w1-1 goal:OK ornaments:OK(3/3) peppermints:118/120` and exits 1 if any goal or ornament is unreachable. Built by `test.sh` as a second executable and run after the unit tests.
- [ ] **Step 1: Failing tests:** `testFlatReachable`, `testTooHighWallBlocks` (5-row wall → goal unreachable), `testScarfSectionMakesWideGapReachable`, `testClimbRopeConnects`.
- [ ] **Step 2:** FAIL. **Step 3:** Implement + extend `test.sh` to build and run `LevelCheck` against `Resources/` (skip cleanly if no levels yet). **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(core): level reachability checker`.

### Task 9: App shell, input, scene routing, build script

**Files:** Create `build.sh`, `Resources/Info.plist`, `Sources/Game/main.swift`, `AppDelegate.swift`, `GameView.swift`, `InputManager.swift`, `SceneRouter.swift`, `Debug.swift`, placeholder `Scenes/TitleScene.swift`

**Interfaces:**
- Consumes: `InputState`, `SaveStore`, `LevelLoader`.
- Produces:
  - `build.sh [--arm64-only]`: compiles all `Sources/**/*.swift` with `-O -target arm64-apple-macos13` and `-target x86_64-apple-macos13`, `lipo -create`, assembles `build/Pom's Jingle Peak.app/Contents/{MacOS/PomsJinglePeak, Info.plist, Resources/{worlds.json, levels/}}`. Info.plist: `CFBundleName`/`CFBundleDisplayName` `Pom's Jingle Peak`, `CFBundleIdentifier` `local.pomsjinglepeak`, `CFBundleExecutable` `PomsJinglePeak`, `CFBundleShortVersionString` `1.0.0`, `CFBundleVersion` `1`, `LSMinimumSystemVersion` `13.0`, `NSHighResolutionCapable` true, `CFBundleIconFile` `AppIcon`, `LSApplicationCategoryType` `public.app-category.games`, `NSPrincipalClass` `NSApplication`.
  - `final class InputManager { func poll() -> InputState }` — keyboard via `NSEvent.addLocalMonitorForEvents(.keyDown/.keyUp/.flagsChanged)` key-code set; controllers via `GCController.current?.extendedGamepad`; returns `merged(keyboard, pad).withEdges(previous:)`. `var onControllerDisconnected: (() -> Void)?` fired from `.GCControllerDidDisconnect`.
  - `protocol GameScene: SKScene { func tick(input: InputState, dt: Double) }`; `final class SceneRouter { let save: SaveStore; let resources: URL /* Bundle.main.resourceURL */; let audio: AudioSystem?; func show(_ s: GameScene) ; func goTitle(); func goMap(); func goLevel(_ id: String); func goResults(_ r: LevelResult); func goEnding() }` (`AudioSystem` added in Task 12; optional until then).
  - `GameView: SKView` drives `tick` from `SKScene.update` using real dt; window 1280×720 content, `scaleMode = .aspectFit`, min size 640×360, `collectionBehavior .fullScreenPrimary`, Cmd+F / settings toggle fullscreen, Cmd+Q quits.
  - `Debug.swift`: `--level <id>` jumps straight to a level; `--screenshot <path> --frames <n>` runs n frames then writes `view.texture(from: scene)` → PNG via `NSBitmapImageRep` and quits.
- [ ] **Step 1:** Implement; Title placeholder shows text "Pom's Jingle Peak" on a dark blue background.
- [ ] **Step 2:** `./build.sh` → exit 0; `lipo -archs "build/Pom's Jingle Peak.app/Contents/MacOS/PomsJinglePeak"` prints `x86_64 arm64`.
- [ ] **Step 3:** `"build/Pom's Jingle Peak.app/Contents/MacOS/PomsJinglePeak" --screenshot build/shot-title.png --frames 30` → PNG exists, 1280×720 (`sips -g pixelWidth -g pixelHeight`); open it and confirm the title text renders.
- [ ] **Step 4:** `./test.sh` still passes. Commit `feat(game): app shell, input, routing, build script`.

### Task 10: Art system — palette, texture cache, Pom, snow

**Files:** Create `Sources/Game/Art/Palette.swift`, `TextureCache.swift`, `PomArt.swift`, `Snow.swift`

**Interfaces:**
- Produces:
  - `enum Palette` named `SKColor`s: `snowWhite #F6FBFF, snowShadow #C9DDF2, outline #2B2440, pomRed #E23B3B, scarfWhite #FFF4E6, carrot #FF8A2B, coal #2E2A33, gold #FFC83D, pine #1F7A4D, holly #2FA35A, candyRed #E8414E, nightSky #1B2A5C, dusk #3D4C8F, windowGlow #FFD27A`.
  - `final class TextureCache { static let shared; func texture(_ key: String, size: CGSize, draw: (CGContext) -> Void) -> SKTexture }` — draws with CoreGraphics into a 2× bitmap once per key (no `SKView` needed, so it works before a scene exists).
  - Outline rule for all art: dark outline `Palette.outline`, 4 px at 1×, round joins.
  - `final class PomNode: SKNode { func sync(_ pom: Pom, events: [PomEvent], dt: Double) }` — parts as separate sprites (bottom ball, middle ball, head, beanie + pom-pom, scarf with 2 trailing segments, mitten arms, carrot nose, coal eyes/buttons). Animations: run bob, squash on `landed`, stretch on `jumped`, rolled-up single snowball sprite rotating while `.rolling`, scarf whip arc while `whipTimer > 0`, scarf spread wide while `gliding`, sled sprite + spark trail when `power == .rocketSled`, blink every 3–5 s, flicker while `invuln > 0`, snow-chunk particles on `.hurt`, footprints left on snow-topped ground while running (fade after 3 s), small frosty breath puffs while idle.
  - `enum Snow { static func emitter(intensity: Double, size: CGSize, layer: Int) -> SKEmitterNode }` — code-configured flakes (texture from `TextureCache`), layer 0 = far/small/slow, 1 = near/big/fast; birthRate scales with intensity (0…1, blizzard up to 2).
- [ ] **Step 1:** Implement; temporarily show a `PomNode` idle + two snow layers on the title scene.
- [ ] **Step 2:** `./build.sh --arm64-only && <app> --screenshot build/shot-pom.png --frames 120`; open PNG: Pom clearly reads as a snowman with red beanie, striped scarf, carrot nose; no top hat; snow falling.
- [ ] **Step 3:** Commit `feat(art): palette, texture cache, Pom, snow`.

### Task 11: Level rendering, camera, HUD, actor views

**Files:** Create `Sources/Game/Art/TileArt.swift`, `PropArt.swift`, `BackdropArt.swift`, `EnemyArt.swift`, `Views/ActorViews.swift`, `Scenes/LevelScene.swift`, `Scenes/LevelCamera.swift`, `Scenes/HUD.swift`

**Interfaces:**
- Consumes: `LevelSession`, `PomNode`, `Snow`, `TextureCache`.
- Produces:
  - `TileArt.node(for map: TileMap, theme: String) -> SKNode` — static tiles batched by rows into chunked textures (one `SKSpriteNode` per 16×16-tile chunk); snow-capped tops on solid tiles with open sky above, glossy blue ice, cracked-ice breakables, icicle spikes; `func remove(col:row:)` updates a chunk when a breakable is smashed.
  - Themes: `village` (gingerbread houses with lit windows, candy-cane fences, wreaths, string lights), `caverns` (peppermint-striped crystal walls, glowing crystals), `ridge` (pines with lights, prayer-flag-like garlands, distant lit village), `treetop` (giant tree branches, baubles, star at top). `BackdropArt.layers(theme:) -> [SKNode]` 3 parallax layers (factors 0.1, 0.3, 0.6).
  - `ActorViews.make(_ a: Actor) -> SKNode` switch on `kind` (fallback: magenta box + log); `ActorViews.sync(node, actor, dt)`. Enemy art per spec: Grumpy Gift (red box, gold ribbon, angry eyes, little feet), Holly Hedgehog (round, holly-leaf spikes, red berry nose), Jingle Bat (navy wings, gold bell body), Fruitcake Blob (brown cake with candied fruit, white icing drip). Swing ropes drawn as twinkling light strings, climb ropes as tinsel.
  - `LevelCamera { func update(target: Vec2, vel: Vec2, bounds: CGSize, dt: Double) -> CGPoint }` — smooth follow (lerp 8/s), look-ahead 180 px in facing direction, vertical dead zone 80 px, clamp to level bounds; during Rocket Sled sections look-ahead 360 px.
  - `HUD`: hearts (3 snowflake-heart icons), peppermint counter, 3 ornament slots, active-power badge.
  - `LevelScene: SKScene, GameScene` — owns `LevelSession`, calls `session.step`, then syncs nodes, plays `session.events` into audio (no-op until Task 12), routes to results on `completed`, opens pause on `pausePressed` or controller disconnect.
- [ ] **Step 1:** Create a scratch test level `Resources/levels/test.txt/json` containing every tile type, one of each actor, both rope kinds, one section of each power.
- [ ] **Step 2:** Implement; `--level test --screenshot build/shot-level.png --frames 180`; open PNG: tiles, Pom, enemies, HUD, parallax and snow all visible and festive.
- [ ] **Step 3:** Play the test level by hand for ~2 minutes (run, jump, roll, whip, ropes, both powers, die, respawn). Fix anything that feels off by changing `Tuning` only, and re-run `./test.sh` after tuning changes (update test expectations only if the spec's feel targets still hold).
- [ ] **Step 4:** Commit `feat(game): level rendering, camera, HUD, actor views`.

### Task 12: Audio — synth, SFX, music

**Files:** Create `Sources/Game/Audio/Synth.swift`, `SFX.swift`, `Music.swift`, `Songs.swift`

**Interfaces:**
- Produces:
  - `final class AudioSystem { init(); var musicVolume: Float; var sfxVolume: Float; func play(_ sfx: SFXId); func playMusic(_ id: String); func stopMusic() }` on `AVAudioEngine`: 8 `AVAudioPlayerNode`s round-robin for SFX buffers, one `AVAudioSourceNode` running the music sequencer.
  - `enum SFXId { jump, doubleJump, land, roll, whip, bounce, hurt, die, peppermint, ornament, powerGet, powerLose, checkpoint, smash, jingle, bossHit, bossDefeat, menuMove, menuSelect }` — each synthesized once at init (sine/square/noise + ADSR + pitch sweep); bells use 2–3 inharmonic partials.
  - `struct Song { let bpm: Double; let lead: [Note]; let bass: [Note]; let bells: [Note]; let loopBeats: Int }`, `struct Note { let beat: Double; let midi: Int; let len: Double }`. `Songs.all: [String: Song]` with keys `map, village, caverns, ridge, boss, title`. Each 8–16 bars, major key, bouncy; **original melodies, no existing songs (including public-domain carols)**. Sleigh-bell 8th-note shaker on all but `caverns`.
  - `LevelScene` maps `SessionEvent`s to `SFXId`s; scenes call `playMusic` on appear.
- [ ] **Step 1:** Implement. **Step 2:** Launch the app, listen to each song via `--level` on each theme and the title; confirm no clicks/pops, volumes balanced, SFX fire on actions. **Step 3:** Commit `feat(audio): synthesized SFX and festive music`.

### Task 13: Menus and flow — title, intro, map, pause, results, ending, settings

**Files:** Create/replace `Sources/Game/Scenes/TitleScene.swift`, `IntroScene.swift`, `MapScene.swift`, `PauseOverlay.swift`, `ResultsScene.swift`, `EndingScene.swift`, `Sources/Game/Art/UIArt.swift`

**Interfaces:**
- Consumes: `SceneRouter`, `SaveStore`, `WorldManifest`, `AudioSystem`.
- Produces:
  - `UIArt.label(_ text: String, size: CGFloat) -> SKNode` (rounded bold system font `.rounded` design, white fill + outline via stacked offset copies), `UIArt.menu(items: [String]) -> MenuNode` (`MenuNode.move(_ d: Int)`, `selected: Int`, candy-cane selection marker).
  - Title: logo text, Pom idle, snow, "Press Enter / A" → `seenIntro ? goMap() : IntroScene`.
  - Intro card (exact copy): "It's Christmas Eve on Jingle Peak! Pom is carrying the village's presents to the top of the mountain… but grumpy Old Drift has blown up a blizzard. Bring Christmas to the summit!" → sets `seenIntro`.
  - Map: snowy mountain with a path; nodes at `WorldManifest.Level.map` (0–1 normalized) coordinates; locked nodes grey, cleared nodes with a lit lantern; shows "★ n/3" ornaments per level; left/right moves along the path to unlocked nodes, Enter starts.
  - Pause: Resume, Restart Level, Controls (shows the key/controller table from Global Constraints), Settings (Music/SFX volume 0–100% in 10% steps, Fullscreen on/off; saved immediately), Quit to Map.
  - Results: level name, peppermints, ornaments found (3 slots), time; Enter → map. Calls `save.recordClear`.
  - Ending (after boss): "Old Drift got his very first present! The great tree lights up and everyone on Jingle Peak has a merry Christmas. Thanks for playing!" with the lit tree, Pom, Old Drift smiling, extra snow; Enter → map.
- [ ] **Step 1:** Implement. **Step 2:** Manual flow check: fresh save (delete Application Support folder) → title → intro → map (only level 1 open) → play test level path → results → map; pause menu all items; settings persist across relaunch. **Step 3:** Screenshot each screen with `--screenshot`, view them. **Step 4:** Commit `feat(game): menus, map, pause, results, ending`.

### Task 14: Level 1 — Gingerbread Village

**Files:** Create `Resources/levels/w1-1.txt`, `w1-1.json`; Create `Resources/worlds.json` (world `w1` "Jingle Peak", levels `w1-1…w1-4` with map points `[0.12,0.18] [0.38,0.36] [0.62,0.58] [0.85,0.82]`); Create `Tests/ContentTests.swift`

**Interfaces:**
- Consumes: all actor kinds, `theme: "village"`, `music: "village"`, `snow: 0.6`.
- Level beats (left → right, ~170–200 columns, ~20 rows): flat start teaching run/jump → small gaps → first Grumpy Gifts (stomp) → roll-under low chimney gap → a Holly Hedgehog (roll/whip) → climb rope to rooftops → checkpoint → first gentle garland swing over a gap → **Gust Scarf section** (gift pedestal, wind-gust columns between chimneys, glide across a wide gap the scarf is required for) → section end checkpoint → rooftop run with a Jingle Bat → goal (a big delivery chimney with a wreath). 3 Golden Ornaments: one in a hidden nook above the start area reached by jumping up through a one-way platform, marked by a faint sparkle, one above the swing requiring a well-timed release, one at the far edge of the Scarf section's optional high route. ~120 peppermints tracing good jump arcs.
- [ ] **Step 1: Failing test** in `ContentTests`: `testAllManifestLevelsLoad` (every manifest level loads, every actor kind is registered, every section has a matching `powerupGift` inside it, checkpoint spacing ≤ 60 columns), `testW1_1Reachable` (Reachability goal + 3 ornaments).
- [ ] **Step 2:** FAIL (files missing). **Step 3:** Author the level. **Step 4:** `./test.sh` → PASS incl. LevelCheck.
- [ ] **Step 5:** Play it start to finish in the app; verify the Scarf section is the highlight and the level takes 2–4 min on a first clear; screenshot 3 spots. Adjust layout, rerun tests.
- [ ] **Step 6:** Commit `content: level 1 Gingerbread Village`.

### Task 15: Level 2 — Peppermint Caverns

**Files:** Create `Resources/levels/w1-2.txt`, `w1-2.json`; Modify `Tests/ContentTests.swift`

- Theme `caverns`, music `caverns`, snow 0.4 (falling through cave openings/light shafts — still always visible). Beats: ice-floor slides over spike pits → Fruitcake Blobs → falling icicles corridor → checkpoint → climb ropes up a crystal shaft with Jingle Bats → checkpoint (section start) → **Rocket Sled section**: avalanche (`avalanche` actor, `startX` 4 columns after the gift, `endX` = section end) chases Pom through breakable ice walls and 3–4 jumps over pits; telegraph each pit with a candy-cane sign 6+ columns ahead → section end → short cool-down run → goal. 3 ornaments: hidden ice-slide ledge, top of the crystal shaft side alcove, a high route during the sled chase requiring a jump off a ramp of ice.
- [ ] **Step 1:** Add `testW1_2Reachable`. **Step 2:** FAIL. **Step 3:** Author. **Step 4:** PASS.
- [ ] **Step 5:** Play it; the sled chase must be survivable on the 1st–3rd try by a competent player; tweak avalanche start spacing (not speed) if not. Screenshot the chase.
- [ ] **Step 6:** Commit `content: level 2 Peppermint Caverns`.

### Task 16: Level 3 — Twinkle Ridge

**Files:** Create `Resources/levels/w1-3.txt`, `w1-3.json`; Modify `Tests/ContentTests.swift`

- Theme `ridge`, music `ridge`, snow 1.0 rising to blizzard 1.6 near the end (`snow` field = base; add optional section prop `snow` for blizzard in the JSON — `LevelData.Section` gets optional `snow: Double?`, LevelScene ramps emitters while in that section). Beats: cliff path with all four enemy types mixed → chain of 3 swinging light-strings over a chasm → checkpoint → vertical climb with ropes and icicles → **combined section**: Gust Scarf glide across wind columns → second gift mid-section switches to Rocket Sled (a `powerupGift` with `power: 1` placed after the first; touching it replaces the power; the section's `endX` ends the sled) → sled dash along the ridge smashing ice → goal at the summit gate. 3 ornaments: off the 3rd swing with a backward release, top of the vertical climb hidden left, end of an optional high wind column.
- [ ] **Step 1:** Add `testW1_3Reachable` and `testSecondGiftSwitchesPower` (PowerupTests). **Step 2:** FAIL. **Step 3:** Implement the `Section.snow` field + gift-switch rule in `LevelSession`, author the level. **Step 4:** PASS.
- [ ] **Step 5:** Play it start to finish; screenshot the swings and the blizzard.
- [ ] **Step 6:** Commit `content: level 3 Twinkle Ridge`.

### Task 17: Level 4 — Old Drift on the Treetop

**Files:** Create `Resources/levels/w1-4.txt`, `w1-4.json`; Modify `Sources/Game/Art/EnemyArt.swift` (Old Drift), `Tests/ContentTests.swift`

- Arena: one screen wide (20×12 tiles) on the giant tree top: flat branch floor, two one-way platforms, star at the top center (unlit until victory). `"boss": true`, music `boss`, snow 1.4. Actors: `oldDrift` at top center, no checkpoints (spec: restart the fight).
- Old Drift art: a big puffy grey-blue storm cloud with a pouty face, bushy cloud eyebrows, little cloud arms; turns rosier per hit; tells: inhales (puffs up) 0.6 s before snowballs, eyebrows down + glow before icicles. Not green, no Santa hat.
- Victory sequence in `LevelScene` when `.bossDefeated`: Pom walks to Old Drift, a present appears, Old Drift smiles, the star lights, then `goEnding()`.
- [ ] **Step 1:** Add `testW1_4LoadsWithBoss` (one `oldDrift` actor, `boss == true`). **Step 2:** FAIL. **Step 3:** Author arena, boss art, victory sequence. **Step 4:** PASS.
- [ ] **Step 5:** Beat the boss in the app ≥ 2 times; confirm each attack has a visible tell, hit 3 is noticeably faster, dying restarts at full hearts and `hits = 0`. Screenshot the fight and the ending.
- [ ] **Step 6:** Commit `content: Old Drift boss fight and ending`.

### Task 18: Icon, signing, DMG, final verification

**Files:** Create `tools/MakeIcon.swift`, `package.sh`; Modify `build.sh` (copy `AppIcon.icns`)

**Interfaces:**
- `tools/MakeIcon.swift` (run with `swiftc` → binary, not interpreted): draws Pom's face (head, red beanie, carrot nose, coal smile) on a night-blue rounded square with snowflakes using CoreGraphics, writes `build/AppIcon.iconset/icon_{16,32,128,256,512}x{…}[@2x].png`; `iconutil -c icns` → `build/AppIcon.icns`.
- `package.sh`: `./test.sh && ./build.sh` → icon → copy icns → `codesign --force --deep --sign - "build/Pom's Jingle Peak.app"` → staging folder with app + `ln -s /Applications Applications` → `hdiutil create -volname "Pom's Jingle Peak" -srcfolder <staging> -ov -format UDZO "dist/Pom's Jingle Peak.dmg"`. Prints the dmg path and size.
- [ ] **Step 1:** Implement; run `./package.sh` → exit 0, `dist/Pom's Jingle Peak.dmg` exists.
- [ ] **Step 2: Verify from the image (Review Focus 5):** `hdiutil attach -nobrowse -readonly dist/…dmg` → `codesign --verify --deep` passes; `lipo -archs` → `x86_64 arm64`; launch the app **directly from the mounted volume** with `--screenshot build/shot-dmg.png --frames 90` → PNG shows the title with snow; confirm nothing was written inside the volume; `hdiutil detach`.
- [ ] **Step 3:** Copy the app to `/Applications` from the dmg like a user would, launch normally, play through level 1 to the map, confirm save file appears in Application Support. Remove the copy afterward only if the user asks.
- [ ] **Step 4:** Remove the scratch `test` level from `Resources` (keep it under `Tests/fixtures/` for ContentTests if still used); final `./package.sh`.
- [ ] **Step 5:** Commit `build: app icon, signing, dmg packaging`.
