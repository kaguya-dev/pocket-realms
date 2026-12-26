"""Shared by the machines of Neon Skyworks: two clear tones on everything, hoses, stuffed gloves and boots, cardboard cut from an outline."""
from foes_forest_paint import *
import scene_future_kit as K
from scene_future_kit import CARD, CARDD, CARDL, TIN, NAVY, INKY, CORAL, SUN, SKY, ROSE, LILAC, LIME, COPPER, PAPER, LIGHTS, TAU, rev, loop, dyed, plate, stick, ribbon, fan, popsicle
from shapes import _len
TEAL, WIRE, GLOVE, EYE = "2FA79C", "3A3560", "EBDDC2", "2B1830"
def toned(me, c, deep=.60, high=.17, wear=.16, low=None):
    """As tone(), for a colour or for colours per point."""
    v, n, _ = me; c = np.tile(rgb(c), (len(v), 1)) if isinstance(c, str) else np.asarray(c); D = c * deep * [1.0, .93, 1.04] + [.02, 0, .035]; L = c * (1 - high) + rgb("FFF0CC") * high; ny = n[:, 1] * .85 + n[:, 2] * .25
    out = mix(mix(D, c, step(-.80, .10, ny)), L, step(.35, .95, ny)); k = wear * step(-.1, .6, noise(v, 1.7))
    if low: k = np.maximum(k, .5 * step(low[1], low[0], v[:, 1]))
    return mix(out, D, k)
class Toy:
    """Adds parts in two tones: t(mesh, material, colour, bone)."""
    def __init__(self, m, by=(0, 0, 0), turn=(0, 0, 0), scale=1.0): self.m, self.at = m, (by, turn, scale)
    def __call__(self, me, mat, color, bone="", **k):
        me = placed(me, *self.at)
        if mat == "glow": return self.m.add(me, "glow", color, bone)
        c = toned(me, color, **k); return self.m.add(me, mat, "FFFFFF", bone, tint=lambda _: c)
    def on(self, by=(0, 0, 0), turn=(0, 0, 0), scale=1.0): return Toy(self.m, by, turn, scale)
def P(t): return lambda me, mat, color, shade=None: t(me, mat, color)        # so the tins and batteries of the scenery can be used
def tin(t, r, h, n=12, **k): K.tin(P(t), r, h, n, **k)
def bulb(t, at, color, r=.09, **k): K.bulb(P(t), at, color, r, **k)
def card(t, size, c=(0, 0, 0), turn=(0, 0, 0), front=CARD, edge=CARDD, bone="", cut=0): me, col = K.card(size, c, turn, front, edge, cut); t(me, "paper", col, bone)
def star(t, r, at, turn=(0, 0, 0), color=PAPER, bone="", kind="star"): o = outline("star", r, 5, .5) if kind == "star" else outline("heart", r, steps=12); t(placed(fan(np.c_[o, np.zeros(len(o))], (0, 0, r * .10)), at, turn), "paper", color, bone)
def hose(a, b, r, rings=7, sides=8, bend=(0, 0, 0)):
    """A ribbed hose from a to b; bend pushes its middle."""
    a, b, bend = (np.array(x, float) for x in (a, b, bend)); k = rings * 2 + 1; s = np.linspace(0, 1, k); pts = a + (b - a) * s[:, None] + bend * (4 * s * (1 - s))[:, None]
    rad = np.where(np.arange(k) % 2 == 0, r * .80, r * 1.10); v, tri, side = [], [], None
    for i, p in enumerate(pts):
        d = pts[min(i + 1, k - 1)] - pts[max(i - 1, 0)]; d /= np.linalg.norm(d); q = np.cross((0, 0, 1.0) if abs(d[2]) < .8 else (0, 1.0, 0), d) if side is None else side - (side @ d) * d; side = q / np.linalg.norm(q); up = np.cross(d, side)
        v += [p + rad[i] * (np.cos(z) * side + np.sin(z) * up) for z in np.arange(sides) * TAU / sides]
    for i in range(k - 1):
        for j in range(sides): x, y = i * sides + j, i * sides + (j + 1) % sides; tri += [(x, y, x + sides), (y, y + sides, x + sides)]
    return soften(np.array(v), np.array(tri), 40)
