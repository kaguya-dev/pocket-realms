"""Not shipped: Dicey Heights' pieces together, coloured as the game will colour them."""
import scene_table, scene_haunted_view as H
from scene_table_kit import *
import scene_forest_view as V
SEEN = {}; G = dict(grass="5AA57C", lip="8FD0A4", tuft="3F7F5A", path="ECDCB4", soil="8A5138")
def put(m, name, by=(0, 0, 0), yaw=0.0, scale=1.0, leaf=None, size=1.0, turn=None):
    full = "scene_table_" + name
    if full not in SEEN: p = Piece(full, 0); PIECES[full][0](p); SEEN[full] = p.parts
    for p in SEEN[full]:
        me = placed((p["v"], p["n"], p["i"]), by, turn or (0, yaw, 0), scale); c = p["c"] * rgb(leaf) if leaf and p["mat"] in ("felt", "plush") else p["c"]; m.add((me[0] * size, me[1], me[2]), V.SMOOTH.get(p["mat"], p["mat"]), "FFFFFF", tint=lambda v, c=c: c)
def row(m, things, size, z=0.0):
    x = -sum(t[2] for t in things) / 2
    for name, leaf, wide, *more in things: put(m, name, (x + wide / 2, 0, z), leaf=leaf, size=size, **(more[0] if more else {})); x += wide
@piece("zz_table_marks_a", 99999)
def v_a(m): row(m, [("dicetower", None, 6), ("cards", None, 6), ("box", None, 6)], .11); row(m, [("hourglass", None, 5), ("dragon", None, 6.5), ("scores", None, 6)], .11, 8.5); V.doll(m, (0, 0, 13), 0, .11)
@piece("zz_table_small", 99999)
def v_small(m):
    s = .22; row(m, [("tree_a", "3F8F5E", 3), ("tree_b", "4A78B8", 2.6), ("tree_c", "E0B04A", 4), ("tree_d", "9A5A9E", 2.6)], s, -3.2); row(m, [("puzzle", None, 6), ("mug", None, 4), ("lamp", None, 2)], s, 1.5)
    row(m, [("dice_" + k, None, 1.7) for k in "abcd"] + [("bush", "3F8F5E", 1.5), ("bush_tokens", "4A78B8", 1.4), ("spin_stand", None, 1.4), ("cookies", None, 1.4)], s, 4.6); row(m, [("stray_" + k, None, 1.35) for k in "abcdefg"] + [("clock", None, 1.4), ("stand", None, 2.0)], s, 6.4)
@piece("zz_table_view", 999999)
def v_view(m):
    s = .15; g = np.random.default_rng(7); R = 9.0; wob = lambda a: 1 + .05 * np.sin(a * 3 + 1) + .03 * np.sin(a * 5); n = 64; a = np.arange(n) * TAU / n; L = lambda r, y: np.c_[np.sin(a) * r * wob(a), np.full(n, y), np.cos(a) * r * wob(a)]
    for r0, y0, r1, y1, c in ((R * .93, .3, R * 1.03, 1.3, G["soil"]), (R * 1.03, 1.25, R * 1.02, 1.85, G["grass"]), (R * 1.02, 1.85, R * .97, 2.0, G["lip"])): V.bare(m, skin([L(r0, y0), L(r1, y1)], 60), "felt", c, s)
    V.bare(m, fan(L(R * .97, 2.0), (0, 2.0, 0), (0, 1, 0)), "felt", G["grass"], s); way = lambda z: 1.6 * np.sin(z * .34) + 1.0; at = lambda x, z, y=2.0: (x, y, z); put(m, "dicetower", at(-2.4, -2.8), 10, size=s)
    for k, (x, z_) in enumerate(((-7.0, -.8), (-6.3, -4.4), (-4.0, -7.2), (1.4, -7.4), (4.2, -6.2), (6.2, -4.4), (7.4, -1.8), (-7.3, 2.2))): put(m, "tree_" + "acabdacd"[k], at(x, z_), 10 * np.sin(k * 3), g.uniform(3.4, 4.8) / 4.2, ("3F8F5E", "4A78B8", "3F8F5E", "4A78B8", "9A5A9E", "3F8F5E", "E0B04A", "C9524A")[k], s)
    for t in range(110):
        r, b = np.sqrt(g.uniform(.3, 1)) * R * .94, g.uniform(0, TAU); x, z_ = np.sin(b) * r, np.cos(b) * r
        if abs(x - way(z_)) < 1.7 or np.hypot(x + 2.2, z_ + 2.6) < 3.4: continue
        put(m, "tuft" if t % 6 else "flower_" + "abcd"[t // 6 % 4], at(x, z_), g.uniform(0, 360), g.uniform(.8, 1.4), G["tuft"] if t % 6 else ("FFF2D8", "F0C85A")[t // 6 % 2], s)
    for k, z_ in enumerate(np.arange(8, -1.4, -1.4)): put(m, f"space_{k % 6}", at(way(z_), z_, 2.0), np.degrees(np.arctan2(way(z_ + .1) - way(z_), .1)), size=s)
    for nm, x, z_, y, k in (("dice_a", -5.2, 1.0, 0, 1.2), ("dice_b", 6.2, 1.6, 20, 1.2), ("dice_c", -6.2, 4.6, 10, 1.2), ("bush", 5.6, -2.6, 0, 1), ("bush_tokens", -3.4, 6.2, 0, 1), ("stray_b", 5.6, 4.6, 20, 1), ("stray_a", -1.6, 3.6, 25, 1), ("stray_e", 3.4, 7.2, 0, 1), ("lamp", 4.5, .2, 0, 1), ("spin_stand", -3.7, 3.4, 0, 1)): put(m, nm, at(x, z_), y, k, "3F8F5E" if nm == "bush" else "4A78B8" if "tokens" in nm else None, s)
    put(m, "spin_arrow", at(-3.7, 3.4, 3.4), 0, size=s, turn=(0, 0, 40)); V.doll(m, at(way(2.2), 2.2), 20, s)
