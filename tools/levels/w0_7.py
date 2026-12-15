"""Tutorial 7 — Stomping: everything on the road north, one thing at a time, and the Jingle Boots."""
from lvl import Level
from course import Course, run, teach
from rooms import R
from north import floes, gusty, aurora, presses, zip_line, rolls, dive, powered

L = Level("w0-7", "Stomping", 1400, 30, "frozenSea", "frozenSea", 0.8, start=[3, 12])

LEVER_DOOR = """
..........................##........
..........................##........
..........................##........
..........................##........
.....oV.o.................##........
....======................##........
..........................G.........
...........o.o............G.........
..........=====...........G.........
..........................G.........
..o.o............o.t..o...G....o.o..
####################################
"""
c = Course(L, 0, 12)
c.g(8)
c.play([
    teach("Ice floes", "Floes sink once you're on: keep hopping",
          "We've come a long way north, dear! The sea here is frozen into floes.",
          "A floe holds you for a moment, then sinks under the water. Hop to the next one!",
          "P:And if I'm too slow?",
          "Then you get a very cold bath. Keep moving."),
    floes(3, 3, 3), run(4),
    teach("Seals", "Seals are only dangerous while they're up",
          "Seals pop up out of holes in the ice. While they're up, they'll bump you.",
          "Wait for one to duck under, then walk over. Or jump on it while it's up!"),
    run(20, "s"),
    teach("Tundra gusts", "Blowing snow means a gust is coming",
          "Out on the tundra the wind blows in gusts. When the snow starts streaming, one's coming.",
          "Cross the cracks while the air is still. And watch out for snow hares: they leap!"),
    gusty(22, push=-300, period=4, pits=((9, 2),), foes="a"), run(4),
    teach("Aurora bridges", "A bridge is only there while its colour is lit",
          "Look up: the northern lights! Here they make bridges of light.",
          "A bridge is only there while its colour shines in the sky. The colours take turns.",
          "Wait on the ledge until your bridge draws itself across, then go!"),
    aurora(5, 5), run(4),
    teach("Toy presses", "Run under a press while it's up",
          "This is the edge of Santa's workshop. Those are toy presses. They stamp down hard!",
          "They shake just before they fall. Go under while they're up and keep going."),
    presses(22, 7, 14), run(4),
    teach("Levers and soldiers", "Whip the lever to open the gate",
          "A gate! Somewhere nearby there's a lever. Whip it with {whip} or bump it, and the gate opens.",
          "Toy soldiers march up and down. Jump on them, or roll into them."),
    R(LEVER_DOOR, 1, 1, bell=1, cap=True, orn=None), run(4),
    teach("Ribbons and paper", "Jump onto the ribbon and hold on",
          "In the wrapping room, ribbons stretch across the big gaps. Hop on and ride!",
          "Then the paper rolls: they come bowling along the floor. Jump them, or whip them away.",
          "P:And the little bugs?",
          "Tape bugs. Very sticky, very fast. Jump on them."),
    zip_line(14, -1), rolls(22, "x"), run(4),
    teach("Clouds and storms", "Keep away from gloom clouds and falling ice",
          "Up in the sky there's more. Gloom clouds bob up and down. Don't touch them!",
          "And where ice dust falls, icicles are about to come crashing down. Wait for them to pass."),
    run(26), run(4),
    teach("The Jingle Boots", "In mid-air, press {down} to stomp",
          "Last one: the Jingle Boots! Jump, then press {down} in the air, and you stomp straight down.",
          "Frozen blocks smash under a stomp. Stomp through the floor to find the way on.",
          "And a stomp on an enemy bounces you extra high.",
          "Like every gift, they only last until the striped post."),
    powered("jingleBoots", dive(4, 3, orn=(1, 1))),
    run(10),
])
L.ornament(0, 100, 15.5)
x = c.x
L.actor("gloomCloud", L.meta["lessons"][-2]["at"][0] + 10, L.meta["lessons"][-2]["at"][1] + 3, dy=1)
L.actor("icicleStorm", L.meta["lessons"][-2]["at"][0] + 20, L.meta["lessons"][-2]["at"][1], rows=8)
L.ornament(2, x - 4, c.h + 3.5)
c.finish(16)
L.save()
