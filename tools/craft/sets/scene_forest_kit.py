"""Light building ways for the forest's scenery: meshes made row by row, so every triangle is chosen by hand."""
from itertools import combinations
from piece import *
from shapes import _len
RED, CREAM, GOLD, TEAL, PINK, BLUE, STONE, WOOD, DWOOD, STICK = "D9573F", "FFF0D2", "FFC53D", "2BB8AE", "FF7EB0", "5A9BF0", "B9A4C4", "D9964F", "9A5C38", "EBC48C"
TAU = 2 * np.pi

def loop(r, y, n, wave=None, squash=(1, 1), turn=0.0):
    """One row of points round the y axis; wave(angle) -> (radius factor, lift). r = 0 gives a single point."""
    if r < 1e-6: return np.array([[0, y, 0.0]])
    a = np.arange(n) * TAU / n + turn; f, up = wave(a - turn) if wave else (1, 0)
    return np.c_[np.sin(a) * r * f * squash[0], np.full(n, float(y)) + up, np.cos(a) * r * f * squash[1]]
def skin(rows, crease=75.0):
    """Joins rows from bottom to top, walking up the outside. Rows may have different numbers of points."""
    v, tri, at = np.concatenate(rows), [], np.r_[0, np.cumsum([len(r) for r in rows])]
    for k in range(len(rows) - 1):
        n, u, i, j = len(rows[k]), len(rows[k + 1]), 0, 0; L = lambda q: at[k] + q % n; U = lambda q: at[k + 1] + q % u
        while i < (n if n > 1 else 0) or j < (u if u > 1 else 0):
            low = u == 1 or (n > 1 and (i + 1) / n <= (j + 1) / u + 1e-9 and i < n)
            if low: tri.append((L(i), L(i + 1), U(j))); i += 1
            else: tri.append((L(i), U(j + 1), U(j))); j += 1
    t = np.array(tri); q = v[t]; return soften(v, t[_len(np.cross(q[:, 1] - q[:, 0], q[:, 2] - q[:, 0])) > 1e-7], crease)       # none without an area: they crash Blender
def rev(profile, n, crease=45.0, wave=None, squash=(1, 1), turn=0.0): return skin([loop(r, y, n, wave, squash, turn) for r, y in profile], crease)
def dyed(m, face):
    """Clean colour borders: face(middles) -> a colour per triangle. Gives (mesh, colours per point)."""
    v, n, i = m; c = np.round(face(v[i].mean(1)), 4); k = np.c_[i.ravel(), np.repeat(np.unique(c, axis=0, return_inverse=True)[1].ravel(), 3)]
    u, first, back = np.unique(k, axis=0, return_index=True, return_inverse=True)
    return (v[u[:, 0]], n[u[:, 0]], back.reshape(-1, 3)), np.repeat(c, 3, 0)[first]
def add(m, me, mat, color, shade=None, bone="", tint=None):
    """color: a hex, or colours per point from dyed(). shade(v) multiplies it."""
    base = rgb(color) if isinstance(color, str) else color
    return m.add(me, mat, "FFFFFF", bone, tint=tint or (lambda v: base * (shade(v)[:, None] if shade else np.ones((len(v), 1)))))
def grade(lo, hi, dark=.74, light=1.0): return lambda v: dark + (light - dark) * step(lo, hi, v[:, 1])
def fan(rim, middle, n=None):
    rim = np.asarray(rim, float); v = np.r_[rim, [middle]]; k = np.arange(len(rim)); tri = np.c_[np.full(len(rim), len(rim)), k, np.roll(k, -1)]
    return soften(v, tri, 80) if n is None else (v, np.tile(np.array(n, float), (len(v), 1)), tri)
