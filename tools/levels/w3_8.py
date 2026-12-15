"""World 3, stage 8 — Santa: one room in the workshop. Whip his gloomy presents back to free him."""
from lvl import Level

L = Level("w3-8", "Santa", 20, 12, "santa", "santa", 1.2, start=[3, 1], goal=[17, 1], boss=True)
L.ground(0, 19, 1)                      # the workshop floor
L.fill(1, 4, 3, 3, "=")                 # shelves on the left wall (stand at row 4)
L.fill(6, 9, 6, 6, "=")                 # a high shelf (stand at row 7)
L.actor("gloomSanta", 16, 1)
L.ornament(0, 2.5, 5.5)
L.ornament(1, 7.5, 8.5)
L.ornament(2, 11.5, 3.5)
L.line(1, 4, 4.5); L.line(6, 9, 7.5); L.line(5, 11, 1.5)
L.save()
