"""Shared by the clothes: cloth built directly as clean rings of points, so folds and hems cost few triangles."""
from piece import *
from piece import _len
SLOTS = {}                                   # piece -> which dye slot each part takes, in the order the parts were added

def normals(v, i):
    f = np.cross(v[i[:, 1]] - v[i[:, 0]], v[i[:, 2]] - v[i[:, 0]]); n = np.zeros_like(v)
    for c in range(3): np.add.at(n, i[:, c], f)
    _, k = np.unique(np.round(v, 5), axis=0, return_inverse=True); k = k.ravel(); t = np.zeros((k.max() + 1, 3)); np.add.at(t, k, n); n = t[k]          # points on one spot share their light
    return n / np.maximum(_len(n), 1e-9)[:, None]
def grid(P, closed=True, flip=False):
    """P: rows x columns x 3. Outside is where (along the row) x (to the next row) points."""
    P = np.asarray(P, float); m, n = P.shape[:2]; r, c = np.meshgrid(np.arange(m - 1), np.arange(n if closed else n - 1), indexing="ij"); r, c = r.ravel(), c.ravel(); d = (c + 1) % n
    a, b, e, g = r * n + c, r * n + d, (r + 1) * n + c, (r + 1) * n + d
    i = np.concatenate([np.stack([a, b, e], 1), np.stack([b, g, e], 1)]); i = i[:, ::-1] if flip else i; v = P.reshape(-1, 3)
    p = v[i]; i = i[_len(np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])) > 1e-10]; n_ = normals(v, i); u, b = np.unique(i, return_inverse=True); return v[u], n_[u], b.reshape(-1, 3)
def dye(color, *by):
    """Colour times shading: numbers, arrays or functions of the points."""
    def f(v):
        k = np.ones(len(v))
        for b in by: k = k * (b(v) if callable(b) else b)
        return rgb(color) * k[:, None]
    return f
high = lambda y0, y1, a, b: (lambda v: a + (b - a) * step(y0, y1, v[:, 1]))
out = lambda x0, x1, a, b: (lambda v: a + (b - a) * step(x0, x1, np.abs(v[:, 0])))
def put(m, mesh_, mat, color, bone, slot="fixed", *by):
    SLOTS.setdefault(m.name, []).append(slot); m.add(mesh_, mat, color, bone, tint=dye(color, *by) if by else None)

