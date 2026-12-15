"""Pieces for World 3, the road north. Each returns a piece for Course.play (a callable taking the Course)."""
from course import Course


def powered(kind, *pieces, snow=.9):
    """A power-up stretch: a gift on a ledge, the pieces, then the post where it ends."""
    def f(c):
        if c.x - c.last_cp > 8: c.cp(force=True)
        s = c.g(6); start = [s + 1, c.h]
        c.L.line(s + 3, s + 5, c.h + .5)
        for p in pieces: p(c); c.last_cp = c.x   # no checkpoints inside the stretch; it's short
        e = c.g(5)
        c.L.section(kind, start, e + 3, snow=snow)
        c.cp(force=True)
    return f


def floes(*gaps, w=3, dh=(), orn=None):
    """Open sea: ledge, then ice floes with `gaps` of water between them, then the far ledge.
    `dh`: height change of each floe from the last (default flat). `orn`: (floe number, ornament index) floating above it."""
    def f(c):
        L, h0 = c.L, c.h
        x = c.pit(0); h = h0
        for i, g in enumerate(gaps):
            last = i == len(gaps) - 1
            nh = h + (dh[i] if i < len(dh) else 0)
            L.arc(x - .5, h + .5, x + g + .5, nh + .5, 1.8, max(2, g))
            x += g; h = nh
            if last: break
            L.actor("iceFloe", x, h, w=w)
            L.line(x + .5, x + w - 1.5, h + .5)
            if orn and orn[0] == i: L.ornament(orn[1], x + w / 2 - .5, h + 4.5); L.mints([(x + w / 2 - .5, h + 3)])
            x += w
        c.x = x; c.h = h
    return f


def gusty(n, push=-300, period=4, phase=0, pits=(), foes="", h=9):
    """Open tundra with a gust blowing across it in bursts. `pits`: (offset, width) holes in the ground."""
    def f(c):
        L, s = c.L, c.x
        holes = dict(pits)
        k = 0
        while k < n:
            if k in holes: c.pit(holes[k]); L.arc(s + k - 1, c.h + .5, s + k + holes[k], c.h + .5, 2.0, holes[k] + 1); k += holes[k]
            else: c.g(1); k += 1
        L.actor("gust", s, c.h, w=n, h=h, push=push, period=period, phase=phase)
        for i, ch in enumerate(foes):
            x = s + round((i + 1) * n / (len(foes) + 1))
            while x in [s + o + d for o, w in pits for d in range(-1, w + 1)]: x += 1
            L.actor({"a": "snowHare", "s": "seal", "g": "grumpyGift"}[ch], x, c.h)
        L.line(s + 1, s + n - 2, c.h + .5, 2.0)
    return f


def aurora(*spans, pillar=2, dh=(), period=6, phase=0, orn=None):
    """A chasm crossed on bridges of light between ice pillars; colours take turns 0, 1, 2, 0, …"""
    def f(c):
        L = c.L
        for i, w in enumerate(spans):
            nh = c.h + (dh[i] if i < len(dh) else 0)
            x = c.pit(w)
            L.actor("auroraBridge", x, nh, w=w, color=i % 3, period=period, phase=phase)
            L.line(x + .5, x + w - 1, nh + .5, 1.5)
            if orn and orn[0] == i: L.ornament(orn[1], x + w // 2, nh + 3.5)
            c.h = nh; c.g(pillar)
    return f


def presses(n, *cols, foes="", roof=5, period=3):
    """A workshop corridor under a roof, with toy presses at `cols` (offsets)."""
    def f(c):
        L = c.L; s = c.g(n)
        L.fill(s, s + n - 1, c.h + roof, L.h - 1)
        for k in cols: L.actor("toyPress", s + k, c.h, period=period, phase=round((k * .23) % 1, 2), h=roof - 2)
        for i, ch in enumerate(foes): c.foe(ch, s + round((i + 1) * n / (len(foes) + 1)))
        L.line(s + 1, s + n - 2, c.h + .5, 2.0)
    return f


def zip_line(dx, dy, w=2, speed=11):
    """A ribbon zip-line over a gap: jump on, hang on, jump off at the end."""
    def f(c):
        L = c.L; s = c.g(4)
        L.actor("ribbon", s + 1, c.h, w=w, dx=dx, dy=dy, speed=speed)
        x = c.pit(dx - 1); c.h += dy
        L.mints([(s + 2 + dx * k / 8, c.h - dy + .5 + dy * k / 8) for k in range(1, 8)])
        c.g(5)
    return f


def rolls(n, foes=""):
    """A long room where wrapping-paper rolls come bowling along: jump them."""
    def f(c):
        L = c.L; s = c.g(n)
        L.actor("paperRolls", s + n - 1, c.h, period=3.5, dir=-1)
        L.fill(s + n - 1, s + n - 1, c.h + 4, L.h - 1)
        for i, ch in enumerate(foes): c.foe(ch, s + round((i + 1) * n / (len(foes) + 1)))
        L.line(s + 2, s + n - 4, c.h + .5, 2.0)
    return f


def dive(*drops, cave=10, orn=None, foes=""):
    """Jingle Boots: stomp through a frozen plug into an ice cave, again and again, each one lower.
    The iceberg above each cave goes right up to the sky, so the only way on is down. `orn`: (cave, index)
    hides an ornament in a frozen pocket in that cave's floor."""
    def f(c):
        L = c.L
        for i, d in enumerate(drops):
            h = c.h; c.g(2)
            p = c.x; L.ground(p, p + 2, h - d); L.fill(p, p + 2, h - d, h - 1, "F"); c.x += 3
            L.mints([(p + 1, h - d + 1.5 + k) for k in range(d)])
            c.h = h - d
            q = c.g(cave)
            L.fill(q, q + cave - 1, c.h + 3, L.h - 1)
            L.line(q + 1, q + cave - 2, c.h + .5, 1.5)
            if i < len(foes) and foes[i] != "-": c.foe(foes[i], q + cave // 2)
            if orn and orn[0] == i:
                k = q + cave - 4
                L.fill(k, k + 1, c.h - 2, c.h - 2, "."); L.fill(k, k + 1, c.h - 1, c.h - 1, "F"); L.ornament(orn[1], k + .5, c.h - 1.5)
    return f


def chimney(height=8, gap=3, orn=None):
    """Sticky Mittens: through an icy archway into a narrow shaft, then spring from wall to wall up to the clifftop."""
    def f(c):
        L, h = c.L, c.h
        a = c.g(2)
        L.fill(a, a + 1, h + 2, h + height + 1)
        s = c.g(gap)
        L.mints([(s + gap // 2, h + 1.5 + k * 1.5) for k in range(int(height / 1.5))])
        c.h = h + height
        e = c.g(6)
        L.line(e + 1, e + 4, c.h + .5)
        if orn is not None: L.ornament(orn, a + .5, h + height + 2.5)
    return f
