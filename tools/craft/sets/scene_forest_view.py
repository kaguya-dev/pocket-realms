"""Not shipped: sheets that show the pieces together, coloured as the game will colour them. Scaled down to fit the photo lights."""
from scene_forest_kit import *
from shapes import _len
PAL = {"meadow": dict(grass="7fc646", lip="a8e04c", tuft="b4e052", path="eabb7a", leaves=["ff7fa6", "ffb02e", "2fc49a", "8ed13f", "2fc49a"], flowers=["fff3b0", "ff7eb0"])}; RECOLOUR = ("tree_", "bush", "flower_", "tuft"); SMOOTH = dict(felt="clay", plush="clay", knit="clay"); SEEN = {};     # the weave would look far too big on a small model
COUNT = {}
PIC = {}
def sheet(name, most):
    """A piece whose pictured parts are joined at the end, so the picture is there once."""
    def keep(f):
        def g(m):
            PIC.clear(); f(m)
            for mat, ps in PIC.items(): pictured(m, ps, mat)
        return piece(name, most)(g)
    return keep
def put(m, name, by=(0, 0, 0), yaw=0.0, scale=1.0, leaf=None, size=1.0, turn=None):
    full = "scene_forest_" + name
    if full not in SEEN: p = Piece(full, 0); PIECES[full][0](p); SEEN[full] = p.parts
    COUNT[name] = COUNT.get(name, 0) + 1
    for p in SEEN[full]:
        me = placed((p["v"], p["n"], p["i"]), by, turn or (0, yaw, 0), scale); me = (me[0] * size, me[1], me[2])
        if p["uv"] is not None: PIC.setdefault(SMOOTH.get(p["mat"], p["mat"]), []).append((me, p["uv"])); continue
        c = p["c"] * rgb(leaf) if leaf and name.startswith(RECOLOUR) and p["mat"] in ("felt", "plush") else p["c"]; m.add(me, SMOOTH.get(p["mat"], p["mat"]), "FFFFFF", tint=lambda v, c=c: c)
def bare(m, me, mat, color, size, shade=None): mat = "clay"; c = rgb(color) * (shade(me[0])[:, None] if shade else 1.0) * np.ones((len(me[0]), 3)); m.add((me[0] * size, me[1], me[2]), mat, "FFFFFF", tint=lambda v: c)
def doll(m, by, yaw, size):
    import glob
    for f in sorted(glob.glob("build/craft/doll_*.npz")):
        D = np.load(f)
        for k in range(int(D["count"])): me = placed((D[f"{k}_v"], D[f"{k}_n"], D[f"{k}_i"]), by, (0, yaw, 0)); c = D[f"{k}_c"] if "head" not in f else np.tile(rgb("F3C4A2"), (len(D[f"{k}_c"]), 1)); m.add((me[0] * size, me[1], me[2]), str(D[f"{k}_mat"]), "FFFFFF", tint=lambda v, c=c: c)
def row(m, things, size, gap):
    x = -sum(g for *_, g in [(t, t[2]) for t in things]) / 2
    for name, leaf, wide, *more in things: put(m, name, (x + wide / 2, 0, 0), leaf=leaf, size=size, **(more[0] if more else {})); x += wide
@sheet("zz_forest_trees", 99999)
def v_trees(m):
    row(m, [("tree_a", "2FC49A", 2.7), ("tree_b", "FF7FA6", 3.0), ("tree_c", "FFB02E", 3.2), ("tree_d", "8F7BE8", 3.0)], .24, 0); doll(m, (0, 0, 2.4), 0, .24)
@sheet("zz_forest_small", 99999)
def v_small(m):
    s = .55; R = [[("bush", "8ED13F", 1.5), ("rock_a", None, 1.5), ("rock_b", None, 1.5), ("rock_c", None, 1.6), ("rock_d", None, 1.4)], [("flower_a", "FF7EB0", .6), ("flower_a", "FFF3B0", .6), ("flower_b", "FF7EB0", .6), ("flower_b", "FFD84A", .6), ("tuft", "B4E052", .7), ("tuft", "B4E052", .7), ("mushroom_red", None, .7), ("mushroom_gold", None, .7), ("stone_a", None, 1.1), ("stone_b", None, 1.1)]]
    for z, r in zip((-.8, .8), R):
        x = -sum(t[2] for t in r) / 2
        for n, l, w in r: put(m, n, (x + w / 2, .04 if "stone" in n else 0, z), leaf=l, size=s); x += w
