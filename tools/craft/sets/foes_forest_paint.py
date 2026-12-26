"""Painting for the forest's enemies: pictures baked from the sculpture itself (light, dents, wear, drawn stitches), and two-tone tints."""
from foes_forest_kit import *
from shapes import _len
from PIL import Image
def noise(p, s=1.0):
    q = np.asarray(p) * s; return (np.sin(q[:, 0] * 5.1 + 1.7 * np.sin(q[:, 1] * 3.3 + 1)) * np.sin(q[:, 1] * 4.7 + 1.9 * np.sin(q[:, 2] * 3.9)) + .6 * np.sin(q[:, 2] * 9.3 + 2.2 * np.sin(q[:, 0] * 7.7)) * np.sin(q[:, 1] * 8.9 + q[:, 0] * 3)) / 1.6
def mix(a, b, k): a, b = np.atleast_2d(a), np.atleast_2d(b); k = np.clip(np.asarray(k), 0, 1)[:, None]; return a * (1 - k) + b * k
def shades(c, deep=.56, high=.20):
    """The dark and the light brother of a colour: dark leans to plum, light to cream."""
    c = rgb(c); return c * deep * np.array([1.0, .93, 1.02]) + np.array([.02, .0, .03]), c * (1 - high) + rgb("FFF0CC") * high
def tone(m, c, deep=.56, high=.20, wear=.14, low=None, extra=None, up=None):
    """Two clear tones per part: shade underneath, light on top, a little uneven like dyed cloth or handled wood. low = (y dark, y light)."""
    v, n, _ = m; D, L = shades(c, deep, high); ny = n[:, 1] if up is None else n @ np.array(up, float)
    out = mix(mix(D, rgb(c), step(-.75, .15, ny)), L, step(.25, .95, ny)); k = wear * step(-.1, .6, noise(v, 1.9))
    if low: k = np.maximum(k, .55 * step(low[1], low[0], v[:, 1]))
    if extra: k = np.maximum(k, extra(v))
    out = mix(out, D, k); return lambda _: out
def seg(p, a, b):
    a, b = np.array(a, float), np.array(b, float); ab = b - a; t = np.clip(((p - a) @ ab) / max(ab @ ab, 1e-12), 0, 1); return _len(p - a - t[:, None] * ab)
def line(p, pts): return np.min([seg(p, a, b) for a, b in zip(pts[:-1], pts[1:])], 0)
class Skin:
    """Unrolls a shape around a point or along a curve, paints every spot of the picture where it lies on the sculpture."""
    def __init__(self, f, spine, size=512, radii=None):
        """radii: how thick the shape is at each spine point, so that a thin end hanging near a thick part does not claim its skin."""
        self.f, self.size = f, size; p = np.array(spine, float); self.round = p.ndim == 1
        if self.round: self.c = p; return
        P = curve(p, 160); T = np.gradient(P, axis=0); T /= _len(T)[:, None]; side = np.cross(T[0], (1, 0, .001)); side /= np.linalg.norm(side); self.S = []
        side = np.array([0, 0, -1.0]) - T[0] * (T[0] @ np.array([0, 0, -1.0])); side /= np.linalg.norm(side)
        for t in T: side = side - t * (side @ t); side /= np.linalg.norm(side); self.S.append(side)          # the picture's edge runs down the back
        self.P, self.T, self.S = P, T, np.array(self.S); self.B = np.cross(self.T, self.S); self.d = np.r_[0, np.cumsum(_len(np.diff(P, axis=0)))]; self.R = np.ones(160) if radii is None else curve(np.c_[np.array(radii, float), np.zeros((len(radii), 2))], 160)[:, 0]; self.pad = .6; self.L = self.d[-1] + 2 * self.pad
    def uv(self, v):
        if self.round: q = v - self.c; a = np.arctan2(q[:, 0], q[:, 2]) / (2 * np.pi) + .5; return np.c_[a, 1 - np.arccos(np.clip(q[:, 1] / np.maximum(_len(q), 1e-9), -1, 1)) / np.pi]
        k = np.argmin(((v[:, None] - self.P[None]) ** 2).sum(-1) / self.R[None] ** 2, 1); q = v - self.P[k]; h = (q * self.T[k]).sum(1); s = self.d[k] + np.where((k == 0) | (k == len(self.P) - 1), h, 0)
        a = np.arctan2((q * self.B[k]).sum(1), (q * self.S[k]).sum(1)) / (2 * np.pi); return np.c_[a % 1, np.clip((s + self.pad) / self.L, 0, 1)]
    def spots(self):
        z = self.size; u, w = np.meshgrid((np.arange(z) + .5) / z, 1 - (np.arange(z) + .5) / z); u, w = u.ravel(), w.ravel()
        if self.round: a, b = (u - .5) * 2 * np.pi, (1 - w) * np.pi; D = np.c_[np.sin(a) * np.sin(b), np.cos(b), np.cos(a) * np.sin(b)]; O = np.tile(self.c, (len(u), 1))
        else:
            s = w * self.L - self.pad; at = lambda X: np.stack([np.interp(np.clip(s, 0, self.d[-1]), self.d, X[:, k]) for k in range(3)], -1); a = u * 2 * np.pi; D = at(self.S) * np.cos(a)[:, None] + at(self.B) * np.sin(a)[:, None]; D /= _len(D)[:, None]
            O = at(self.P) + at(self.T) * (np.minimum(s, 0) + np.maximum(s - self.d[-1], 0))[:, None]
        r = np.zeros(len(u)); go = np.arange(len(u))          # out from the middle to the first skin, never on into a neighbour behind it
        for _ in range(60):
            d = -self.f(O[go] + D[go] * r[go, None]); r[go] = np.minimum(r[go] + np.maximum(d, 0) * .7, 1.2); go = go[d > .002]
            if not len(go): break
        return O + D * r[:, None]
    def bake(self, paint, around=None):
        """paint(p, n, ao) -> colours. around: everything that may throw shade."""
        p = self.spots(); parts = np.array_split(np.arange(len(p)), 6); near = around or self.f; out = []
        for k in parts:
            q = p[k]; n = slope(self.f, q, 6e-3); ao = np.ones(len(q))
            for d in (.04, .09, .18): ao -= .30 * np.clip(1 - near(q + n * d) / d, 0, 1)
            out.append(np.clip(paint(q, n, np.clip(ao, 0, 1)), 0, 1))
        return Image.fromarray((np.concatenate(out).reshape(self.size, self.size, 3) * 255).astype("u1"))
    def put(self, m, mesh_, mat, bone_, picture):
        """Adds a mesh with the picture on it; points on the seam at the back are doubled."""
        v, n, t = (np.asarray(x) for x in mesh_); uv = self.uv(v); T = uv[t][:, :, 0]; wrap = (T.max(1) - T.min(1)) > .5; t = t.copy(); new = {}; V, N, U = [v], [n], [uv]
        for i in np.argwhere(wrap)[:, 0]:
            for c in range(3):
                j = t[i, c]
                if uv[j, 0] < .5:
                    if j not in new: new[j] = len(v) + len(new)
                    t[i, c] = new[j]
        if new: k = list(new); V.append(v[k]); N.append(n[k]); U.append(uv[k] + [1, 0])
        U = np.concatenate(U); m.add((np.concatenate(V), np.concatenate(N), t), mat, "FFFFFF", bone_, image=picture, uv=lambda _: U)
