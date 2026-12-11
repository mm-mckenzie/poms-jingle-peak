# Pom's Jingle Peak — Design

Date: 2026-12-10
Status: approved by user 2026-12-10

## Intent

An **original**, very festive, fun Christmas side-scrolling platformer for
macOS, delivered as a working, installable `.dmg`. The user loves how Donkey
Kong Country: Tropical Freeze's *levels* feel — varied, hand-built stages, each
with a strong idea — and wants that spirit in a game of their own. It is
inspiration only: nothing from that game (characters, names, level layouts,
music, art, story) is used.

The game's center of gravity is **level design plus powerups**: each level has
a highlight section built around a temporary powerup. The tone is cozy,
cheerful Christmas: it is **always snowing**.

## Goals

- Tight, precise, momentum-based platforming that feels good on keyboard and
  game controller.
- 4 levels (3 stages + 1 boss) that each feel distinct.
- 2 powerups, each the centerpiece of at least one set-piece section.
- Very festive look: bright cartoon art, thick dark outlines, saturated
  Christmas colors (reds, greens, golds, warm window light against blue snow),
  squash-and-stretch animation — all drawn in code.
- Constant snowfall on every screen.
- A finished, double-clickable `.app` inside a `.dmg` with a drag-to-Applications
  layout.
- Built so World 2+ can be added later by adding level files and manifest
  entries, without changing core code.

## Non-goals (v1)

- More than one world; world-to-world progression.
- Auto-updater, online features, achievements, leaderboards.
- Paid Apple Developer signing / notarization (ad-hoc signing only; first launch
  is right-click → Open).
- In-game level editor.
- Co-op / second player.
- Windows/Linux builds.

## Anti-goals (failure even if it works)

- Anything that reads as a Donkey Kong copy: no apes, no barrel cannons, no
  banana hoards, no letter collectibles, no "tropical island frozen by
  invaders" story, no recreated level layouts, no imitated music.
- Anything borrowed from famous existing Christmas characters: Pom must not
  resemble Frosty (no black top hat, no corncob pipe, no "magic hat" story);
  Old Drift must not resemble the Grinch (not a green Christmas-stealing
  hermit). No copyrighted songs.
- Floaty, imprecise controls. Precision platforming is the point.
- Powerup sections that feel like a gimmick bolted on rather than the level's
  highlight.
- A screen without falling snow.
- Requiring the user to download or install anything (engine, Homebrew,
  packages). Build uses only the tools already on the Mac.

## Constraints (verified on the user's Mac)

- Apple Silicon (arm64), macOS 27.2.
- Xcode **Command Line Tools only** (no full Xcode). Swift 6.4 available.
- `swiftc` compiles and links SpriteKit + GameController successfully (tested).
- `hdiutil`, `iconutil`, `codesign` available.
- No Homebrew, no Godot. User does not want anything downloaded.

## Approaches considered

1. **Godot 4** — best-suited engine, editor, built-in export. Rejected: requires
   ~1 GB of downloads, which the user ruled out.
2. **Swift + SpriteKit, built from the command line** — *chosen* (Claude's
   call after the user said "no downloads, choose for me"). Zero downloads,
   native app, built-in controller support via GameController.framework.
   Cost: no visual editor, so level format and tooling are built by hand.
3. **HTML canvas game wrapped in a WKWebView app** — zero downloads, fast
   iteration. Rejected: custom physics either way, and controller support/feel
   is weaker than native for a precision platformer.

## What the user decided

- Inspiration from Tropical Freeze's *levels*, not a copy; cartoony art.
- **Powerups**, which last for **one section** of a level.
- Scope: **vertical slice** — 1 world, 3–4 levels, 2 powerups, 1 boss —
  structured to be ready for later updates (updates not built now).
- **Winter, very festive and fun, Christmassy, constantly snowing.**
- Hero: **a snowman** (Pom).
- Art: **drawn entirely in code**.
- Difficulty: **fair but tough**.
- No downloads; engine choice delegated to Claude.
- Approved the festive playback (hero, story, levels, enemies, collectibles,
  powerups, title) as proposed by Claude.

## Game design

### Title
**Pom's Jingle Peak** (easy to rename).

### Premise
It's Christmas Eve. Pom the snowman is carrying the village's presents up to
the folks who live at the top of Jingle Peak. Old Drift, a sulky storm-cloud
spirit, whips up a blizzard and scatters everything, grumbling that nobody
ever gives *him* a present. Pom beats him in a boss fight, then hands him a
gift; he cheers up and lights the giant tree on the summit. Told via a
one-screen intro card and an ending card; no cutscene system.

### Pom — look
Three stacked snowballs, red pom-pom beanie, long red-and-white striped scarf,
mitten hands (stick arms with mittens), carrot nose, coal-dot eyes and smile,
a few coal buttons. Original design.

