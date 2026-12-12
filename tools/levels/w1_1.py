"""Level 1 — Gingerbread Village: rooftops, candy canes, the Gust Scarf over the chimneys."""
from lvl import Level
from course import *

L = Level("w1-1", "Gingerbread Village", 1500, 32, "village", "village", 0.6, start=[3, 2], goal=[186, 7])

# ── Start street: learn run & jump ──
L.ground(0, 13, 2)
L.fill(5, 8, 4, 4, "=")                 # one-way awning: jump up through it to the hidden nook
L.ornament(0, 6.5, 6)
L.line(4, 12, 2.5)
L.ground(16, 19, 2)                    # gap 14-15
L.arc(12.5, 2.5, 16.5, 2.5, 1.5, 4)
L.arc(19.5, 2.5, 23.5, 2.5, 2.0, 4)    # gap 20-22
L.ground(23, 58, 2)

# ── First Grumpy Gifts: stomp them ──
L.actor("grumpyGift", 28, 2)
L.checkpoint(32, 2)
L.actor("grumpyGift", 38, 2)
L.line(25, 31, 2.5)
L.arc(34, 2.5, 41, 2.5, 2.5, 6)

# ── Low overhang: roll underneath as a snowball ──
L.fill(43, 48, 3, 8)
L.line(43, 48, 2.4)

# ── Holly Hedgehog: roll or whip, don't stomp ──
L.actor("hollyHedgehog", 53, 2)
L.line(50, 56, 2.5, 2.0)

# ── Climb the tinsel rope to the rooftops ──
L.rope("climb", 58, 10, 7)
L.mints([(58, 5.5), (58, 7), (58, 8.5)])
L.ground(60, 70, 7)
L.checkpoint(64, 7)
L.line(61, 69, 7.5, 2.0)

# ── First swing: a string of lights over the gap ──
L.rope("swing", 75, 13, 4)
L.arc(70.5, 7.5, 79.5, 7.5, 2.0, 6)
L.bonus(78, 12)                         # let go at the top of the swing
L.ground(79, 90, 7)
L.checkpoint(80, 7)

# ── Gust Scarf section: puff & glide across the chimneys ──
L.section("gustScarf", [82, 7], 130, snow=0.9)
L.wind(91, 0, 4, 11)
L.ground(95, 97, 8)
L.wind(98, 0, 4, 12)
L.ground(102, 104, 9)
L.arc(90.5, 7.5, 95.5, 8.5, 3.0, 5)
L.arc(97.5, 8.5, 102.5, 9.5, 3.0, 5)
# the wide gap 105-117: only the scarf glide crosses it
L.arc(104.5, 9.5, 118.5, 7.5, 2.5, 12)
L.ground(118, 185, 7)
# optional high route over the gap
L.fill(103, 108, 13, 13, "=")
L.fill(112, 116, 14, 14, "=")
L.line(103, 108, 14.5)
L.line(112, 115, 15.5)
L.bonus(116, 16)
L.checkpoint(132, 7)

# ── Rooftop run home ──
L.gap(142, 144)
L.arc(141.5, 7.5, 145.5, 7.5, 2.0, 4)
L.actor("jingleBat", 149, 11)
L.gap(152, 155)
L.fill(151, 156, 10, 10, "=")            # candy-cane bridge above the gap
L.line(151, 156, 11.5)
L.actor("grumpyGift", 163, 7)
L.checkpoint(160, 7)
L.line(158, 170, 7.5, 2.0)
L.fill(172, 173, 7, 7, "^")             # icicles to hop over
L.arc(170.5, 7.5, 175.5, 7.5, 2.0, 4)
L.actor("fruitcakeBlob", 178, 7)
L.line(180, 184, 7.5)

# ── New in 1.1: across the whole village ──
c = Course(L, 186, 7)
c.play([
    drop(4, "g"), run(16, "gh"), marsh_wall(5), gaps([3, 4, 3], foes="g-g"),
    switchback(20, "gg", "h"), drop(9, "g"), shelves(18, "gg", cocoa=True),
    swings(2), roll(8, "h"), marsh_chain(2), run(18, "gfg"),
    pillars([1, 2, 1, 0]), ledges(6, "g"), drop(6),
    scarf((4, 4, 11, 4)),
    run(14, "gh", cocoa=True), gaps([4, 4], foes="gb", dh=(1, 1)), shelves(18, "ghf", orn=1),
    switchback(22, "gh", "gg", "g"), drop(9), tower(5),
    swings(3), drop(5, "g"), marsh_wall(6), crumbles(4),
    roll(10, "h"), drop(6, "f"),
    marsh_chain(3, orn=2), ledges(6, "gg"), run(20, "ghgf", cocoa=True), pillars([1, 3, 2, 1, 0], bats=True),
    drop(5), shelves(18, "gfh"), swings(3, bats=True), run(18, "gfgh"),
])
c.finish(20)
L.save()
