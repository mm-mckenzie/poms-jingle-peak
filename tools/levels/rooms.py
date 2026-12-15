"""Hand-drawn rooms. A room is an ASCII picture; every picture is used once, in one level.

Tiles:  # solid  = candy-cane platform  I ice  ^ spikes  B ice wall  > < conveyor belts
Things: o peppermint  g h f n p enemies (gift, hedgehog, fruitcake, nutcracker, penguin)  b bat  U cocoa
        O ornament  M marshmallow  c crumbling step  i icicle (hangs from the tile above)  C checkpoint
        |  climbing rope (a column of them)   S!!  swinging lights (S at the top)   K bell   G gate (a column)
        W warning sign   L practice snow cannon (counts as a bell)
World 3: F frozen block (stomp it)  s seal  a snow hare  t toy soldier  x tape bug  Y toy press  V lever (like a bell)
        R paper-roll chute (rolls go left)
Columns are filled solid below the picture wherever its bottom row is solid."""
import os
from course import Course, FOES

ALL = set()

TILES = "#=I^B><F"

def draw(c, art, enter, exit, bell=0, orn=None, dark=False, extra=None, cap=False):
    """Stamp `art` at the cursor. `enter`/`exit`: picture row (0 = bottom) Pom stands on at the left/right edge.
    `cap`: walls that touch the top of the picture carry on to the top of the world, so nobody can hop over them."""
    rows = [r.rstrip() for r in art.strip("\n").split("\n")][::-1]
    w = max(map(len, rows)); L = c.L; x, y = c.x, c.h - enter
    assert y >= 0, f"room at column {x} sinks below the world ({y})"
    assert y + len(rows) <= L.h, f"room at column {x} pokes out of the top ({y + len(rows)} > {L.h})"
    at = lambda r, k: rows[r][k] if 0 <= r < len(rows) and 0 <= k < len(rows[r]) else "."
    tops = lambda k: [r + 1 for r in range(len(rows)) if at(r, k) in "#I=><" and at(r + 1, k) not in "#I><" and at(r + 2, k) not in "#I><"]
    assert enter in tops(0), f"room at column {x}: can't enter at row {enter}, only {tops(0)}"
    assert exit in tops(w - 1), f"room at column {x}: can't leave at row {exit}, only {tops(w - 1)}"
    orns = [orn] if isinstance(orn, int) else list(orn or [])
    for r in range(len(rows)):
        for k in range(w):
            ch, X, Y = at(r, k), x + k, y + r
            if ch in ". !": continue
            if ch in TILES:
                L.fill(X, X, Y, Y, ch)
                if r == 0 and ch in "#I><": L.fill(X, X, 0, Y - 1, "#")
            elif ch == "o": L.mints([(X, Y + .5)])
            elif ch in FOES: L.actor(FOES[ch], X, Y)
            elif ch == "p": L.actor("penguin", X, Y)
            elif ch == "b": L.actor("jingleBat", X, Y)
            elif ch == "W": L.actor("sign", X, Y)
            elif ch == "L": L.actor("snowLauncher", X, Y, id=bell, hits=2)
            elif ch == "U": L.actor("cocoa", X, Y)
            elif ch == "O": L.ornament(orns.pop(0), X, Y + .5)
            elif ch == "M": L.actor("marshmallow", X, Y)
            elif ch == "c": L.actor("crumble", X, Y)
            elif ch == "i": L.actor("fallingIcicle", X, Y + 1)
            elif ch == "K": L.actor("bell", X, Y, id=bell)
            elif ch == "V": L.actor("lever", X, Y, id=bell)
            elif ch == "Y": L.actor("toyPress", X, Y, period=3, phase=round((X * .29) % 1, 2))
            elif ch == "R": L.actor("paperRolls", X, Y, period=3.5, dir=-1)
            elif ch == "C": L.checkpoint(X, Y); c.last_cp = X
            elif ch in "|S":
                if ch == "|" and at(r + 1, k) == "|": continue
                n = 1
                while at(r - n, k) == ("|" if ch == "|" else "!"): n += 1
                L.rope("climb" if ch == "|" else "swing", X, Y, n)
            elif ch == "G":
                if at(r - 1, k) == "G": continue
                n = 1
                while at(r + n, k) == "G": n += 1
                L.actor("gate", X, Y, id=bell, h=n)
            else: raise ValueError(f"unknown symbol {ch!r}")
    if cap:
        for k in range(w):
            if at(len(rows) - 1, k) == "#": L.fill(x + k, x + k, y + len(rows), L.h - 1, "#")
    assert not orns, "ornament index given but no O in the picture"
    if dark: L.dark(x, x + w)
    if extra: extra(L, x, y)
    if os.environ.get("ROOMS"): print(f"  room {len(c.drawn)}: columns {x}-{x + w - 1}, floor row {y}")
    key = art.strip()
    assert key not in ALL, "this picture is already used somewhere"
    ALL.add(key); c.drawn.append(key)
    c.x += w; c.h = y + exit