def ribbon(path, normals, wide):
    """A flat strip on a surface: what embroidery and letters are made of."""
    p, n = np.asarray(path, float), np.broadcast_to(np.asarray(normals, float), (len(path), 3)); d = np.diff(p, axis=0); d /= _len(d)[:, None]
    along = np.r_[d[:1], d[:-1] + d[1:], d[-1:]]; along /= _len(along)[:, None]; s = np.cross(n, along); s /= _len(s)[:, None]
    wide = np.broadcast_to(wide, len(p)).astype(float).copy(); wide[1:-1] /= np.clip((along[1:-1] * d[1:]).sum(1), .5, 1)
    v = np.r_[p - s * wide[:, None] / 2, p + s * wide[:, None] / 2]; k = np.arange(len(p) - 1); q = len(p)
    return v, np.r_[n, n].astype(float), np.r_[np.c_[k, k + 1, k + q], np.c_[k + 1, k + 1 + q, k + q]]
def pull(f, p, lift=.012):
    p = np.array(p, float)
    for _ in range(6): p = p - f(p)[:, None] * slope(f, p)
    n = slope(f, p); return p + n * lift, n
def dashes(f, path, size, gap=.8, wide=.05, lift=.012):
    """Running stitches of two triangles each along a path pulled onto shape f."""
    p, n = pull(f, path, lift); d = np.r_[0, np.cumsum(_len(np.diff(p, axis=0)))]; c = max(int(round(d[-1] / (size * (1 + gap)))), 1); out = []
    at = lambda q, s: np.stack([np.interp(s, d, q[:, k]) for k in range(3)], -1)
    for k in range(c): s = (k + .5) * d[-1] / c + np.array([-size / 2, size / 2]); out.append(ribbon(at(p, s), at(n, s), wide))
    return merged(out)
def spot(f, c, r, n=8, lift=.015, dome=.0, poly=None):
    """A patch of felt lying on shape f round the point c."""
    (c,), (z,) = pull(f, [c], 0); x = np.cross((0, 1, 0), z); x = x / np.linalg.norm(x) if np.linalg.norm(x) > .05 else np.array([1.0, 0, 0]); y = np.cross(z, x)
    o = np.array([(np.cos(a), np.sin(a)) for a in np.arange(n) * TAU / n]) if poly is None else np.asarray(poly, float)
    rim, ns = pull(f, c + r * (o[:, :1] * x + o[:, 1:] * y), lift * .4); mid = c + z * (lift + dome); k = np.arange(len(o))
    return np.r_[rim, [mid]], np.r_[ns, [z]], np.c_[np.full(len(o), len(o)), k, np.roll(k, -1)]
def _balls():
    g = (1 + 5 ** .5) / 2; a = np.array([p for x in (-1, 1) for y in (-g, g) for p in ((0, x, y), (x, y, 0), (y, 0, x))], float); a /= _len(a[:1])[0]; near = a @ a.T > .4
    f = np.array([a[i] + a[j] + a[k] for i, j, k in combinations(range(12), 3) if near[i, j] and near[j, k] and near[i, k]]); f /= _len(f)[:, None]
    e = np.array([2 * a[i] + a[j] for i in range(12) for j in range(12) if i != j and near[i, j]]); e /= _len(e)[:, None]; out = {}
    for name, d, high in (("small", np.r_[a, f], 12), ("big", np.r_[a, f, e], 32)):
        t = np.array(list(combinations(range(len(d)), 3))); w = np.cross(d[t[:, 1]] - d[t[:, 0]], d[t[:, 2]] - d[t[:, 0]]); h = (w * d[t[:, 0]]).sum(1); s = np.where(h < 0, -1, 1); ok = ((w * s[:, None]) @ d.T).max(1) <= np.abs(h) + 1e-7; ok &= np.abs(h) > 1e-6
        out[name] = d, np.where((h < 0)[:, None], t[:, ::-1], t)[ok], np.arange(len(d)) < high
    return out