def cross_stitches(p, pts, every=.085, long=.055, wide=.010, zig=0.0):
    """How near a point is to big hand stitches drawn across a line (below 0: on the thread)."""
    c = np.array(pts, float); d = np.r_[0, np.cumsum(_len(np.diff(c, axis=0)))]; best = np.full(len(p), 9.0); at = lambda s: np.array([np.interp(s, d, c[:, k]) for k in range(3)])
    for k, s in enumerate(np.arange(every / 2, d[-1], every)):
        a, b = at(s - .01), at(s + .01); mid = at(s); out = mid - np.array([0, 1.6, 0]) * np.array([1, 1, 1]); out = out / np.linalg.norm(out); side = np.cross(b - a, out); side /= max(np.linalg.norm(side), 1e-9); t = (b - a) / max(np.linalg.norm(b - a), 1e-9) * zig * (1 if k % 2 else -1); best = np.minimum(best, seg(p, mid - side * long + t, mid + side * long - t))
    return best - wide
def brick(w, h, d): 
    """Twelve triangles with flat sides."""
    v = np.array([(x, y, z) for z in (-1, 1) for y in (-1, 1) for x in (-1, 1)], float) * [w / 2, h / 2, d / 2]; q = [(0, 2, 3, 1), (4, 5, 7, 6), (0, 1, 5, 4), (2, 6, 7, 3), (0, 4, 6, 2), (1, 3, 7, 5)]
    return soften(v, np.array([t for a, b, c, e in q for t in ((a, b, c), (a, c, e))]), 30)
def fang(at, to, r, sides=7, flat=.72, tip=.55):
    """A tooth that grows out of its gum: broad root, rounded end."""
    return along([(0, 0), (r * .92, .02), (r, .35), (r * .92, .72), (r * tip, .94), (0, 1)], at, to, sides, 85)
def oval(x, y, rx, ry, top=None, tilt=0.0, bottom=None):
    def f(p):
        q = p[:, :2] - [x, y]; d = (np.hypot(q[:, 0] / rx, q[:, 1] / ry) - 1) * min(rx, ry)
        if top is not None: d = np.maximum(d, q[:, 1] - top - tilt * q[:, 0])
        if bottom is not None: d = np.maximum(d, bottom + tilt * q[:, 0] - q[:, 1])
        return d
    return f
def poly2(pts): pts = np.array(pts, float); return lambda p: polygon(pts, p[:, :2])
def decal(m, head, flat, lift, color, mat, bone_="head", n=150, h=.024, tint=None):
    """A patch cut from the head's own surface: it cannot float or sit askew."""
    f = lambda p: np.maximum(np.maximum(np.maximum(head(p) - lift, flat(p)), .06 - p[:, 2]), -(head(p) + .04)); m.add(cut(f, n, h, (-1, .5, 0), (1, 2.6, 1.2)), mat, color, bone_, tint)