@sheet("zz_forest_made", 99999)
def v_made(m):
    s = .36; put(m, "lamp", (-3.2, 0, -1), size=s)
    for k, c in enumerate("abc"): put(m, "pinwheel_stick", (-2.2 + k, 0, -1), size=s); put(m, "pinwheel_" + c, (-2.15 + k, 1.45, -.93), scale=1, size=s, turn=(0, 0, 15 * k))
    for x in (1.2, 3.3): put(m, "fence_post", (x, 0, -1.6), size=s)
    put(m, "fence_rail", (2.25, 0, -1.6), size=s, yaw=90, scale=(1, 1, 2.1)); w = 2.6
    for x in (-.78, .78): put(m, "sign_post", (2.3 + x, 0, .1), size=s)
    put(m, "sign_board", (2.3, 0, .2), size=s, scale=(w - .4, 1, 1)); put(m, "sign_end", (2.3 + w / 2 - .2, 0, .2), size=s); put(m, "sign_end", (2.3 - w / 2 + .2, 0, .2), 180, size=s)
    for k in range(7): put(m, "bridge_plank_" + ("a", "b", "a", "ruler", "b", "a", "b")[k], (-1.6, .5, .6 + k * .6), 2 * (-1) ** k, size=s)
    for x in (-3.2, 0):
        for z in (.7, 3.1, 5.5)[:2]: put(m, "bridge_post", (x, .55, z), size=s)
        for y in (.85, .45): put(m, "bridge_rope", (x, y + .55, 1.9), size=s)
    put(m, "stone_a", (2, .05, 2), size=s); put(m, "stone_b", (3.2, .05, 2.3), size=s); put(m, "sack", (1, 0, 3), size=s)
@sheet("zz_forest_mill", 99999)
def v_mill(m): put(m, "windmill", size=.30); put(m, "windmill_sails", (0, 4.45, 2.72), size=.30); put(m, "sack", (2.6, 0, 1.9), 30, size=.30); put(m, "sack", (1.9, 0, 2.7), scale=.85, size=.30); doll(m, (-1.6, 0, 3.6), 10, .30)
@sheet("zz_forest_marks_a", 99999)
def v_ma(m): s = .22; put(m, "blocks", (-3.2, 0, -.5), size=s); put(m, "mushrooms", (3.3, 0, -.5), size=s)
@sheet("zz_forest_marks_b", 99999)
def v_mb(m): s = .22; put(m, "tower", (-3.0, 0, -.5), -36, size=s); put(m, "top", (3.2, 0, -.5), size=s, turn=(7, 0, -6))
def camp(m, p, s):
    p = np.array(p, float)
    for n, o, y in (("camp_tent", (-.8, 0, -.8), 0), ("camp_rack", (2.0, 0, -.9), -23), ("camp_target", (-1.4, 0, 2.0), 17), ("camp_fire", (1.3, 0, 1.3), 0), ("camp_flame", (1.3, .12, 1.3), 0)): put(m, n, p + o, y, size=s)
