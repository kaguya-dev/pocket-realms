"""Not shipped: sheets that show Frozen Music Box's pieces together, coloured as the game will colour them."""
from scene_frozen_kit import *
import scene_forest_view as V
PAL = dict(grass="B4CBE4", lip="E4EAF4", tuft="D3E0F0", path="8FAEDA", soil="7F9ED2", leaves=["3F8F92", "7CB4D6", "8C86CC", "4FA08A"], flowers=["F6F4FF", "FFC6DA"]); SEEN = {}
REC = ("tree_", "flower_", "tuft")
def put(m, name, by=(0, 0, 0), yaw=0.0, scale=1.0, leaf=None, size=1.0, turn=None):
    full = name if name.startswith("toy_") else "scene_frozen_" + name
    if full not in SEEN: p = Piece(full, 0); PIECES[full][0](p); SEEN[full] = p.parts
    for p in SEEN[full]:
        me = placed((p["v"], p["n"], p["i"]), by, turn or (0, yaw, 0), scale); me = (me[0] * size, me[1], me[2]); c = p["c"] * rgb(leaf) if leaf and (name.startswith(REC) or name == "bush") and np.ptp(p["c"], 1).max() < .01 else p["c"]
        m.add(me, V.SMOOTH.get(p["mat"], p["mat"]), "FFFFFF", tint=lambda v, c=c: c)
def row(m, things, size, z=0.0):
    x = -sum(t[2] for t in things) / 2
    for name, lf, wide, *more in things: put(m, name, (x + wide / 2, 0, z), leaf=lf, size=size, **(more[0] if more else {})); x += wide
@piece("zz_frozen_small", 99999)
def v_small(m):
    L = PAL["leaves"]; row(m, [("tree_a", L[0], 3.2), ("tree_b", L[3], 2.6), ("tree_c", L[1], 3.0), ("tree_d", L[2], 3.0)], .24, -3.5)
    row(m, [("bush", L[0], 1.4), ("bush_baubles", None, 1.8), ("rock_a", None, 2), ("rock_b", None, 2.1), ("rock_c", None, 2), ("rock_d", None, 2.1)], .28, .6)
    row(m, [("flower_a", "F6F4FF", .6), ("flower_b", "FFC6DA", .6), ("tuft", PAL["tuft"], .6), ("bell", None, .6), ("snowman", None, .6), ("cane", None, .8), ("gift_0", None, .9), ("gift_2", None, .9), ("stone_a", None, 1.05), ("stone_b", None, 1.05)], .36, 2.6)
@piece("zz_frozen_made", 99999)
def v_made(m):
    s = .34; put(m, "lamp", (-4.0, 0, -1), size=s); put(m, "flake_pole", (-2.8, 0, -1), size=s); put(m, "flake", (-2.8, 1.42, -.9), size=s)
    for x in (-1.5, .3): put(m, "fence_post", (x, 0, -1.4), size=s)
    put(m, "fence_rail", (-.6, 0, -1.4), size=s, yaw=90, scale=(1, 1, 1.8))
    for k in range(3): put(m, f"toy_i_crate{k}", (1.4 + k * 1.2, 0, -1.4), 15, size=s)
    for k in range(5):
        put(m, "bridge_key", (-1.6, .5, .6 + k * .72), size=s)
        if k in (0, 1, 3): put(m, "bridge_black", (-2.26, .5, .96 + k * .72), size=s)
    for x in (-3.2, 0):
        put(m, "bridge_beam", (x, .5, 2.0), size=s, scale=(1, 1, 3.6)); put(m, "bridge_stave", (x, .5, 2.0), size=s, scale=(1, 1, 3.0)); put(m, "bridge_note", (x, 1.2, 1.5), size=s); put(m, "bridge_note", (x, 1.0, 2.5), size=s)
        for z in (.4, 3.6): put(m, "bridge_post", (x, .5, z), size=s)
    put(m, "bunting", (3.0, 2.2, 1.4), 90, size=s, scale=.6); put(m, "icicles", (3, 1.0, 3), size=s)
def palace_(m, x, s): put(m, "palace", (x, 0, 0), 6, size=s)
def organ_(m, x, s): put(m, "organ", (x, 0, 0), size=s); [put(m, f"pipe_{abs(k - 4)}", (x + (k - 4) * .45, 1.70, -.25 - .05 * (k % 2)), size=s) for k in range(9)]
def globe_(m, x, s): put(m, "globe", (x, 0, 0), size=s); put(m, "globe_town", (x, 1.24, 0), size=s)
def sleigh_(m, x, s): put(m, "sleigh", (x, 0, 0), 25, size=s)
def fir_(m, x, s): put(m, "fir", (x, 0, 0), size=s); put(m, "fir_star", (x, 6.2, 0), 20, size=s)
def works_(m, x, s): put(m, "works", (x, 0, 0), size=s); put(m, "drum", (x, 1.85, -.35), size=s); put(m, "cog_big", (x + 2.25, 1.85, -.35), size=s); put(m, "cog_small", (x + 2.25, .95, .75), size=s)
for n_, l_ in (("a", (palace_, organ_, globe_)), ("b", (sleigh_, fir_, works_))):
    def f(m, l=l_):
        s = .2
        for x, g in zip((-6.4, 0, 6.4), l): g(m, x, s)
        V.doll(m, (-3.2, 0, 2.6), 0, s)
    piece("zz_frozen_marks_" + n_, 99999)(f)
