"""World 2, stage 7 — The Crooked Star: one screen at the very top. Light the bulbs to heal the star."""
from lvl import Level

L = Level("w2-7", "The Crooked Star", 20, 12, "crooked", "crooked", 1.4, start=[9, 1], goal=[17, 1], boss=True)
L.ground(0, 19, 1)
L.fill(1, 5, 3, 3, "="); L.fill(14, 18, 3, 3, "=")        # side boughs (stand at row 4)
L.fill(5, 8, 6, 6, "="); L.fill(11, 14, 6, 6, "=")        # high perches (stand at row 7)
L.actor("crookedStar", 9.5, 8.4, floorY=1)
L.ornament(0, 1.5, 5.5)
L.ornament(1, 17.5, 5.5)
L.ornament(2, 9.5, 6.5)
L.line(7, 12, 3.5); L.line(6, 8, 8.5); L.line(11, 13, 8.5)
L.save()
