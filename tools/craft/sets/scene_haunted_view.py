"""Not shipped: sheets that show Haunted Hollow's pieces together, coloured as the game will colour them."""
from scene_haunted_kit import *
from shapes import _len
import scene_forest_view as V
PAL = dict(grass="6E61A8", lip="9B8AD4", tuft="8F80C4", path="B6A0AC", soil="6D5296", leaves=["F07A2A", "2FA592", "8F66D0", "F07A2A"], flowers=["FFD0F0", "8FE0FF"])
RECOLOUR = ("tree_", "flower_", "tuft"); SEEN = {}
def put(m, name, by=(0, 0, 0), yaw=0.0, scale=1.0, leaf=None, size=1.0, turn=None):
    full = "scene_haunted_" + name
    if full not in SEEN: p = Piece(full, 0); PIECES[full][0](p); SEEN[full] = p.parts
    for p in SEEN[full]:
        me = placed((p["v"], p["n"], p["i"]), by, turn or (0, yaw, 0), scale); me = (me[0] * size, me[1], me[2]); c = p["c"] * rgb(leaf) if leaf and (name.startswith(RECOLOUR) or name == "bush") and p["mat"] in ("felt", "plush") else p["c"]
        m.add(me, V.SMOOTH.get(p["mat"], p["mat"]), "FFFFFF", tint=lambda v, c=c: c)
def row(m, things, size, z=0.0):
    x = -sum(t[2] for t in things) / 2
    for name, leaf, wide, *more in things: put(m, name, (x + wide / 2, 0, z), leaf=leaf, size=size, **(more[0] if more else {})); x += wide
@piece("zz_haunted_trees", 99999)
def v_trees(m): row(m, [("tree_a", "F07A2A", 3.0), ("tree_b", "8F66D0", 3.0), ("tree_c", "2FA592", 3.0), ("tree_d", "CC5C98", 3.0)], .24); V.doll(m, (0, 0, 2.4), 0, .24)
@piece("zz_haunted_small", 99999)
def v_small(m):
    row(m, [("bush", "2FA592", 1.5), ("bush_pumpkins", None, 1.7), ("grave_a", None, 1.1), ("grave_b", None, 1.1), ("grave_c", None, 1.1), ("grave_d", None, 1.2)], .5, -1.0)
    row(m, [("flower_a", "FFD0F0", .6), ("flower_b", "8FE0FF", .6), ("tuft", "8F80C4", .7), ("mushroom_teal", None, .7), ("mushroom_violet", None, .7), ("candles", None, .9), ("corn", None, .7), ("pop", None, .8), ("stone_a", None, 1.0), ("stone_b", None, 1.0)], .5, .7)
@piece("zz_haunted_made", 99999)
def v_made(m):
    s = .36; put(m, "lamp", (-3.4, 0, -1), size=s); put(m, "vane_pole", (-1.7, 0, -1), size=s); put(m, "vane", (-1.7, 1.36, -1), size=s)
    for x in (.2, 2.3, 4.0): put(m, "fence_post", (x, 0, -1.4), size=s)
    for x in (1.25, 3.15): put(m, "fence_rail", (x, 0, -1.4), size=s, yaw=90, scale=(1, 1, 1.9))
    for k in range(5): put(m, "bridge_plank_" + ("a", "b", "key", "a", "b")[k], (-1.6, .5, .6 + k * .6), 2 * (-1) ** k, size=s)
    for x in (-3.2, 0):
        put(m, "bridge_post", (x, .55, .7), size=s); put(m, "bridge_candle", (x, .55, 3.1), size=s)
        for y in (.85, .45): put(m, "bridge_rope", (x, y + .55, 1.9), size=s)
    put(m, "bunting", (3.4, 1.6, 1.5), 90, size=s, scale=.6)
for n_, l_ in (("a", ("dollhouse", "jack")), ("b", ("graveyard", "cauldron")), ("c", ("clock", "carousel"))):
    def f(m, l=l_):
        s = .24
        for x, n in zip((-3.1, 3.1), l):
            put(m, n, (x, 0, 0), size=s)
            if n == "cauldron": put(m, "ladle", (x, 0, 0), size=s); [put(m, "bubble", (x + dx, y, dz), scale=r, size=s) for dx, y, dz, r in ((.4, 2.6, .3, .16), (-.4, 2.95, .2, .22), (.1, 3.3, -.4, .28))]
            if n == "clock": put(m, "clock_hand_long", (x, 4.7, .82), size=s, turn=(0, 0, 40)); put(m, "clock_hand_short", (x, 4.7, .86), size=s, turn=(0, 0, -60)); put(m, "pendulum", (x, 3.25, .70), size=s, turn=(0, 0, 10))
            if n == "carousel": put(m, "carousel_ride", (x, 0, 0), size=s); [put(m, "horse", (x + np.sin(a) * 1.8, 1.2 + .12 * (-1) ** k, np.cos(a) * 1.8), np.degrees(a) + 90, size=s) for k, a in enumerate(np.arange(5) * TAU / 5)]
        V.doll(m, (0, 0, 2.6), 0, s)
    piece("zz_haunted_marks_" + n_, 99999)(f)