class Body:
    """A stuffed pear around the trunk. shape: (height, radius) from the hem up; folds(a, y): how far the cloth stands out."""
    def __init__(self, shape, folds=None, deep=.93, sway=0):
        c = curve([(y, r, 0) for y, r in shape], 160); self.y, self.r = np.maximum.accumulate(c[:, 0]), c[:, 1]; self.folds = folds or (lambda a, y: 0 * a); self.deep = deep; self.low = shape[0][0]
    def p(self, a, y, off=0.0, drop=0.0):
        a, y = np.broadcast_arrays(np.asarray(a, float), np.asarray(y, float)); r = np.interp(y, self.y, self.r) + self.folds(a, y) + off
        return np.stack([np.sin(a) * r, y - drop, np.cos(a) * r * self.deep], -1)
    def at(self, deg, y, off=0.0):
        a = np.radians(deg); p = self.p(a, y, off); u = self.p(a + .04, y) - self.p(a - .04, y); w = self.p(a, y + .02) - self.p(a, y - .02); n = np.cross(u, w); return p, n / _len(n)
    def sheet(self, ys, n=44, hem=.030, off=0.0, cut=None):
        """cut(a): the hem's own height added at the lowest rows (points, waves)."""
        a = np.arange(n) * 2 * np.pi / n; rows = []; ys = np.asarray(ys, float); c = cut(a) if cut else 0 * a; f = lambda y: np.clip(1 - (y - ys[0]) / (ys[-1] - ys[0]) * 2.2, 0, 1)
        if hem: rows += [self.p(a, ys[0] + c + hem * 1.5, off - hem * 1.7), self.p(a, ys[0] + c, off - hem * 1.15, hem * .25), self.p(a, ys[0] + c, off - hem * .30, hem * .35)]
        rows += [self.p(a, y + c * f(y) + (hem * .25 if hem and k == 0 else 0), off) for k, y in enumerate(ys)]; return chin(grid(rows))
    def band(self, y, h, off, n=40, lift=None, soft=.5):
        """A belt: y may depend on the angle through lift(a)."""
        a = np.arange(n) * 2 * np.pi / n; yy = y + (lift(a) if lift else 0 * a); return grid([self.p(a, yy + h * t, off * o) for t, o in ((-1, -.3), (-1, soft), (-.62, 1), (.62, 1), (1, soft), (1, -.3))])
    def strap(self, path, wide, off=.022, steps=16, taper=None):
        """A ribbon on the cloth along (degrees, height) points."""
        c = curve([(np.radians(d) * .36, y, 0) for d, y in path], steps)[:, :2]; t = np.gradient(c, axis=0); t /= _len(t)[:, None]; s = np.stack([t[:, 1], -t[:, 0]], 1); w = wide * (np.ones(steps) if taper is None else np.interp(np.linspace(0, 1, steps), np.linspace(0, 1, len(taper)), taper))
        rows = [self.p((c[:, 0] + s[:, 0] * w * k) / .36, c[:, 1] + s[:, 1] * w * k, off * o) for k, o in ((-1, -.3), (-.92, .8), (0, 1.05), (.92, .8), (1, -.3))]
        return grid(rows, closed=False, flip=True)
    def patch(self, poly, deg, y, size=1.0, off=.014, roll=0.0, rings=(.86,), low=.001):
        """A cookie shape sewn on: it bends with the cloth."""
        q = np.asarray(poly, float) * size; r = np.radians(roll); q = q @ np.array([[np.cos(r), np.sin(r)], [-np.sin(r), np.cos(r)]]); R = np.interp(y, self.y, self.r)
        if (q[:, 0] * np.roll(q[:, 1], -1) - np.roll(q[:, 0], -1) * q[:, 1]).sum() < 0: q = q[::-1]
        rows = [self.p(np.radians(deg) + q[:, 0] * k / R, y + q[:, 1] * k, o) for k, o in [(1.0, low), (1.0, off * .7)] + [(k, off) for k in rings] + [(0, off * 1.15)]]
        return grid(rows)
    def moon(self, deg, y, r, off=.014, roll=0.0, base=0.0):
        R = np.interp(y, self.y, self.r); return crescent(lambda a, b, o: self.p(np.radians(deg) + a / R, y + b, base + o), r, roll, off)
    def stitch(self, spots, w=.0085, off=.006):
        """spots: (deg0, y0, deg1, y1) each; a flat thread that catches the light."""
        v, n, i = [], [], []
        for d0, y0, d1, y1 in spots:
            p, q = self.at(d0, y0, off)[0], self.at(d1, y1, off)[0]; k = self.at((d0 + d1) / 2, (y0 + y1) / 2)[1]; s = np.cross(k, q - p); s = s / max(_len(s), 1e-9) * w; b = len(v)
            v += [p - s, q - s * .8, q + s * .8, p + s]; n += [k] * 4; i += [(b, b + 1, b + 2), (b, b + 2, b + 3)]
        return np.array(v), np.array(n), np.array(i)
    def hemline(self, y, h, count, slant=0.0, cut=None, skip=None):
        """Upright stitches along a hem."""
        out_ = []
        for k in range(count):
            d = (k + .5) * 360 / count; c = float(cut(np.array([np.radians(d)]))[0]) if cut else 0
            if not (skip and skip(d if d < 180 else d - 360)): out_.append((d - slant, y + c, d + slant, y + c + h))
        return self.stitch(out_)

def hoop(centre, r, sides=8, axis=1, bump=None, flat=1.0):
    """A stuffed ring through a closed loop of points around an axis (1 = y, 0 = x). r: one radius or one per point."""
    c = np.asarray(centre, float); n = len(c); r = np.broadcast_to(r, n); mid = c.mean(0); up = np.eye(3)[axis]; o = c - mid; o = o - (o @ up)[:, None] * up; o /= _len(o)[:, None]; rows = []
    for k in range(sides + 1):
        t = -2 * np.pi * k / sides; q = r + (bump(np.arange(n), k % sides) if bump else 0); rows.append(c + o * (np.cos(t) * q)[:, None] - up * (np.sin(t) * q * flat)[:, None])
    v, nn, i = grid(rows); i = i.copy(); i[i >= sides * n] -= sides * n; v = v[:sides * n]; nn = normals(v, i)
    return (v, nn, i) if (nn * (v - np.repeat(c[None], sides, 0).reshape(-1, 3))).sum() > 0 else (v, -nn, i[:, ::-1])
def loop(rx, y, rz=None, n=32, z=0, tilt=0.0):
    a = np.arange(n) * 2 * np.pi / n; return np.c_[np.sin(a) * rx, y + tilt * np.cos(a), np.cos(a) * (rz or rx) + z]
def wrist(x, r, n=16, y=1.105):
    a = np.arange(n) * 2 * np.pi / n; return np.c_[np.full(n, x), y + np.sin(a) * r, np.cos(a) * r]
