"""Shared by weapons_new, props_new and their show rooms: light-weight builders and the way into the hand.
Weapons are modelled upright around the grip (y along the weapon, x across, z = thickness), as in the game's hand,
and are stored in the rest pose on the hand's bone:  rest = (sx * 0.883 - x, 1.049 + z, y), sx = -1 right hand, +1 left."""
from piece import *
from shapes import _len, soften

TIN, STEEL, BRASS, GLOW, INK, CREAM = "BCCAD8", "EEF4F9", "F5BC3C", "48CDF5", "33234A", "FBEFD5"
def star(r, n=5, k=.5): return outline("star", r, n, k)
HAND = np.array([[-1., 0, 0], [0, 0, 1], [0, 1, 0]])
def held(m, side=-1):
    v, n, i = m
    return v @ HAND.T + [side * .883, 1.049, 0], n @ HAND.T, i

class Held:
    """Collects parts in the hand's own space; at None leaves them upright where a show room wants them."""
    def __init__(self, m, side=-1, at=None): self.m, self.side, self.at = m, side, at
    def add(self, mesh_, mat, color, tint=None, image=None, uv=None):
        v0 = np.asarray(mesh_[0])
        out = held(mesh_, self.side) if self.at is None else (v0 + self.at, mesh_[1], mesh_[2])
        self.m.add(out, mat, color, ("handslot.r" if self.side < 0 else "handslot.l") if self.at is None else "", tint=(lambda v: tint(v0)) if tint else None, image=image, uv=(lambda v: uv(v0)) if uv else None)
        return self

# --- Light meshes --------------------------------------------------------------------------------------------
def area(p): return .5 * (p[:, 0] * np.roll(p[:, 1], -1) - np.roll(p[:, 0], -1) * p[:, 1]).sum()
def ears(p):
    """Triangles that fill a polygon without holes, counter-clockwise."""
    left, out = list(range(len(p))), []
    side = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    while len(left) > 3:
        best = None
        for k in range(len(left)):
            a, b, c = left[k - 1], left[k], left[(k + 1) % len(left)]
            s = side(p[a], p[b], p[c])
            if s <= 1e-9: continue
            if any(side(p[a], p[b], p[q]) >= -1e-9 and side(p[b], p[c], p[q]) >= -1e-9 and side(p[c], p[a], p[q]) >= -1e-9 for q in left if q not in (a, b, c)): continue
            far = max(_len(p[a] - p[c]), _len(p[a] - p[b]), _len(p[b] - p[c])); fat = s / far ** 2
            if best is None or fat > best[0]: best = (fat, k, (a, b, c))
        if best is None: left.pop(0); continue
        out.append(best[2]); left.pop(best[1])
    return out + [tuple(left)]
def inset(p, by):
    e = np.roll(p, -1, 0) - p; e /= np.maximum(_len(e), 1e-9)[:, None]
    n = np.c_[-e[:, 1], e[:, 0]]; m = n + np.roll(n, 1, 0); m /= np.maximum(_len(m), 1e-6)[:, None]
    return p + m * (by / np.maximum((m * n).sum(1), .45))[:, None]
def plate(poly, half, bevel=.02, edge=None, crease=32, back=True):
    """An outline with soft or sharp edges, bevelled evenly all around. edge: thickness left at the rim (0 = a blade)."""
    p = np.array(poly, float); p = p if area(p) > 0 else p[::-1]
    q, n = inset(p, bevel), len(p); edge = max(half - bevel, 0) if edge is None else edge
    rings = [(q, half), (p, edge)] + ([(p, -edge)] if edge > 1e-6 else []) + [(q, -half)]
    if not back: rings = rings[:2]
    v = [(x, y, z) for r, z in rings for x, y in r]; tri = []
    for k in range(len(rings) - 1):
        for a in range(n):
            b = (a + 1) % n; tri += [(k * n + a, k * n + n + a, k * n + b), (k * n + b, k * n + n + a, k * n + n + b)]
    cap = ears(q); tri += cap
    if back: tri += [(a + (len(rings) - 1) * n, c + (len(rings) - 1) * n, b + (len(rings) - 1) * n) for a, b, c in cap]
    return soften(np.array(v), np.array(tri), crease)