@piece("zz_haunted_far", 99999)
def v_far(m): row(m, [("islet_house", None, 2.6), ("islet_jack", None, 2.6), ("islet_rest", None, 1.6)], .4)
@piece("zz_haunted_view", 999999)
def v_view(m):
    s = .15; g = np.random.default_rng(7); R = 9.0; wob = lambda a: 1 + .05 * np.sin(a * 3 + 1) + .03 * np.sin(a * 5); n = 64; a = np.arange(n) * TAU / n; L = lambda r, y: np.c_[np.sin(a) * r * wob(a), np.full(n, y), np.cos(a) * r * wob(a)]
    for r0, y0, r1, y1, c in ((R * .93, .3, R * 1.03, 1.3, PAL["soil"]), (R * 1.03, 1.25, R * 1.02, 1.85, PAL["grass"]), (R * 1.02, 1.85, R * .97, 2.0, PAL["lip"])): V.bare(m, skin([L(r0, y0), L(r1, y1)], 60), "felt", c, s)
    V.bare(m, fan(L(R * .97, 2.0), (0, 2.0, 0), (0, 1, 0)), "felt", PAL["grass"], s); z = np.linspace(8.6, -1, 14); path = np.c_[1.6 * np.sin(z * .34) + 1.0, np.full(14, 2.015), z]; V.bare(m, ribbon(path, (0, 1, 0), 2.7), "felt", PAL["path"], s)
    far = lambda x, z: np.abs(x - 1.6 * np.sin(z * .34) - 1.0); at = lambda x, z, y=2.0: (x, y, z); put(m, "dollhouse", at(-2.2, -3.0), 10, size=s)
    for k, (x, z_) in enumerate(((-7.0, -1.2), (-6.4, -4.2), (-4.2, -7.2), (1.4, -7.6), (3.9, -6.2), (6.0, -4.9), (7.4, -2.2), (-7.4, 2.0))): put(m, "tree_" + "acdbcdab"[k], at(x, z_), 20 - 12 * k + 40 * (k % 3 - 1), g.uniform(3.4, 5) / 4.2, PAL["leaves"][k * 2 % 3], s)
    for k, (x, z_) in enumerate(((-6.4, .6), (5.4, -3.0), (7.4, 1.2), (-6.8, 3.9))): put(m, ("bush", "bush_pumpkins")[k % 2], at(x, z_), 10 * k, g.uniform(.9, 1.25), "2FA592", s)
    for c, x, z_ in zip("abcd", (-5.4, 5.4, 6.6, -3.6), (4.8, 3.6, 5.0, 6.6)): put(m, "grave_" + c, at(x, z_), g.uniform(-25, 25), 1.15, size=s)
    for t in range(150):
        r, b = np.sqrt(g.uniform()) * R * .93, g.uniform(0, TAU); x, z_ = np.sin(b) * r, np.cos(b) * r
        if far(x, z_) < 1.7 or np.hypot(x + 2.2, z_ + 3.0) < 3.0: continue
        k = t % 10
        if k < 6: put(m, "tuft", at(x, z_), g.uniform(0, 360), g.uniform(.7, 1.35), PAL["tuft"], s)
        elif k < 9: put(m, "flower_" + "ab"[k % 2], at(x, z_), g.uniform(0, 360), g.uniform(.9, 1.3), PAL["flowers"][k % 2], s)
        else: put(m, "mushroom_" + ("teal", "violet")[t % 20 > 10], at(x, z_), g.uniform(0, 360), g.uniform(.9, 1.4), size=s)
    for k, z_ in enumerate((7.4, 6.0, 4.5, 2.9, 1.3)): put(m, "stone_" + "ab"[k % 2], at(1.6 * np.sin(z_ * .34) + 1.0 + .5 * (-1) ** k, z_, 2.03), k * 20, size=s)
    put(m, "lamp", at(4.3, 1.2), size=s); put(m, "vane_pole", at(5.0, -.6), size=s); put(m, "vane", at(5.0, -.6, 3.36), 20, size=s); put(m, "candles", at(-1.2, 4.6), size=s); put(m, "candles", at(3.6, 6.4), 60, size=s); P = [(-2.0, 8.0), (-3.9, 7.4), (-5.6, 6.2)]
    for x, z_ in P: put(m, "fence_post", at(x, z_), size=s)
    for (x0, z0), (x1, z1) in zip(P, P[1:]): put(m, "fence_rail", at((x0 + x1) / 2, (z0 + z1) / 2), np.degrees(np.arctan2(x1 - x0, z1 - z0)), (1, 1, np.hypot(x1 - x0, z1 - z0)), size=s)
    V.doll(m, at(1.2, 2.2), 20, s)
