"""Tutorial 6 — Tree Climbing: the way is up. Everything World 2 adds, one at a time."""
from climb import Climb
c = Climb("w0-6", "Tree Climbing", 32, "boughs", 0.6, start=(3, 2))
c.L.meta["lessons"] = []
def teach(col, title, hint, *lines):
    c.L.meta["lessons"].append(dict(at=[col, c.y], title=title, hint=hint, lines=[dict(who="Pom" if t.startswith("P:") else "Nan Nutmeg", text=t.removeprefix("P:").strip() if hasattr(t, "removeprefix") else (t[2:].strip() if t.startswith("P:") else t)) for t in lines]))
teach(9, "The way is up", "Follow the arrows up. Baubles swing, so hop on as they come",
  "Extra class today! In a tree there's no left or right to run to. The only way on is UP.",
  "If you fall a long way you'll come back to your last lantern, so light every one you pass.",
  "Those big glass baubles swing on their strings. They'll carry you if you hop on!")
c.room(14, """
0: o19-22
3: bauble(24,w=3,len=8,swing=2.5,period=4)
6: =18-21 o19-20
8: bauble(12,w=3,len=7,swing=2,period=4)
11: =4-8 O6
""")
teach(12, "Candles", "Stand over a candle and the warm air lifts you",
  "Feel that? Warm air rises. Float over a big candle and up you go!",
  "Steer with {move} while you float. At the top, aim for the next branch.",
  "Some candles flicker. Wait until the flame comes back before you step over it.",
  "P:I'm a snowman. Is this... safe?",
  "Only for a moment at a time, dear. Don't dawdle.")
c.room(16, """
0: =3-10 #11-31~2 C11 o20-23
0: candle(27,w=3,h=7)
5: o28
9: #19-22~1 candle(19,w=2,h=1,period=4)
10: o21
11: =10-14 o12
13: =4-7 o5-6
""")
teach(12, "Paper lanterns", "Stand on a lantern and wait. It floats up by itself",
  "Paper lanterns wait for a passenger. Stand on one and it floats up.",
  "Hop off when it stops! It only stays up there for a moment.",
  "Missed it? Step back down and a new one comes along.",
  "And mind the squirrel. Stand under it and it drops a pinecone right on your hat.",
  "You'll see it hold the cone up first. Keep moving, or whip the cone away with {whip}.")
c.room(16, """
0: =3-10 #11-31~2 C11 o19-21
0: lantern(26,w=3,dy=7,speed=3)
4: o27
8: =19-22 s20 o21
11: =10-14 o11-13
13: =4-7 o5-6
""")
teach(12, "Fairy lights", "Only lit fairy lights hold you. They blink before they go out",
  "Fairy lights! While they're lit you can stand on them. Dark ones won't hold you at all.",
  "They take turns, so when one goes out the next comes on. Watch for the blink.",
  "And that grumpy knot of lights is a Tangle. Don't touch it while it glows!",
  "When its bulbs go dark, jump on it.")
c.room(16, """
0: =3-10 #11-31~2 C11 t25
3: =27-30 o28-29
6: fairy(22,w=3,period=4,group=0) o23
8: fairy(17,w=3,period=4,group=1) o18
10: =10-13 O12
13: =4-7 o5-6
""")
teach(12, "Sticky Mittens", "Hold {move} into a wall to cling, {jump} to spring off",
  "A present for you: Sticky Mittens! Like the scarf, they last until the post at the end.",
  "Jump at a wall and keep holding {move} toward it. You'll cling on and only slide slowly.",
  "Press {jump} while you cling and you'll spring off. Spring from wall to wall to climb!",
  "P:My mittens have never been this sticky.",
  "That's the marmalade, dear.")
c.power("stickyMittens", 18, (11, 19))
c.room(19, """
0: =3-10 #11-31~2 C11
0: %30*15
3: %25*9
4: o28
7: o28
10: o28
12: =20-23 o21-22
14: =9-15 o12-14
16: =4-7 o5-6
""")
teach(13, "Gloom", "Keep climbing! Gloom only stops at the next big branch",
  "Now listen closely. When a Christmas light goes out and nobody fixes it, gloom creeps in.",
  "Those round ghosts are gloomlings. They float in circles. Jump on them, or whip them.",
  "And sometimes the gloom RISES. Don't stop to look, just climb. It can't pass the next branch.",
  "P:Where does it come from?",
  "From something sad, usually. Gloom never goes away by fighting it. You have to light the light.")
c.room(16, """
0: =3-11 #12-31~2 C11 q24
0: gloom(0,w=32,top=16,speed=1.2)
3: =27-30 o28-29
6: =21-24 o22-23
9: =26-29 o27-28
11: =19-22
13: =10-15 o11-14
""")
c.finish(24, """
0: =8-17 #18-31~2 #0-7~2 C19 O4
""")
