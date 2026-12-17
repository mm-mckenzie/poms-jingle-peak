# Browser version Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** The whole game playable in a browser from GitHub Pages, playing exactly like the Mac game.

**Architecture:** Plain JavaScript ES modules in `web/`, one module per Swift file. The rules are checked step by step
against golden replays recorded from the Swift rules; screens against Mac screenshots; sound against the Swift synth.

**Tech Stack:** HTML, Canvas 2D, Web Audio, Gamepad API, CompressionStream; Node (already installed) for tests;
GitHub Pages via GitHub's own actions.

**Spec:** docs/superpowers/specs/2026-12-14-browser-version-design.md

## Global Constraints

- The Mac game (Sources/, Resources/, build.sh, test.sh, package.sh, its tests) is not changed. New Swift lives only in
  `tools/web/` and a test-only recorder; it may read Sources/Core but never edits it.
- No downloads: no npm packages, frameworks, CDNs or web fonts. No build step: the browser loads `web/` as is.
- Fixed step `Tuning.step = 1/120`, same numbers, same order of operations as Swift. Golden traces are only ever
  recorded from Swift.
- Public repo: `web/`, workflows and docs describe only what players can see.
- Commits with the noreply address and the Co-Authored-By line. Ask before pushing to main / switching Pages on.

## Review Focus

1. A level started from any checkpoint with any input stream moves Pom, enemies and platforms exactly as on the Mac.
2. A save survives reloads, a full storage quota or private browsing (the game still plays, says progress won't keep).
3. Touch: move + jump + roll held at once; a lifted finger never leaves a button stuck down (touchcancel, tab hidden).
4. A maker code made in the browser opens on the Mac and the reverse.
5. A phone held upright, resized or rotated mid-level never breaks the layout or the game.

---

### Task 1: Golden replays (Swift side)
**Files:** Create `tools/web/Record.swift` (built with Sources/Core + tools/Pathfinder.swift like test.sh), `tools/web/record.sh`,
output `web/test/golden/<level>.json`.
- For every level: for the start and each checkpoint, a ~10 s deterministic input stream (LCG seeded by level+segment,
  a new weighted action every 18–72 steps: right, right+jump, right+roll, roll then jump, whip, left, up, down,
  down+jump, idle, jump). Plus the boss bots (santaBot on w3-8 and simple stand-and-whip runs for w1-4, w2-7).
- Store inputs run-length encoded and a sample every 30 steps: pom x, y, vx, vy, state, hearts, peppermints,
  ornaments, power, deaths, completed, alive actors, Σactor x, Σactor y, plus every 120 steps a full actor list.
- Expected: one JSON per level, total under ~6 MB; re-running gives identical files.

### Task 2: Core rules in JS
**Files:** `web/js/core/*.js` mirroring Sources/Core (except Reachability, Update), `web/test/run.js`, `web/test/replay.js`.
- Port file by file in dependency order: Math, Tuning, Input, TileMap, Collision, LevelData, Rope, Platforms, Player,
  Actors*, Boss, CrookedStar, GloomSanta, Flight, LevelSession, Lessons, Story, MenuLayout, SaveData, Maker, Hub, WhatsNew.
- Replay checker: loads `Resources/levels`, replays each golden, fails at the first differing sample (0.01 px).
- Ported unit tests for SaveData/Quest/Maker/Hub/Lessons/Story where they are pure logic.
- Expected: `node web/test/run.js` → every golden and unit test passes.

### Task 3: Engine, art and scenes
**Files:** `web/index.html`, `web/js/game/engine/*` (scene graph, actions, labels, texture cache, loop),
`web/js/game/art/*`, `web/js/game/views/*`, `web/js/game/scenes/*`, `web/js/game/router.js`.
- Mini scene graph mirroring the SpriteKit subset used (SKNode/Sprite/Shape/Label/Crop/Camera + actions).
- Art ported from Core Graphics to Canvas 2D, cached in offscreen canvases; tile chunks as on the Mac.
- Every scene ported; debug query `?scene=…&level=…&frames=…&at=…` mirrors the Mac's debug flags for screenshots.
- Expected: side-by-side screenshots (Mac `--screenshot` vs headless Chrome) for the screen list in the spec.

### Task 4: Sound
**Files:** `web/js/game/audio/*`, `web/test/audio.js`, Swift sample dump in `tools/web/`.
- Port Synth, Music, songs, sound effects; Web Audio playback; unlock on first tap/key.
- Expected: rendered samples match the Swift dump within 1e-4.

### Task 5: Input
**Files:** `web/js/game/input/*`.
- Keyboard (Mac keys), Gamepad API, touch: floating stick (left 40%), Jump/Roll/Whip (right), Pause; menus by tap.
- Auto-hide on key/controller; portrait overlay "Turn your phone sideways to play"; pause when hidden.
- Expected: in the built-in browser at phone size, multitouch play works; no stuck inputs after touchcancel/blur.

### Task 6: Saves, Maker World, hub
- localStorage save (same SaveData JSON), maker shelf, PJP1 codes via CompressionStream('deflate-raw'), hub fetch,
  share link in a new tab, paste box, touch editor (tap/drag/eraser/two-finger pan).
- Expected: a code from the Mac (`tools/hub/fixtures/swift_code.txt`) opens in the browser and a browser code opens
  in the Mac tests.

### Task 7: Compare and polish
- Screenshot pairs for every screen; fix differences; play-through checks in the built-in browser and iOS Simulator Safari.

### Task 8: Publish
**Files:** `.github/workflows/pages.yml`, `tools/web/serve.sh`, README line.
- Workflow: Node tests, assemble web/ + Resources/levels + worlds.json, deploy with actions/upload-pages-artifact +
  actions/deploy-pages. Switch Pages source to GitHub Actions (API), push after asking.
- Expected: the site loads at https://mm-mckenzie.github.io/poms-jingle-peak/ on desktop and phone sizes.
