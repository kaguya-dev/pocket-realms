"""A small sculpting kit: smooth shapes as distance functions, turned into clean toy meshes.

A shape is a function from points (N, 3) to distances. mesh() walks its surface; lathe(), tube()
and slab() build meshes directly where that is crisper."""
import numpy as np

# --- Shapes --------------------------------------------------------------------------------

def _len(p):
    return np.sqrt((p * p).sum(-1))


def ball(c, r):
    """r: one radius, or three for an egg."""
    c, r = np.array(c, float), np.broadcast_to(np.array(r, float), (3,))
    def f(p):
        q = p - c
        k0, k1 = _len(q / r), _len(q / (r * r))
        return k0 * (k0 - 1.0) / np.maximum(k1, 1e-9)
    return f


def box(c, half, round=0.0):
    c, half = np.array(c, float), np.array(half, float) - round
    def f(p):
        q = np.abs(p - c) - half
        return _len(np.maximum(q, 0)) + np.minimum(q.max(-1), 0) - round
    return f


def pill(a, b, ra, rb=None):
    """A capsule that may get thinner toward b."""
    a, b, rb = np.array(a, float), np.array(b, float), ra if rb is None else rb
    ab = b - a
    def f(p):
        t = np.clip(((p - a) @ ab) / max(ab @ ab, 1e-12), 0, 1)
        return _len(p - a - t[:, None] * ab) - (ra + (rb - ra) * t)
    return f


def lock(points, radii, k=0.03, steps=14, flat=None):
    """A strand of hair: a soft tube along a curve. flat = (axis, factor) squashes it."""
    pts, rad = curve(points, steps), np.interp(np.linspace(0, 1, steps), np.linspace(0, 1, len(radii)), radii)
    def f(p):
        q, pp = pts, p
        if flat:
            axis = np.array(flat[0], float); axis /= np.linalg.norm(axis)
            s = 1.0 / flat[1] - 1.0
            pp, q = p + (p @ axis)[:, None] * axis * s, pts + (pts @ axis)[:, None] * axis * s
        d = np.full(len(p), 1e9)
        for i in range(len(q) - 1):
            d = np.minimum(d, pill(q[i], q[i + 1], rad[i], rad[i + 1])(pp))
        return d * (flat[1] if flat else 1.0)
    return f


def ring(c, R, r, axis=(0, 1, 0)):
    c, axis = np.array(c, float), np.array(axis, float) / np.linalg.norm(axis)
    def f(p):
        q = p - c
        h = q @ axis
        flat = _len(q - h[:, None] * axis)
        return np.hypot(flat - R, h) - r
    return f


def can(c, r, half, round=0.0, axis=(0, 1, 0)):
    c, axis = np.array(c, float), np.array(axis, float) / np.linalg.norm(axis)
    def f(p):
        q = p - c
        h = q @ axis
        d = np.stack([_len(q - h[:, None] * axis) - r + round, np.abs(h) - half + round], -1)
        return _len(np.maximum(d, 0)) + np.minimum(d.max(-1), 0) - round
    return f


def turned(profile, c=(0, 0, 0), round=0.0):
    """Solid of revolution around y: profile is a closed polygon of (radius, height)."""
    poly, c = np.array(profile, float), np.array(c, float)
    def f(p):
        q = p - c
        return polygon(poly, np.stack([np.hypot(q[:, 0], q[:, 2]), q[:, 1]], -1)) - round
    return f


def polygon(poly, p):
    """Signed distance to a 2D polygon."""
    d = np.full(len(p), 1e18)
    inside = np.zeros(len(p), bool)
    for a, b in zip(poly, np.roll(poly, -1, 0)):
        e, w = b - a, p - a
        t = np.clip((w @ e) / max(e @ e, 1e-12), 0, 1)
        d = np.minimum(d, ((w - t[:, None] * e) ** 2).sum(-1))
        cross = (a[1] > p[:, 1]) != (b[1] > p[:, 1])
        with np.errstate(divide="ignore", invalid="ignore"):
            inside ^= cross & (p[:, 0] < (b[0] - a[0]) * (p[:, 1] - a[1]) / (b[1] - a[1]) + a[0])
    return np.where(inside, -1, 1) * np.sqrt(d)


def cut_out(poly, half, round=0.0, axes=(0, 1, 2)):
    """An outline pushed along axes[2]: cookie shapes."""
    poly = np.array(poly, float)
    def f(p):
        d = np.stack([polygon(poly, p[:, axes[:2]]) + round, np.abs(p[:, axes[2]]) - half + round], -1)
        return _len(np.maximum(d, 0)) + np.minimum(d.max(-1), 0) - round
    return f


