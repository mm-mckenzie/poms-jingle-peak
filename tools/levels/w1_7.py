"""Level 6 — Starlight Summit: everything Pom has learned, all the way up to the giant tree."""
from lvl import Level
from course import *

L = Level("w1-7", "Starlight Summit", 1500, 34, "summit", "summit", 1.3, start=[3, 4])
c = Course(L, 0, 4)
c.g(8)
c.play([
    run(14, "gh"), slide(3, foes="-h-", land=6), tower(6, bat=True), crumbles(4, w=2), swings(3, bats=True), drop(5, "f"),
    guard(20, 2, "g"), marsh_chain(3, bats=True), switchback(22, "gn", "hf", "b", orn=0), drop(10), icicles(22, "hf"),
    pillars([1, 3, 2, 0, 1], gap=4, bats=True), scarf((4, 5, 12, 4), snow=1.7), run(12, "hn", cocoa=True), crumble_tower(bat=True),
    drop(9, "g"), swings(4, bats=True), marsh_wall(6), gaps([4, 5, 4], plat=3, foes="-n-"), drop(6),
    sled("wpPwpPw", snow=1.8), roll(12, "hh"), shelves(18, "nfb", orn=1, cocoa=True), ledges(9, "hn"),
    drop(9, "g"), marsh_chain(4, bats=True), drop(10),
    guard(22, 2, "f"), run(12, "h", cocoa=True), pillars([0, 2, 1, 3, 1, 0], gap=3), tower(7, bat=True), drop(7),
    scarf((4, 12, 11), orn=2, snow=1.8), drop(9, "n"), run(14, "gfh"),
    sled("pwPwpPwp", snow=2.0), run(16, "ghfn"),
])
c.finish(20)
L.save()
