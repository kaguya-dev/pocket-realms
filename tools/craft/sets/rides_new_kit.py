"""Ways to build the rides: hulls from cross sections, limbs along a line, wheels. Every triangle is chosen by hand."""
from scene_forest_kit import *
from shapes import _len
V3 = lambda *p: np.array(p, float)

_add = add
def add(m, me, mat, color, shade=None, bone="", tint=None):
    """As in the forest's kit, but triangles without an area are left out (Blender falls over them)."""
    v, n, i = (np.asarray(q) for q in me); p = v[i]; i = i[_len(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])) > 1e-7]; n = n / np.maximum(_len(n), 1e-9)[:, None]
    n = np.where(_len(n)[:, None] < .5, (0, 1.0, 0), n); used, back = np.unique(i, return_inverse=True); c = color if isinstance(color, str) else np.asarray(color)[used]; return _add(m, (v[used], n[used], back.reshape(-1, 3)), mat, c, shade, bone, tint)
def tint3(me, cols):
    """One colour per triangle, with clean borders."""
    v, n, i = me; c = np.round(np.asarray(cols, float), 4); ids = np.unique(c, axis=0, return_inverse=True)[1].ravel()
    k = np.c_[i.ravel(), np.repeat(ids, 3)]; u, first, back = np.unique(k, axis=0, return_index=True, return_inverse=True)
    return (v[u[:, 0]], n[u[:, 0]], back.reshape(-1, 3)), np.repeat(c, 3, 0)[first]
def split(m, me, looks, shade=None):
    """looks: one (material, colour) per triangle."""
    looks = (list(looks) + [looks[-1]] * len(me[2]))[:len(me[2])]
    for mat in sorted({a for a, _ in looks}):
        on = np.array([a == mat for a, _ in looks]); q, c = tint3((me[0], me[1], me[2][on]), [rgb(b) for a, b in looks if a == mat])
        used, back = np.unique(q[2], return_inverse=True); add(m, (q[0][used], q[1][used], back.reshape(-1, 3)), mat, c[used], None if mat == "glow" else shade)
def rings(rows, crease, caps=(True, True)):
    """Joins closed rows of equal length; returns the mesh and (row, place in the row) per triangle; caps are row -1 and -2."""
    n = len(rows[0]); v = np.concatenate(rows); tri, tag = [], []
    for r in range(len(rows) - 1):
        for k in range(n):
            a, b = r * n + k, r * n + (k + 1) % n; tri += [(a, b, b + n), (a, b + n, a + n)]; tag += [(r, k)] * 2
    for end, r, mark in ((caps[0], 0, -1), (caps[1], len(rows) - 1, -2)):
        if end:
            v = np.r_[v, [rows[r].mean(0)]]
            for k in range(n): q = (r * n + k, r * n + (k + 1) % n); tri.append((len(v) - 1, *(q[::-1] if r == 0 else q))); tag.append((mark, k))
    tri = np.array(tri); p = v[tri]; w = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]); good = _len(w) > 1e-7
    if (p[:, 0] * w).sum() < 0: tri = tri[:, ::-1]
    return soften(v, tri[good], crease), [t for t, g in zip(tag, good) if g]
def hull(m, stations, look, crease=35, shade=None, caps=(True, True)):
    """stations: (z, half outline from the keel to the middle of the deck). look(station, segment) -> (material, colour); station -1 / -2: the ends."""
    rows = []
    for z, half in stations:
        h = np.array([(*p, 0) if len(p) == 2 else p for p in half], float); q = np.c_[h[:, 0], h[:, 1], z + h[:, 2]]; rows.append(np.r_[q, (q * (-1, 1, 1))[-2:0:-1]])
    H, n = len(stations[0][1]), len(rows[0]); me, tag = rings(rows, crease, caps)
    split(m, me, [look(r, k if k < H - 1 else n - 1 - k) for r, k in tag], shade)