### Pom — moves
- Run with acceleration/deceleration (momentum), jump with variable height
  (release early = shorter), coyote time and jump buffering.
- **Snowball roll**: Pom tucks into one big snowball and rolls — a ground
  attack that keeps/boosts momentum; rolling off a ledge allows a roll-jump
  (longer jump).
- **Scarf whip**: short-range attack, works in air; also used to bat
  snowballs back at the boss.
- **Bounce**: landing on most enemies defeats them and bounces Pom; holding
  jump bounces higher.
- **Ropes / garlands** (two kinds):
  - *Climbing ropes* (fixed): auto-grab on contact, climb up/down, jump off.
  - *Swinging garlands* (pendulum; tinsel or string-light strands): grab at
    the end, swing with left/right input, release with jump carrying the
    swing's momentum; can chain from one to the next. Introduced lightly in
    level 1, central to level 3.
- Health: 3 hearts. Taking a hit knocks little chunks of snow off Pom (which
  puff back on) plus brief invulnerability. 0 hearts → restart from last
  checkpoint with full hearts. **No lives / no game over.**

### Powerups (sectional)
- Found in a glowing wrapped gift / pedestal at the start of a powerup
  section. Grabbing grants the power until an end-of-section marker ("poof"
  of sparkles).
- Getting hit costs a heart but **does not** remove the power.
- Falling into a pit during a section respawns at the section's start
  checkpoint with the power restored.
- **Gust Scarf**: one mid-air puff (double jump) per airtime + hold jump to
  spread the scarf and glide slowly. Pairs with wind-gust zones that push Pom
  upward.
- **Rocket Sled**: Pom rides a jingling rocket sled — much higher top speed,
  auto-moves forward, can jump, smashes ice blocks. Used for chase sections.
- A visible effect on Pom (fluttering scarf glow / sled + exhaust sparkles)
  shows which power is active.

### Levels (original layouts)
1. **Gingerbread Village** — tutorial across rooftops, chimneys, candy-cane
   fences, lit windows and wreaths. Teaches run, jump, roll, whip, bounce,
   ropes, a first garland swing. Highlight: Gust Scarf glide between
   chimneys over a windy gap.
2. **Peppermint Caverns** — icy caves, slippery ice floors, glowing crystal
   lights. Highlight: Rocket Sled escape from an avalanche of snow and
   tumbling presents that kills on contact.
3. **Twinkle Ridge** — cliffs near the summit with gusting snow, chains of
   swinging garlands/string lights. Highlight: both powers in sequence
   (Scarf glide → Sled dash).
4. **Old Drift on the Treetop** — boss arena on top of the giant tree.
   Old Drift throws icicles and rolls giant snowballs; Pom scarf-whips the
   snowballs back at him. 3 hits; he gets faster each hit. Defeat → Pom
   gives him a present → he lights the tree → ending card.

Each stage level: ~2–4 minutes for a first clear, checkpoints per the
difficulty rules, exit goal at the end (e.g. a delivery chimney / signpost).

### Difficulty (user decided: "fair but tough")
- Main path beatable by a player willing to practice a bit; not punishing.
- Checkpoints roughly every 30–60 seconds of play, plus at every powerup
  section start.
- Chase / auto-scroll sections are tight but readable: hazards telegraphed,
  a small speed margin over the threat.
- The hardest jumps and secrets gate **Golden Ornaments**, not progress.
- Boss: readable patterns with tells; 3 hits; speeds up per hit; on death,
  restart the fight (no mid-fight checkpoint).
- "Verified completable" means a competent player can clear the main path,
  and every Golden Ornament is reachable.

### Collectibles
- **Peppermints**: scattered, counted per level, mostly for guidance/score.
- **3 hidden Golden Ornaments per level**: optional; tracked on the save and
  shown on the level-select map.

### Enemies
- **Grumpy Gift**: walking present box; walks back and forth, bounceable.
- **Holly Hedgehog**: spiky, not bounceable (roll/whip only).
- **Jingle Bat**: swoops in a sine path; a bell jingle telegraphs it.
- **Fruitcake Blob**: hops; splits once into crumbs when hit.

### Festive atmosphere
- **Constant snowfall** on every screen (foreground + background layers for
  depth); heavier in blizzard sections and the boss arena.
- Pom leaves footprints in snow; breath/sparkle puffs.
- Decorations: candy canes, string lights that twinkle, wreaths, ornaments,
  gingerbread houses, wrapped presents, sleigh-bell props, a giant decorated
  tree at the summit.
- Slippery **ice tiles** (low friction) as a terrain type.

