"""The cursor that strings a level together, plus the few adjustable pieces (power-up runs, ice trenches).
Everything else is a hand-drawn room: see rooms.py. tools/Pathfinder.swift then proves each
checkpoint-to-checkpoint stretch can be crossed with Pom's real physics."""
from lvl import Level

FOES = {"g": "grumpyGift", "h": "hollyHedgehog", "f": "fruitcakeBlob", "n": "nutcracker",
        "s": "seal", "a": "snowHare", "t": "toySoldier", "x": "tapeBug"}

class Course:
    def __init__(self, L, x, h, floor="#"):
        self.L, self.x, self.h, self.floor = L, x, h, floor
        self.drawn = []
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

def teach(title, hint, *lines):
    """Nan Nutmeg is waiting: the game pauses for her lesson (tutorial levels). Lines starting "P:" are Pom's."""
    def f(c):
        s = c.g(11)
        said = [dict(who="Pom" if t.startswith("P:") else "Nan Nutmeg", text=t[2:].strip() if t.startswith("P:") else t) for t in lines]
        c.L.meta.setdefault("lessons", []).append(dict(at=[s + 2, c.h], title=title, hint=hint, lines=said))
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