# --- Combining -----------------------------------------------------------------------------

def join(*shapes, k=0.0):
    def f(p):
        d = shapes[0](p)
        for s in shapes[1:]:
            e = s(p)
            d = np.minimum(d, e) - (np.maximum(k - np.abs(d - e), 0) ** 2 / (4 * k) if k else 0)
        return d
    return f


def carve(a, *cuts, k=0.0):
    def f(p):
        d = a(p)
        for s in cuts:
            e = -s(p)
            d = np.maximum(d, e) + (np.maximum(k - np.abs(d - e), 0) ** 2 / (4 * k) if k else 0)
        return d
    return f


def both(a, *more, k=0.0):
    return carve(a, *[(lambda p, s=s: -s(p)) for s in more], k=k)


def grow(a, by):
    return lambda p: a(p) - by


def shell(a, thick):
    """A skin of this thickness, outside the shape."""
    return lambda p: np.maximum(a(p) - thick, -a(p))


def below(y, n=(0, 1, 0)):
    """Everything under a plane through (0, y, 0)."""
    n = np.array(n, float) / np.linalg.norm(n)
    return lambda p: (p - np.array([0, y, 0])) @ n


def half(c, n):
    c, n = np.array(c, float), np.array(n, float) / np.linalg.norm(n)
    return lambda p: (p - c) @ n


def twin(a):
    """Mirrored left and right."""
    return lambda p: a(np.concatenate([np.abs(p[:, :1]), p[:, 1:]], 1))


def move(a, by=(0, 0, 0), turn=(0, 0, 0), scale=1.0):
    """Turned in degrees around x, y, z (in that order), then moved."""
    m, by = euler(turn), np.array(by, float)
    return lambda p: a(((p - by) @ m) / scale) * scale


def bumpy(a, by):
    """by(points) -> how far to push the surface out."""
    return lambda p: a(p) - by(p)


def euler(deg):
    x, y, z = np.radians(deg)
    rx = np.array([[1, 0, 0], [0, np.cos(x), -np.sin(x)], [0, np.sin(x), np.cos(x)]])
    ry = np.array([[np.cos(y), 0, np.sin(y)], [0, 1, 0], [-np.sin(y), 0, np.cos(y)]])
    rz = np.array([[np.cos(z), -np.sin(z), 0], [np.sin(z), np.cos(z), 0], [0, 0, 1]])
    return rz @ ry @ rx


def curve(points, steps):
    """A smooth line through points."""
    p = np.array(points, float)
    if len(p) == 2:
        return p[0] + np.linspace(0, 1, steps)[:, None] * (p[1] - p[0])
    ext = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    out = []
    for t in np.linspace(0, len(p) - 1, steps):
        i = min(int(t), len(p) - 2); u = t - i
        a, b, c, d = ext[i:i + 4]
        out.append(0.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u ** 2 + (3 * b - a - 3 * c + d) * u ** 3))
    return np.array(out)


# --- Meshes ----------------------------------------------------------------------------------

def slope(f, p, e=2e-3):
    g = np.stack([f(p + d) - f(p - d) for d in np.eye(3) * e], -1)
    return g / np.maximum(_len(g), 1e-9)[:, None]