def R(art, enter, exit, **kw):
    return lambda c: draw(c, art, enter, exit, **kw)

def relay(*pts, speed=1000, last=(45, .7)):
    """Cannons that fire Pom from one to the next: `pts` are (column, row) in the room; `last` is the final (angle, time)."""
    import math
    def f(L, x, y):
        for i, (a, b) in enumerate(pts):
            if i + 1 < len(pts):
                dx, dy = pts[i + 1][0] - a, pts[i + 1][1] - b
                ang, t = math.degrees(math.atan2(dy, dx)), math.hypot(dx, dy) * 64 / speed + .15
            else: ang, t = last
            L.actor("popper", x + a, y + b, angle=round(ang, 2), time=round(t, 3), **({"speed": speed} if speed != 1000 else {}))
            if i + 1 < len(pts):
                n = max(2, int(math.hypot(dx, dy) / 2.2))
                L.mints([(x + a + dx * k / n, y + b + .5 + dy * k / n) for k in range(1, n)])
    return f
def hops(*tops, n=6, vel=1550, held=1820, g=3600, run=520):
    """A peppermint trail along the bounces from one marshmallow to the next: `tops` are (column, height) of the landing spots.
    It shows the plain bounce where that is enough, and the higher one (jump held) where it isn't."""
    import math
    def f(L, x, y):
        for (a, b), (c, d) in zip(tops, tops[1:]):
            for v in (vel, held):
                left = v * v - 2 * g * (d - b) * 64
                if left < 0: continue          # doesn't get that high
                t = (v + math.sqrt(left)) / g
                if t * run / 64 + .4 >= c - a: break
            L.mints([(x + a + (c - a) * k, y + b + .4 + (v * t * k - g * (t * k) ** 2 / 2) / 64) for k in ((i + .5) / n for i in range(n))])
    return f
def both(*fs): return lambda L, x, y: [f(L, x, y) for f in fs]

def car(col, row, w=4, dx=0, dy=0, period=6, phase=0):
    """A gondola: its floor starts at (col, row) in the room and glides dx, dy tiles and back."""
    return lambda L, x, y: L.actor("gondola", x + col, y + row, w=w, dx=dx, dy=dy, period=period, phase=phase)

def ride(kind, col, row, w, dx, dy=0, speed=7, wave=0, waves=1):
    """Waits for Pom, then carries him dx, dy tiles."""
    p = dict(w=w, dx=dx, dy=dy, speed=speed)
    if wave: p.update(wave=wave, waves=waves)
    return lambda L, x, y: L.actor(kind, x + col, y + row, **p)
def cable(*a, **k): return ride("cableCar", *a, **k)
def star(*a, **k): return ride("rideStar", *a, **k)
def train(*a, **k): return ride("toyTrain", *a, **k)
def music(*blocks, period=4):
    """Music-box blocks: (column, row, width, group)."""
    return lambda L, x, y: [L.actor("twinkle", x + a, y + b, w=w, group=g, period=period) for a, b, w, g in blocks]
