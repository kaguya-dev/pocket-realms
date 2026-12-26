"""Not shipped: sheets that show the Sandbox Desert's pieces together, coloured as the game will colour them."""
from scene_desert_kit import *
from shapes import _len
import scene_desert, scene_forest_view as V
PAL = dict(grass="ECC06E", lip="FFE2A0", tuft="B9A24A", path="D8965A", soil="D98F4E", flowers=["FF7F6A", "FFF3D9"]); G1, G2, G3 = "2F9E82", "4BA06B", "7FAE48"
RECOLOUR = ("tree_", "flower_", "tuft"); SEEN = {}
def put(m, name, by=(0, 0, 0), yaw=0.0, scale=1.0, leaf=None, size=1.0, turn=None):
    full = "scene_desert_" + name
    if full not in SEEN: p = Piece(full, 0); PIECES[full][0](p); SEEN[full] = p.parts
    for p in SEEN[full]:
        me = placed((p["v"], p["n"], p["i"]), by, turn or (0, yaw, 0), scale); me = (me[0] * size, me[1], me[2]); c = p["c"] * rgb(leaf) if leaf and (name.startswith(RECOLOUR) or name == "bush") and p["mat"] == "felt" and np.ptp(p["c"], axis=1).max() < .01 else p["c"]; m.add(me, V.SMOOTH.get(p["mat"], p["mat"]), "FFFFFF", tint=lambda v, c=c: c)
def row(m, things, size, z=0.0):
    x = -sum(t[2] for t in things) / 2
    for name, l, wide, *more in things: put(m, name, (x + wide / 2, 0, z), leaf=l, size=size, **(more[0] if more else {})); x += wide
@piece("zz_desert_small", 99999)
def v_small(m):
    row(m, [("tree_a", G1, 3.4), ("tree_b", G2, 3.6), ("tree_c", "22A99C", 3.6), ("tree_d", G3, 3.0)], .24, -5.2); s = .52
    row(m, [("bush", G1, 1.5), ("bush_barrel", None, 1.4)] + [("castle_" + k, None, 2.1) for k in "abcd"], .40, -1.2); row(m, [("toy_" + k, None, 1.0) for k in "abcdefg"] + [("lamp", None, 1.2)], s, .5)
    row(m, [("flower_a", "FF7F6A", .6), ("flower_b", "FFF3D9", .6), ("tuft", "B9A24A", .7)] + [("shell_" + k, None, .6) for k in "abcde"] + [("stick_a", None, 1.7), ("stick_teal", None, 1.7)], s, 1.7)
    row(m, [("pond", None, 2.6), ("bridge_plank_a", None, 3.7), ("fence_coral", None, .9), ("fence_teal", None, .9)], s, 3.0); put(m, "boat", (-2.7, .06, 3.0), 20, 1.3, size=s); put(m, "bridge_plank_teal", (.45, 0, 3.7), size=s)
@piece("zz_desert_marks", 999999)
def v_marks(m):
    s = .15
    for k, n in enumerate(("castle", "pyramid", "bucket", "truck", "duck", "dino", "mill", "islet_castle", "islet_duck", "islet_bucket")):
        x, z = (-11.4 + 7.6 * k, -4) if k < 4 else (-8 + 7.6 * (k - 4), 4) if k < 7 else (-9 + 4.4 * (k - 7), 10); put(m, n, (x, 0, z), 18, size=s); R = euler((0, 18, 0)); at = lambda *p: np.array([x, 0, z]) + R @ np.array(p, float)
        if n == "pyramid": put(m, "pinwheel", at(0, 5.35, .12), size=s)
        if n == "duck": put(m, "towel", (x, 0, z), 18, size=s)
        if n == "mill": put(m, "mill_wheel_a", at(.12, 2.95, .12), 18, size=s); put(m, "mill_wheel_b", at(-.1, 1.6, .12), 18, size=s)
    V.doll(m, (13.5, 0, 6), 0, s); [put(m, "toy_" + k, (6 + i * 1.3, 0, 10), size=s) for i, k in enumerate("abd")]