def limb(m, path, wide, high, look, sides=8, crease=50, shade=None, power=1.0, turn=0.0, caps=(True, True), fine=1):
    """A body along a line in the middle plane (or any line): width across, height square to the line. look(row, place) as in hull; place 0 = +x side, then over the top."""
    n = len(path)
    if fine > 1:                                      # rounder: more rows and sides, the same colours
        k = (n - 1) * fine + 1; wide, high = curve(np.c_[wide, high, np.zeros(n)], k)[:, :2].T; path = curve(path, k); sides *= fine; old = look; look = (lambda r, q: old(r // fine if r >= 0 else r, q // fine)) if callable(old) else old
    p = np.array(path, float); t = np.gradient(p, axis=0); t /= _len(t)[:, None]; rows = []; a = np.arange(sides) * TAU / sides + turn
    c, s = (np.sign(np.cos(a)) * np.abs(np.cos(a)) ** power, np.sign(np.sin(a)) * np.abs(np.sin(a)) ** power)
    for q, d, w, h in zip(p, t, wide, high):
        x = V3(1, 0, 0) - d[0] * d; x = x / np.linalg.norm(x) if np.linalg.norm(x) > .2 else V3(0, 0, 1); up = np.cross(d, x); rows.append(q + np.outer(c * w, x) + np.outer(s * h, up))
    me, tag = rings(rows, crease, caps); split(m, me, [look(*k) if callable(look) else look for k in tag], shade)
def spike(a, b, r, sides=4, flat=1.0, crease=20, across=(1, 0, 0)):
    """A pointed thing from a (radius r) to the tip b, open underneath."""
    a, b = V3(*a), V3(*b); d = (b - a) / np.linalg.norm(b - a); x = V3(*across) - d * (V3(*across) @ d); x /= np.linalg.norm(x); y = np.cross(d, x); k = np.arange(sides); w = k * TAU / sides
    v = np.r_[a + r * (np.cos(w)[:, None] * x + np.sin(w)[:, None] * y * flat), [b]]; return soften(v, np.c_[k, np.roll(k, -1), np.full(sides, sides)], crease)
def sheet(points, tris, crease=30, thick=.012):
    """Thin cloth or paper seen from both sides."""
    v, n, i = soften(np.array(points, float), np.array(tris), crease); return np.r_[v + n * thick / 2, v - n * thick / 2], np.r_[n, -n], np.r_[i, i[:, ::-1] + len(v)]
def solid(poly, half, tip=None, crease=30):
    """A flat shape in y/z (points (z, y)) with thickness along x; tip: how much of it is left at each point (fins get sharp)."""
    p = np.array(poly, float); t = half * (np.ones(len(p)) if tip is None else np.array(tip, float)); v = np.r_[np.c_[t, p[:, 1], p[:, 0]], np.c_[-t, p[:, 1], p[:, 0]]]; n = len(p); k = np.arange(n); j = np.roll(k, -1)
    f = np.array([(0, a, a + 1) for a in range(1, n - 1)]); tri = np.r_[f, f[:, ::-1] + n, np.c_[k, k + n, j + n], np.c_[k, j + n, j]]; q = v[tri]; w = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])
    if (q[:, 0] * w).sum() < 0: tri = tri[:, ::-1]
    return soften(v, tri[_len(w) > 1e-8], crease)