def mesh(f, low, high, h=0.04, keep=1.0):
    """Surface nets, pulled tight onto the shape. Returns (v, n, i). keep < 1 thins it out."""
    low, high = np.array(low, float) - 1.5 * h, np.array(high, float) + 1.5 * h
    dims = np.ceil((high - low) / h).astype(int) + 1
    axes = [low[a] + np.arange(dims[a]) * h for a in range(3)]
    grid = np.stack(np.meshgrid(*axes, indexing="ij"), -1).reshape(-1, 3)
    d = np.concatenate([f(part) for part in np.array_split(grid, max(1, len(grid) // 60000))]).reshape(dims)
    inside = d < 0
    corner = [inside[i:dims[0] - 1 + i, j:dims[1] - 1 + j, k:dims[2] - 1 + k] for i in (0, 1) for j in (0, 1) for k in (0, 1)]
    count = sum(c.astype(int) for c in corner)
    cells = np.argwhere((count > 0) & (count < 8))
    index = np.full(np.array(dims) - 1, -1)
    index[tuple(cells.T)] = np.arange(len(cells))
    total, hits = np.zeros((len(cells), 3)), np.zeros(len(cells))
    offs = np.array([(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1)])
    for a in range(8):
        for b in range(a + 1, 8):
            if np.abs(offs[a] - offs[b]).sum() != 1:
                continue
            da, db = d[tuple((cells + offs[a]).T)], d[tuple((cells + offs[b]).T)]
            cross = (da < 0) != (db < 0)
            t = np.where(cross, da / np.where(cross, da - db, 1), 0)[:, None]
            total += np.where(cross[:, None], offs[a] + t * (offs[b] - offs[a]), 0)
            hits += cross
    v = low + (cells + total / hits[:, None]) * h
    quads = []
    for axis in range(3):
        u, w = (axis + 1) % 3, (axis + 2) % 3
        a = np.moveaxis(inside, axis, 0)
        change = np.argwhere(np.moveaxis(a[:-1] != a[1:], 0, axis))
        change = change[(change[:, u] > 0) & (change[:, w] > 0) & (change[:, u] < dims[u] - 1) & (change[:, w] < dims[w] - 1)]
        eu, ew = np.eye(3, dtype=int)[u], np.eye(3, dtype=int)[w]
        q = np.stack([index[tuple((change - s).T)] for s in (eu + ew, ew, 0 * eu, eu)], 1)
        out = inside[tuple(change.T)]
        quads.append(np.where(out[:, None], q, q[:, ::-1]))
    q = np.concatenate(quads)
    for _ in range(3):
        v = v - np.clip(f(v), -h, h)[:, None] * slope(f, v)
    # Spread the points evenly, so light falls smoothly over the surface.
    pairs = np.concatenate([q[:, [0, 1]], q[:, [1, 2]], q[:, [2, 3]], q[:, [3, 0]]])
    for _ in range(3):
        middle, count = np.zeros_like(v), np.zeros(len(v))
        np.add.at(middle, pairs[:, 0], v[pairs[:, 1]]); np.add.at(count, pairs[:, 0], 1)
        np.add.at(middle, pairs[:, 1], v[pairs[:, 0]]); np.add.at(count, pairs[:, 1], 1)
        step = middle / count[:, None] - v
        normal = slope(f, v)
        v = v + 0.5 * (step - (step * normal).sum(-1)[:, None] * normal)       # along the surface only
        v = v - np.clip(f(v), -h, h)[:, None] * slope(f, v)
    # Split every quad along its shorter side.
    short = _len(v[q[:, 0]] - v[q[:, 2]]) < _len(v[q[:, 1]] - v[q[:, 3]])
    tri = np.concatenate([np.where(short[:, None], q[:, [0, 1, 2]], q[:, [0, 1, 3]]), np.where(short[:, None], q[:, [0, 2, 3]], q[:, [1, 2, 3]])])
    if keep < 1.0:
        v, tri = thin(v, tri, int(len(tri) * keep))
    return v, slope(f, v, h * 0.3), tri          # a wide look at the slope hides the shape's own facets


def thin(v, tri, goal):
    """Quadric edge collapse: flat areas lose triangles, curves keep them."""
    import heapq
    v = v.copy()
    fn = np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]])
    area = np.maximum(_len(fn), 1e-12); fn = fn / area[:, None]
    planes = np.concatenate([fn, -(fn * v[tri[:, 0]]).sum(-1)[:, None]], 1)
    Q = np.zeros((len(v), 4, 4))
    K = planes[:, :, None] * planes[:, None, :] * area[:, None, None]
    for c in range(3):
        np.add.at(Q, tri[:, c], K)
    faces = [list(t) for t in tri.tolist()]
    alive = [True] * len(faces)
    around = [set() for _ in v]
    for i, t in enumerate(faces):
        for c in t: around[c].add(i)
    stamp = [0] * len(v)
    size = np.median(_len(v[tri[:, 0]] - v[tri[:, 1]]))
    def cost(a, b):
        m = Q[a] + Q[b]
        best = None
        for p in (v[a], v[b], (v[a] + v[b]) / 2):
            h = np.append(p, 1.0); e = h @ m @ h
            if best is None or e < best[0]: best = (e, p)
        edge = v[a] - v[b]
        return best[0] + 1e-4 * size * (edge @ edge) , best[1]
    heap = []
    edges = {(min(a, b), max(a, b)) for t in faces for a, b in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0]))}
    for a, b in edges:
        e, p = cost(a, b); heap.append((e, a, b, 0, 0, tuple(p)))
    heapq.heapify(heap)
    left = len(faces)
    while left > goal and heap:
        e, a, b, sa, sb, p = heapq.heappop(heap)
        if stamp[a] != sa or stamp[b] != sb or stamp[a] < 0 or stamp[b] < 0: continue
        na = {c for t in around[a] for c in faces[t]} - {a, b}
        nb = {c for t in around[b] for c in faces[t]} - {a, b}
        shared = around[a] & around[b]
        if len(na & nb) != 2 or len(shared) != 2: continue
        p = np.array(p); flip = False
        for s in (around[a] | around[b]) - shared:
            t = faces[s]; old = v[t]
            new = np.array([p if c in (a, b) else v[c] for c in t])
            n0, n1 = np.cross(old[1] - old[0], old[2] - old[0]), np.cross(new[1] - new[0], new[2] - new[0])
            if n0 @ n1 < 0.35 * np.linalg.norm(n0) * np.linalg.norm(n1) + 1e-14: flip = True; break
        if flip: continue
        v[a] = p; Q[a] += Q[b]
        for s in shared:
            alive[s] = False; left -= 1
            for c in faces[s]: around[c].discard(s)
        for s in list(around[b]):
            faces[s] = [a if c == b else c for c in faces[s]]; around[a].add(s)
        around[b] = set(); stamp[b] = -1; stamp[a] += 1
        for c in {c for t in around[a] for c in faces[t]} - {a}:
            e, q = cost(a, c); heapq.heappush(heap, (e, a, c, stamp[a], stamp[c], tuple(q)))
    tri = np.array([t for t, ok in zip(faces, alive) if ok])
    used, back = np.unique(tri, return_inverse=True)
    return v[used], back.reshape(-1, 3)


