"""Small tools for hats: the seat on the head, cloth pulled over a shape, felt patches that follow it."""
from piece import *
from shapes import _len
SEAT = dict(by=(0, 1.80, 0), turn=(-10.2, 0, 0))     # the line where "_hat" hair ends; hats are made upright around y = 0
_m, _by = euler(SEAT["turn"]), np.array(SEAT["by"])
dome = lambda p: HEAD(p @ _m.T + _by)                 # the new head, seen from the hat. Its top is at y = .39, hair at .43
CREAM, GOLD, RED, INK = "F7EBD2", "F2B632", "D9483F", "2A1A26"

def shade(color, low=.88, high=1.05, by=None):
    """The colour, a little darker below. by: another factor per point."""
    def f(v):
        y = v[:, 1]; t = (y - y.min()) / max(np.ptp(y), 1e-6)
        return rgb(color) * ((low + (high - low) * t) * (by(v) if by else 1))[:, None]
    return f
def put(m, piece, mat, color, tint=None, seat=True, snug=.014):
    """Colours in the hat's own space, sets it on the head, throws away what the head hides."""
    v, n, i = piece; c = np.clip((tint or shade(color))(v), 0, 1)
    if seat: v, n, i = placed((v, n, i), **SEAT)
    i = np.asarray(i); i = i[~(HEAD(v) < -.012)[i].all(1)]
    area = np.linalg.norm(np.cross(v[i[:, 1]] - v[i[:, 0]], v[i[:, 2]] - v[i[:, 0]]), axis=1); i = i[area > 1e-9]
    if snug:                                          # what would cut into the head lies against it instead
        for _ in range(3): d = HEAD(v); v = v + (np.clip(snug - d, 0, .3) * (d < snug))[:, None] * slope(HEAD, v)
        if snug > .02: i = i[np.min([HEAD(np.einsum("tkc,k->tc", v[i], np.array(w))) for w in ((1/3, 1/3, 1/3), (.5, .5, 0), (0, .5, .5), (.5, 0, .5))], 0) > -.012]    # big flat ones that would run through it
    used, back = np.unique(i, return_inverse=True); c = c[used]
    if os.environ.get("PARTS"): print("   ", m.name, len(m.parts), mat, color, len(i))
    m.add((v[used], n[used], back.reshape(-1, 3)), mat, color, "head", tint=lambda _: c)
def bare(m, *a, snug=.008, **k): put(m, *a, seat=False, snug=snug, **k)     # for horns: already in the toy's space

def hit(f, d, c, far=1.5):
    low, high = np.zeros(len(d)), np.full(len(d), far)
    for _ in range(24):
        mid = (low + high) / 2; ins = f(c + d * mid[:, None]) < 0; low, high = np.where(ins, mid, low), np.where(ins, high, mid)
    return c + d * low[:, None]
def wrap(f, rows, sides, low=-14, c=(0, .10, 0), e=.012, start=0.0, hem=.84):
    """Cloth pulled over a shape, in clean rings from the hem (pitch low) to the top; the hem turns under."""
    c = np.array(c, float); up = np.radians(np.linspace(low, 90, rows + 1)); a = 2 * np.pi * (np.arange(sides) + start) / sides
    d = np.stack([np.outer(np.cos(up), np.sin(a)), np.outer(np.sin(up), np.ones(sides)), np.outer(np.cos(up), np.cos(a))], -1).reshape(-1, 3)
    v = hit(f, d, c); n = slope(f, v, e); under = v[:sides] * [hem, 1, hem] - [0, .006, 0]
    v, n = np.r_[under, v], np.r_[np.tile([0, -1.0, 0], (sides, 1)), n]; tri = []
    for r in range(rows + 1):
        for k in range(sides):
            p, q = r * sides + k, r * sides + (k + 1) % sides; tri += [(p, q, p + sides), (q, q + sides, p + sides)]
    return v, n, np.array(tri)
def spot(f, deg, y, off=0.0):
    a = np.radians(deg); p = hit(f, np.array([[np.sin(a), 0, np.cos(a)]]), np.array([0, y, 0.])); n = slope(f, p, .01)[0]; return p[0] + n * off, n
def basis(n):
    x = np.cross((0, 1, 0), n); x = x / np.linalg.norm(x) if np.linalg.norm(x) > 1e-3 else np.array([1., 0, 0]); return x, np.cross(n, x)