def line(path, r=.014, sides=3): return tube(path, [r], sides)
def wheel(m, side, r, wide, tyre, face, gap, hub, sides=16, dish=.02, start=0):
    """Around its axle (x), good side out. Spokes are painted: every other wedge. Each look is (material, colour)."""
    h = wide / 2; prof = [(r * .90, -h), (r, -h * .8), (r, h * .7), (r * .94, h), (r * .78, h), (r * .74, h - dish), (r * .28, h - dish * .6), (r * .22, h + .035), (0, h + .045)]
    looks = [tyre] * 5 + [None] + [hub] * 2; a = np.arange(sides) * TAU / sides; v = [V3(q * np.cos(b), q * np.sin(b), y) for q, y in prof[:-1] for b in a] + [V3(0, 0, prof[-1][1])]; tri, look = [], []
    for k in range(len(prof) - 1):
        for s in range(sides):
            A, B = k * sides + s, k * sides + (s + 1) % sides; L = looks[k] or (face if (s + start) % 2 else gap)
            if k == len(prof) - 2: tri.append((A, B, len(v) - 1)); look.append(L)
            else: tri += [(A, B, B + sides), (A, B + sides, A + sides)]; look += [L] * 2
    n = len(v); v += [V3(0, 0, -h * .8)]; tri += [(n, (s + 1) % sides, s) for s in range(sides)]; look += [gap] * sides
    v = np.array(v) @ np.array([[0, 0, -1.0], [0, 1, 0], [1, 0, 0]]) * (side, 1, 1)                 # its axle along x, outside = side
    tri = np.array(tri); q = v[tri]; w = np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])
    if (q[:, 0] * w).sum() < 0: tri = tri[:, ::-1]
    split(m, soften(v, tri, 40), look)
mirror = lambda me: flipped(me)
def twins(me): return merged([me, flipped(me)])
def decal(poly, by, turn=(0, 0, 0), lift=0.0):
    """A flat patch of one triangle per edge, looking along its own +z."""
    p = np.array(poly, float); a = (p[:, 0] * np.roll(p[:, 1], -1) - np.roll(p[:, 0], -1) * p[:, 1]).sum(); p = p if a > 0 else p[::-1]
    return placed(fan(np.c_[p, np.zeros(len(p))], (*p.mean(0), lift), (0, 0, 1)), by, turn)
def slab_at(poly, by, roll=0.0, half=.018): return placed(slab(np.array(poly, float), half), by, (0, 0, roll))

ROWS, SIDE, RISE = (1.05, -.45, -1.95), .68, .34               # the same six places in every ride: two side by side, three rows
def seats(s0, dz=0.0): return [[x, round(s0 + RISE * r, 3), z + dz] for r, z in enumerate(ROWS) for x in (SIDE, -SIDE)]
def vessel(m, s0, cut, look, nose, stern, mids=(), front=1.82, back=-2.80, crease=35, shade=None):
    """A hull with three rising decks. cut(z, deck or None when closed) -> half outline; look(z, segment, kind): kind is lid, in, step, wall or cap."""
    d = s0 - .15; st = [(z, None, "lid") for z in nose] + [(front + .006, None, "wall")]; inner = [(front, d, "in"), (.286, d, "step"), (.28, d + RISE, "in"), (-1.214, d + RISE, "step"), (-1.22, d + 2 * RISE, "in"), (back, d + 2 * RISE, "wall")]
    inner += [(z, d + RISE * ((z < .28) + (z < -1.22)), "in") for z in mids]; st += sorted(inner, key=lambda q: -q[0]) + [(back - .006, None, "lid")] + [(z, None, "lid") for z in stern]
    hull(m, [(z, cut(z, k)) for z, k, _ in st], lambda r, k: look(st[r][0], k, "cap", r) if r < 0 else look((st[r][0] + st[r + 1][0]) / 2, k, st[r][2], r), crease, shade)
def cushions(m, s0, color, mat="felt", rim=None):
    for x, y, z in seats(s0): add(m, placed(rev([(.44, -.06), (.47, -.02), (.43, .035), (0, .02)], 10, 60, squash=(1.05, .86)), (x, y - .115, z - .02)), mat, color)
def put(m, build, frm, to, scale, turn=(0, 0, 0)):
    """Builds a group of parts in its own space and sets it into the ride: the point frm lands on to."""
    q = Piece("x", 0); build(q)
    for p in q.parts: v, n, _ = placed((p["v"] - np.array(frm, float), p["n"], p["i"]), to, turn, scale); p["v"], p["n"] = v, n; m.parts.append(p)
