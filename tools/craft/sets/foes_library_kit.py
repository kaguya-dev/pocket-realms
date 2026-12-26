"""Shared by the toys of The Whispering Stacks. Every part lies where the old shape in library_*_look.gd lay, round the origin of its own node."""
from foes_haunted_kit import *
from shapes import _len
import scene_library_kit as L
PINE, WINE, NAVY, OCHRE, PAGE, OLD, EDGE, BRASS, WALNUT, INK, GLASS, LAMP = L.PINE, L.WINE, L.NAVY, L.OCHRE, "E2CC9A", L.OLD, L.EDGE, "E0A63C", L.WALNUT, "22397A", L.GLASS, L.LAMP
WORDS = "7A6A62"
SHEET, CREST = "F6EAD0", "C23A4E"                                          # paper that must be seen first; the red of plumes and seals
_slab = slab
def slab(poly, half, *a, **kw):
    """As in shapes.py, but round the middle of the outline, wherever that lies, and without the empty triangles (they stop Blender)."""
    p = np.array(poly, float)[:, :2]; g = (p.min(0) + p.max(0)) / 2; p = p - g; v, n, i = _slab(p, half, *a, **kw); return v + np.r_[g, 0], n, i[(i[:, 0] != i[:, 1]) & (i[:, 1] != i[:, 2]) & (i[:, 0] != i[:, 2])]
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
class At:
    """A piece whose next parts are all scaled, turned and moved (and mirrored first, when flip)."""
    def __init__(self, m, by=(0, 0, 0), turn=(0, 0, 0), size=1.0, flip=False): self.m, self.by, self.turn, self.size, self.flip = m, by, turn, size, flip
    def add(self, me, mat, color, bone="", tint=None):
        c = tint(np.asarray(me[0])) if tint else None; me = flipped(me) if self.flip else me; return self.m.add(placed(me, self.by, self.turn, self.size), mat, color, bone, tint=(lambda v: c) if tint else None)
def swell(me, y0, y1, k0, k1): v = np.array(me[0], float); k = k0 + (k1 - k0) * np.clip((v[:, 1] - y0) / (y1 - y0), 0, 1); return v * np.c_[k, np.ones(len(v)), k], me[1], me[2]
def spring(m, y0, y1, r=.24, thick=.050, n=4): put(m, placed(lathe([(r * .62, 0), (r * .62, y1 - y0)], 8, 60), (0, y0, 0)), "wood", "43282E"); put(m, placed(coil(r, thick, n + .5, y1 - y0, n * 9, 5), (0, y0, 0)), "brass", BRASS)
def card(m, poly, c, z=0.0, half=.035, edge="F3E3BE", rim=.035, by=(0, 0, 0), turn=(0, 0, 0), mat="paper"):
    """A shape cut from cardboard: the pale board shows round the colour, in front and behind."""
    p = np.array(poly, float); r = np.roll(p, -1, 0); p = p if (p[:, 0] * r[:, 1] - p[:, 1] * r[:, 0]).sum() > 0 else p[::-1]; g = p.mean(0); q = g + (p - g) * (1 - rim / np.maximum(_len(p - g), 1e-6))[:, None]; put(m, placed(placed(slab(p, half, 0), (0, 0, z)), by, turn), mat, edge, deep=.5)
    for s in (-1, 1): m.add(placed(placed(L.fan(np.c_[q, np.zeros(len(q))][::s], (*g, 0), (0, 0, s)), (0, 0, z + s * (half + .006))), by, turn), mat, c)
def arch(w, h, n=5): a = np.linspace(0, np.pi, n); return [(-w / 2, 0), (w / 2, 0)] + [(np.cos(x) * w / 2, h - w / 2 + np.sin(x) * w / 2) for x in a]
def quad_strip(rows): v = np.array([p for r in rows for p in r]); return soften(v, np.array([t for k in range(len(rows) - 1) for t in ((2 * k, 2 * k + 1, 2 * k + 3), (2 * k, 2 * k + 3, 2 * k + 2))]), 80)
def paper_plane(m, trim=CREST, scarf=PINE):
    """The plane himself is cross: his face is drawn across the fold of his nose, his goggles sit on his forehead, two ends of a scarf fly behind."""
    V = lambda *p: np.array(p, float); N, T, K = V(0, -.02, 1.0), V(0, .47, .02), V(0, -.40, -.50); a = T - N; a /= _len(a[None])[0]
    side = lambda s: (V(s * .40, .08, .27), V(s * 1.02, .20, -.80), V(s * .10, .12, -.84)); S = side(1)[0]; e = S - N - a * ((S - N) @ a); e /= _len(e[None])[0]
    def at(x, y, lift=.012): s = -1 if x < 0 else 1; d = e * [s, 1, 1]; n = np.cross(a, d) * -s; n = n if n[1] > 0 else -n; return N + a * y + d * abs(x) + n * lift
    for s in (-1, 1):
        S, W, I = side(s); fold(m, [[N, S, T]], "FBF1DC", dark=.80); fold(m, [[S, W, I, T]], SHEET, dark=.70); fold(m, [[N, I, K]], PAGE, dark=.55); fold(m, [[T, I, V(0, .10, -.84)]], PAGE); E = S + (W - S) * .45; U = W + V(s * .07, .30, .02); fold(m, [[E, U, W]], trim, dark=.7)
        q = lambda t, u: (S + (W - S) * t) * (1 - u) + (T + (I - T) * t) * u + V(0, .016, 0); m.add(L.both_sides(quad_strip([(q(.80, .0), q(.80, .92)), (q(.93, 0), q(.93, .96))])), "paper", trim); lines(m, [([q(t, .22), q(t, u)], (0, 1, 0), .030) for t, u in ((.30, .70), (.45, .82), (.60, .76))])
        stroke(m, [N + V(0, .012, 0), S + V(0, .014, 0)], (0, 1, .3), .030, OLD, "paper")
        dab(m, at, s * .155, .60, .060, .088); dab(m, at, s * .155 + .020, .632, .019, .024, "FFF6E6", lift=.020)
        stroke(m, [at(s * .035, .690, .018), at(s * .14, .755, .018), at(s * .245, .800, .018)], (0, .88, .47), [.050, .062, .034])
        put(m, placed(hoop(.115, .030, 12, 5), (s * .135, .50, -.09), (28, 0, s * -16)), "brass", BRASS); put(m, placed(lathe([(.10, 0), (0, .035)], 10, 100), (s * .135, .50, -.09), (28, 0, s * -16)), "glass", "6FB0A8")
    M = [at(x, y, .018) for x, y in ((-.150, .360), (-.095, .425), (-.045, .375), (0, .43), (.045, .375), (.095, .425), (.150, .360))]; stroke(m, M, (0, .88, .47), .030)
    put(m, tube([(-.27, .30, -.10), (-.14, .49, -.13), (.14, .49, -.13), (.27, .30, -.10)], [.028], 4, 8, crease=100), "leather", WALNUT)
    for s, l in ((-1, .55), (1, .38)): fold(m, [[(s * .03, .06, -.74), (s * .19, .08, -.74), (s * .27, .22, -.78 - l * .5), (s * .10, .20, -.78 - l * .5)], [(s * .10, .20, -.78 - l * .5), (s * .27, .22, -.78 - l * .5), (s * .22, .10, -.80 - l), (s * .05, .08, -.80 - l)]], scarf, "knit")
