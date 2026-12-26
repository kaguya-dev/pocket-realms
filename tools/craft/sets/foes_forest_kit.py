"""Shared by the forest's enemies: cheap round parts, and the wooden wind-up skeleton that most of them are built on."""
from piece import *
from shapes import _len, soften, thin, facing

WOOD, INK, BRASS, STEEL, TOOTH = "EFE2C2", "2B1D33", "E8A83A", "C9D3DD", "FFF8E6"
SLOT = {"r": np.array([-.883, 1.049, 0]), "l": np.array([.883, 1.049, 0])}
HEAD_AT, CHEST_AT = np.array([0, 1.241, 0]), np.array([0, .973, 0])          # where the game's bones are at rest
LOW, HIGH = (-1.5, -.05, -1.7), (1.5, 3.4, 1.7)

def cut(f, n, h=.035, low=LOW, high=HIGH, scan=.055):
    """Sculpts f with n triangles; finds by itself where in the box the shape is."""
    low, high = np.array(low, float), np.array(high, float)
    ax = [np.arange(low[k], high[k] + scan, scan) for k in range(3)]
    g = np.stack(np.meshgrid(*ax, indexing="ij"), -1).reshape(-1, 3)
    near = g[np.concatenate([f(q) for q in np.array_split(g, len(g) // 60000 + 1)]) < scan]
    v, _, t = mesh(f, np.maximum(near.min(0), low - .1), np.minimum(near.max(0), high + .1), h)
    if len(t) > n: v, t = thin(v, t, n)
    return v, slope(f, v, h * .3), t
def knob(c, r, sides=10, rows=5, turn=(0, 0, 0)):
    """An egg."""
    a = np.linspace(-np.pi / 2, np.pi / 2, rows + 1)
    p = [(max(np.cos(x), 0) if 0 < k < rows else 0, np.sin(x)) for k, x in enumerate(a)]
    return placed(lathe(p, sides, 85), c, turn, np.broadcast_to(np.array(r, float), (3,)))
def along(profile, a, b, sides=8, crease=80, turn=0):
    """Turned wood from a to b. profile: (radius, 0..1 on the way)."""
    a, b = np.array(a, float), np.array(b, float); d = np.linalg.norm(b - a)
    m = placed(lathe([(r, t * d) for r, t in profile], sides, crease), turn=(90, 0, 0))
    return facing(m, a, b - a, turn)
def bone(a, b, r, end, sides=8):
    return along([(0, -.02), (end * .9, .03), (end, .13), (r, .33), (r, .67), (end, .87), (end * .9, .97), (0, 1.02)], a, b, sides)
def disc(c, axis, r, half, sides=12, round=.25):
    """A coin or a bolt, facing axis."""
    c, axis = np.array(c, float), np.array(axis, float) / np.linalg.norm(axis)
    e = min(half, r) * round
    return along([(0, 0), (r - e, 0), (r, e / (2 * half)), (r, 1 - e / (2 * half)), (r - e, 1), (0, 1)], c - axis * half, c + axis * half, sides, 50)
def hoop(R, r, n=16, sides=6, by=(0, 0, 0), turn=(0, 0, 0), sx=1.0, sz=1.0, tall=1.0, wob=None, gap=0.0):
    """A ring around y. gap: how many degrees stay open in front (z)."""
    closed = gap == 0; k = n if closed else n + 1
    a = np.radians(gap / 2) + np.arange(k) / n * (2 * np.pi - np.radians(gap)); b = np.arange(sides) * 2 * np.pi / sides
    A, B = np.meshgrid(a, b, indexing="ij"); q = r * (1 + (wob(A, B) if wob else 0)) * np.ones_like(A)
    if not closed: q[0] *= .55; q[-1] *= .55
    v = np.stack([np.sin(A) * (R + np.cos(B) * q) * sx, np.sin(B) * q * tall, np.cos(A) * (R + np.cos(B) * q) * sz], -1).reshape(-1, 3)
    m = np.stack([np.sin(A) * np.cos(B) / sx, np.sin(B) / tall, np.cos(A) * np.cos(B) / sz], -1).reshape(-1, 3)
    t = []
    for i in range(n):
        for j in range(sides):
            p, q_, s, w = i * sides + j, i * sides + (j + 1) % sides, (i + 1) % k * sides + j, (i + 1) % k * sides + (j + 1) % sides
            t += [(p, s, q_), (s, w, q_)]
    if not closed:
        for j in range(1, sides - 1): e = n * sides; t += [(0, j, j + 1), (e, e + j + 1, e + j)]
    t = np.array(t); f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]])
    if (f * m[t[:, 0]]).sum() < 0: t = t[:, ::-1]
    return placed((v, m / _len(m)[:, None], t), by, turn)
def fluted(profile, sides, by, crease=60):
    """A lathe whose points are pushed out by by(angle, height, radius)."""
    v, _, t = lathe(profile, sides, 180.0); a = np.arctan2(v[:, 0], v[:, 2]); r = np.hypot(v[:, 0], v[:, 2])
    k = (r + by(a, v[:, 1], r)) / np.maximum(r, 1e-6); return soften(v * np.c_[k, np.ones(len(v)), k], t, crease)
def pad(w, h, d, bevel=.02, at=(0, 0, 0), turn=(0, 0, 0)):
    """A soft little box for 32 triangles: w, h, d are whole sizes."""
    return placed(slab([(w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2), (-w / 2, -h / 2)], d / 2, bevel), at, turn)
def held(m, side="r", turn=(0, 0, 0), by=(0, 0, 0)):
    """From the hand slot's own space (y runs along the weapon) to the rest pose."""
    v, n, i = placed(m, by, turn); q = lambda p: np.c_[-p[:, 0], p[:, 2], p[:, 1]]
    return q(v) + SLOT[side], q(n), i
# How wide a body may be at each height, so that the arms hang beside it and not inside it (measured from the game's own animations).
PEAR = [(0, .52), (.36, .52), (.405, .55), (.415, .63), (.385, .74), (.325, .85), (.265, .96), (.235, 1.06), (.205, 1.15), (.12, 1.20), (0, 1.205)]
def pear(sx=1.0, sz=1.0, by=0.0):
    """The same body as a distance function, to lay things on."""
    f = turned(PEAR, round=.01); return lambda p: f(p / [sx, 1, sz]) * min(sx, sz) - by
def lay(f, p, d=(0, 0, -1)):
    """Where a straight line from p along d meets f, and which way f looks there."""
    p, d = np.array([p], float), np.array(d, float) / np.linalg.norm(d)
    for _ in range(60): p = p + d * f(p)[:, None] * .7
    return p[0], slope(f, p)[0]
def worn(c, dark="C39A62", much=.30, low=None):
    """Handled wood: a little darker in patches and toward the bottom."""
    base, mark = rgb(c), rgb(dark)
    def f(v):
        q = v * 9; t = np.sin(q[:, 0] * 1.7 + np.sin(q[:, 1] * 2.3)) * np.sin(q[:, 1] * 1.9 + np.sin(q[:, 2] * 2.1)) * np.sin(q[:, 2] * 1.6 + 1)
        k = step(.2, .62, t) * much
        if low is not None: k = np.maximum(k, step(low[1], low[0], v[:, 1]) * .45)
        return base * (1 - k[:, None]) + mark * k[:, None]
    return f
def fade(top, bottom, y0, y1):
    a, b = rgb(bottom), rgb(top); return lambda v: a + (b - a) * step(y0, y1, v[:, 1])[:, None]
def key(m, color, y=.92, z=-.32, s=.92):
    """The wind-up key; it turns around the line x = 0, y = y."""
    m.add(along([(0, 0), (.045, 0), (.045, 1), (0, 1)], (0, y, z + .10), (0, y, z - .22 * s), 8, 50), "brass", color, "chest")
    m.add(disc((0, y, z - .22 * s), (0, 0, 1), .07 * s, .04 * s, 10), "brass", color, "chest")
    for x in (-1, 1): m.add(hoop(.105 * s, .042 * s, 12, 5, (.145 * x * s, y, z - .24 * s), (90, 0, 0)), "brass", color, "chest")

DOME = join(ball((0, 1.76, -.02), (.46, .42, .45)), twin(ball((.24, 1.53, .19), (.17, .13, .17))), ball((0, 1.50, .24), (.20, .12, .17)), k=.10)
def skull(m, wood=WOOD, eye="FF8E0A", tris=620, sock=((.185, 1.665, .43), (.125, .132, .20)), brow=((.07, 1.79, .395), (.30, 1.84, .32)), ball_=.070, clip=None, teeth=4, jaw=300, ring_=None, bolts=True, mean=0.0, mark="C39A62"):
    s = twin(ball(*sock)); f = join(DOME, twin(pill(*brow, .058, .062)), k=.05)
    nose = move(cut_out([(0, .072), (.056, -.04), (0, -.016), (-.056, -.04)], .12, .01), (0, 1.545, .42))
    g = carve(f, s, nose, k=.03)
    if clip: g = both(g, clip, k=.02)
    m.add(cut(g, tris, .032), "wood", wood, "head", worn(wood, mark))
    for x in (1, -1):
        hole = both(grow(DOME, -.045), lambda p: ball(*sock)(p * [x, 1, 1]) - .022, k=.01)
        m.add(cut(hole, 60, .035), "wood", INK, "head")
        c = np.array(sock[0]) * [x, 1, 1]
        m.add(knob((c[0] * .985, c[1] - .008, .345), (ball_, ball_ * (1 - mean), .067), 10, 6, (0, 0, 0)), "glow", eye, "head")
        if ring_: m.add(placed(hoop(ball_ * 1.42, .020, 12, 4), (c[0] * .985, c[1] - .008, .375), (90, 0, 0)), "brass", ring_, "head")
        if bolts: m.add(disc((.40 * x, 1.50, .03), (x, 0, 0), .078, .055, 10), "brass", BRASS, "head")
    m.add(placed(slab([(0, .062), (-.048, -.035), (0, -.012), (.048, -.035)], .01, .002), (0, 1.545, .385)), "wood", INK, "head")
    n = teeth
    for k in range(n):
        x = (k - (n - 1) / 2) * .088; m.add(pad(.076, .095, .05, .016, (x, 1.402 + (.012 if k % 2 else 0), .385 - x * x * 1.7), (0, np.degrees(x * 2.6), (k % 3 - 1) * 4)), "wood", TOOTH, "head")
    j = both(join(ball((0, 1.335, .12), (.31, .110, .29)), twin(pill((.37, 1.47, .03), (.27, 1.34, .13), .05, .055)), k=.05), below(1.50))
    j = carve(j, ball((0, 1.415, .10), (.245, .10, .235)), k=.02)
    m.add(cut(j, jaw, .035), "wood", wood, "head", worn(wood, mark))
def limbs(m, wood=WOOD, joint=BRASS, fat=1.0, hands=190, feet=170, legs=True, arms=True, upper=True, mark="C39A62", boots=None, shin=True, elbow=True):
    W = lambda low=None: worn(wood, mark, low=low)
    for s, t in ((1, "l"), (-1, "r")):
        P = lambda x, y, z: (x * s, y, z)
        if arms:
            if upper: m.add(bone(P(.23, 1.107, 0), P(.43, 1.107, -.012), .046 * fat, .070 * fat), "wood", wood, f"upperarm.{t}", W())
            m.add(bone(P(.49, 1.107, -.012), P(.70, 1.107, 0), .048 * fat, .070 * fat), "wood", wood, f"lowerarm.{t}", W())
            if elbow: m.add(disc(P(.457, 1.107, -.012), (0, 0, 1), .056 * fat, .078 * fat, 10), "brass", joint, f"lowerarm.{t}")
            hand = join(ball(P(.79, 1.10, 0), (.085 * fat, .066 * fat, .092 * fat)), *[pill(P(.83, 1.10, z), P(.925, 1.055, z * 1.2), .040 * fat, .037 * fat) for z in (-.062, .0, .062)], pill(P(.79, 1.09, .06), P(.85, 1.04, .12), .038 * fat), k=.02)
            m.add(cut(hand, hands, .026), "wood", wood, f"hand.{t}", W())
        if legs:
            m.add(bone(P(.171, .50, 0), P(.171, .33, .005), .052 * fat, .076 * fat), "wood", wood, f"upperleg.{t}", W())
            if shin: m.add(bone(P(.171, .27, .005), P(.171, .12, -.015), .050 * fat, .068 * fat), "wood", wood, f"lowerleg.{t}", W())
            m.add(disc(P(.171, .30, .008), (1, 0, 0), .054 * fat, .085 * fat, 10), "brass", joint, f"lowerleg.{t}")
            foot = both(join(ball(P(.178, .065, .10), (.13 * fat, .11, .20)), ball(P(.171, .11, -.03), .092 * fat), *[ball(P(.178 + x, .055, .265), (.056, .056, .065)) for x in (-.08, 0, .08)], k=.03), lambda p: .008 - p[:, 1], k=.02)
            m.add(cut(foot, feet, .032), "wood", boots or wood, f"foot.{t}", W((.0, .12)) if not boots else None)
def ribs(m, wood=WOOD, heart="E2453C", gear=BRASS, spring=STEEL, mark="C39A62", rows=((1.085, .245), (.945, .272), (.81, .232))):
    m.add(lathe([(.05, .50)] + [(.115 if k % 2 else .062, .56 + k * .043) for k in range(15)] + [(.05, 1.2)], 8, 30), "brass", spring, trunk)
    for y, R in rows: m.add(hoop(R, .050, 14, 6, (0, y, -.015), (12, 0, 0), .84, .86, .95, gap=70), "wood", wood, "chest", worn(wood, mark))
    m.add(cut(join(pill((-.22, 1.13, 0), (.22, 1.13, 0), .066), pill((0, 1.12, 0), (0, 1.25, 0), .08), k=.05), 130, .035), "wood", wood, "chest", worn(wood, mark))
    if not heart: return hips(m, wood, mark)
    m.add(placed(slab(outline("gear", .150, 8, .78), .030, .008), (0, .945, .175), (4, 0, 9)), "brass", gear, "chest")
    m.add(placed(slab(outline("heart", .075, steps=10), .018, .006), (0, .945, .22), (4, 0, 0)), "glow" if heart[0] == "*" else "wood", heart.strip("*"), "chest")
    hips(m, wood, mark)
def hips(m, wood=WOOD, mark="C39A62"):
    m.add(cut(join(ball((0, .50, -.01), (.205, .105, .145)), twin(ball((.155, .535, 0), (.105, .10, .115))), k=.05), 170, .04), "wood", wood, "hips", worn(wood, mark))
