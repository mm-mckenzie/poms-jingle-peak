"""Level 4 — Old Drift on the Treetop: a one-screen boss arena on the giant tree."""
from lvl import Level

L = Level("w1-4", "Old Drift on the Treetop", 20, 12, "treetop", "boss", 1.4, start=[3, 1], goal=[17, 1], boss=True)
L.ground(0, 19, 1)                      # the great branch
L.fill(2, 6, 3, 3, "=")                 # side boughs (stand at row 4)
L.fill(13, 17, 3, 3, "=")
L.fill(8, 11, 6, 6, "=")                # middle perch (stand at row 7)
L.actor("oldDrift", 10, 9, floorY=1)
L.ornament(0, 4.5, 5.5)
L.ornament(1, 15.5, 5.5)
L.ornament(2, 9.5, 8)
L.line(3, 6, 4.5); L.line(14, 17, 4.5)
L.save()