@sheet("zz_forest_camp", 99999)
def v_camp(m): camp(m, (0, 0, 0), .42)
@sheet("zz_forest_far", 99999)
def v_far(m): s = .28; put(m, "home_a", (-3.0, 0, 1), 15, size=s); put(m, "home_b", (-.4, 0, 1), 20, size=s); put(m, "cloud_big", (-.5, 2.2, -5), 10, scale=.5, size=s); put(m, "cloud_small", (4.2, 1.6, -3.5), 20, scale=.5, size=s); put(m, "bunting", (.6, 1.95, 4.0), 90, size=s); [put(m, "lamp", (.6 + x, 0, 4.0), size=s) for x in (-4.1, 4.1)]
@sheet("zz_forest_view", 999999)
def v_view(m):
    s = .15; pal = PAL["meadow"]; g = np.random.default_rng(5); R = 9.0; COUNT.clear(); wob = lambda a: 1 + .05 * np.sin(a * 3 + 1) + .03 * np.sin(a * 5)
    n = 64; a = np.arange(n) * TAU / n; L = lambda r, y: np.c_[np.sin(a) * r * wob(a), np.full(n, y), np.cos(a) * r * wob(a)]
    for r0, y0, r1, y1, c in ((R * .93, .3, R * 1.03, 1.3, "B8743F"), (R * 1.03, 1.25, R * 1.02, 1.85, "8FCB44"), (R * 1.02, 1.85, R * .97, 2.0, pal["lip"])): bare(m, skin([L(r0, y0), L(r1, y1)], 60), "felt", c, s)
    bare(m, fan(L(R * .97, 2.0), (0, 2.0, 0), (0, 1, 0)), "felt", pal["grass"], s); z = np.linspace(8.6, -2, 14); path = np.c_[1.6 * np.sin(z * .34) + 1.0, np.full(14, 2.015), z]; bare(m, ribbon(path, (0, 1, 0), 2.7), "felt", pal["path"], s)
    f = lambda q: q[:, 1] - 2.0
    for side in (1, -1): d = np.gradient(path, axis=0); d /= _len(d)[:, None]; bare(m, dashes(f, path + np.cross(d, (0, 1, 0)) * side * 1.5, .3, .8, .07, .03), "felt", "FFF6E3", s)
    far = lambda x, z: np.abs(x - 1.6 * np.sin(z * .34) - 1.0); at = lambda x, z, y=2.0: (x, y, z); used = [(-2.2, -3.2, 3.2)]
    put(m, "windmill", at(-2.2, -3.2), 14, size=s); o = euler((0, 14, 0)) @ np.array([0, 4.45, 2.72]); put(m, "windmill_sails", (-2.2 + o[0], 2 + o[1], -3.2 + o[2]), 14, size=s); put(m, "sack", at(-5.0, -1.2), 20, size=s); put(m, "sack", at(-4.5, -.4), 60, .85, size=s)
    for k, (x, z_) in enumerate(((-7.0, -1.6), (-6.2, -4.4), (-4.6, -6.7), (-1.8, -7.8), (1.4, -7.8), (3.6, -6.4), (5.8, -5.4), (7.2, -3.0), (5.2, -3.4), (7.6, -.2), (-7.8, 1.2))): put(m, "tree_" + "abcdacbdabc"[k], at(x, z_), k * 50, g.uniform(3.4, 5) / 4.2, pal["leaves"][k * 2 % 5], s)
    for k, (x, z_) in enumerate(((-6.6, .6), (6.6, -4.2), (7.4, 1.8), (-7.4, 3.0), (2.8, -7.2), (-3.4, -7.0))): put(m, "bush", at(x, z_), k * 70, g.uniform(.8, 1.25), pal["leaves"][(k + 1) % 5], s)
    for c, x, z_ in zip("abcd", (-6.2, 6.6, 7.0, -4.6), (4.6, 3.4, -1.6, 6.4)): put(m, "rock_" + c, at(x, z_), g.uniform(0, 360), size=s)
    for t in range(170):
        r, b = np.sqrt(g.uniform()) * R * .93, g.uniform(0, TAU); x, z_ = np.sin(b) * r, np.cos(b) * r
        if far(x, z_) < 1.7 or np.hypot(x + 2.2, z_ + 3.2) < 3.0: continue
        k = t % 10
        if k < 6: put(m, "tuft", at(x, z_), g.uniform(0, 360), g.uniform(.7, 1.35), pal["tuft"], s)
        elif k < 9: 
            for j in range(2): put(m, "flower_" + "ab"[k % 2], at(x + g.normal() * .4, z_ + g.normal() * .4), g.uniform(0, 360), g.uniform(.9, 1.3), pal["flowers"][k % 2], s)
        else: put(m, "mushroom_" + ("red", "gold")[t % 20 > 10], at(x, z_), g.uniform(0, 360), g.uniform(.8, 1.4), size=s)
    for k, z_ in enumerate((7.4, 6.0, 4.5, 2.9, 1.3)): put(m, "stone_" + "ab"[k % 2], at(1.6 * np.sin(z_ * .34) + 1.0 + .5 * (-1) ** k, z_, 2.05), k * 40, size=s)
    put(m, "lamp", at(4.9, 5.6), size=s); put(m, "pinwheel_stick", at(4.6, .2), size=s); put(m, "pinwheel_b", (4.65, 3.45, .27), 10, size=s); P = [(-2.0, 8.0), (-3.9, 7.1), (-5.5, 5.8)]
    for x, z_ in P: put(m, "fence_post", at(x, z_), size=s)
    for (x0, z0), (x1, z1) in zip(P, P[1:]): put(m, "fence_rail", at((x0 + x1) / 2, (z0 + z1) / 2), np.degrees(np.arctan2(x1 - x0, z1 - z0)), (1, 1, np.hypot(x1 - x0, z1 - z0)), size=s)
    w = 2.9
    for x in (-.8, .8): put(m, "sign_post", at(5.2 + x, 1.8), size=s)
    put(m, "sign_board", at(5.2, 1.9), scale=(w - .4, 1, 1), size=s); put(m, "sign_end", at(5.2 + w / 2 - .2, 1.9), size=s); put(m, "sign_end", at(5.2 - w / 2 + .2, 1.9), 180, size=s)
    put(m, "cloud_big", (-9.5, 5.0, -8.5), scale=.7, size=s); put(m, "cloud_small", (10.5, 4.0, -6.5), scale=.7, size=s); doll(m, at(1.2, 2.2), 20, s)
    print("counts", COUNT)