def patch(f, at, poly, lift=.016, roll=0, rings=(.62,), sink=.01, normal=None):
    """Felt cut to an outline and sewn onto shape f. at: a point, or (degrees around, height)."""
    p, n = spot(f, *at) if len(at) == 2 else (np.array(at, float), None)
    n = slope(f, p[None], .02)[0] if n is None else n
    x, y = basis(n if normal is None else np.array(normal) / np.linalg.norm(normal)); r = np.radians(roll); x, y = x * np.cos(r) + y * np.sin(r), y * np.cos(r) - x * np.sin(r)
    q = np.array(poly, float); k = len(q)
    if (q[:, 0] * np.roll(q[:, 1], -1) - np.roll(q[:, 0], -1) * q[:, 1]).sum() < 0: q = q[::-1]
    flat = np.r_[[[0, 0]], *[q * s for s in (*rings, 1, 1)]]; v = p + flat[:, :1] * x + flat[:, 1:] * y
    for _ in range(5): v = v - np.clip(f(v), -.1, .1)[:, None] * slope(f, v, .02)
    nn = slope(f, v, .02); up = np.r_[lift * 1.25, np.full(k * len(rings), lift * 1.15), np.full(k, lift * .8), np.full(k, -sink)]; v = v + nn * up[:, None]
    out = v - v[0]; out -= (out * nn).sum(1)[:, None] * nn; out /= np.maximum(_len(out), 1e-6)[:, None]
    nn[-2 * k:] = nn[-2 * k:] * .75 + out[-2 * k:] * .66; nn /= _len(nn)[:, None]
    tri = [(0, 1 + j, 1 + (j + 1) % k) for j in range(k)]
    for r in range(len(rings) + 1):
        for j in range(k):
            a, b = 1 + r * k + j, 1 + r * k + (j + 1) % k; tri += [(a, a + k, b), (b, a + k, b + k)]
    return v, nn, np.array(tri)
def egg(c, r, sides=10, rows=6, turn=(0, 0, 0)):
    a = np.linspace(-np.pi / 2, np.pi / 2, rows + 1); v, n, i = lathe([(max(np.cos(q), 0) if 0 < k < rows else 0, np.sin(q)) for k, q in enumerate(a)], sides, 180)
    return placed((v, n, i), c, turn, np.broadcast_to(np.array(r, float), (3,)))
def dot(r, h, sides=8): return placed(lathe([(r, -.004), (r * .8, h * .8), (0, h)], sides, 80), turn=(90, 0, 0))          # looks along +z
def disc(r, n=8):
    a = -2 * np.pi * np.arange(n) / n; return np.c_[np.sin(a) * -r, np.cos(a) * r, 0 * a], np.tile([0, 0, 1.], (n, 1)), np.array([(0, k, k + 1) for k in range(1, n - 1)])
def button(r, h=.03, sides=12):
    body = placed(lathe([(r, -.01), (r, h * .7), (r * .86, h), (r * .70, h * .72), (0, h * .72)], sides, 50), turn=(90, 0, 0))
    a = r * .24; holes = merged([placed(disc(r * .14, 6), (x * a, y * a, h * .72 + .003)) for x in (-1, 1) for y in (-1, 1)]); return body, holes
def pin(m, r, at, normal, color, h=.03, roll=0, mat="plastic", sides=12, seat=True):
    b, hole = button(r, h, sides)
    put(m, facing(b, at, normal, roll), mat, color, seat=seat); put(m, facing(hole, at, normal, roll), mat, INK, seat=seat)
def sew(points, normals, size=.05, r=.010, cross=0.0):
    """Big hand stitches: a flat little pyramid each, along a path; cross 1 = across it."""
    p, nn = np.array(points, float), np.array(normals, float); out = []
    for k in range(len(p)):
        n = nn[k] / np.linalg.norm(nn[k]); d = p[min(k + 1, len(p) - 1)] - p[max(k - 1, 0)]; d = d - (d @ n) * n; d /= np.linalg.norm(d); s = np.cross(n, d)
        d = d * (1 - cross) + s * cross; d /= np.linalg.norm(d); s = np.cross(n, d); a = p[k]
        v = np.array([a - d * size / 2 - n * .004, a + s * r - n * .002, a + d * size / 2 - n * .004, a - s * r - n * .002, a + n * r * 1.1])
        out.append((v, np.array([n - d * .4, n + s * .8, n + d * .4, n - s * .8, n]) / 1.2, np.array([(0, 3, 4), (3, 2, 4), (2, 1, 4), (1, 0, 4)])))
    return merged(out)
def round_(f, y, count, a0=0, a1=360, off=.004):
    q = [spot(f, d, y, off) for d in np.linspace(a0, a1, count, endpoint=a1 - a0 < 359)]; return [x[0] for x in q], [x[1] for x in q]
def bent(m, f, crease=60):
    return soften(f(m[0].copy()), m[2], crease)
