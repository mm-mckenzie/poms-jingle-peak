"""Set-piece library for long levels. A Course walks left to right: every piece starts and ends on solid
ground at row c.h, draws itself at column c.x and moves the cursor. Pieces mix freely; tools/Pathfinder.swift
then proves each checkpoint-to-checkpoint stretch can be crossed with Pom's real physics."""
from lvl import Level

FOES = {"g": "grumpyGift", "h": "hollyHedgehog", "f": "fruitcakeBlob", "n": "nutcracker"}

class Course:
    def __init__(self, L, x, h, floor="#"):
        self.L, self.x, self.h, self.floor = L, x, h, floor
        self.last_cp = max([k[0] for k in L.meta["checkpoints"]], default=x)

    # ── basics ──
    def g(self, n, h=None):
        """n columns of ground; returns the first column."""
        s, h = self.x, self.h if h is None else h
        self.L.ground(s, s + n - 1, h)
        if self.floor != "#": self.L.fill(s, s + n - 1, h - 1, h - 1, self.floor)
        self.x += n
        return s
    def pit(self, n): s = self.x; self.x += n; return s
    def foe(self, kind, c, r=None):
        r = self.h if r is None else r
        if kind == "b": self.L.actor("jingleBat", c, r + 4)
        else: self.L.actor(FOES[kind], c, r)
    def cp(self, force=False):
        if force or self.x - self.last_cp >= 14:
            s = self.g(6); self.L.checkpoint(s + 2, self.h); self.last_cp = s + 2
    def play(self, pieces):
        for p in pieces:
            p(self); self.cp()
            if self.h > 12: drop(self.h - 4 - self.x % 3, "g")(self); self.cp()   # climbed too high: tumble back down
            assert 2 <= self.h <= 16, f"height {self.h} after column {self.x}"

    def finish(self, n=16):
        self.cp(force=self.x - self.last_cp > 20)
        s = self.g(n); self.L.line(s + 1, s + n - 8, self.h + .5)
        self.L.meta["goal"] = [s + n - 5, self.h]
        self.L.crop(self.x)

# Every function below returns a piece: a callable taking the Course.

def run(n, foes="", mints=True, cocoa=False):
    """Open ground with foes spread along it."""
    def f(c):
        s = c.g(n)
        for i, k in enumerate(foes): c.foe(k, s + round((i + 1) * n / (len(foes) + 1)))
        if mints: c.L.line(s + 2, s + n - 3, c.h + .5, 2.0)
        if cocoa: c.L.actor("cocoa", s + n - 3, c.h)
    return f