def decal(poly, z, both=True):
    """Paint: a flat shape just above a face, on both faces if wanted."""
    p = np.array(poly, float); p = p if area(p) > 0 else p[::-1]; t = np.array(ears(p)); n = len(p)
    v, m, i = np.c_[p, np.full(n, z)], np.tile([0., 0, 1], (n, 1)), t
    if both: v, m, i = np.r_[v, np.c_[p, np.full(n, -z)]], np.r_[m, -m], np.r_[t, t[:, ::-1] + n]
    return v, m, i
def bar(x0, y0, x1, y1, w):
    a, b = np.array([x0, y0]), np.array([x1, y1]); d = (b - a) / np.linalg.norm(b - a); s = np.array([-d[1], d[0]]) * w / 2
    return [a - s, b - s, b + s, a + s]
def both_faces(m): return merged([m, placed(m, scale=(1, 1, -1))])      # mirrored through the weapon, so x stays where it is
def smooth(pts, n):
    """A closed soft outline through points."""
    p = np.array(pts, float); k = len(p); out = []
    for t in np.linspace(0, k, n, endpoint=False):
        i = int(t); u = t - i; a, b, c, d = (p[(i + j) % k] for j in (-1, 0, 1, 2))
        out.append(.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u ** 2 + (3 * b - a - 3 * c + d) * u ** 3))
    return np.array(out)
def mirror(half_):
    """Right half of an outline, bottom to top -> all of it."""
    h = np.array(half_, float); l = h[::-1] * [-1, 1]
    return np.r_[h, l[(l[:, 0] < -1e-6)]]
def arc(cx, cy, r, a0, a1, n): a = np.radians(np.linspace(a0, a1, n)); return np.c_[cx + np.cos(a) * r, cy + np.sin(a) * r]
def wrap(r, y0, y1, turns, sides=6, fat=.018, top=None):
    """Cord wound around a grip: fat even waves."""
    n = turns * 2 + 1; ys = np.linspace(y0, y1, n); rr = np.linspace(r, r if top is None else top, n) + np.where(np.arange(n) % 2, fat, 0)
    return lathe([(0, y0)] + list(zip(rr, ys)) + [(0, y1)], sides, 70)
def knob(r, y, sides=10, tall=1.0, rows=5):
    a = np.linspace(-90, 90, rows); return lathe([(np.cos(np.radians(k)) * r if abs(k) < 89 else 0, y + np.sin(np.radians(k)) * r * tall) for k in a], sides, 80)
def band(r, y, h, sides=8, fat=.02): return lathe([(r * .9, y - h / 2), (r + fat, y - h * .1), (r * .9, y + h / 2)], sides, 95)
def hoop(R, r, sides=16, thick=5, axis_y=False):
    """A light ring in the x/y plane (or lying flat)."""
    v, tri = [], []
    for a in np.arange(sides) * 2 * np.pi / sides:
        for b in np.arange(thick) * 2 * np.pi / thick: v.append((np.cos(a) * (R + r * np.cos(b)), np.sin(a) * (R + r * np.cos(b)), r * np.sin(b)))
    for a in range(sides):
        for b in range(thick):
            p, q, s, t = a * thick + b, ((a + 1) % sides) * thick + b, ((a + 1) % sides) * thick + (b + 1) % thick, a * thick + (b + 1) % thick; tri += [(p, q, s), (p, s, t)]
    m = soften(np.array(v), np.array(tri), 80); return placed(m, turn=(90, 0, 0)) if axis_y else m
def button(r, half=.022, n=10): return plate(outline("circle", r, steps=n), half, r * .22, half * .3, back=False)
def holes(r, z, s=.16, d=.30):
    return merged([decal([(x * r * d + np.cos(a) * r * s, y * r * d + np.sin(a) * r * s) for a in np.arange(5) * 2 * np.pi / 5], z, False) for x in (-1, 1) for y in (-1, 1)])
def fade(k, stops):
    """Colours along an axis: fade(1, [(y, "rrggbb"), ...])"""
    y = [s[0] for s in stops]; c = np.array([rgb(s[1]) for s in stops])
    return lambda v: np.stack([np.interp(v[:, k], y, c[:, j]) for j in range(3)], -1)
def edged(face, rim, half):
    """Bright along the rim of a plate, by how thin it is there."""
    a, b = rgb(face), rgb(rim)
    return lambda v: a + (b - a) * np.clip(1 - np.abs(v[:, 2]) / half, 0, 1)[:, None] ** .5