def soften(v, tri, crease=40.0):
    """Normals for a raw triangle soup: smooth, except across edges sharper than crease degrees."""
    fn = np.cross(v[tri[:, 1]] - v[tri[:, 0]], v[tri[:, 2]] - v[tri[:, 0]])
    unit = fn / np.maximum(_len(fn), 1e-12)[:, None]
    spots = {}
    keys = [tuple(k) for k in np.round(v, 5).tolist()]
    for t, face in enumerate(tri):
        for c in face: spots.setdefault(keys[c], []).append(t)
    limit = np.cos(np.radians(crease))
    out_v, out_n, out_i, seen = [], [], [], {}
    for t, face in enumerate(tri):
        ids = []
        for c in face:
            near = np.array(spots[keys[c]])
            n = fn[near[(unit[near] @ unit[t]) >= limit]].sum(0)
            n = n / max(np.linalg.norm(n), 1e-12)
            key = (keys[c], tuple(np.round(n, 3)))
            if key not in seen:
                seen[key] = len(out_v); out_v.append(v[c]); out_n.append(n)
            ids.append(seen[key])
        out_i.append(ids)
    return np.array(out_v), np.array(out_n), np.array(out_i)


def lathe(profile, sides=24, crease=40.0, squash=(1, 1)):
    """profile: (radius, height) from bottom to top, walking up the outside."""
    v, tri = [], []
    n = len(profile)
    for r, y in profile:
        for s in range(sides):
            a = 2 * np.pi * s / sides
            v.append((np.sin(a) * r * squash[0], y, np.cos(a) * r * squash[1]))
    for i in range(n - 1):
        for s in range(sides):
            a, b = i * sides + s, i * sides + (s + 1) % sides
            c, d = a + sides, b + sides
            if profile[i][0] > 1e-6: tri.append((a, b, c))
            if profile[i + 1][0] > 1e-6: tri.append((b, d, c))
    return soften(np.array(v, float), np.array(tri), crease)


def tube(points, radii, sides=8, steps=None, flat=1.0, up=(0, 1, 0), crease=50.0):
    """A closed tube along a curve; flat < 1 makes a ribbon that lies across up."""
    pts = curve(points, steps) if steps else np.array(points, float)
    rad = np.interp(np.linspace(0, 1, len(pts)), np.linspace(0, 1, len(radii)), radii)
    v, tri = [], []
    side = None
    for i, p in enumerate(pts):
        along = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]
        along = along / np.linalg.norm(along)
        s = np.cross(np.array(up, float), along) if side is None else side - (side @ along) * along
        if np.linalg.norm(s) < 1e-4: s = np.cross((1, 0, 0.01), along)
        side = s / np.linalg.norm(s); top = np.cross(along, side)
        for k in range(sides):
            a = 2 * np.pi * k / sides
            v.append(p + rad[i] * (np.cos(a) * side + np.sin(a) * top * flat))
    for i in range(len(pts) - 1):
        for k in range(sides):
            a, b = i * sides + k, i * sides + (k + 1) % sides
            tri += [(a, b, a + sides), (b, b + sides, a + sides)]
    v += [pts[0], pts[-1]]
    for k in range(sides):
        tri += [(len(v) - 2, (k + 1) % sides, k), (len(v) - 1, (len(pts) - 1) * sides + k, (len(pts) - 1) * sides + (k + 1) % sides)]
    return soften(np.array(v), np.array(tri), crease)


