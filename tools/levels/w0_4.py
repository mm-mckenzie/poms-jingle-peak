"""Tutorial 4 — Winter Weather: ice, spikes, icicles, the dark, rising slush, and the two power-ups."""
from lvl import Level
from course import Course, run, teach, scarf, sled
from rooms import R

L = Level("w0-4", "Winter Weather", 1600, 40, "caverns", "caverns", 0.8, start=[3, 4])

SLIPPERY = """
.............................o.o..............
............................o...o.............
..............................................
####IIIIIIIIIIIIIIII####IIIII...IIIIIIII######
"""
PRICKLES = """
.......o.o..........o.o............o.............
......o...o........o...o.........................
.................................====............
.................................................
#######^^^##########^^^^######^^^^^^^^^^#########
#################################################
"""
DRIPS = """
##################################################
##################################################
##################################################
........i.....i.....i.........i.......i...........
..................................................
..................................................
....o.......o.....o.....o......o......o...........
##################################################
"""
NIGHT = """
....................O.............................
..................=====...........................
..................................................
..............===.................................
...................................o.o............
.......o.o.........o..............................
......#####....########..........#####............
......#####....########..........#####...o..o.....
##################################################
"""
FLOOD = """
########..............................
########..............................
########..........o..o..o..o..........
########..............................
########............##################
########..====......##################
########............##################
########......o.====##################
########............##################
########..====......##################
########............##################
########......o.====##################
....................##################
..........====......##################
....................##################
....................##################
######################################
"""
c = Course(L, 0, 4)
c.g(8)
c.play([
    teach("Ice", "Ice is slippery: let go early to stop in time",
          "Brr! Wrap up warm. Well, you're a snowman. Wrap up cold!",
          "Ice is slippery. It takes a while to get going, and even longer to stop.",
          "Let go early, or jump: you can steer much better in the air."),
    R(SLIPPERY, 1, 1),
    teach("Icy spikes", "Jump right over the spikes",
          "See those sharp points? Touch them and you lose a heart.",
          "After a bump you flash for a moment, and nothing can hurt you. Use that time to get away!"),
    R(PRICKLES, 2, 2),
    teach("Icicles", "When an icicle shakes, move!",
          "Look up! When you walk under an icicle, it shakes… and then it drops.",
          "Run straight past, or wait a step back until it has fallen. Never stop underneath."),
    R(DRIPS, 1, 1),
    teach("In the dark", "Your lantern lights the way",
          "It's pitch black in there. Luckily, you've got a lantern.",
          "P: I can only see a little bit around me.",
          "Then take it slowly, and look before you leap. Peppermints often show the way."),
    R(NIGHT, 1, 1, dark=True, orn=0),
    teach("Rising slush", "Climb! The slush is coming up",
          "Uh-oh, I hear bubbling. That shaft fills up with peppermint slush as soon as you step in.",
          "P: Is it tasty?",
          "Don't find out! Keep climbing and don't look down. You have plenty of time if you keep moving."),
    R(FLOOD, 1, 13, cap=True, extra=lambda L, x, y: L.actor("slush", x + 8, y + 1, w=12, top=y + 13, speed=0.9)),
    teach("The Gust Scarf", "Jump again in the air, then hold {jump} to glide",
          "Now for my favourite: glowing gifts! Each one has a magic power inside.",
          "This one is the Gust Scarf. Press {jump} again in the air and the wind gives you a second jump.",
          "Then keep holding {jump} to float down slowly. You can cross enormous gaps like that!",
          "The magic only works until the striped post. The bar at the top shows how much is left."),
    scarf((7, 9)),
    teach("Windy chimneys", "Let the wind lift you, and hold {jump} to glide",
          "Another scarf, and this time there's wind blowing up out of the chimneys.",
          "Float into the moving air while you hold {jump}, and it lifts you up high."),
    scarf((4, 5, 11), orn=1),
    teach("The Rocket Sled", "The sled drives itself: just jump the pits",
          "And the other gift: the Rocket Sled! It zooms along all by itself.",
          "You only have to jump. There's a sign before every pit.",
          "Don't worry about the walls of ice. The sled smashes straight through them!"),
    sled("pwp", avalanche=False),
    teach("Avalanches", "Stay ahead of the snow!",
          "P: Nan… what's that rumbling?",
          "An avalanche! It comes roaring after you, and it doesn't stop for anyone.",
          "The sled is faster than the snow. Keep jumping, don't crash, and you'll be fine."),
    sled("wpmpw"),
    R("""
..................O..............
................=====............
.................................
...........====..................
.................................
.................................
#################################
""", 1, 1, orn=2),
])
c.finish(18)
L.save()
