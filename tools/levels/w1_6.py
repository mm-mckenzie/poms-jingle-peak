"""Level 5 — Tinsel Toyworks: a toy factory guarded by candy-flinging nutcrackers."""
from lvl import Level
from course import *

L = Level("w1-6", "Tinsel Toyworks", 1500, 34, "toyworks", "toyworks", 0.4, start=[3, 4])
c = Course(L, 0, 4)
c.g(8)
c.play([
    run(12, "g"), guard(18), run(12, "gh"), roll(8, "h"), marsh_wall(6), guard(20, 2), drop(6, "g"),
    crumbles(4, w=2), shelves(18, "ngb"), switchback(22, "gh", "n"), run(12, "f", cocoa=True), drop(10),
    roll(12, "hh"), ledges(9, "n-"), gaps([4, 4], foes="nb"), drop(9, "g"), marsh_chain(3, orn=0),
    sled("wpwwpP", avalanche=False, snow=.4), guard(18, 1, "h"), crumble_tower(bat=True), run(14, "gng"), drop(9),
    switchback(22, "gn", "hh", "g", orn=1, spring=False), drop(10, "f"), pillars([1, 2, 1, 0], w=3),
    crumbles(5, dhs=(1, 0, 1, 0, 1)), roll(10, "h"), run(14, "fn", cocoa=True), marsh_wall(5), drop(8, "g"),
    shelves(18, "nnh", orn=2), swings(3), guard(20, 2, "h"), marsh_chain(3, bats=True), 
    roll(14, "hh"), sled("pwpwwPwp", avalanche=True, snow=.6), run(14, "gh"), guard(22, 2, "g"),
    crumbles(5, w=2, gap=3), run(16, "gfn"),
])
c.finish(20)
L.save()
