"""Level 3 — Candy Cane Woods: springy marshmallows and crumbling gingerbread steps among giant candy canes."""
from lvl import Level
from course import *

L = Level("w1-5", "Candy Cane Woods", 1500, 34, "woods", "woods", 0.7, start=[3, 4])
c = Course(L, 0, 4)
c.g(8)
c.play([
    run(14, "g"), marsh_wall(5), run(10, "g"), drop(5), marsh_chain(2), run(14, "hg"),
    crumbles(3, w=3), gaps([3, 4], foes="gb"), ledges(6, "g"), drop(8, "g"),
    shelves(18, "ghb", orn=0), marsh_chain(3), roll(8, "h"), crumble_tower(), run(12, "f"), swings(2), drop(9, "g"),
    switchback(20, "gg", "h"), run(12, "gh", cocoa=True), drop(10), pillars([1, 2, 1, 2, 0], bats=True),
    marsh_chain(4, orn=1, bats=True), run(16, "ghf"), crumbles(5, w=2), tower(6, bat=True), gaps([4, 4, 3], foes="g-h"),
    scarf((4, 4, 12, 4)), drop(6), crumbles(4, dhs=(0, -1, 0, -1)), marsh_wall(5), drop(10, "gh"),
    run(16, "fgh", cocoa=True), marsh_chain(3), switchback(22, "gf", "hg", "b"), drop(10), crumble_tower(orn=2, bat=True),
    swings(3, bats=True), drop(9, "f"), roll(10, "h"), marsh_wall(6), run(18, "ghgf"),
    shelves(18, "gfh"),  run(14, "gg"),
])
c.finish(20)
L.save()
