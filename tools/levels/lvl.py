"""Tiny level-authoring helper. Row 0 is the bottom; output text lists the top row first."""
import json, math, os

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "Resources", "levels")

class Level:
    def __init__(self, id, name, w, h, theme, music, snow, start, goal=None, boss=False):
        self.id, self.w, self.h = id, w, h
        self.g = [["."] * w for _ in range(h)]
        self.meta = dict(id=id, name=name, theme=theme, music=music, snow=snow, start=start,
                         goal=goal or [w - 3, 1], checkpoints=[], actors=[], ropes=[], sections=[], boss=boss, dark=[])

    def fill(self, c0, c1, r0, r1, ch="#"):
        for r in range(max(0, r0), min(self.h, r1 + 1)):
            for c in range(max(0, c0), min(self.w, c1 + 1)):
                self.g[r][c] = ch

    def ground(self, c0, c1, h, ch="#"):
        """Solid columns c0..c1 with the walkable surface at row h (rows 0..h-1 filled)."""
        self.fill(c0, c1, 0, h - 1, ch)

    def gap(self, c0, c1):
        self.fill(c0, c1, 0, self.h - 1, ".")

    def actor(self, type, c, r, **props):
        a = {"type": type, "at": [c, r]}
        if props: a["props"] = props
        self.meta["actors"].append(a)

    def mints(self, pts):
        for c, r in pts: self.actor("peppermint", round(c, 2), round(r, 2))

    def line(self, c0, c1, r, step=1.0):
        n = int(round((c1 - c0) / step))
        self.mints([(c0 + i * step, r) for i in range(n + 1)])

    def arc(self, c0, r0, c1, r1, peak, n):
        """Peppermints along a jump parabola from (c0,r0) to (c1,r1) rising `peak` rows above the higher end."""
        top = max(r0, r1) + peak
        pts = []
        for i in range(n):
            t = (i + 0.5) / n
            c = c0 + (c1 - c0) * t
            # quadratic through the three points
            r = (1 - t) ** 2 * r0 + 2 * (1 - t) * t * (2 * top - (r0 + r1) / 2) + t ** 2 * r1
            pts.append((c, r))
        self.mints(pts)

    def ornament(self, i, c, r): self.actor("goldenOrnament", c, r, index=i)
    def bonus(self, c, r):
        """A little diamond of peppermints: a reward for exploring."""
        self.mints([(c - .7, r), (c + .7, r), (c, r + .7), (c, r - .7)])
    def dark(self, c0, c1): self.meta["dark"].append([c0, c1])
    def crop(self, w):
        self.w = w; self.g = [row[:w] for row in self.g]
    def checkpoint(self, c, r): self.meta["checkpoints"].append([c, r])
    def rope(self, kind, c, r, length): self.meta["ropes"].append({"kind": kind, "at": [c, r], "length": length})
    def wind(self, c, r, w, h, lift=None):
        p = dict(w=w, h=h)
        if lift: p["lift"] = lift
        self.actor("windZone", c, r, **p)
    def section(self, power, start, endX, snow=None):
        s = {"power": power, "start": start, "endX": endX}
        if snow is not None: s["snow"] = snow
        self.meta["sections"].append(s)
        self.actor("powerupGift", start[0] + 1, start[1], power=["gustScarf", "rocketSled", "stickyMittens", "jingleBoots"].index(power))

    def save(self):
        text = "\n".join("".join(row) for row in reversed(self.g)) + "\n"
        open(os.path.join(OUT, self.id + ".txt"), "w").write(text)
        m = dict(self.meta)
        with open(os.path.join(OUT, self.id + ".json"), "w") as f:
            f.write("{\n")
            keys = list(m.keys())
            for k in keys:
                v = m[k]
                if k in ("actors", "ropes", "sections", "checkpoints"):
                    f.write(f'  "{k}": [\n' + ",\n".join("    " + json.dumps(x) for x in v) + "\n  ]")
                else:
                    f.write(f'  "{k}": {json.dumps(v)}')
                f.write(",\n" if k != keys[-1] else "\n")
            f.write("}\n")
        mints = sum(1 for a in m["actors"] if a["type"] == "peppermint")
        print(f"{self.id}: {self.w}x{self.h}, {len(m['actors'])} actors, {mints} peppermints")
