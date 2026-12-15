"""World 3, stage 4 — Flight North: the little plane over the ice to the Pole. The screen moves on by itself;
fly through the hoops, under the icicles and over the bergs, and keep clear of the gloom clouds and icicle storms."""
import math
from lvl import Level

H = 16
L = Level("w3-4", "Flight North", 640, H, "flight", "flight", 1.0, start=[3, 8])
L.meta["plane"] = True; L.meta["scroll"] = 360
L.ground(0, 639, 1)                                   # the frozen sea far below

def berg(c, w, top):
    """An iceberg rising from the sea to row `top`."""
    L.fill(c, c + w - 1, 0, top - 1, "#")
def icicle(c, w, low):
    """Ice hanging from the top of the sky down to row `low`."""
    L.fill(c, c + w - 1, low, H - 1, "#")
def gate(c, gap, size=4, w=2):
    """A berg below and ice above, leaving a gap of `size` rows starting at row `gap`."""
    berg(c, w, gap); icicle(c, w, gap + size)
    L.line(c - 3, c + w + 2, gap + size / 2 - .3, 1.0)
def wave(c0, c1, mid, amp, step=1.6):
    L.mints([(c0 + k * step, mid + amp * math.sin(k * step / 4)) for k in range(int((c1 - c0) / step))])
def hoop(c, r): L.checkpoint(c, r)
def cloud(c, r, dy=2, period=4, phase=0): L.actor("gloomCloud", c, r, dy=dy, period=period, phase=phase)
def storm(c, period=4, phase=0): L.actor("icicleStorm", c, 1, rows=H - 1, period=period, phase=phase)

# ── Take-off: open sky, learn to steer ──
wave(8, 40, 8, 2.5)
hoop(40, 8)
gate(46, 6, 5)
wave(52, 70, 8, 3)
gate(74, 3, 4); gate(84, 9, 4)
hoop(92, 8)
# ── The first gloom clouds ──
cloud(100, 9, dy=2); cloud(112, 4, dy=2, phase=.5); cloud(124, 10, dy=1.5, phase=.25)
L.line(98, 130, 6.5, 2.0)
L.ornament(0, 118, 13.5); L.mints([(116, 12.5), (120, 12.5)])
hoop(131, 7)
gate(136, 5, 4); gate(144, 7, 4); gate(152, 9, 4); gate(160, 7, 4)
hoop(168, 9)
# ── Icicle storms over the open sea ──
for i, c in enumerate(range(176, 236, 12)): storm(c, phase=i * .37 % 1)
wave(174, 236, 7, 3, step=1.4)
hoop(213, 8)
berg(240, 6, 5); icicle(240, 6, 11)
L.line(239, 247, 8, 1.0)
hoop(252, 8)
# ── The ice canyon: a winding corridor ──
x, lo = 258, 4
for k, nlo in enumerate([4, 5, 6, 7, 6, 5, 4, 3, 4, 6, 8, 9, 8, 6]):
    berg(x, 4, nlo); icicle(x, 4, nlo + 5); L.mints([(x + 1.5, nlo + 2)])
    x += 4
L.ornament(1, 303, 13); icicle(300, 6, 14)
hoop(318, 8)
# ── Clouds and storms together ──
cloud(326, 10, dy=2); storm(336, phase=.2); cloud(344, 4, dy=2, phase=.4); storm(354, phase=.6); cloud(364, 9, dy=2.5, phase=.1)
hoop(359, 7); storm(374, phase=.9); cloud(384, 5, dy=2, phase=.7)
wave(322, 392, 7.5, 2.2)
hoop(398, 7)
# ── The berg field: up and down ──
for k, (c, top) in enumerate([(404, 9), (416, 4), (428, 10), (440, 5), (452, 11), (464, 6)]):
    if top >= 9: berg(c, 4, top); L.line(c - 2, c + 5, top + 1.5, 1.0)
    else: icicle(c, 4, top + 5); L.line(c - 2, c + 5, top + 2, 1.0)
hoop(435, 7); L.ornament(2, 452 - 4, 3); L.mints([(446, 3), (450, 3)])
hoop(474, 8)
# ── Last stretch: the lights of the Pole ahead ──
gate(482, 4, 4); cloud(492, 9, dy=1.5); gate(500, 7, 4); storm(510, phase=.3); gate(518, 5, 4); cloud(528, 4, dy=1.5, phase=.5)
hoop(531, 8); gate(536, 8, 4); storm(546, phase=.7); gate(554, 6, 4)
hoop(562, 7)
wave(566, 620, 6, 2.5)
L.meta["goal"] = [626, 2]
L.crop(640)
L.save()
