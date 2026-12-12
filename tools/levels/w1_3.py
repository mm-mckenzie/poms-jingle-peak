"""Level 3 — Twinkle Ridge: light-string swings, an icicle climb, and a scarf-then-sled blizzard dash to the summit."""
from lvl import Level
from course import *

W, H = 198, 34
L = Level("w1-3", "Twinkle Ridge", 1500, H, "ridge", "ridge", 1.0, start=[3, 3], goal=[200, 16])

# ── Cliff path: every enemy type at once ──
L.ground(0, 43, 3)
L.gap(14, 15); L.arc(12.5, 3.5, 16.5, 3.5, 1.5, 4)
L.actor("grumpyGift", 10, 3)
L.actor("hollyHedgehog", 19, 3)
L.ground(22, 27, 4)
L.actor("jingleBat", 26, 8)
L.gap(30, 31); L.arc(28.5, 4.5, 32.5, 3.5, 1.5, 4)
L.actor("fruitcakeBlob", 34, 3)
L.checkpoint(37, 3)
L.line(4, 9, 3.5); L.line(22, 27, 4.5); L.line(38, 42, 3.5)

# ── Three swinging light-strings over the chasm ──
for c in (48, 55, 62):
    L.rope("swing", c, 11, 6)
L.mints([(45.5, 5.5), (48, 7.5), (51.5, 8.5), (55, 7.5), (58.5, 8.5), (62, 7.5), (65.5, 5.5)])
L.ornament(0, 57, 10)                   # swing back off the 3rd string to reach it
L.ground(67, 99, 3)
L.checkpoint(69, 3)
L.line(70, 80, 3.5, 2.0)

# ── Vertical climb: ropes, ledges and icicles ──
L.rope("climb", 84, 9, 6)
L.fill(86, 96, 6, 7)                    # ledge 1 (stand at row 8)
L.fill(89, 93, 12, 13)                  # ledge 2 (stand at row 14) — drips icicles onto ledge 1
L.actor("fallingIcicle", 90, 12)
L.actor("fallingIcicle", 92, 12)
L.rope("climb", 98, 15, 8)
L.fill(85, 87, 16, 16, "=")             # tucked-away ledge to the left at the top
L.bonus(85, 18)
L.line(87, 95, 8.5, 2.0)
L.mints([(84, 5.5), (84, 7.5), (98, 10), (98, 12), (98, 14), (90, 14.5), (92, 14.5)])
L.ground(100, W - 1, 16)                # the ridge top (stand at row 16)
L.checkpoint(102, 16)

# ── Combined section: Gust Scarf through the wind columns… ──
L.section("gustScarf", [104, 16], 170, snow=1.6)
L.gap(110, 113); L.wind(110, 0, 4, 20)
L.ground(114, 116, 17)
L.gap(117, 121); L.wind(117, 0, 5, 21)
L.ground(122, 124, 16)
L.gap(125, 128); L.wind(125, 0, 4, 22)  # optional high column → ornament
L.fill(126, 130, 21, 21, "=")
L.bonus(130, 22)
L.arc(109.5, 16.5, 114.5, 17.5, 3.0, 5)
L.arc(116.5, 17.5, 122.5, 16.5, 3.0, 6)
L.arc(124.5, 16.5, 129.5, 16.5, 2.5, 5)
L.line(127, 129, 22.5)

# ── …then a second gift switches to the Rocket Sled ──
L.checkpoint(132, 16)
L.actor("powerupGift", 134, 16, power=1)
def wall(c): L.fill(c, c, 16, H - 1, "B")
def pit(c0, c1):
    L.gap(c0, c1)
    L.actor("sign", c0 - 7, 16)
    L.arc(c0 - 1.5, 16.5, c1 + 1.5, 16.5, 2.0, 5)
L.line(136, 140, 16.5)
wall(142)
pit(147, 149)
wall(153)
pit(158, 160)
wall(164)
L.line(166, 169, 16.5)

# ── Summit gate ──
L.checkpoint(172, 16)
L.actor("grumpyGift", 180, 16)
L.actor("jingleBat", 188, 20)
L.line(174, 196, 16.5, 2.0)


# ── New in 1.1: along the cornices ──
c = Course(L, W, 16)
c.play([
    drop(9, "h"), swings(3), gaps([4, 4], foes="gb", dh=(1, 1)), tower(6, bat=True), pillars([1, 2, 3, 2], bats=True),
    drop(10, "g"), run(16, "hfg"), crumbles(5, dhs=(0, 1, 1, 0, 1)), swings(3, orn=1, bats=True),
    switchback(20, "gh", "f", "b", spring=False), drop(10), scarf((4, 5, 12, 4), snow=1.5),
    run(14, "gh", cocoa=True), crumble_tower(), drop(8, "f"), marsh_chain(3, bats=True),
    run(18, "gfhg"), tower(8, bat=True), pillars([0, 2, 1, 3, 1], gap=4),
    drop(8), swings(4, bats=True), shelves(18, "ghb", orn=2, cocoa=True), crumbles(5, w=2, gap=3),
    sled("wpPwpwP", avalanche=False, snow=1.6), switchback(22, "hf", "gh", "g"), drop(10, "g"),  run(14, "gb"),
])
c.finish(20)
L.save()
