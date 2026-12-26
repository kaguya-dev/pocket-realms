"""Light building blocks for the accessories and the pets: ribbons, wires, buttons and beads that lie on the doll."""
from piece import *
from shapes import _len

def sculpt(f, low, high, h, most):
    """mesh(), thinned to a number of triangles instead of a share."""
    v, n, i = mesh(f, low, high, h)
    if len(i) > most: v, i = thin(v, i, most); n = slope(f, v, h * .3)
    return v, n, i

def around_(c, r, f, h, most):
    c, r = np.array(c, float), np.broadcast_to(np.array(r, float), (3,)); return sculpt(f, c - r, c + r, h, most)

def solid(v, tri, crease=60.0):
    """A closed soup with its faces turned outward."""
    v, tri = np.asarray(v, float), np.asarray(tri)
    a, b, c = v[tri[:, 0]], v[tri[:, 1]], v[tri[:, 2]]
    tri = tri[_len(np.cross(b - a, c - a)) > 1e-9]; a, b, c = v[tri[:, 0]], v[tri[:, 1]], v[tri[:, 2]]; m = v.mean(0)
    if ((a - m) * np.cross(b - m, c - m)).sum() < 0: tri = tri[:, ::-1]
    return soften(v, tri, crease)

def sheet(P, cu=True, cv=True, crease=60.0, caps=False):
    """A grid of points (across, along, 3) as a closed skin."""
    P = np.asarray(P, float); a, b = P.shape[:2]; at = lambda i, j: (i % a) * b + (j % b); tri = []
    for i in range(a if cu else a - 1):
        for j in range(b if cv else b - 1): tri += [(at(i, j), at(i + 1, j), at(i + 1, j + 1)), (at(i, j), at(i + 1, j + 1), at(i, j + 1))]
    if caps:                                                     # closes the two ends of an open sweep with a flat fan
        for j in range(1, b - 1): tri += [(at(0, 0), at(0, j), at(0, j + 1)), (at(a - 1, 0), at(a - 1, j + 1), at(a - 1, j))]
    return solid(P.reshape(-1, 3), tri, crease)

def sweep(pts, up, prof, closed=False, crease=50.0, scale=None):
    """A cross-section (side, up) carried along points. up: one direction, or one per point."""
    p = np.asarray(pts, float); up = np.broadcast_to(np.asarray(up, float), p.shape); prof = np.asarray(prof, float); k = np.ones(len(p)) if scale is None else np.interp(np.linspace(0, 1, len(p)), np.linspace(0, 1, len(scale)), scale)
    d = np.roll(p, -1, 0) - np.roll(p, 1, 0) if closed else np.gradient(p, axis=0)
    d /= _len(d)[:, None]; s = np.cross(up, d); s /= np.maximum(_len(s), 1e-9)[:, None]; t = np.cross(d, s)
    return sheet(p[:, None] + (s[:, None] * prof[None, :, :1] + t[:, None] * prof[None, :, 1:]) * k[:, None, None], closed, True, crease, not closed)

def wire(r, sides=5): a = np.arange(sides) * 2 * np.pi / sides + .3; return np.c_[np.cos(a) * r, np.sin(a) * r]
def band(w, t): return np.array([(w, -t * .6), (w, t * .35), (w * .7, t), (-w * .7, t), (-w, t * .35), (-w, -t * .6)])          # a ribbon with soft edges
def tape(w, t): return np.array([(w, -t), (w * .82, t), (-w * .82, t), (-w, -t)])

def onto(f, pts, off=0.0):
    """Points pulled onto a shape, and the way the shape faces there."""
    p = np.array(pts, float)
    for _ in range(14): p = p - f(p)[:, None] * slope(f, p, 6e-3)
    n = slope(f, p, 2e-2); return p + n * off, n
def front(x, y, off=0.0):
    """The spot of the face at x, y."""
    a, b = 0.0, 1.0
    for _ in range(24): m = (a + b) / 2; a, b = (m, b) if HEAD(np.array([[x, y, m]]))[0] < 0 else (a, m)
    p = np.array([[x, y, a]]); return p[0] + slope(HEAD, p, 1e-2)[0] * off
def reach(yaw, pitch, off=0.0, mid=(0, 1.66, 0)):
    yaw, pitch = np.radians(yaw), np.radians(pitch); d = np.array([np.sin(yaw) * np.cos(pitch), np.sin(pitch), np.cos(yaw) * np.cos(pitch)]); a, b = 0.0, 1.2
    for _ in range(24): m = (a + b) / 2; a, b = (m, b) if HEAD((np.array(mid) + d * m)[None])[0] < 0 else (a, m)
    return np.array(mid) + d * (a + off)