@piece("zz_desert_view", 999999)
def v_view(m):
    s = .15; g = np.random.default_rng(7); R = 9.0; wob = lambda a: 1 + .05 * np.sin(a * 3 + 1) + .03 * np.sin(a * 5); n = 64; a = np.arange(n) * TAU / n; L = lambda r, y: np.c_[np.sin(a) * r * wob(a), np.full(n, y), np.cos(a) * r * wob(a)]
    for r0, y0, r1, y1, c in ((R * .93, .3, R * 1.03, 1.3, PAL["soil"]), (R * 1.03, 1.25, R * 1.02, 1.85, PAL["grass"]), (R * 1.02, 1.85, R * .97, 2.0, PAL["lip"])): V.bare(m, skin([L(r0, y0), L(r1, y1)], 60), "felt", c, s)
    V.bare(m, fan(L(R * .97, 2.0), (0, 2.0, 0), (0, 1, 0)), "felt", PAL["grass"], s); mid = lambda z: 1.6 * np.sin(z * .34) + 1.0; far = lambda x, z: np.abs(x - mid(z)); at = lambda x, z, y=2.0: (x, y, z); put(m, "castle", at(-2.4, -3.2), 14, size=s)
    for k, (x, z_) in enumerate(((-7.0, -1.2), (-6.6, -4.6), (2.4, -7.2), (4.9, -5.4), (7.2, -2.0), (-7.2, 2.4))): put(m, "tree_" + "cabdac"[k], at(x, z_), 20 - 12 * k, g.uniform(3.4, 4.8) / 4.2, ("22A99C", G1, G2, G3, G1, "F2694A")[k], s)
    for k, (x, z_) in enumerate(((-5.6, .4), (5.6, -2.8), (7.2, 1.4), (-6.2, 4.6))): put(m, ("bush", "bush_barrel")[k % 2], at(x, z_), 10 * k, 1.1, G1, s)
    for c, x, z_ in zip("abcd", (-4.6, 5.0, 6.0, -2.8), (3.2, 3.0, 5.2, 6.4)): put(m, "castle_" + c, at(x, z_), g.uniform(-25, 25), 1.05, size=s)
    for t in range(120):
        r, b = np.sqrt(g.uniform()) * R * .93, g.uniform(0, TAU); x, z_ = np.sin(b) * r, np.cos(b) * r
        if far(x, z_) < 1.5 or np.hypot(x + 2.4, z_ + 3.2) < 3.6: continue
        k = t % 8; put(m, *(("tuft",) if k < 3 else ("flower_" + "ab"[k % 2],) if k < 5 else ("shell_" + "abcde"[t % 5],)), at(x, z_), g.uniform(0, 360), g.uniform(.9, 1.35), PAL["tuft"] if k < 3 else PAL["flowers"][k % 2], s)
    for k, z_ in enumerate(np.arange(8.2, -.6, -.62)): put(m, "stick_" + ("a", "b", "c", "a", "teal", "b", "coral")[k % 7], at(mid(z_), z_, 2.03), g.uniform(-8, 8) + 14, 1.15, size=s)
    put(m, "lamp", at(4.0, 1.0), size=s); put(m, "toy_a", at(3.4, 5.6), size=s); put(m, "toy_d", at(-4.6, 6.0), 20, size=s); P = [(-1.6, 8.2), (-3.5, 7.7), (-5.2, 6.6)]
    for (x, z_), c in zip(P, ("coral", "teal", "sun")): put(m, "fence_" + c, at(x, z_), size=s)
    for (x0, z0), (x1, z1) in zip(P, P[1:]): put(m, "fence_string", at((x0 + x1) / 2, (z0 + z1) / 2), np.degrees(np.arctan2(x1 - x0, z1 - z0)), (1, 1, np.hypot(x1 - x0, z1 - z0)), size=s)
    V.doll(m, at(1.6, 2.4), 20, s)
