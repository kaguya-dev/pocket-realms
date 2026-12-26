"""Not shipped: sheets that show the pieces together, coloured as the game will colour them."""
from scene_future_kit import *
from shapes import _len
import scene_forest_view as V
LOOK = dict(grass="2C4A86", lip="D2A067", soil="B98650", tuft="5FB6BE", path="6F80B8", neon="4FC6D6", leaves=["E8705F", "F0B040", "45B8AC", "9A84E0", "F0B040"], flowers=["F7EBD2", "F0889C"])
def put(m, name, by=(0, 0, 0), yaw=0.0, scale=1.0, leaf=None, size=1.0, turn=None):
    full = name if name.startswith(("prop_", "foe_", "toy_")) else "scene_future_" + name
    if full not in V.SEEN: p = Piece(full, 0); PIECES[full][0](p); V.SEEN[full] = p.parts
    from scene_future import DYES
    own = DYES.get(full, {})
    for p in V.SEEN[full]:
        me = placed((p["v"], p["n"], p["i"]), by, turn or (0, yaw, 0), scale); dye = leaf and (p["mat"] in own or (not own and name.startswith(("tree_", "bush", "flower_", "tuft")) and p["mat"] in ("felt", "plush")))
        c = p["c"] * rgb(leaf) if dye else p["c"]; m.add((me[0] * size, me[1], me[2]), V.SMOOTH.get(p["mat"], p["mat"]), "FFFFFF", tint=lambda v, c=c: c)
@piece("zz_future_small", 99999)
def v_small(m):
    s = .30; x = -5.4
    for n, l, w in (("tree_a", "E8705F", 3.0), ("tree_b", "F0B040", 3.0), ("tree_c", "45B8AC", 3.2), ("tree_d", "9A84E0", 2.8)): put(m, n, (x + w / 2 - .5, 0, -3), leaf=l, size=s); x += w
    x = -5.6
    for n, l, w in (("bush", "E8705F", 1.7), ("rock_a", None, 1.6), ("rock_b", None, 1.6), ("rock_c", None, 1.7), ("rock_d", None, 1.6), ("prop_future_crate_a", None, 1.3), ("prop_future_crate_b", None, 1.2), ("prop_future_crate_c", None, 1.2)): put(m, n, (x + w / 2, 0, .4), leaf=l, size=s); x += w
    for k, (n, l) in enumerate((("tuft", "5FB6BE"), ("flower_a", "F7EBD2"), ("flower_b", "F0889C"), ("tuft", "5FB6BE"), ("flower_a", "F0889C"))): put(m, n, (-5 + k * .7, 0, 2.6), leaf=l, size=s)
    put(m, "arrow_on", (-.9, .03, 2.7), size=s); put(m, "arrow_aside", (.5, .03, 2.7), size=s); put(m, "lamp", (1.8, 0, 2.4), size=s); put(m, "fence_post", (2.9, 0, 2.4), size=s); put(m, "fence_post", (4.9, 0, 2.4), size=s); put(m, "fence_rail", (3.9, 0, 2.4), 90, (1, 1, 2), size=s)
@piece("zz_future_marks_a", 99999)
def v_a(m):
    s = .20; put(m, "rocket_pad", (-5.6, 0, 0), size=s); put(m, "rocket", (-5.6, .85, 0), size=s); put(m, "globe_stand", (0, 0, 0), size=s); put(m, "globe", (0, 3.0, 0), size=s, turn=(14, 0, 17)); put(m, "globe_belt", (0, 3.0, 0), size=s, turn=(14, 0, 17)); put(m, "claw", (5.4, 0, 0), size=s); put(m, "claw_hook", (5.4, 3.35, .3), size=s)
