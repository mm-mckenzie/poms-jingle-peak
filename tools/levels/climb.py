"""Climbing levels (World 2). The map is a tower: rooms are stacked bottom to top, and every room is drawn once.

A room is a list of lines "row: things". `row` is the height Pom stands at above the room's floor (the floor is row 0),
so a platform and whatever stands on it share a line. Columns are the level's own.

  #a-b  bough (solid; add ~t for t tiles thick)   =a-b  candy-cane platform   Ia-b ice   ^a-b spikes lying there
  ca-b  gingerbread steps that crumble            %a-b*h  solid wall, h tiles up from this row
  oA[-B[/step]] peppermints   OA ornament (next index)   CA checkpoint   UA cocoa
  gA hA fA nA gift, hedgehog, fruitcake, nutcracker   bA bat   sA squirrel   tA tangle   qA gloomling
  |A*n climbing rope, its foot at this row, n long     SA*n swinging lights, hanging n down to this row
  name(col,key=value,…): bauble candle lantern fairy wind gloom icicle
Anything may carry .5 columns."""
import os, re
from lvl import Level

FOES = dict(g="grumpyGift", h="hollyHedgehog", f="fruitcakeBlob", n="nutcracker", b="jingleBat", s="squirrel", t="tangle", q="gloomling", U="cocoa")
KINDS = dict(bauble="bauble", candle="candle", lantern="skyLantern", fairy="fairyLight", wind="windZone", gloom="gloomTide", icicle="fallingIcicle")
ALL = set()

class Climb:
    def __init__(self, id, name, w, theme, snow, start=(4, 2)):
        self.L = Level(id, name, w, 330, theme, theme, snow, start=list(start)); self.w = w
        self.L.meta.update(climb=True, darkRows=[])
        self.y, self.orns, self.n = start[1], 0, 0
        self.L.fill(0, w - 1, 0, start[1] - 1)

    def room(self, height, art, dark=False, mirror=False):
        """Draws a room whose floor is the current row; the next room's floor is `height` rows higher."""
        L, y, w = self.L, self.y, self.w
        key = re.sub(r"\s+", " ", art.strip()); assert key not in ALL, "this room is already used"; ALL.add(key)
        if os.environ.get("ROOMS"): print(f"  room {self.n}: rows {y}-{y + height}")
        self.n += 1
        num = lambda s: float(s) if "." in s else int(s)
        for line in art.strip().split("\n"):
            line = line.split("//")[0].strip()
            if not line: continue
            r, rest = line.split(":", 1); r = num(r.strip()); Y = y + r; row = int(Y)
            for m in re.finditer(r"([a-z]+)\(([^)]*)\)|(\S)(\S*)", rest):
                if m[1]:
                    a = m[2].split(","); c = num(a[0]); p = {k.strip(): num(v) for k, v in (x.split("=") for x in a[1:])}
                    if m[1] == "gloom": p["top"] = y + p["top"]
                    L.actor(KINDS[m[1]], c, Y, **p); continue
                k, s = m[3], m[4]
                if k in "#=Ic^":
                    s, _, t = s.partition("~"); a, _, b = s.partition("-"); a, b = int(a), int(b or a)
                    assert 0 <= a <= b < w, f"room {self.n} row {r}: {k}{s} is outside the tree"
                    if k == "c": [L.actor("crumble", x, row - 1) for x in range(a, b + 1)]
                    elif k == "^": L.fill(a, b, row, row, "^")
                    else: L.fill(a, b, row - int(t or 1), row - 1, k)
                elif k == "%":
                    s, h = s.split("*"); a, _, b = s.partition("-"); L.fill(int(a), int(b or a), row, row + int(h) - 1)
                elif k == "o":
                    s, _, st = s.partition("/"); a, _, b = s.partition("-"); L.line(num(a), num(b or a), Y + .5, float(st or 1))
                elif k == "O": L.ornament(self.orns, num(s), Y + .5); self.orns += 1
                elif k == "C": L.checkpoint(num(s), row)
                elif k == "|": c, n = s.split("*"); L.rope("climb", int(c), row + int(n) - 1, int(n))
                elif k == "S": c, n = s.split("*"); L.rope("swing", int(c), row + int(n) - 1, int(n))
                elif k in FOES: L.actor(FOES[k], num(s), Y)
                else: raise ValueError(f"unknown: {m[0]!r} in {line!r}")
        if dark: L.meta["darkRows"].append([y, y + height])
        self.y += height

    def power(self, kind, start, end):
        """The stretch from here: `start` column of the gift (row = this floor); `end` (column, rows up) of its last post."""
        L, y = self.L, self.y
        L.meta["sections"].append(dict(power=kind, start=[start, y], endX=end[0], endY=y + end[1]))
        L.actor("powerupGift", start, y, power=dict(gustScarf=0, rocketSled=1, stickyMittens=2)[kind], reach=self.w)

    def finish(self, goal, art):
        self.room(14, art); L = self.L
        L.meta["goal"] = [goal, self.y - 14]
        L.h = self.y; L.g = L.g[:self.y]
        assert self.orns == 3, f"{self.orns} ornaments"
        L.save()