def brim(inner, outer, lift, thick=.022, sides=36, rows=2, edge=None):
    """lift(angle, t): how high the brim is there; angle 0 = front, t 0..1 from the band to the edge."""
    prof = [(inner, -thick), (inner + (outer - inner) * .6, -thick), (outer - thick * .5, -thick), (outer, 0), (outer - thick * .5, thick)] + [(outer - (outer - inner) * k / rows, thick) for k in range(1, rows + 1)]
    def f(v):
        a, r = np.arctan2(v[:, 0], v[:, 2]), np.hypot(v[:, 0], v[:, 2]); t = np.clip((r - inner) / (outer - inner), 0, 1); v[:, 1] += lift(a, t)
        if edge is not None: v[:, [0, 2]] *= (1 + edge(a) * t ** 2)[:, None]
        return v
    return bent(lathe(prof, sides, 180), f, 75)
def leaf(long, wide, fold=.35, droop=.5, steps=5, thick=.012):
    """A felt leaf from the origin along +x, seen from above."""
    t = np.linspace(0, 1, steps + 1); w = wide * np.sin(np.pi * np.clip(t * .94 + .05, 0, 1)) ** .8; w[-1] = .002; v, i = [], []
    for s in (thick / 2, -thick / 2):
        for q, ww in zip(t, w): v += [(q * long, s + fold * ww - droop * long * q * q, -ww), (q * long, s - droop * long * q * q, 0), (q * long, s + fold * ww - droop * long * q * q, ww)]
    n = 3 * (steps + 1)
    for k in range(steps):
        for j in (0, 1):
            a, b, c, d = 3 * k + j, 3 * k + j + 1, 3 * k + j + 3, 3 * k + j + 4; i += [(a, b, c), (b, d, c), (a + n, c + n, b + n), (b + n, c + n, d + n)]
    return soften(np.array(v), np.array(i), 50)
def block(x, y, z):
    """A cut brick, open below. 10 triangles."""
    v = np.array([(a, b, c) for b in (-1, 1) for a, c in ((-1, 1), (1, 1), (1, -1), (-1, -1))]) * [x, y, z]
    i = [(k, (k + 1) % 4, 4 + k) for k in range(4)] + [((k + 1) % 4, 4 + (k + 1) % 4, 4 + k) for k in range(4)] + [(4, 5, 6), (4, 6, 7)]
    return soften(v, np.array(i), 30)
def fluff(c, r, h=.055, amount=.12, seed=1):
    c = np.array(c, float); q = np.random.default_rng(seed).normal(size=(26, 3)); q /= _len(q)[:, None]
    f = lambda p: _len(p - c) - r * (1 - amount + 1.7 * amount * np.max(np.exp(9 * ((p - c) / np.maximum(_len(p - c), 1e-6)[:, None] @ q.T - 1)), 1)); return mesh(f, c - r * 1.2, c + r * 1.2, h)
circle = lambda r, n=10, ry=None: np.array([(np.sin(a) * r, np.cos(a) * (ry or r)) for a in np.linspace(0, 2 * np.pi, n, endpoint=False)])
heart = lambda r, n=14: outline("heart", r, steps=n)
star = lambda r, inner=.52: outline("star", r, 5, inner)
pt = lambda deg, r, y: np.array([np.sin(np.radians(deg)) * r, y, np.cos(np.radians(deg)) * r])

def cavity(corners, y, z, deep=.16, n=28):
    """The underside of a big square hat: from its rectangle (x, z) in to a round hole that leaves room for hair, then up against the head."""
    a = 2 * np.pi * np.arange(n) / n; d = np.c_[np.sin(a), np.cos(a)]; s = np.minimum(corners / np.maximum(np.abs(d[:, 0]), 1e-6), z / np.maximum(np.abs(d[:, 1]), 1e-6))
    v = np.concatenate([np.c_[d[:, 0] * q, np.full(n, h), d[:, 1] * q] for q, h in ((s, y), (np.minimum(s - .012, .60), y), (np.full(n, .53), y + deep))])
    return soften(v, np.array([t for k in range(2) for j in range(n) for p, q in [(k * n + j, k * n + (j + 1) % n)] for t in ((p, p + n, q), (q, p + n, q + n))]), 40)
def ledge(m, mat, color, *spots):
    """Horns ask the game for the highest point near the middle (x 0 or +-.22 of the toy). A tall flat hat has none there: this puts a crumb under its cloth."""
    v = np.array([p for x, y in spots for p in ((x - .02, y, -.02), (x + .02, y, -.02), (x, y, .02))]); bare(m, (v, np.tile([0, 1., 0], (len(v), 1)), np.arange(len(v)).reshape(-1, 3)[:, ::-1]), mat, color, lambda q: np.tile(rgb(color), (len(q), 1)))