@piece("zz_future_marks_b", 99999)
def v_b(m):
    s = .20; put(m, "dish_base", (-5.8, 0, 0), size=s); put(m, "dish", (-5.8, 2.15, 0), 20, size=s); put(m, "charger", (-.6, 0, 0), size=s); put(m, "charger_halo", (-.6, 3.9, 0), size=s); put(m, "arcade_a", (4.0, 0, -.35), size=s); put(m, "arcade_b", (6.6, 0, .75), -20, .58, size=s); put(m, "arcade_coin", (3.2 - 1.0, 1.1, 1.0), 20, size=s)
@piece("zz_future_made", 99999)
def v_made(m):
    s = .26
    for k in range(5): put(m, "bridge_" + ("board", "card")[k % 2], (-3.4, .5, -2.6 + k * 1.3), scale=(1, 1, 1.2), size=s)
    for x in (-5.0, -1.8):
        for z in (-3, 0, 3): put(m, "bridge_post", (x, .57, z), size=s)
        for z in (-1.5, 1.5): put(m, "bridge_cable_on", (x, 1.6, z), size=s); put(m, "bridge_wire", (x, 1.0, z), size=s)
    w = 3.0; put(m, "sign_board", (1.4, 0, .1), scale=(w - .5, 1, 1), size=s); put(m, "sign_end", (1.4 + w / 2 - .25, 0, .1), size=s); put(m, "sign_end", (1.4 - w / 2 + .25, 0, .1), 180, size=s); [put(m, "sign_post", (1.4 + x, 0, -.08), size=s) for x in (-.9, .9)]
    put(m, "pin_dish_stand", (4.0, 0, 1), size=s); put(m, "pin_dish", (4.0, 1.14, 1), leaf="E57BA6", size=s); put(m, "pin_gem_stand", (5.2, 0, 1), size=s); put(m, "pin_gem", (5.2, .95, 1), leaf="F0B233", size=s); put(m, "home_a", (.6, 0, -4.4), size=s); put(m, "home_b", (4.4, 0, -4.6), size=s * .8); put(m, "home_c", (6.6, 0, -2.6), size=s); put(m, "garland", (2.4, 1.9, 3.0), 90, size=s); put(m, "rim", (3.0, .5, 4.2), 90, size=s)
