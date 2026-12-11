"""Level 2 — Peppermint Caverns: ice slides, icicles, a crystal shaft, and the Rocket Sled avalanche escape."""
from lvl import Level

W, H = 198, 22
L = Level("w1-2", "Peppermint Caverns", W, H, "caverns", "caverns", 0.4, start=[3, 3], goal=[192, 13])

# Cavern ceiling (rows 19-21) with light shafts where the snow falls through.
L.fill(0, W - 1, 19, H - 1)
for c0, c1 in [(8, 11), (48, 51), (86, 94), (100, 166)]:
    L.fill(c0, c1, 19, H - 1, ".")

# ── Entrance ──
L.ground(0, 12, 3)
L.line(4, 11, 3.5)

# ── Ice slides over spike pits ──
L.ground(13, 40, 3)
L.fill(13, 40, 2, 2, "I")
for c0, c1 in [(18, 20), (27, 30), (35, 37)]:
    L.fill(c0, c1, 1, 2, ".")
    L.fill(c0, c1, 1, 1, "^")
    L.arc(c0 - 0.5, 3.5, c1 + 1.5, 3.5, 2.0, 4)
L.fill(22, 24, 5, 5, "=")               # hidden ledge above the slide
L.ornament(0, 23, 7)
L.line(13, 17, 3.5)

# ── Fruitcake Blobs ──
L.ground(41, 60, 3)
L.checkpoint(42, 3)
L.actor("fruitcakeBlob", 47, 3)
L.actor("fruitcakeBlob", 55, 3)
L.line(44, 58, 3.5, 2.0)

# ── Falling-icicle corridor (low ceiling) ──
L.ground(61, 83, 3)
L.fill(61, 80, 9, H - 1)
for c in (64, 68, 72, 76):
    L.actor("fallingIcicle", c, 9)
L.line(62, 79, 3.5, 1.5)
L.checkpoint(82, 3)

# ── Crystal shaft: climb the tinsel ropes ──
L.ground(84, 87, 3)
L.rope("climb", 86, 10, 7)
L.fill(88, 91, 8, 9)                    # first ledge (stand at row 10)
L.rope("climb", 93, 16, 6)
L.actor("jingleBat", 90, 14)
L.fill(88, 90, 15, 15, "=")             # side alcove at the top of the shaft
L.ornament(1, 89, 17)
L.mints([(86, 5.5), (86, 7.5), (86, 9.5), (93, 12), (93, 14), (93, 16)])
L.ground(95, W - 1, 13)                 # upper floor, stand at row 13
L.actor("jingleBat", 97, 16.5)
L.checkpoint(99, 13)

# ── Rocket Sled section: outrun the avalanche ──
L.section("rocketSled", [100, 13], 156, snow=0.9)
L.actor("avalanche", 105, 13, startX=105, endX=156)
L.line(102, 108, 13.5)
def wall(c):                            # breakable ice wall, floor to ceiling
    L.fill(c, c, 13, H - 1, "B")
def pit(c0, c1):
    L.gap(c0, c1)
    L.actor("sign", c0 - 7, 13)         # warning sign well ahead of the pit
    L.arc(c0 - 1.5, 13.5, c1 + 1.5, 13.5, 2.0, 5)
wall(111)
pit(117, 119)
wall(124)
L.fill(128, 129, 13, 13, "I")           # icy ramp → jump to the high route
pit(131, 134)
L.fill(131, 137, 16, 16, "=")
L.line(132, 136, 17.5)
L.ornament(2, 137, 18)
wall(141)
pit(147, 150)
L.line(152, 155, 13.5)

# ── Cool-down run to the goal ──
L.checkpoint(158, 13)
L.actor("fruitcakeBlob", 170, 13)
L.line(160, 168, 13.5)
L.line(174, 189, 13.5, 1.5)

L.save()