@piece("zz_frozen_view", 999999)
def v_view(m):
    s = .15; g = np.random.default_rng(7); R = 9.0; wob = lambda a: 1 + .05 * np.sin(a * 3 + 1) + .03 * np.sin(a * 5); n = 64; a = np.arange(n) * TAU / n; L = lambda r, y: np.c_[np.sin(a) * r * wob(a), np.full(n, y), np.cos(a) * r * wob(a)]
    for r0, y0, r1, y1, c in ((R * .93, .3, R * 1.03, 1.3, PAL["soil"]), (R * 1.03, 1.25, R * 1.02, 1.85, PAL["grass"]), (R * 1.02, 1.85, R * .97, 2.0, PAL["lip"])): V.bare(m, skin([L(r0, y0), L(r1, y1)], 60), "felt", c, s)
    V.bare(m, fan(L(R * .97, 2.0), (0, 2.0, 0), (0, 1, 0)), "felt", PAL["grass"], s); z = np.linspace(8.6, -1, 14); V.bare(m, ribbon(np.c_[1.6 * np.sin(z * .34) + 1.0, np.full(14, 2.015), z], (0, 1, 0), 2.7), "felt", PAL["path"], s)
    far = lambda x, z: np.abs(x - 1.6 * np.sin(z * .34) - 1.0); at = lambda x, z, y=2.0: (x, y, z); put(m, "palace", at(-1.6, -3.2), 10, size=s)
    for k, (x, z_) in enumerate(((-7.0, -1.2), (-6.2, -4.4), (-4.2, -7.2), (2.4, -7.6), (4.6, -6.0), (6.4, -4.4), (7.6, -1.8), (-7.4, 2.0))): put(m, "tree_" + "abcdabcd"[k], at(x, z_), 20 - 12 * k, g.uniform(3.6, 5) / 4.2, PAL["leaves"][k % 4], s)
    for k, (x, z_) in enumerate(((-6.2, .8), (5.2, -2.6), (7.2, 1.2), (-6.8, 4.0))): put(m, ("bush", "bush_baubles")[k % 2], at(x, z_), 10 * k, g.uniform(.95, 1.25), PAL["leaves"][0], s)
    for c, x, z_ in zip("abcd", (-4.9, 5.6, 6.0, -4.0), (5.0, 3.4, 5.4, 6.8)): put(m, "rock_" + c, at(x, z_), g.uniform(-25, 25), g.uniform(.8, 1.0), size=s)
    for t in range(130):
        r, b = np.sqrt(g.uniform()) * R * .93, g.uniform(0, TAU); x, z_ = np.sin(b) * r, np.cos(b) * r
        if far(x, z_) < 1.7 or np.hypot(x + 1.6, z_ + 3.2) < 3.4: continue
        k = t % 10
        if k < 6: put(m, "tuft", at(x, z_), g.uniform(0, 360), g.uniform(.7, 1.35), PAL["tuft"], s)
        elif k < 9: put(m, "flower_" + "ab"[k % 2], at(x, z_), g.uniform(0, 360), g.uniform(.9, 1.3), PAL["flowers"][k % 2], s)
        else: put(m, ("bell", "snowman")[t % 20 > 10], at(x, z_), g.uniform(0, 60), g.uniform(1.0, 1.5), size=s)
    for k, z_ in enumerate((7.4, 6.0, 4.5, 2.9, 1.3)): put(m, "stone_" + "ab"[k % 2], at(1.6 * np.sin(z_ * .34) + 1.0 + .5 * (-1) ** k, z_, 2.03), k * 20, size=s)
    put(m, "lamp", at(4.0, 1.4), size=s); put(m, "lamp", at(-3.0, 2.4), size=s); put(m, "flake_pole", at(4.7, -.4), size=s); put(m, "flake", at(4.7, -.3, 3.42), 20, size=s); put(m, "gift_0", at(-1.3, 5.0), 20, size=s); put(m, "gift_3", at(-2.0, 5.4), 50, .8, size=s); put(m, "cane", at(3.6, 6.2), 10, size=s); P = [(-2.0, 8.0), (-3.9, 7.4), (-5.6, 6.2)]
    for x, z_ in P: put(m, "fence_post", at(x, z_), size=s)
    for (x0, z0), (x1, z1) in zip(P, P[1:]): put(m, "fence_rail", at((x0 + x1) / 2, (z0 + z1) / 2), np.degrees(np.arctan2(x1 - x0, z1 - z0)), (1, 1, np.hypot(x1 - x0, z1 - z0)), size=s)
    V.doll(m, at(1.2, 2.2), 20, s)
