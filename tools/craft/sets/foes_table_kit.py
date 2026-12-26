"""Shared by Dicey Heights' toys. Every part lies where the old shape of table_*_look.gd lay, round the origin of its own node."""
from foes_haunted_kit import *
from scene_table_kit import *
from shapes import _len
import scene_forest_kit as K
def clean(me):
    """Without triangles that have no area and the corners only they used (a slab without a bevel makes some; Blender falls over them)."""
    v, n, i = np.asarray(me[0], float), np.asarray(me[1], float), np.asarray(me[2]); a = _len(np.cross(v[i[:, 1]] - v[i[:, 0]], v[i[:, 2]] - v[i[:, 0]])); i = i[a > 1e-9]; used, j = np.unique(i, return_inverse=True)
    return v[used], n[used], j.reshape(-1, 3)
_slab = slab
def slab(poly, half, bevel=0.0, dome=0.0):
    """The shared one fans out from 0,0; this one from the middle of the outline, wherever that lies."""
    P = np.asarray(poly, float); c = P.mean(0); v, n, i = _slab(P - c, half, bevel, dome)[:3]; return v + [c[0], c[1], 0], n, i
_put = put
def put(m, me, mat, c, bone_="", **kw):
    if isinstance(c, str): me = clean(me)
    return _put(m, me, mat, c, bone_, **kw)
SKINW, GOLDEN = "D59C64", "F0B73A"
def brows(m, f, pts, r=.034, c=OAK, up=(0, 0), z=1.6, mat="felt"):
    """One brow per side: pts from the inside out for the left one; up: how much higher each sits."""
    for s, u in ((1, up[0]), (-1, up[1])): q, n = onto(f, [(s * x, y + u, z) for x, y in pts], (0, 0, -1)); put(m, tube(q + n * r * .5, [r * .6, r * 1.15, r * .5], 5, 5, crease=120), mat, c)
def mouth(m, f, pts, wide=.014, c=NIGHT, lift=.012, n=70, h=.017): q = np.c_[np.array(pts, float), np.zeros(len(pts))]; mark(m, f, lambda p: line(p * [1, 1, 0], q) - wide, lift, c, "clay", n, h)
def cheeks(m, f, x, y, r=.06, c="E07F6A", n=30):
    for s in (-1, 1): mark(m, f, oval(s * x, y, r, r * .68), .008, c, "clay", n, r * .4)
def boots(m, x, z=0.0, top=.24, s=1.0, c=OAK, leg=OAK, y=0.0, n=130):
    for k in (-1, 1):
        put(m, along([(.075 * s, 0), (.085 * s, 1)], (k * x, y + top, z), (k * x, y + .08 * s, z), 7), "leather", leg); f = join(ball((k * x, y + .075 * s, z + .02), (.115 * s, .085 * s, .125 * s)), ball((k * (x + .012), y + .07 * s, z + .15 * s), (.125 * s, .078 * s, .13 * s)), k=.04); f = both(f, lambda p: y + .004 - p[:, 1], k=.01); soft(m, f, n, c, "leather", .045 * s)
def noodle(m, pts, r, c, hand=None, hr=.10, mat="felt", hc=IVORY):
    """A thin arm and a round mitten with a thumb."""
    p = curve(pts, 7); put(m, tube(p, [r, r, r * .9], 6, crease=120), mat, c); e = p[-1]; d = e - p[-2]; d /= np.linalg.norm(d); soft(m, join(ball(e + d * hr * .6, (hr, hr, hr * .9)), pill(e + d * hr * .4, e + d * hr * .7 + np.array(hand or (0, hr * 1.2, 0)), hr * .40, hr * .33), k=.03), 110, hc, "felt", hr * .42)
def pour(m, f):
    """Lets the plain scenery kit write into a toy: f(collector)."""
    p = Piece("x", 0); f(p); return p.parts
def bring(m, make, by=(0, 0, 0), turn=(0, 0, 0), scale=1.0):
    for q in pour(m, make): c = q["c"]; m.add(placed((q["v"], q["n"], q["i"]), by, turn, scale), q["mat"], "FFFFFF", tint=lambda v, c=c: c)