### Screens / flow
Title → intro card (first launch) → **level-select map** (a snowy mountain
path with lit nodes; locked/unlocked, ornament counts) → level → results → map.
Pause menu: resume, restart level, controls, quit to map. Settings: music
volume, SFX volume, fullscreen toggle.

### Controls
- Keyboard: Arrows or WASD move; **Space/Z** jump; **X/Shift** roll;
  **C** scarf whip; **Esc/P** pause; **Enter** confirm.
- Controller (GameController.framework, Xbox/PlayStation/MFi): stick/d-pad
  move, A/Cross jump, X/Square roll, B/Circle whip, Menu pause.

## Technical design

### Build & packaging
- Pure Swift sources compiled with `swiftc` via a `build.sh` script — no
  Xcode project needed.
- Output: `Pom's Jingle Peak.app` with hand-written `Info.plist`, bundled
  resources (level files, manifest), and an `.icns` icon (Pom's face) rendered
  by a small Swift script with CoreGraphics then packed with `iconutil`.
- **Universal binary** (arm64 + x86_64 via `-target` and `lipo`) if the CLT
  SDK links x86_64 cleanly; otherwise arm64-only (builder decides, note it).
- Minimum macOS: 13.
- Ad-hoc signed with `codesign --sign -`.
- `.dmg` built with `hdiutil` containing the app and an `/Applications`
  symlink (drag-to-install). Fancy background art is optional.
- Output in `dist/`.

### Architecture
- AppKit `NSWindow` hosting an `SKView`; 1280×720 logical resolution,
  aspect-fit scaling, resizable, fullscreen supported.
- One `SKScene` per screen (title, map, level, results).
- **Custom kinematic platformer physics** (no SKPhysicsBody for Pom/enemies):
  fixed-timestep update (e.g. 120 Hz), axis-separated AABB vs. solid tiles,
  one-way platforms, ice friction, slopes optional (builder's call; skip if
  costly). Swinging garlands use a simple pendulum model.
- Entity/component-lite structure: each enemy, powerup, hazard is its own type
  conforming to a shared protocol, registered by string id so level files can
  place it — this is what makes adding content later cheap.
- Input layer abstracts keyboard + controller into actions (jump, roll, whip,
  move axis, pause).
- Camera: smooth follow with look-ahead in movement direction, clamped to
  level bounds; supports auto-scroll for chase sections.

### Content format (update-ready)
- `Resources/worlds.json`: list of worlds → list of level ids, display names,
  map positions, unlock order. Adding World 2 = new entries + level files.
- Each level: a text tile map (ASCII grid, one char per tile, legend shared
  across levels) plus a JSON sidecar for entities, sections, checkpoints,
  theme, music id, snow intensity, and powerup-section boundaries.
- Themes (palette + background layers + tile drawing style) are named and
  selected by level data.

### Art (all in code)
- Characters, enemies, tiles, props, backgrounds built from `SKShapeNode`/
  CGPath with thick outlines, then **rasterized once into textures** (via
  `SKView.texture(from:)`) and reused as `SKSpriteNode`s for performance.
- Animation via code: squash/stretch on jump/land, run bob, rolling, scarf
  flutter, blinking, idle breathing, twinkling lights. Parallax background
  layers (2–3). Snow via `SKEmitterNode` configured in code (no .sks files).

### Audio (all in code)
- SFX synthesized at startup into PCM buffers (`AVAudioEngine`): jump, land,
  roll, whip, bounce, hurt, peppermint, ornament, powerup get/expire,
  checkpoint, boss hit, sleigh-bell jingle.
- Music: a small procedural step-sequencer playing **original** short festive
  loops (sleigh bells, chimes, bouncy bass) per theme: map, village, caverns,
  ridge, boss. No copyrighted songs.

### Save data
- `~/Library/Application Support/PomsJinglePeak/save.json`:
  `{ "version": 1, "levels": { id: { cleared, ornaments[], bestPeppermints } },
  "settings": {...} }`. Unknown/missing fields tolerated; version allows
  migration in future updates.

### Testing / verification
- Unit-testable core (physics/collision, level parsing, save load/migrate,
  powerup state machine) separated from SpriteKit rendering. Builder picks the
  test runner that works with Command Line Tools only (e.g. a small
  `swiftc`-built test executable if XCTest/Swift Testing is unavailable).
- Each level must be verified completable (ideally a scripted/automated
  traversal or at least a manual play-through with screenshots).
- Final check: mount the `.dmg`, copy the app to a temp folder, launch it, and
  confirm it reaches the title screen and a level loads.

## Left to the builder
- Exact movement tuning numbers, tile size (suggest 64 px), level lengths.
- Exact file/folder layout of the source tree.
- Whether slopes are included.
- Music composition details and SFX synthesis recipes.
- Universal vs. arm64-only build (based on what links).
- DMG window cosmetics.