def sleeve(shape, n=16, bump=None, y=1.103, sag=0.0):
    """The left sleeve: (x, radius) points from the body outward; the end may turn back in."""
    a = np.arange(n) * 2 * np.pi / n; rows = []
    for k, (x, r) in enumerate(shape):
        q = r + (bump(a, x) if bump else 0 * a); low = 1 + sag * np.clip((x - .4) / .3, 0, 1) * (np.sin(a) > 0); yy = y - np.sin(a) * q * low; yy = np.minimum(yy, np.interp(x, [.24, .34, .46], [1.165, 1.195, 1.40])); rows.append(np.c_[np.full(n, x), yy, np.cos(a) * q])
    return grid(rows)
def swept(shape, steps):
    c = curve([(*p, 0) for p in shape], steps); return [(x, r) for x, r, _ in c]
def sides(m, mesh_, mat, color, bone, slot="fixed", *by):
    """Both sides of the body at once; bone(side) gives the weights."""
    v, n, i = mesh_; f = flipped((v, n, i)); put(m, merged([mesh_, f]), mat, color, lambda q: pairs(q, bone), slot, *by)
def pairs(v, bone):
    l, r = bone(1), bone(-1); o = {}
    for s, w in ((v[:, 0] >= 0, l), (v[:, 0] < 0, r)):
        for b, x in (w(v) if callable(w) else {w: np.ones(len(v))}).items(): o[b] = o.get(b, 0) + x * s
    return o
def button(spot, normal, r, sides_=14, holes=4, thick=.30, roll=0):
    """A sewing button and its dark holes, as two meshes."""
    t = r * thick; b = facing(placed(lathe([(r * .96, -t * .7), (r, t * .4), (r * .86, t), (r * .70, t * .55), (0, t * .55)], sides_, 50), turn=(90, 0, 0)), spot, normal, roll)
    q = []
    for k in range(holes):
        a = 2 * np.pi * (k + .5) / holes; c = np.array([np.cos(a), np.sin(a), 0]) * r * .30; w = r * .125; v = np.array([c + [w * np.cos(x), w * np.sin(x), t * .55 + .003] for x in np.arange(5) * 2 * np.pi / 5]); q.append((v, np.tile([0, 0, 1.0], (5, 1)), np.array([(0, 1, 2), (0, 2, 3), (0, 3, 4)])))
    return b, facing(merged(q), spot, normal, roll) if q else None
def sewn(m, spot, normal, r, mat, color, bone, slot="fixed", dark="3A2430", **k):
    b, h = button(spot, normal, r, **k); put(m, b, mat, color, bone, slot)
    if h: put(m, h, mat, dark, bone)
def blob(f, low, high_, h, keep=.7): return mesh(f, low, high_, h, keep)
def knob(c, r, n=8, m=5):
    """A little ball or egg."""
    r = np.broadcast_to(np.array(r, float), (3,)); a = np.arange(n) * 2 * np.pi / n; return grid([np.c_[np.sin(a) * np.cos(t) * r[0], np.full(n, np.sin(t) * r[1]), np.cos(a) * np.cos(t) * r[2]] + np.array(c) for t in np.linspace(-1.5, 1.5, m)])
def star(r=1.0, inner=.5, n=5): return outline("star", r, n, inner)
def moon(r=1.0, n=9):
    t = np.linspace(-2.25, 2.25, n); return np.concatenate([np.c_[-np.cos(t), np.sin(t)], (np.c_[-np.cos(t) * .78 + .36, np.sin(t) * .80])[::-1]]) * r
def leafy(r=1.0): return np.array([(0, -1.0), (.34, -.62), (.56, -.10), (.44, .42), (0, 1.0), (-.44, .42), (-.56, -.10), (-.34, -.62)]) * r
def flat(poly, r=1.0, thick=.02, dome=.3):
    """A small cookie facing +z, for facing()."""
    q = np.asarray(poly, float) * r
    if (q[:, 0] * np.roll(q[:, 1], -1) - np.roll(q[:, 0], -1) * q[:, 1]).sum() < 0: q = q[::-1]
    n = len(q); return grid([np.c_[q * k, np.full(n, z)] for k, z in ((.97, -thick), (1.0, thick * .4), (.84, thick), (0, thick * (1 + dome)))])
rand = lambda k, s=0: np.modf(np.abs(np.sin(np.asarray(k) * 12.9898 + s * 78.233) * 43758.5453))[0]

