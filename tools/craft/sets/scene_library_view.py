"""Not shipped: The Whispering Stacks' pieces together, coloured as the game will colour them."""
from scene_library import *
from shapes import _len
import scene_haunted_view as H, scene_forest_view as V
PAL = dict(grass="2F5A48", lip="8C7A4C", tuft="5E9470", path="9A8A60", soil="6E2C40"); SEEN = {}
def put(m, name, by=(0, 0, 0), yaw=0.0, scale=1.0, leaf=None, size=1.0, turn=None):
    if name not in SEEN: p = Piece(name, 0); PIECES["scene_library_" + name][0](p); SEEN[name] = p.parts
    for p in SEEN[name]:
        me = placed((p["v"], p["n"], p["i"]), by, turn or (0, yaw, 0), scale); c = p["c"] * rgb(leaf) if leaf and p["mat"] == "felt" else p["c"]; m.add((me[0] * size, me[1], me[2]), V.SMOOTH.get(p["mat"], p["mat"]), "FFFFFF", tint=lambda v, c=c: c)
def row(m, things, size, z=0.0):
    x = -sum(t[1] for t in things) / 2
    for name, w, *leaf in things: put(m, name, (x + w / 2, 0, z), leaf=leaf[0] if leaf else None, size=size, yaw=leaf[1] if len(leaf) > 1 else 0); x += w
for k_, l_ in (("a", ("globe", "ladder")), ("b", ("drawers", "atlas")), ("c", ("ink", "castle")), ("d", ("overdue", "corner"))):
    def f(m, l=l_):
        for x, n in zip((-3.2, 3.2), l):
            put(m, n, (x, 0, 0), size=.24)
            if n == "globe": put(m, "globe_ball", (x, 2.62, 0), size=.24, turn=(0, 40, 23))
            if n == "ladder": put(m, "ladder_steps", (x - 1.3, 0, .98), size=.24)
            if n == "castle": put(m, "flag", (x, 5.0, -1.06), size=.24)
        V.doll(m, (0, 0, 2.6), 0, .24)
    piece("zz_library_marks_" + k_, 99999)(f)
@piece("zz_library_small", 99999)
def v_small(m):
    row(m, [("bush", .9, "5E9A62"), ("bush_paper", 1.2), ("heap_a", 1.4), ("heap_b", 1.5), ("heap_c", 1.6), ("heap_d", 1.5)], .5, -1.6); row(m, [("stray_" + c, .8) for c in "abcdef"] + [("bit_star", .5, BRASS), ("bit_page", .5), ("bit_block", .5), ("bit_ball", .4), ("tuft", .6, "5E9470")], .5, 0); row(m, [("row_a", 2.3, None, 90), ("lamp", 1.3), ("globe_stand", 1.2), ("card_a", 1.2), ("card_b", 1.2), ("blank", 2.4)], .5, 1.6)
@piece("zz_library_view", 999999)
def v_view(m):
    s = .15; g = np.random.default_rng(7); R = 9.0; wob = lambda a: 1 + .05 * np.sin(a * 3 + 1) + .03 * np.sin(a * 5); n = 64; a = np.arange(n) * TAU / n; L = lambda r, y: np.c_[np.sin(a) * r * wob(a), np.full(n, y), np.cos(a) * r * wob(a)]
    for r0, y0, r1, y1, c in ((R * .93, .3, R * 1.03, 1.3, PAL["soil"]), (R * 1.03, 1.25, R * 1.02, 1.85, PAL["grass"]), (R * 1.02, 1.85, R * .97, 2.0, PAL["lip"])): V.bare(m, skin([L(r0, y0), L(r1, y1)], 60), "felt", c, s)
    V.bare(m, fan(L(R * .97, 2.0), (0, 2.0, 0), (0, 1, 0)), "felt", PAL["grass"], s); z = np.linspace(8.6, -1, 14); V.bare(m, ribbon(np.c_[1.6 * np.sin(z * .34) + 1.0, np.full(14, 2.015), z], (0, 1, 0), 2.7), "felt", PAL["path"], s)
    far = lambda x, z: np.abs(x - 1.6 * np.sin(z * .34) - 1.0); at = lambda x, z, y=2.0: (x, y, z); put(m, "castle", at(-2.2, -3.2), 10, size=s); put(m, "flag", at(-2.4, -4.24, 7.0), size=s)
    for k, (x, z_) in enumerate(((-7.0, -1.2), (-6.4, -4.2), (-4.4, -7.2), (1.4, -7.6), (3.9, -6.2), (6.0, -4.9), (7.4, -2.2), (-7.4, 2.0))): put(m, "tree_" + "abacadba"[k], at(x, z_), 40 * (k % 3 - 1), g.uniform(3.4, 5) / 4.2, ("3F8A5E", "9C3A52", "3F8A5E", "C79A4A")[k % 4] if k != 3 else "9C3A52", s)
    for k, (x, z_) in enumerate(((-6.4, .6), (5.4, -3.0), (7.4, 1.2), (-6.4, 3.9))): put(m, ("bush", "heap_b", "bush_paper", "heap_a")[k], at(x, z_), 20 * k, 1.1, "5E9A62", s)
    for t in range(110):
        r, b = np.sqrt(g.uniform()) * R * .93, g.uniform(0, TAU); x, z_ = np.sin(b) * r, np.cos(b) * r
        if far(x, z_) < 1.7 or np.hypot(x + 2.2, z_ + 3.0) < 3.2: continue
        put(m, "tuft" if t % 10 < 7 else ("bit_star", "bit_page", "bit_block")[t % 3], at(x, z_), g.uniform(0, 360), g.uniform(.8, 1.35), (PAL["tuft"], BRASS)[t % 10 >= 7], s)
    for k, z_ in enumerate((7.4, 6.0, 4.5, 2.9, 1.3)): put(m, "card_" + "abc"[k % 3], at(1.6 * np.sin(z_ * .34) + 1.0 + .5 * (-1) ** k, z_, 2.03), k * 20, size=s)
    put(m, "lamp", at(4.6, 1.2), -20, size=s); put(m, "stray_c", at(-1.2, 4.6), size=s); put(m, "stray_f", at(3.6, 6.4), size=s); put(m, "row_a", at(-3.4, 7.2), 65, size=s); V.doll(m, at(1.2, 2.2), 20, s)