def rail(m, pts, foot, r, mat, color, knob=None):
    """A railing on both sides: a bar through pts, posts down to the height foot(z)."""
    pts = np.array(pts, float); add(m, twins(tube(pts, [r], 5)), mat, color); add(m, twins(merged([tube([(p[0] - .02, foot(p[2]), p[2]), p], [r * .85], 4) for p in pts])), mat, color)
    if knob: add(m, twins(merged([placed(BALL, p + (0, r * 1.2, 0), (0, 0, 0), r * 2.1) for p in pts])), mat, knob)
BALL = soften(BALLS["small"][0], BALLS["small"][1], 120)
def lantern(m, at, s, mat, color, glow, sides=6):
    x, y, z = at; add(m, placed(merged([rev([(.05, 0), (.11, .03), (.10, .07)], sides, 30), placed(rev([(.13, 0), (.08, .08), (0, .17)], sides, 30), (0, .33, 0))] + [tube([(.09 * np.sin(a), .06, .09 * np.cos(a)), (.09 * np.sin(a), .34, .09 * np.cos(a))], [.015], 3) for a in (.5, 2.1, 3.7, 5.2)]), at, (0, 0, 0), s), mat, color)
    if glow: add(m, placed(rev([(0, .07), (.065, .13), (.06, .24), (0, .33)], sides, 80), at, (0, 0, 0), s), "glow", glow)
def bigwing(m, k, pivot, elbow, wrist, tips, back, mat, skins, bone, claw, pleat=0.0, cut=.72, print_=None, r=.10):
    """A wing for the +x side, given in the ride's own space and moved to its pivot: arm, fingers, skin with scallops (or pleats of paper)."""
    root, elbow, wrist = V3(*pivot), V3(*elbow), V3(*wrist); tips = [V3(*t) for t in tips]; mid = (wrist + elbow) / 2; pts = [elbow, wrist]
    for a, b in zip(tips, tips[1:]): pts += [a, (a + b) / 2 * cut + mid * (1 - cut) + (pleat, 0, 0)]
    pts += [tips[-1], V3(*back), root]; pts = [q - root for q in pts]; n = len(pts); L = 2 * len(tips); tri = [(1, j, j + 1) for j in range(2, L - 1)] + [(0, 1, L - 1), (0, L - 1, L), (0, L, L + 1), (0, L + 1, L + 2)]
    me = sheet(pts, tri, 10 if pleat else 40, .03); go = lambda q: q if k > 0 else flipped(q); c = [skins[j % len(skins)] for j in range(len(tri))]; split(m, go(me), [(mat, x) for x in c * 2])
    e, w = pts[0], pts[1]; F = [t - root for t in tips]
    add(m, go(merged([tube([pts[-1], e, w], [r * 1.3, r * 1.15, r], 6), tube([w, (w + F[0]) / 2 + (0, r, 0), F[0]], [r * .9, r * .65, r * .15], 5)] + [tube([w if j < 2 else (e + w) / 2, F[j]], [r * .6, r * .2], 4) for j in range(1, len(F) - 1)])), mat, bone)
    add(m, go(spike(w - (0, .02, 0), w + V3(.02, 3.2 * r, 2.2 * r), r, 5)), mat, claw)
    if print_:
        out = []
        for t in tri[:-2]:
            a, b, c_ = (np.array(pts[x]) for x in t); nn = np.cross(b - a, c_ - a); nn /= np.linalg.norm(nn)
            for u in (.36, .48, .60, .72, .84):
                p, q_ = a + (b - a) * u, a + (c_ - a) * u; p, q_ = p + (q_ - p) * .14, q_ + (p - q_) * (.14 if u < .8 else .5); g = a - (b + c_) / 2; g = g / np.linalg.norm(g) * .022; o = nn * .02
                for f in (1, -1): q = np.array([p - g, q_ - g, q_ + g, p + g]) + o * f; i = np.array([(0, 1, 2), (0, 2, 3)]); i = i if np.cross(q[1] - q[0], q[2] - q[0]) @ nn * f > 0 else i[:, ::-1]; out.append((q, np.tile(nn * f, (4, 1)), i))
        add(m, go(merged(out)), mat, print_)