# --- Bones ---
def skirt(v, over=.34, back=.46, front=.68):
    """A skirt: the front goes with the legs, the back follows lazily."""
    low = np.clip((.60 - v[:, 1]) / over, 0, 1) * (back + (front - back) * step(-.2, .25, v[:, 2])); s = np.clip(v[:, 0] / .42, -1, 1); s = np.sign(s) * np.abs(s) ** .8; t = trunk(v); o = {b: x * (1 - low) for b, x in t.items()}
    o["upperleg.l"] = low * (.5 + s / 2); o["upperleg.r"] = low * (.5 - s / 2); return o
def short(v): return skirt(v, .20, .20, .65)          # a tunic's hem: on the lap when sitting
def rides(side):
    """On the shoulder: a part of the arm's swing."""
    t = "l" if side > 0 else "r"; return lambda v: {"chest": .35 * np.ones(len(v)), f"upperarm.{t}": .65 * np.ones(len(v))}
def hangs(v):
    """Capes: from the shoulders, then the hips, lifted a little by the legs."""
    low = np.clip((1.0 - v[:, 1]) / .75, 0, 1); s = np.clip(v[:, 0] / .35, -1, 1); g = .30 * low; return {"chest": 1 - .65 * low, "hips": .65 * low - g, "upperleg.l": g * (.5 + s / 2), "upperleg.r": g * (.5 - s / 2)}

# --- Hands and boots, the doll's own ---
_hand = join(ball((.805, 1.095, 0), (.125, .105, .118)), pill((.765, 1.115, .075), (.835, 1.115, .155), .052, .046), k=.04)
HAND = mesh(_hand, (.66, .96, -.14), (.95, 1.22, .22), .040, .62)
SKIN = "EDB48F"
HAND_S = mesh(_hand, (.66, .96, -.14), (.95, 1.22, .22), .050, .62)
def hands(m, mat="skin", color=SKIN, slot="skin"): sides(m, HAND_S, mat, color, lambda s: "hand.l" if s > 0 else "hand.r", slot, out(.70, .80, .86, 1))
def hand(m, s, mat="skin", color=SKIN, slot="skin"): put(m, HAND if s > 0 else flipped(HAND), mat, color, "hand.l" if s > 0 else "hand.r", slot, out(.70, .80, .86, 1))
def bootw(_=0):
    return lambda s: (lambda q: {"lowerleg." + ("l" if s > 0 else "r"): step(.14, .26, q[:, 1]), "foot." + ("l" if s > 0 else "r"): 1 - step(.14, .26, q[:, 1])})
def boot(top=.235, wide=.137, toe=(.150, .112, .185), h=.042, keep=.58, extra=None):
    b = join(pill((.172, top, -.02), (.175, .12, -.01), wide, .140), ball((.182, .100, .115), toe), k=.09)
    if extra: b = extra(b)
    b = both(bumpy(b, lambda p: -.010 * np.exp(-((p[:, 1] - .185 + p[:, 2] * .35) / .020) ** 2) * step(.0, .1, p[:, 2])), lambda p: .012 - p[:, 1], k=.05)
    return mesh(b, (0, -.01, -.2), (.37, .46, .36), h, keep)
def trouser(r0=.135, r1=.128, low=.20, n=14, puff=0.0):
    """A stuffed leg from under the tunic into the boot."""
    a = np.arange(n) * 2 * np.pi / n; rows = []
    for y, r in ((low, r1 * .94), (low + .06, r1 + puff * .7), (.33, r1 + puff), (.42, r0 + puff * .4), (.50, r0), (.57, r0 * .82), (.605, r0 * .35)): rows.append(np.c_[.168 + np.sin(a) * r, np.full(n, y), np.cos(a) * r])
    return grid(rows)

def soft_leaf(n=5, k=.25, m=20):
    """A flower's outline."""
    a = np.arange(m) * 2 * np.pi / m; r = 1 - k + k * np.cos(a * n); return np.c_[np.sin(a) * r, np.cos(a) * r]
def strip(path, wide, side_, thick=.012, steps=9):
    """A ribbon with two sides through points; side_: which way its width goes."""
    c = curve(path, steps); w = np.interp(np.linspace(0, 1, steps), np.linspace(0, 1, len(wide)), wide)[:, None]; t = np.gradient(c, axis=0); u = np.array(side_, float); n = np.cross(t, u); n /= _len(n)[:, None]
    P = np.stack([c - u * w, c - n * thick, c + u * w, c + n * thick], 1); e = lambda q, d: q.mean(0)[None] * .0 + c[d] + (q - c[d]) * .02
    v, nn, i = grid(np.concatenate([e(P[0], 0)[None], P, e(P[-1], -1)[None]])); p = v[i]; f = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]); k = np.repeat(np.concatenate([c[:1], c, c[-1:]]), 4, 0)[i].mean(1)
    return (v, nn, i) if (f * (p.mean(1) - k)).sum() > 0 else (v, -nn, i[:, ::-1])