BALLS = _balls()
def round_off(me, d, much=.7): n = me[1] * (1 - much) + d * much; return me[0], n / _len(n)[:, None], me[2]
def pom(c, r, kind="small", bump=.15, squash=1.0, turn=(0, 0, 0), low=.72, inside=(), under=-.62):
    """A pom-pom without fur: a ball of puffs like a football. big: 32 puffs, 180 triangles; small: 12 puffs, 60. The points sit closer
    on top than below; what lies underneath or inside the other balls (centre, radius) is left out."""
    d, t, high = BALLS[kind]; d = d @ euler(turn).T; d = d + np.array([0, .22, 0]) * (1 - d[:, 1:2] ** 2); d /= _len(d)[:, None]; v = d * (r * np.where(high, 1.02, 1 - bump))[:, None] * (1, squash, 1) + c; mid = v[t].mean(1); keep = d[t].mean(1)[:, 1] > under
    for q, s in inside: keep &= (_len((v[t] - np.array(q)) / (1, squash, 1)) > s * .84).any(1)
    v, n, i = soften(v, t[keep], 150); e = (v - c) / (1, squash, 1); far = _len(e) / r; e = e / (1, squash, 1); e /= _len(e)[:, None]
    return round_off((v, n, i), e), low + (1 - low) * step(1 - bump, 1.0, far)
def pebbles(m, stones, color, line):
    """Stuffed stones: egg shapes with a flat foot and one row of stitches over the first."""
    for k, (c, r, n) in enumerate(stones):
        up = np.radians((-28, 2, 32, 62, 90) if n > 8 else (-25, 12, 50, 90)); me = skin([loop(np.cos(e) if e < 1.5 else 0, np.sin(e), n, turn=k) for e in up], 150); me = placed((me[0], me[0], me[2]), c, (0, 40 * k, 0), r)
        v = me[0].copy(); v[:, 1] = np.where(v[:, 1] < c[1] - r[1] * .3, -.03, v[:, 1]) if c[1] - r[1] < .02 else v[:, 1]; top = c[1] + r[1]; add(m, (v, me[1], me[2]), "felt", color, grade(-.1, top, .66))
    f = move(ball((0, 0, 0), stones[0][1]), stones[0][0], (0, 0, 0)); add(m, dashes(f, line, .10, .8, .035, .025), "felt", "FFF3DC")
def brick(size, c=(0, 0, 0), cut=.04, turn=(0, 0, 0)):
    """A block with cut edges, 44 triangles; cut = 0 gives a plain one of 12."""
    h = np.array(size, float) / 2
    if not cut:
        q = np.array([(x, y, z) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]) * h; f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
        return placed(soften(q, np.array([t for a, b, c_, d in f for t in ((a, b, c_), (a, c_, d))]), 30), c, turn)
    b = h - cut; P, tri = [], []
    for s in ((x, y, z) for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)):
        s = np.array(s, float); P += [s * (h[0], b[1], b[2]), s * (b[0], h[1], b[2]), s * (b[0], b[1], h[2])]
    P = np.array(P); idx = lambda x, y, z, k: 3 * (4 * (x > 0) + 2 * (y > 0) + (z > 0)) + k
    def poly(ids, out):
        a = P[ids]; w = np.cross(a[1] - a[0], a[2] - a[0]); ids = ids if w @ np.array(out, float) > 0 else ids[::-1]
        for k in range(1, len(ids) - 1): tri.append((ids[0], ids[k], ids[k + 1]))
    for x in (-1, 1): poly([idx(x, y, z, 0) for y, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))], (x, 0, 0)); poly([idx(y, x, z, 1) for y, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))], (0, x, 0)); poly([idx(y, z, x, 2) for y, z in ((-1, -1), (1, -1), (1, 1), (-1, 1))], (0, 0, x))
    for x in (-1, 1):
        for y in (-1, 1):
            poly([idx(x, y, -1, 0), idx(x, y, 1, 0), idx(x, y, 1, 1), idx(x, y, -1, 1)], (x, y, 0)); poly([idx(x, -1, y, 0), idx(x, 1, y, 0), idx(x, 1, y, 2), idx(x, -1, y, 2)], (x, 0, y)); poly([idx(-1, x, y, 1), idx(1, x, y, 1), idx(1, x, y, 2), idx(-1, x, y, 2)], (0, x, y))
            for z in (-1, 1): poly([idx(x, y, z, 0), idx(x, y, z, 1), idx(x, y, z, 2)], (x, y, z))
    return placed(soften(P, np.array(tri), 50), c, turn)
