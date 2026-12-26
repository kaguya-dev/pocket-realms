"""Shared by the toys of The Whispering Stacks. Every part lies where the old shape in library_*_look.gd lay, round the origin of its own node."""
from foes_haunted_kit import *
from shapes import _len
import scene_library_kit as L
PINE, WINE, NAVY, OCHRE, PAGE, OLD, EDGE, BRASS, WALNUT, INK, GLASS, LAMP = L.PINE, L.WINE, L.NAVY, L.OCHRE, "E2CC9A", L.OLD, L.EDGE, "E0A63C", L.WALNUT, "22397A", L.GLASS, L.LAMP
WORDS = "7A6A62"
SHEET, CREST = "F6EAD0", "C23A4E"                                          # paper that must be seen first; the red of plumes and seals
def polygon_of(o): return lambda q: polygon(np.asarray(o, float), q[:, :2])
def fold(m, qs, c, mat="paper", dark=.62, crease=8):
    """Folded paper, seen from both sides; every facet keeps its own tone."""
    v, t = [], []
    for q in qs: k = len(v); v += [tuple(p) for p in q]; t += [(k, k + i, k + i + 1) for i in range(1, len(q) - 1)]
    me = L.both_sides(soften(np.array(v, float), np.array(t), crease)); n = me[1]; s = dark + (1 - dark) * step(-.75, .85, n @ np.array([.30, .85, .42])); m.add(me, mat, "FFFFFF", "", tint=lambda v: rgb(c) * s[:, None]); return me
def lines(m, rows, c=WORDS, mat="clay"): m.add(merged([L.ribbon(p, n, w) for p, n, w in rows]), mat, c)
def brow(m, f, x, y, w, tilt, r=.022, c=NIGHT, lift=.016):
    """Two thin brows; tilt > 0 is cross."""
    for s in (-1, 1): mark(m, f, lambda p, s=s: seg(p * [1, 1, 0], (s * (x - w), y - tilt, 0), (s * (x + w), y + tilt, 0)) - r, lift, c, "clay", 34, .018)
def glasses(m, at, R, r=.022, c=BRASS, tilt=0, sides=14):
    for s in (-1, 1): put(m, placed(hoop(R, r, sides, 5), (s * at[0], at[1], at[2]), (90 - tilt, 0, 0)), "brass", c)
    put(m, tube([(-at[0] + R, at[1] + R * .2, at[2]), (0, at[1] + R * .42, at[2] + .02), (at[0] - R, at[1] + R * .2, at[2])], [r], 5, 5, crease=100), "brass", c)
def frill(r0, r1, y0, y1, n, mid=.0): a = np.arange(2 * n) * TAU / (2 * n); w = np.where(np.arange(2 * n) % 2 == 0, 1.0, .80); A = np.c_[np.sin(a) * r0 * w, np.full(2 * n, y0), np.cos(a) * r0 * w]; B = np.c_[np.sin(a) * r1 * w, np.full(2 * n, y1), np.cos(a) * r1 * w]; return [(A[k], A[(k + 1) % (2 * n)], B[(k + 1) % (2 * n)], B[k]) for k in range(2 * n)]
class Up:
    """A piece whose next parts are all moved and turned by the same step."""
    def __init__(self, m, by, turn=(0, 0, 0)): self.m, self.by, self.turn = m, by, turn
    def add(self, me, mat, color, bone="", tint=None):
        c = tint(np.asarray(me[0])) if tint else None; return self.m.add(placed(me, self.by, self.turn), mat, color, bone, tint=(lambda v: c) if tint else None)

def stroke(m, pts, n, w, c=NIGHT, mat="clay"):
    """A line drawn with a fat pen through 3D points."""
    m.add(L.both_sides(L.ribbon(np.array(pts, float), n, w)), mat, c)
def dab(m, at, x, y, rx, ry, c=NIGHT, mat="clay", n=12, lift=.012, cut=None):
    """A drawn spot on a folded face; at(x, y, lift) -> place. cut(x): nothing above this height."""
    a = np.arange(n) * TAU / n; px, py = x + np.cos(a) * rx, y + np.sin(a) * ry
    if cut: py = np.minimum(py, cut(px))
    v = np.array([at(x, py.mean(), lift)] + [at(i, j, lift) for i, j in zip(px, py)]); t = np.array([(0, 1 + i, 1 + (i + 1) % n) for i in range(n)]); m.add(L.both_sides(soften(v, t, 60)), mat, c)