def bow(size=1.0, tails=True, droop=.06):
    """A stuffed bow facing +z."""
    out_ = []
    for s in (-1, 1):
        a = np.arange(9) * 2 * np.pi / 9; rows = [np.c_[np.full(9, x), np.sin(a) * h, -np.cos(a) * d + .006] for x, h, d in ((.015, .022, .018), (.055, .055, .032), (.115, .090, .046), (.155, .078, .038), (.168, .030, .014))]; v, n, i = grid(rows)
        m_ = (v, n, i); m_ = m_ if s > 0 else flipped(m_); f = np.cross(m_[0][m_[2][:, 1]] - m_[0][m_[2][:, 0]], m_[0][m_[2][:, 2]] - m_[0][m_[2][:, 0]]); c = m_[0][m_[2]].mean(1) - [s * .1, 0, 0]
        if (f * c).sum() < 0: m_ = (m_[0], -m_[1], m_[2][:, ::-1])
        out_.append(m_)
        if tails: out_.append(strip([(s * .01, 0, -.004), (s * .055, -.10, .004), (s * .085, -.21, -droop * .2)], [.022, .040, .050], (1, .25 * s, 0), .009, 6))
    out_.append(knob((0, 0, .022), (.038, .042, .034), 9, 5)); v, n, i = merged(out_); return v * size, n, i
def over_arms(v):
    """A capelet: chest, giving way to the arms at the sides."""
    x = .42 * step(.22, .46, np.abs(v[:, 0])); l = (v[:, 0] > 0) * x; r = (v[:, 0] <= 0) * x; low = step(1.0, .70, v[:, 1]) * .35; return {"chest": (1 - l - r) * (1 - low), "spine": (1 - l - r) * low, "upperarm.l": l, "upperarm.r": r}
def chin(m_, low=None):
    """Keeps a collar under the head in all six poses: the head is lowest (1.12) near the neck and rises outward; behind, the bob hangs lower."""
    v, n, i = m_; v = v.copy(); r = np.hypot(v[:, 0], v[:, 2]); back = step(95, 135, np.abs(np.degrees(np.arctan2(v[:, 0], v[:, 2]))))
    front = np.interp(r, [0, .27, .35, .45, .55], [1.098, 1.100, 1.128, 1.182, 1.28]); behind = np.interp(r, [0, .27, .33, .45, .55], [1.098, 1.092, 1.064, 1.052, 1.075])
    v[:, 1] = np.minimum(v[:, 1], front + (behind - front) * back); return v, normals(v, i), i
def stiff(ms, bone, dy=0.0):
    """Hard things sewn on cloth: each moves as one. Returns the mesh and its weights."""
    c = np.concatenate([np.tile(g[0].mean(0) + [0, dy, 0], (len(g[0]), 1)) for g in ms]); return merged([g[:3] for g in ms]), (lambda v: bone(c))
def crescent(place, r, roll=0.0, off=.014, n=9):
    """A moon sewn on. place(x, y, off) gives points on the cloth."""
    t = np.linspace(-2.2, 2.2, n); o = np.c_[-np.cos(t), np.sin(t)]; i = np.c_[-np.cos(t) * .80 + .40, np.sin(t) * .8086 / 1.0]; i[[0, -1]] = o[[0, -1]] * .97; c, s = np.cos(np.radians(roll)), np.sin(np.radians(roll)); rows = []
    for k, h in ((0, 0), (0, .7), (.5, 1.2), (1, .7), (1, 0)): q = (o + (i - o) * k + [.35, 0]) * r; rows.append(place(q[:, 0] * c - q[:, 1] * s, q[:, 0] * s + q[:, 1] * c, off * h))
    v, nn, f = grid(rows, closed=False); m = place(np.zeros(1), np.zeros(1), 1.0)[0] - place(np.zeros(1), np.zeros(1), 0.0)[0]; return (v, nn, f) if (nn @ m).sum() > 0 else (v, -nn, f[:, ::-1])
def flake():
    """A snowflake's outline."""
    arm_ = np.array([(0, 0), (-.20, .52), (-.262, .70), (-.075, .64), (0, 1.0), (.075, .64), (.262, .70), (.20, .52)]); arm_[0] = (-.10, .173); o = []
    for k in range(6): c, s = np.cos(np.pi / 3 * k), np.sin(np.pi / 3 * k); o.append(arm_ @ np.array([[c, -s], [s, c]]))
    return np.concatenate(o)