def plate(poly, half, bevel=.0):
    """A cookie shape along z: front, side and back. bevel cuts the front edge."""
    p = np.asarray(poly, float); n = len(p); far = np.maximum(_len(p - p.mean(0)), 1e-6)[:, None]; q = p - (p - p.mean(0)) / far * bevel; z = lambda a, h: np.c_[a, np.full(n, float(h))]
    rows = [z(p, -half), z(p, half - bevel)] + ([z(q, half)] if bevel else []); v = np.concatenate(rows + [[(*p.mean(0), -half)], [(*p.mean(0), half)]]); k, j = np.arange(n), np.roll(np.arange(n), -1); e = len(v)
    tri = [np.c_[k + r * n, j + r * n, j + r * n + n] for r in range(len(rows) - 1)] + [np.c_[k + r * n, j + r * n + n, k + r * n + n] for r in range(len(rows) - 1)] + [np.c_[np.full(n, e - 2), j, k], np.c_[np.full(n, e - 1), k + (len(rows) - 1) * n, j + (len(rows) - 1) * n]]
    return soften(v, np.concatenate(tri), 48)
def stick(a, b, r, sides=6, r2=None, crease=70):
    """A straight round bar with flat ends."""
    a, b = np.array(a, float), np.array(b, float); d = (b - a) / np.linalg.norm(b - a); L = np.linalg.norm(b - a); m = rev([(0, 0), (r, 0), (r if r2 is None else r2, L), (0, L)], sides, 50)
    x = np.cross((0, 0, 1), d) if abs(d[2]) < .9 else np.cross((1, 0, 0), d); x /= np.linalg.norm(x); z = np.cross(x, d); R = np.stack([x, d, z], 1)
    return m[0] @ R.T + a, m[1] @ R.T, m[2]
def popsicle(long, wide, half, n=4):
    """An ice-lolly stick lying along x, thick along z."""
    a = np.linspace(-np.pi / 2, np.pi / 2, n); e = np.c_[np.cos(a), np.sin(a)] * wide / 2; o = np.array([long / 2 - wide / 2, 0]); return plate(np.r_[e + o, -e - o], half)
def both_sides(m): v, n, i = m; return np.r_[v, v - n * .004], np.r_[n, -n], np.r_[i, i[:, ::-1] + len(v)]
def spool(m, r=.32, h=.6, thread=RED, sides=8, y=0.0):
    add(m, placed(merged([rev([(r, 0), (r, .09), (r * .62, .15)], sides), rev([(r * .62, h - .15), (r, h - .09), (r, h), (0, h)], sides)]), (0, y, 0)), "wood", WOOD, grade(y - .3, y + .3))
    add(m, placed(rev([(r * .68, .12), (r * .78, h / 2), (r * .68, h - .12)], sides), (0, y, 0)), "wood", thread)
def pencil(m, h, r, color, sides=6, tip=True, by=(0, 0, 0), turn=(0, 0, 0)):
    e = h - 3.0 * r if tip else h
    add(m, placed(rev([(r, 0), (r, e)], sides, 20), by, turn), "wood", color); add(m, placed(rev([(r, e), (r * .34, h - .8 * r)], sides, 60), by, turn), "wood", "F6DDB0"); add(m, placed(rev([(r * .36, h - .85 * r), (0, h)], sides, 60), by, turn), "wood", "4A3A50")