def facing_of(p): return slope(HEAD, np.array([p]), 1e-2)[0]

def oval(rx, ry, steps=18, power=2.0):
    t = np.linspace(0, 2 * np.pi, steps, endpoint=False); q = lambda x: np.sign(x) * np.abs(x) ** (2 / power); return np.c_[q(np.cos(t)) * rx, q(np.sin(t)) * ry]
def egg(c, r, sides=8, rings=5, turn=(0, 0, 0)):
    a = np.linspace(-np.pi / 2, np.pi / 2, rings); return placed(lathe([(max(np.cos(q), 0) if 0 < k < rings - 1 else 0, np.sin(q)) for k, q in enumerate(a)], sides, 180), c, turn, r)
def dome(c, r, normal=(0, 0, 1), sides=10, rings=3, roll=0.0):
    """Half an egg that lies on something. r = (x, y, height)."""
    r = np.broadcast_to(np.array(r, float), (3,)); a = np.linspace(0, np.pi / 2, rings + 1)
    return facing(placed(lathe([(np.cos(q) if k < rings else 0, np.sin(q)) for k, q in enumerate(a)], sides, 180), turn=(90, 0, 0)), c, normal, roll, r)
def disc(c, r, thick, normal, sides=12, turned_=0.0, hollow=0.0):
    """A flat round thing with a soft edge (a counter, a button blank)."""
    p = [(r, 0), (r, thick * .6), (r * .86, thick)] + ([(r * .62, thick), (r * .56, thick * (1 - hollow))] if hollow else []) + [(0, thick * (1 - hollow))]
    return facing(placed(lathe(p, sides, 50), turn=(90, 0, 0)), c, normal, turned_)
def stroke(a, b, w, h):
    """A thread seen from the front: a little roof from a to b, in x and y."""
    a, b = np.array(a, float), np.array(b, float); d = (b - a) / np.linalg.norm(b - a); s = np.array([-d[1], d[0]]) * w; v = [(*(a + s), 0), (*(a - s), 0), (*(b - s), 0), (*(b + s), 0), (*(a + d * w), h), (*(b - d * w), h)]
    return solid(v, [(0, 4, 5), (0, 5, 3), (1, 2, 5), (1, 5, 4), (0, 1, 4), (3, 5, 2)], 30)
def button(m, c, r, normal, color, mat="plastic", bone="", thread="F4E6C8", sides=12, roll=0.0):
    """A sewn-on button: a rim, a hollow and a cross of thread."""
    c, normal = np.array(c, float), np.array(normal, float) / np.linalg.norm(normal)
    m.add(disc(c, r, r * .42, normal, sides, roll, .35), mat, color, bone)
    for a in (45, 135): m.add(facing(stroke((-r * .38, 0), (r * .38, 0), r * .09, r * .12), c + normal * r * .27, normal, a + roll), "felt", thread, bone)

def crisp(mesh_, paint):
    """Every triangle in one clean colour. paint(middles) -> colours. Costs points, not triangles. Returns the mesh and its tint."""
    v, n, i = (np.asarray(x) for x in mesh_); c = np.asarray(paint(v[i].mean(1)), float); keys = np.c_[i.ravel(), np.repeat(np.round(c * 255).astype(int), 3, 0)]
    keys, back = np.unique(keys, axis=0, return_inverse=True); cols = keys[:, 1:] / 255
    return (v[keys[:, 0]], n[keys[:, 0]], back.reshape(-1, 3)), (lambda _: cols)
def striped(mesh_, sides, which, *colors):
    """Clean stripes across a sheet or sweep: which(number of the ring) -> number of the colour."""
    k = np.arange(len(mesh_[2])) // (2 * sides); c = pick(which(k), *colors); return crisp(mesh_, lambda _: c)
def pick(which, *colors): return np.array([rgb(c) for c in colors])[np.asarray(which).astype(int) % len(colors)]
def grade(color, low, high, a=.8, b=1.06, axis=1): return lambda v: np.outer(np.interp(v[:, axis], [low, high], [a, b]), rgb(color))

# --- What accessories lie on: the doll's own tunic and shoulders, from plush.py ---
_prof = [(0, .37), (.33, .37), (.405, .41), (.40, .50), (.345, .66), (.325, .73), (.35, .84), (.335, .96), (.26, 1.08), (.14, 1.16), (0, 1.17)]
TUNIC = lambda p: turned(_prof, round=.02)(p * [1, 1, 1.08]) * .95
BODY = join(TUNIC, twin(pill((.20, 1.075, 0), (.44, 1.10, -.01), .125, .118)), k=.05)
KEY = np.array([0, .93, -.60])                                    # on the axis of the doll's key, a little further out so it clears long hair; it turns around z