def ears(poly):
    """Triangles of a plain outline, counted anticlockwise."""
    p = np.asarray(poly, float); x = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0]); k = list(range(len(p))); out = []
    if sum(p[i][0] * p[(i + 1) % len(p)][1] - p[(i + 1) % len(p)][0] * p[i][1] for i in k) < 0: k = k[::-1]
    while len(k) > 3:
        for j in range(len(k)):
            a, b, c = k[j - 1], k[j], k[(j + 1) % len(k)]
            if x(p[a], p[b], p[c]) <= 1e-9: continue
            if any(min(x(p[a], p[b], p[q]), x(p[b], p[c], p[q]), x(p[c], p[a], p[q])) > -1e-9 for q in k if q not in (a, b, c)): continue
            out.append((a, b, c)); k.pop(j); break
        else: raise ValueError("outline crosses itself")
    return np.array(out + [tuple(k)]), k
def cutout(poly, z0, z1, face, edge, axis="z"):
    """Cardboard cut along an outline (x, y), from z0 to z1; axis x: the outline is (z, y). Gives (mesh, colours): faces and cut edges."""
    p = np.asarray(poly, float); t, _ = ears(p); n = len(p); area = sum(p[i][0] * p[(i + 1) % n][1] - p[(i + 1) % n][0] * p[i][1] for i in range(n)); v = np.r_[np.c_[p, np.full(n, z0)], np.c_[p, np.full(n, z1)]]; k = np.arange(n); j = (k + 1) % n
    rim = np.r_[np.c_[k, j, j + n], np.c_[k, j + n, k + n]]; rim = rim if area > 0 else rim[:, ::-1]; tri = np.r_[t[:, ::-1], t + n, rim]
    if axis == "x": v = v[:, [2, 1, 0]]; tri = tri[:, ::-1]
    a = 0 if axis == "x" else 2; me = soften(v, tri, 30); return dyed(me, lambda q: np.where((np.minimum(np.abs(q[:, a] - z0), np.abs(q[:, a] - z1)) < 1e-6)[:, None], rgb(face), rgb(edge)))
def dash(paths, wide, normal): return merged([ribbon(q, normal, wide) for q in paths])
def mitt(side, n=800, h=.075, size=1.0):
    """A stuffed glove for the floating fists: fingers to +z, back of the hand up, the thumb on the inside."""
    s = side; f = join(box((0, 0, -.05), (.56, .42, .44), .26), *[pill((x, .10, .30), (x * 1.08, -.02, .66), .19, .185) for x in (-.39, -.13, .13, .39)], k=.045); f = join(f, lock([(-s * .42, -.12, -.10), (-s * .74, -.10, .16), (-s * .70, -.06, .48)], [.20, .19, .17], steps=5), k=.07); return f, cut(lambda p: f(p / size) * size, n, h, (-1.6, -1.2, -1.4), (1.6, 1.2, 1.6), .10)
def shoe(n=420, long=.88, wide=.52, high=.52, h=.09):
    f = both(join(ball((0, .24, .28), (wide, high * .78, long * .68)), ball((0, .36, -.22), (wide * .90, high, long * .52)), k=.12), lambda p: .10 - p[:, 1], k=.03); return f, cut(f, n, h, (-1, 0, -1.2), (1, 1.4, 1.5), .10)
def sole(t, wide, front, back, y0, y1, color, bone=""): o = [(np.sin(a) * wide, np.cos(a) * (front if np.cos(a) > 0 else back)) for a in np.arange(14) * TAU / 14][::-1]; t(sole_(o, y0, y1), "wood", color, bone)
def sole_(o, y0, y1): o = np.array(o)[::-1]; n = len(o); return K.skin([np.array([[0, y0, 0.0]]), np.c_[o[:, 0], np.full(n, y0), o[:, 1]], np.c_[o[:, 0] * 1.03, np.full(n, y1 - .03), o[:, 1] * 1.03], np.c_[o[:, 0] * .97, np.full(n, y1), o[:, 1] * .97], np.array([[0, y1, 0.0]])], 50)
def bar(long, wide, half, c, axis):
    """An ice-lolly stick along y (thick in x) or along z (thick in y)."""
    v, n, i = popsicle(long, wide, half, 5); q = (lambda p: p[:, [2, 0, 1]]) if axis == "y" else (lambda p: p[:, [1, 2, 0]]); return q(v) + np.array(c, float), q(n), i