# --- The one picture all pieces share, 256 x 256: caps with dots and button faces, seen from above ------------------
TILES = {"cap_red": (0, 0, 144), "lid": (144, 0, 112), "cap_gold": (0, 144, 96), "cap_pink": (96, 144, 96), "button_cream": (192, 144, 56), "button_salmon": (192, 200, 56), "button_gold": (144, 112, 32)}
def _paint():
    from PIL import Image, ImageDraw
    k = 4; im = Image.new("RGB", (256 * k, 256 * k), "#E24B3B"); d = ImageDraw.Draw(im); hx = lambda c: tuple(int(round(x * 255)) for x in np.clip(c, 0, 1))
    disc = lambda x, y, r, c: d.ellipse((x - r, y - r, x + r, y + r), fill=c)
    for name, (x, y, s) in TILES.items():
        x, y, s = x * k, y * k, s * k; mx, my, R = x + s / 2, y + s / 2, s * .47
        if name.startswith("button"):
            c = rgb({"button_cream": "F2DCB8", "button_salmon": "E9B79A", "button_gold": "FFC53D"}[name]); d.rectangle((x, y, x + s - 1, y + s - 1), fill=hx(c * .90)); disc(mx, my, R, hx(c)); disc(mx, my, R * .80, hx(c * .78)); disc(mx, my, R * .75, hx(c * .95)); n = 2 if "salmon" in name else 4
            for j in range(n): a = TAU * (j + .5) / n; disc(mx + np.sin(a) * R * .30, my + np.cos(a) * R * .30, R * .125, hx(c * .45))
        else:
            c = rgb({"cap_red": "E24B3B", "lid": "E24B3B", "cap_gold": "FFC53D", "cap_pink": "FF7EB0"}[name]); d.rectangle((x, y, x + s - 1, y + s - 1), fill=hx(c * .80))
            for t in np.linspace(1, .55, 24): disc(mx, my, R * t, hx(c * (.80 + .20 * step(1, .55, t))))
            for rho, n, r, o in (((.92, 10, .10, .5), (.62, 7, .095, 0), (.32, 4, .085, .3)) if name == "lid" else ((0, 1, .15, 0), (.46, 5, .125, .1), (.83, 8, .125, .5))):
                for j in range(n):
                    a = TAU * (j + o) / n; px, py = mx + np.sin(a) * R * rho, my + np.cos(a) * R * rho; disc(px, py, R * r, "#FFF6E3")
                    if name == "cap_red":
                        for q in np.arange(12) * TAU / 12: rr = R * r * .72; d.line([(px + np.cos(q + e) * rr, py + np.sin(q + e) * rr) for e in (0, .14, .28)], fill="#D98A6A", width=int(k * .9))
    return im.resize((256, 256), Image.LANCZOS)
SHARED = _paint()
def tile(name, x, z):
    """uv for a spot seen from above; x and z go from -1 to 1 over the round face."""
    tx, ty, s = TILES[name]; return np.c_[(tx + s * (.5 + .47 * np.asarray(x))) / 256, 1 - (ty + s * (.5 + .47 * np.asarray(z))) / 256]
def cap_uv(name, me, prof):
    """Unrolls a turned cap from its top: the way along its outline is the way out from the tile's middle."""
    p = np.array(prof, float); far = np.r_[0, np.cumsum(_len(np.diff(p[::-1], axis=0)))]; v = me[0]; rho = np.interp(-v[:, 1], -p[::-1, 1], far / far[-1]); a = np.arctan2(v[:, 0], v[:, 2]); return tile(name, np.sin(a) * rho, np.cos(a) * rho)
def pictured(m, parts, mat):
    """All pictured meshes of a piece as one part: [(mesh, uv)]."""
    uv = np.concatenate([u for _, u in parts]); return m.add(merged([q for q, _ in parts]), mat, "FFFFFF", image=SHARED, uv=lambda v: uv)
def button(m, c, r, face, sides=16, thick=.20, mat="wood"):
    me = rev([(r, 0), (r * 1.0, r * thick * .8), (r * .93, r * thick), (0, r * thick * .9)], sides, 60); uv = tile(face, me[0][:, 0] / r, me[0][:, 2] / r); pictured(m, [((me[0] + np.array(c, float), me[1], me[2]), uv)], mat)