def slab(poly, half, bevel=0.0, dome=0.0):
    """An outline (visible from its own centre) with thickness along z and soft edges."""
    poly = np.array(poly, float)
    far = np.maximum(_len(poly), 1e-6)[:, None]
    inner = poly * np.maximum(1 - bevel / far, 0.2)
    rings = [(inner, half), (poly, half - bevel), (poly, -half + bevel), (inner, -half)]
    n = len(poly)
    v = [(x, y, z) for ring_, z in rings for x, y in ring_] + [(0, 0, half + dome), (0, 0, -half - dome)]
    tri = []
    for i in range(3):
        for k in range(n):
            a, b = i * n + k, i * n + (k + 1) % n
            tri += [(a, a + n, b), (b, a + n, b + n)]
    for k in range(n):
        tri += [(4 * n, k, (k + 1) % n), (4 * n + 1, 3 * n + (k + 1) % n, 3 * n + k)]
    v, tri = np.array(v), np.array(tri)
    area = (poly[:, 0] * np.roll(poly[:, 1], -1) - np.roll(poly[:, 0], -1) * poly[:, 1]).sum()
    return soften(v, tri if area > 0 else tri[:, ::-1], 35.0)


def placed(m, by=(0, 0, 0), turn=(0, 0, 0), scale=1.0):
    """A finished mesh, turned in degrees, scaled and moved. scale may be per axis."""
    v, n, i = m
    s = np.broadcast_to(np.array(scale, float), (3,))
    r = euler(turn)
    n = n / s
    n = n / np.maximum(_len(n), 1e-9)[:, None]
    return (v * s) @ r.T + np.array(by, float), n @ r.T, (i if np.prod(s) > 0 else i[:, ::-1])


def flipped(m):
    """Mirrored to the other side of the body."""
    v, n, i = m
    s = np.array([-1.0, 1, 1])
    return v * s, n * s, i[:, ::-1]


def facing(m, by, normal, roll=0.0, scale=1.0):
    """Puts a slab (made facing +z) onto a surface looking along normal."""
    z = np.array(normal, float) / np.linalg.norm(normal)
    x = np.cross((0, 1, 0), z)
    x = x / np.linalg.norm(x) if np.linalg.norm(x) > 1e-4 else np.array([1.0, 0, 0])
    y = np.cross(z, x)
    c, s = np.cos(np.radians(roll)), np.sin(np.radians(roll))
    r = np.stack([c * x + s * y, -s * x + c * y, z], 1)
    v, n, i = m
    k = np.broadcast_to(np.array(scale, float), (3,))
    n = n / k; n = n / np.maximum(_len(n), 1e-9)[:, None]
    return (v * k) @ r.T + np.array(by, float), n @ r.T, i


def outline(kind, r=1.0, n=5, inner=0.5, steps=None):
    """Common cookie outlines, centred, in x/y."""
    a = lambda k, m: 2 * np.pi * k / m + np.pi / 2
    if kind == "star":
        return np.array([(np.cos(a(k, 2 * n)) * (r if k % 2 == 0 else r * inner), np.sin(a(k, 2 * n)) * (r if k % 2 == 0 else r * inner)) for k in range(2 * n)])
    if kind == "heart":
        t = np.linspace(0, 2 * np.pi, steps or 28, endpoint=False)
        return np.stack([-16 * np.sin(t) ** 3, 13 * np.cos(t) - 5 * np.cos(2 * t) - 2 * np.cos(3 * t) - np.cos(4 * t) + 1.5], -1) / 16.0 * r
    if kind == "gear":
        out = []
        for k in range(n):
            for d, q in ((-0.36, inner), (-0.22, 1), (0.22, 1), (0.36, inner)):
                w = 2 * np.pi * (k + d) / n + np.pi / 2
                out.append((np.cos(w) * r * q, np.sin(w) * r * q))
        return np.array(out)
    m = steps or 20
    return np.array([(np.cos(a(k, m)) * r, np.sin(a(k, m)) * r) for k in range(m)])