def gaps(widths, plat=4, foes="", dh=()):
    """Platforms separated by pits; optional height changes."""
    def f(c):
        c.g(3)
        for i, w in enumerate(widths):
            h0 = c.h
            s = c.pit(w); c.h += dh[i] if i < len(dh) else 0
            c.L.arc(s - 1, h0 + .5, s + w, c.h + .5, 1.8, 4)
            p = c.g(plat)
            if i < len(foes) and foes[i] != "-": c.foe(foes[i], p + plat // 2)
    return f

def pillars(dhs, gap=3, w=2, bats=False):
    """Narrow chimney-tops over a long drop."""
    def f(c):
        c.g(3); base = c.h
        for i, d in enumerate(dhs):
            s = c.pit(gap); p = c.g(w, base + d)
            c.L.mints([(p + (w - 1) / 2, base + d + .5), (s + gap / 2 - .5, base + d + 2.2)])
            if bats and i % 2: c.foe("b", p, base + d)
        c.pit(gap); c.g(3)
    return f

def stairs(n, up=1, w=3, foes=""):
    def f(c):
        c.g(2)
        for i in range(n):
            c.h += up; s = c.g(w)
            c.L.mints([(s + w / 2 - .5, c.h + .5)])
            if i < len(foes) and foes[i] != "-": c.foe(foes[i], s + 1)
        c.g(2)
    return f

def roll(n, foes="", secret=None):
    """A wall with a one-tile crawlspace: roll through as a snowball."""
    def f(c):
        s = c.g(n + 6); L = c.L
        L.fill(s + 3, s + 2 + n, c.h + 1, c.h + 7)
        L.line(s + 3, s + 2 + n, c.h + .4, 1.5)
        for i, k in enumerate(foes): c.foe(k, s + 3 + round((i + 1) * n / (len(foes) + 1)))
    return f

def tower(up, bat=False, icicles=False):
    """Climb a tinsel rope to a higher ledge."""
    def f(c):
        s = c.g(6); L = c.L
        L.rope("climb", s + 4, c.h + up + 3, up + 2)
        L.mints([(s + 4, c.h + 3 + i * 1.6) for i in range(int(up / 1.6))])
        if bat: L.actor("jingleBat", s + 1, c.h + up)
        c.h += up; p = c.g(5)
        L.line(p + 1, p + 4, c.h + .5)
    return f

def swings(n, orn=None, bats=False):
    """Swing from light-string to light-string over a chasm."""
    def f(c):
        c.g(3); L, h = c.L, c.h
        s = c.pit(5 + 7 * (n - 1) + 5)
        for i in range(n):
            L.rope("swing", s + 4 + 7 * i, h + 8, 6)
            L.mints([(s + 4 + 7 * i, h + 4.5)])
            if i < n - 1: L.mints([(s + 7.5 + 7 * i, h + 5.5)])
            if bats and i % 2: L.actor("jingleBat", s + 7 + 7 * i, h + 8)
        if orn is not None: L.ornament(orn, s + 6 + 7 * (n - 1), h + 7)
        c.g(5)
    return f

def switchback(w=20, foes="g", foes1="h", foes2="", orn=None, spring=True):
    """Three stacked floors: right along the bottom, back left along the middle, right again over the top (+10)."""
    def f(c):
        s = c.g(w); L, h = c.L, c.h
        L.fill(s + 4, s + w - 5, h + 4, h + 4)             # middle floor (stand at h+5)
        L.fill(s + 3, s + 3, h + 4, h + 12)                # left wall
        L.fill(s + 8, s + w - 1, h + 9, h + 9)             # top floor (stand at h+10)
        L.fill(s + w - 1, s + w - 1, h, h + 9)             # right wall
        if spring: L.actor("marshmallow", s + w - 3, h)
        else: L.rope("climb", s + w - 3, h + 8, 7)
        L.rope("climb", s + 6, h + 13, 7)
        L.line(s + 2, s + w - 5, h + .5, 2.0); L.line(s + 7, s + w - 6, h + 5.5, 2.0); L.line(s + 10, s + w - 2, h + 10.5, 2.0)
        def spread(ks, a, b, r):
            for i, k in enumerate(ks): c.foe(k, a + round((i + 1) * (b - a) / (len(ks) + 1)), r)
        spread(foes, s + 5, s + w - 4, h); spread(foes1, s + 8, s + w - 5, h + 5); spread(foes2, s + 9, s + w - 1, h + 10)
        if orn is not None: L.ornament(orn, s + 4.6, h + 5.6)
        c.h += 10; c.g(3)
    return f

def drop(down, foes=""):
    """Tumble down past candy-cane ledges."""
    def f(c):
        L, h = c.L, c.h; d = min(down, h - 3)
        if d < 2: run(10, foes)(c); return
        c.g(3); c.h -= d; s = c.g(11)
        for i, r in enumerate(range(h - 4, c.h + 2, -4)):
            a = s + (4 if i % 2 == 0 else 1)
            L.fill(a, a + 3, r, r, "="); L.line(a, a + 3, r + 1.5)
        L.line(s + 2, s + 9, c.h + .5, 2.0)
        for i, k in enumerate(foes): c.foe(k, s + 5 + 3 * i)
    return f

def marsh_wall(up=6, orn=None):
    """Bounce off a marshmallow over a tall wall."""
    def f(c):
        s = c.g(7); L = c.L
        L.actor("marshmallow", s + 4, c.h)
        L.mints([(s + 4, c.h + 2.5 + i) for i in range(up - 1)])
        if orn is not None: L.ornament(orn, s + 2, c.h + 7)
        c.h += up; c.g(5)
    return f

def marsh_chain(n, orn=None, bats=False):
    """Bounce across a chasm on marshmallows."""
    def f(c):
        c.g(4); L, h = c.L, c.h
        s = c.pit(6 * n + 3)
        for i in range(n):
            p = s + 3 + 6 * i
            L.ground(p, p, h - 1); L.actor("marshmallow", p, h - 1)
            L.arc(p, h + 1.5, p + 6, h + 1.5, 3.2, 4)
            if bats and i % 2: L.actor("jingleBat", p + 3, h + 5)
        if orn is not None: L.ornament(orn, s + 6, h + 6.5)
        c.g(5)
    return f

def crumbles(n, w=2, gap=2, dhs=()):
    """Gingerbread steps that fall away: keep moving."""
    def f(c):
        c.g(3); L = c.L; r = c.h
        c.pit(gap)
        for i in range(n):
            r += dhs[i] if i < len(dhs) else 0
            s = c.pit(w)
            for k in range(w): L.actor("crumble", s + k, r - 1)
            L.mints([(s + w / 2 - .5, r + .6)])
            c.pit(gap)
        c.h = r; c.g(4)
    return f

def crumble_tower(orn=None, bat=False):
    """Zigzag up a shaft of crumbling steps (+9); falling only costs the climb."""
    def f(c):
        s = c.g(11); L, h = c.L, c.h
        for a, r in ((s + 5, h + 2), (s + 1, h + 5), (s + 6, h + 8)):
            for k in range(3): L.actor("crumble", a + k, r)
            L.mints([(a + 1, r + 1.6)])
        if orn is not None: L.ornament(orn, s + 1, h + 9.5)
        if bat: L.actor("jingleBat", s + 4, h + 8)
        c.h += 9; c.g(4)
    return f

def ledges(up=9, foes=""):
    """Hop up a shaft of candy-cane ledges."""
    def f(c):
        s = c.g(12); L, h = c.L, c.h
        for i, r in enumerate(range(3, up + 1, 3)):
            a = s + (6 if i % 2 == 0 else 1)
            L.fill(a, a + 4, h + r - 1, h + r - 1, "="); L.line(a, a + 4, h + r + .5, 2.0)
            if i < len(foes) and foes[i] != "-": c.foe(foes[i], a + 2, h + r)
        c.h += up; c.g(4)
    return f

def guard(n=18, nuts=1, foes=""):
    """Nutcrackers on toy blocks, with blocks to duck behind on the way in."""
    def f(c):
        s = c.g(n); L, h = c.L, c.h
        for i in range(nuts):
            b = s + n - 4 - 8 * i
            L.fill(b - 1, b + 1, h, h + 1); L.actor("nutcracker", b, h + 2)
            if b - 6 > s + 1: L.fill(b - 5, b - 5, h, h)
        for i, k in enumerate(foes): c.foe(k, s + 3 + 3 * i)
        L.line(s + 1, s + n - 2, h + 3.5 if nuts > 1 else h + 1.5, 3.0)
        c.g(3)
    return f

def slide(holes=3, w=3, land=5, foes=""):
    """Ice with spike trenches."""
    def f(c):
        c.g(2); L, h = c.L, c.h
        for i in range(holes):
            s = c.g(land); L.fill(s, s + land - 1, h - 1, h - 1, "I")
            if i < len(foes) and foes[i] != "-": c.foe(foes[i], s + land // 2)
            t = c.pit(w); L.ground(t, t + w - 1, h - 2); L.fill(t, t + w - 1, h - 2, h - 2, "^")
            L.arc(t - 1, h + .5, t + w, h + .5, 2.0, 4)
        s = c.g(land); L.fill(s, s + land - 1, h - 1, h - 1, "I")
        c.g(2)
    return f

def icicles(n=18, foes=""):
    """Low ceiling dripping with icicles."""
    def f(c):
        s = c.g(n + 4); L, h = c.L, c.h
        L.fill(s + 2, s + n + 1, h + 6, h + 10)
        for i, k in enumerate(range(s + 5, s + n, 4)): L.actor("fallingIcicle", k, h + 6)
        L.line(s + 2, s + n + 1, h + .5, 2.0)
        for i, k in enumerate(foes): c.foe(k, s + 6 + 6 * i)
    return f

def shelves(n=18, foes="", orn=None, cocoa=False):
    """Busy yard with two storeys of candy-cane shelves and a treat on top."""
    def f(c):
        s = c.g(n); L, h = c.L, c.h
        L.fill(s + 3, s + 8, h + 2, h + 2, "="); L.fill(s + 10, s + 15, h + 5, h + 5, "="); L.fill(s + 3, s + 7, h + 8, h + 8, "=")
        L.line(s + 3, s + 8, h + 3.5); L.line(s + 10, s + 15, h + 6.5)
        if orn is not None: L.ornament(orn, s + 4, h + 9.8)
        else: L.line(s + 3, s + 7, h + 9.5)
        if cocoa: L.actor("cocoa", s + 13, h + 6)
        for i, k in enumerate(foes):
            spots = [(s + 12, h), (s + 6, h + 3), (s + 13, h + 6), (s + 7, h)]
            c.foe(k, *spots[i % 4])
    return f

def scarf(gapsw=(4, 4, 11, 4), orn=None, snow=.9):
    """Gust Scarf section: ride the chimney drafts and glide the wide gap."""
    def f(c):
        if c.x - c.last_cp > 8: c.cp(force=True)
        L = c.L; s = c.g(7); L_start = [s + 1, c.h]
        h0 = c.h; todo = orn
        for i, w in enumerate(gapsw):
            p = c.pit(w); nh = h0 + (i % 2)
            if w <= 6: L.wind(p, 0, w, c.h + 6)
            L.arc(p - .5, c.h + .5, p + w - .5, nh + .5, 3.0 if w <= 6 else 2.4, 5 if w <= 6 else w)
            if todo is not None and w > 6:
                L.fill(p + 3, p + 5, h0 + 6, h0 + 6, "="); L.ornament(todo, p + 4, h0 + 8); todo = None; L.mints([(p + 3, h0 + 7.5), (p + 5, h0 + 7.5)])
            c.h = nh; last = c.g(4 if i < len(gapsw) - 1 else 5)
        L.section("gustScarf", L_start, last + 3, snow=snow)
        c.cp(force=True)
    return f

def sled(plan="wpwpp", avalanche=True, snow=.9):
    """Rocket Sled dash. w: smash an ice wall, p: jump a pit, P: wide pit, s: step up, m: run of mints."""
    def f(c):
        if c.x - c.last_cp > 8: c.cp(force=True)
        L = c.L; s = c.g(9); start = [s + 1, c.h]
        L.line(s + 4, s + 8, c.h + .5)
        for k in plan:
            if k == "w":
                p = c.g(7); L.fill(p + 3, p + 3, c.h, L.h - 1, "B"); L.line(p + 4, p + 6, c.h + .5)
            elif k in "pP":
                w = 3 if k == "p" else 4
                p = c.g(7); L.actor("sign", p, c.h); q = c.pit(w); L.arc(q - 1.5, c.h + .5, q + w + .5, c.h + .5, 2.0, 5); c.g(3)
            elif k == "s": c.g(5); c.h += 1; p = c.g(4); L.line(p, p + 3, c.h + .5)
            elif k == "m": p = c.g(6); L.line(p, p + 5, c.h + .5)
        e = c.g(6)
        L.section("rocketSled", start, e + 3, snow=snow)
        if avalanche: L.actor("avalanche", s + 5, c.h, startX=s + 5, endX=e + 3)
        c.cp(force=True)
    return f