@piece("zz_future_view", 999999)
def v_view(m):
    s = .15; g = np.random.default_rng(4); R = 9.0; wob = lambda a: 1 + .05 * np.sin(a * 3 + 1) + .03 * np.sin(a * 5); n = 64; a = np.arange(n) * TAU / n; L = lambda r, y: np.c_[np.sin(a) * r * wob(a), np.full(n, y), np.cos(a) * r * wob(a)]; bare = V.bare
    for r0, y0, r1, y1, c in ((R * .93, .3, R * 1.01, 1.2, LOOK["soil"]), (R * 1.03, 1.2, R * 1.03, 1.75, LOOK["lip"]), (R * 1.03, 1.75, R, 2.0, CARDL)): bare(m, skin([L(r0, y0), L(r1, y1)], 60), "felt", c, s)
    bare(m, fan(L(R, 2.0), (0, 2.0, 0), (0, 1, 0)), "felt", LOOK["grass"], s); z = np.linspace(8.8, -2, 14); mid = lambda z: 1.6 * np.sin(z * .34) + 1.0; path = np.c_[mid(z), np.full(14, 2.015), z]; bare(m, ribbon(path, (0, 1, 0), 2.7), "felt", LOOK["path"], s)
    d = np.gradient(path, axis=0); d /= _len(d)[:, None]
    for side in (1, -1): bare(m, ribbon(path + np.cross(d, (0, 1, 0)) * side * 1.42 + (0, .02, 0), (0, 1, 0), .07), "felt", LOOK["neon"], s)
    for w in ([(-7, 1), (-5, 1), (-3.6, 2.4), (-2.6, 2.4)], [(-6.4, 3.4), (-4, 3.4), (-3, 4.4), (-1, 4.4)], [(4.6, -1), (6, -2.4), (7.6, -2.4)], [(4.2, 6.6), (5.2, 5.6), (7, 5.6)]): bare(m, ribbon(np.array([(x, 2.012, z_) for x, z_ in w]), (0, 1, 0), .07), "felt", "43639F", s)
    put(m, "rocket_pad", (-3.2, 2, -3.2), size=s); put(m, "rocket", (-3.2, 2.85, -3.2), size=s); at = lambda x, z_, y=2.0: (x, y, z_)
    for k, (x, z_) in enumerate(((-7.2, -.8), (-6.8, -4.0), (-5.0, -6.6), (-1.8, -7.8), (1.4, -7.6), (3.8, -6.2), (6.0, -5.2), (7.4, -2.6), (4.9, -3.2), (7.4, 1.0))): put(m, "tree_" + "abcdbcadbc"[k], at(x, z_), k * 50, g.uniform(3.4, 4.8) / 4.2, LOOK["leaves"][k * 2 % 5], s)
    for k, (x, z_) in enumerate(((-6.8, 1.6), (6.6, -4.0), (-6.9, 3.4), (2.8, -6.6))): put(m, "bush", at(x, z_), k * 70, g.uniform(.9, 1.3), LOOK["leaves"][(k + 1) % 5], s)
    for c, x, z_ in zip("abcd", (-5.6, 6.8, 6.6, -4.2), (4.6, 3.6, -.6, 6.2)): put(m, "rock_" + c, at(x, z_), g.uniform(-40, 40), size=s)
    for t in range(80):
        r, b = np.sqrt(g.uniform(.3, 1)) * R * .92, g.uniform(0, TAU); x, z_ = np.sin(b) * r, np.cos(b) * r
        if abs(x - mid(z_)) < 1.9 or np.hypot(x + 3.2, z_ + 3.2) < 3.0: continue
        if t % 5 < 3: put(m, "tuft", at(x, z_), g.uniform(0, 360), g.uniform(.8, 1.3), LOOK["tuft"], s)
        else: put(m, "flower_" + "ab"[t % 2], at(x, z_), g.uniform(0, 360), g.uniform(.9, 1.3), LOOK["flowers"][t % 2], s)
    for z_ in (6.8, 4.2, 1.6): put(m, "arrow_on", at(mid(z_), z_, 2.05), 180 + np.degrees(np.arctan2(.54 * np.cos(z_ * .34), 1)), size=s)
    put(m, "lamp", at(4.4, 5.4), size=s); put(m, "lamp", at(-2.0, 6.9), 200, size=s); Q = [(-2.6, 7.7), (-4.6, 6.7), (-6.2, 5.2)]
    for x, z_ in Q: put(m, "fence_post", at(x, z_), size=s)
    for (x0, z0), (x1, z1) in zip(Q, Q[1:]): put(m, "fence_rail", at((x0 + x1) / 2, (z0 + z1) / 2), np.degrees(np.arctan2(x1 - x0, z1 - z0)), (1, 1, np.hypot(x1 - x0, z1 - z0)), size=s)
    w = 2.9; put(m, "sign_board", at(5.4, 2.4), scale=(w - .5, 1, 1), size=s); put(m, "sign_end", at(5.4 + w / 2 - .25, 2.4), size=s); put(m, "sign_end", at(5.4 - w / 2 + .25, 2.4), 180, size=s); [put(m, "sign_post", at(5.4 + x, 2.3), size=s) for x in (-.8, .8)]
    put(m, "prop_future_crate_a", at(4.2, -.6), 15, size=s); put(m, "prop_future_crate_c", at(5.4, -.9), size=s)
    for k in range(16): p = np.array([(np.sin(t) * R * 1.05 * wob(t), 1.55, np.cos(t) * R * 1.05 * wob(t)) for t in (TAU * k / 16, TAU * (k + 1) / 16)]); d_ = p[1] - p[0]; put(m, "rim", p.mean(0), np.degrees(np.arctan2(d_[0], d_[2])), (1, 1, np.hypot(d_[0], d_[2]) / 3.6), size=s)
    V.doll(m, at(1.4, 2.6), 20, s)
