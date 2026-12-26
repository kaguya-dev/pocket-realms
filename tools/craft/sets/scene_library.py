"""The Whispering Stacks' scenery. "felt" parts of trees, fern, tuft and stars take the palette's colour (nearly white here); the rest keeps its own.
Trees are sculpted at 4.2 m, books that lie about (heap) at one unit, everything else at its real size."""
from scene_library_kit import *
from shapes import _len
DYES = {"scene_library_tree_a": {"felt": "extra"}, "scene_library_tree_c": {"felt": "extra"}, "scene_library_bush": {"felt": "extra"}, "scene_library_tuft": {"felt": "extra"}, "scene_library_bit_star": {"felt": "extra"}}      # the world colours these, however dark their folds
def leaf(m, me, s=None, mat="felt"): return add(m, me, mat, "FFFFFF", s)
def star(r, d=.22, inner=.48): return both_star(r, d, inner)
def both_star(r, d, inner): o = np.c_[outline("star", r, 5, inner), np.zeros(10)]; a = fan(o, (0, 0, r * d)); return merged([a, (lambda q: placed(q, turn=(0, 180, 0)))(a)])
# --- Trees ---------------------------------------------------------------------------------------------------
@piece("scene_library_tree_a", 500)
def tree_a(m):
    """A fir of pleated paper, like a folded lampshade, on a rolled page."""
    book(m, (1.5, .30, 1.8), (0, 0, 0), 23, WINE, lines=0); add(m, rev([(.20, .28), (.17, 1.5)], 6, 80), "paper", OLD)
    for r, y, h, n, k in ((1.28, 1.02, 1.30, 11, 0), (1.02, 1.92, 1.22, 10, .5), (.70, 2.76, 1.30, 9, .2)):
        a = (np.arange(2 * n) + k) * TAU / (2 * n); out = np.arange(2 * n) % 2 == 0; rr = np.where(out, r, r * .74); L = np.c_[np.sin(a) * rr, y + np.where(out, 0, .13), np.cos(a) * rr]; U = np.c_[np.sin(a) * rr * .12, np.full(2 * n, y + h), np.cos(a) * rr * .12]; j = np.roll(np.arange(2 * n), -1); mid = (0, y + .4, 0)
        me = soften(np.r_[L, U], np.concatenate([np.c_[np.arange(2 * n), j, j + 2 * n]]), 5); d = np.repeat(np.where(np.arange(2 * n) % 2 == 0, 1.0, .74), 3); base = np.tile(np.array(1.0), len(me[0])); fl = me[1][:, 0] * np.cos(np.arctan2(me[0][:, 0], me[0][:, 2])) - me[1][:, 2] * np.sin(np.arctan2(me[0][:, 0], me[0][:, 2])); leaf(m, me, lambda v, fl=fl, y=y, h=h: (.70 + .30 * step(-.3, .3, fl)) * (.80 + .20 * step(y, y + h, v[:, 1])))
        leaf(m, soften(np.r_[L, [mid]], np.array([(2 * n, q, p) for p, q in zip(range(2 * n), j)]), 10), lambda v: np.full(len(v), .45))
    add(m, placed(star(.30), (0, 4.25, 0), (0, 0, 8)), "brass", BRASS)
@piece("scene_library_tree_b", 560)
def tree_b(m):
    """A tower of books nobody dares to touch, reading glasses on top."""
    y = 0
    for k, (w, t, h, x, z, a, c) in enumerate(((1.75, .58, 2.15, 0, 0, 8, WINE), (1.55, .46, 1.95, .10, .02, -16, PINE), (1.60, .62, 1.80, .02, -.05, 20, OCHRE), (1.36, .42, 1.75, .18, 0, -6, NAVY), (1.30, .56, 1.60, .26, .04, 28, PINE), (1.05, .44, 1.45, .16, 0, -22, WINE))): book(m, (w, t, h), (x, y, z), a, c, lines=1, bands=2, n=3, ribbon_=OCHRE if k == 1 else None); y += t
    for s in (-1, 1): add(m, placed(rev([(.20, -.02), (.25, 0), (.20, .03)], 9, 100), (.16 + s * .27, y + .22, .30), (70, 0, 0)), "brass", BRASS)
    add(m, stick((.07, y + .24, .32), (.25, y + .24, .32), .03, 3), "brass", BRASS)
@piece("scene_library_tree_c", 460)
def tree_c(m): pot(m, .92, (0, 0, 0), PINE, 12); feather(m, 3.55, (0, .95, 0), (0, 0, -6)); add(m, tube([(.62, 1.05, .52), (.74, .7, .62), (.72, .42, .62)], [.10, .13, .07], 4, crease=100), "ceramic", INK)
@piece("scene_library_tree_d", 420)
def tree_d(m): book(m, (1.75, .50, 2.05), (0, 0, 0), -12, PINE, bands=2); book(m, (1.45, .42, 1.75), (.05, .50, 0), 24, WINE, bands=2); wax(m, (.02, .92, 0), 2.35, .46)
# --- Low things ---------------------------------------------------------------------------------------------------------
@piece("scene_library_bush", 200)
def bush(m):
    """A fern of paper strips in an ink cup."""
    add(m, rev([(.20, 0), (.29, .10), (.31, .30), (.25, .33), (0, .29)], 9, 60), "ceramic", WINE)
    for i in range(8): a = i * 2.4; far = .40 + .13 * (i % 3); t = np.linspace(0, 1, 5); d = np.array([np.sin(a), 0, np.cos(a)]); P = np.outer(t * far, d) + np.c_[0 * t, .28 + np.sin(t * np.pi * .74) * (.66 - far * .4), 0 * t]; N = np.c_[-d[0] * np.cos(t * 2), np.ones(5) * .6, -d[2] * np.cos(t * 2)]; s = .72 + .14 * (i % 3); leaf(m, both_sides(ribbon(P, N / _len(N)[:, None], np.array([.09, .15, .15, .11, .03]))), lambda v, s=s: s * (.62 + .38 * step(.25, .75, v[:, 1])))
@piece("scene_library_bush_paper", 200)
def bush_paper(m): crumple(m, .37, (0, .28, 0), 3, PAGE, 7); crumple(m, .29, (.46, .21, .16), 5, OLD, 6); crumple(m, .24, (-.40, .17, .20), 8, PAGE, 6); sheet(m, .34, .44, (.05, .02, .52), 30, OLD, 0)
@piece("scene_library_heap_a", 260)
def heap_a(m): pile(m, (0, 0, 0), 3, (1.0, .25, 1.3), 1)
@piece("scene_library_heap_b", 200)
def heap_b(m): book(m, (1.0, .32, 1.25), (0, 0, 0), 23, WINE, True); book(m, (.75, .22, .95), (.10, .32, .05), 68, OCHRE)
@piece("scene_library_heap_c", 90)
def heap_c(m): tent(m, 1.15, (0, 0, 0), PINE)
@piece("scene_library_heap_d", 120)
def heap_d(m): crumple(m, .60, (0, .50, 0), 11, PAGE, 9); sheet(m, .7, .9, (.45, .02, .4), 40, OLD, 3)
@piece("scene_library_tuft", 30)
def tuft(m):
    for a, h, l in ((.3, .34, .16), (2.3, .27, .20), (4.4, .30, .15)): d = np.array([np.sin(a), 0, np.cos(a)]); P = np.array([d * .03, d * l * .5 + (0, h, 0), d * l * 1.35 + (0, h * .84, 0)]); leaf(m, both_sides(ribbon(P, np.array([-d + (0, .4, 0), -d * .3 + (0, 1, 0), d + (0, .7, 0)]), np.array([.05, .075, .03]))), lambda v: .55 + .45 * step(0, .28, v[:, 1]))
@piece("scene_library_bit_star", 40)
def bit_star(m): leaf(m, placed(star(.19), (0, .07, 0), (-90, 0, 0)))
@piece("scene_library_bit_page", 40)
def bit_page(m): sheet(m, .40, .52, (0, .02, 0), 0, PAGE, 3)
@piece("scene_library_bit_block", 80)
def bit_block(m):
    add(m, brick((.26, .26, .26), (0, .13, 0), .035), "wood", OCHRE); g = lambda q: placed(q, (0, .264, 0), (-90, 0, 0)); A = [ribbon([(-.07, -.08, 0), (0, .09, 0), (.07, -.08, 0)], (0, 0, 1), .035), ribbon([(-.04, -.03, 0), (.04, -.03, 0)], (0, 0, 1), .03)]; add(m, g(merged(A)), "clay", WINE); add(m, placed(merged(A), (0, .13, .133)), "clay", PINE)
@piece("scene_library_bit_ball", 50)
def bit_ball(m): crumple(m, .13, (0, .10, 0), 2, PAGE, 6)
for k_, c_ in (("a", PINE), ("b", WINE), ("c", NAVY)):
    def card(m, c=c_):
        """A lending card with its stamps."""
        o = np.array([(-.44, -.60), (.44, -.60), (.475, -.56), (.475, .56), (.44, .60), (-.44, .60), (-.475, .56), (-.475, -.56)]); add(m, placed(plate(o, .014), (0, .008, 0), (-90, 0, 0)), "paper", OLD); f = lambda *p: ribbon([(x, .025, z) for x, z in p], (0, 1, 0), .035); add(m, ribbon([(-.47, .026, -.46), (.47, .026, -.46)], (0, 1, 0), .15), "clay", c); add(m, merged([f((-.36, z), (.36 if z < .3 else -.05, z)) for z in (-.18, .02, .22)]), "clay", "8A7048"); a = np.linspace(0, TAU, 8); add(m, ribbon(np.c_[.24 + np.cos(a) * .12, np.full(8, .027), .40 + np.sin(a) * .10], (0, 1, 0), .03), "clay", c)
    piece("scene_library_card_" + k_, 70)(card)
# --- Made by people --------------------------------------------------------------------------------------------------------
@piece("scene_library_lamp", 420)
def lamp(m):
    """A reading lamp that stoops like an old librarian."""
    book(m, (.70, .18, .86), (-.10, 0, 0), 17, WINE, lines=0); add(m, rev([(.21, .17), (.20, .22), (.07, .29), (.05, .5)], 7, 60), "brass", BRASS)
    m0 = curve([(-.10, .28, 0), (-.34, 1.0, 0), (-.34, 1.75, 0), (-.18, 2.32, 0), (.12, 2.50, 0), (.26, 2.36, 0)], 9); add(m, tube(m0, [.050, .045, .04], 5, crease=100), "brass", BRASS); add(m, placed(rev([(0, -.07), (.075, 0), (0, .07)], 5, 100), (-.345, 1.4, 0)), "brass", BRASS); shade(m, (.26, 1.97, 0), .46, .38, (0, 0, 5), GLASS, 10); P = curve([(.52, 2.0, .1), (.54, 1.86, .1), (.53, 1.72, .1)], 3); add(m, tube(P, [.012], 3), "brass", BRASS); add(m, placed(rev([(0, -.06), (.045, -.01), (0, .06)], 3, 100), (.53, 1.68, .1)), "clay", WINE)
for k_, r_ in (("a", ((.24, .74, PINE), (.30, .62, WINE), (.19, .84, NAVY), (.27, .70, OCHRE), (.22, .76, WINE), (.26, .64, PINE))), ("b", ((.28, .66, WINE), (.20, .82, PINE), (.30, .72, OCHRE), (.22, .60, NAVY), (.26, .80, PINE), (.20, .68, PLUM)))):
    def row_(m, r=r_):
        """Books between two brass ends; it runs along z."""
        x = -.80
        for t, h, c in r: stand(m, (t, h, .48), (0, 0, x + t / 2), c, 90, lines=0, bands=1, n=2); x += t + .012
        for s in (-1, 1): add(m, brick((.50, .60, .07), (0, .30, s * .98), .02), "brass", BRASS); add(m, brick((.50, .05, .26), (0, .025, s * .86), 0), "brass", BRASS)
    piece("scene_library_row_" + k_, 480)(row_)
@piece("scene_library_bridge_part", 60)
def bridge_part(m):
    """Half a metre of woven bookmark, 3.3 m wide, along z."""
    add(m, brick((3.3, .12, .5), (0, -.03, 0), 0), "felt", WINE)
    for s in (-1, 1): add(m, ribbon([(s * 1.42, .034, -.25), (s * 1.42, .034, .25)], (0, 1, 0), .15), "felt", BRASS)
    add(m, merged([ribbon([(x, .033, -.16), (x + .12 * d, .033, 0), (x, .033, .16)], (0, 1, 0), .05) for x, d in ((-1.0, 1), (-.5, -1), (.5, 1), (1.0, -1))]), "felt", "B04C5E")
@piece("scene_library_bridge_star", 24)
def bridge_star(m): add(m, fan(np.c_[outline("star", .42, 5, .5)[:, 0], np.full(10, .042), -outline("star", .42, 5, .5)[:, 1]], (0, .05, 0), (0, 1, 0)), "felt", BRASS)
@piece("scene_library_bridge_fringe", 90)
def bridge_fringe(m): add(m, merged([ribbon([(x, .045, 0), (x + .02, .05, .32), (x - .02, .02, .55)], (0, 1, 0), .16) for x in np.linspace(-1.5, 1.5, 11)]), "felt", BRASS, lambda v: .82 + .18 * (np.round(v[:, 0] / .3) % 2))
@piece("scene_library_bridge_post", 110)
def bridge_post(m): add(m, rev([(.17, -.12), (.17, .06), (.07, .12), (.06, .46), (.09, .50), (.06, .54), (.055, .86), (.13, .96), (.11, 1.06), (0, 1.16)], 6, 70), "brass", BRASS)
@piece("scene_library_bridge_rope", 60)
def bridge_rope(m): z = np.linspace(-1.2, 1.2, 7); add(m, tube(np.c_[0 * z, -.22 * (1 - (z / 1.2) ** 2), z], [.06], 4, crease=100), "felt", PINE)
@piece("scene_library_globe_stand", 200)
def globe_stand(m): add(m, rev([(.31, 0), (.29, .10), (.09, .16)], 9, 60), "wood", WALNUT); add(m, rev([(.07, .15), (.05, .66)], 6), "brass", BRASS); a = np.linspace(.41, .41 + np.pi, 9); add(m, tube(np.c_[-np.sin(a) * .43, 1.1 + np.cos(a) * .43, 0 * a], [.034], 5, crease=100), "brass", BRASS)
LAND = lambda d: noise3(d)
def noise3(d): return np.sin(d[:, 0] * 3.1 + 1.7 * np.sin(d[:, 1] * 2.3 + 1)) + np.sin(d[:, 2] * 3.4 + 1.3 * np.sin(d[:, 0] * 2.1)) * .9 + np.sin(d[:, 1] * 4.1 + d[:, 2] * 2.0) * .5
def split(P, f, level):
    """Flat polygons cut along f = level: (below, above)."""
    lo, hi = [], []
    for p in P:
        q = f(p) - level; a, b = [], []
        for k in range(len(p)):
            n = (k + 1) % len(p); (a if q[k] <= 0 else b).append(p[k])
            if (q[k] <= 0) != (q[n] <= 0): c = p[k] + (p[n] - p[k]) * (q[k] / (q[k] - q[n])); a.append(c); b.append(c)
        if len(a) > 2: lo.append(np.array(a))
        if len(b) > 2: hi.append(np.array(b))
    return lo, hi
def earth(m, r, sides, mat="clay", names=False):
    """Sea, beach and land; every coast is a clean cut, not a blur."""
    n = sides // 2; v, _, t = rev([(np.cos(a) * r, np.sin(a) * r) for a in np.linspace(-np.pi / 2, np.pi / 2, n + 1)], sides, 180); f = lambda p: noise3(np.asarray(p) / _len(np.asarray(p))[:, None]); P = [v[k] for k in t if len({tuple(np.round(q, 6)) for q in v[k]}) == 3]
    P, ice = split(P, lambda p: np.abs(p[:, 1]) / r, .90); sea, rest = split(P, f, .16); sand, land = split(rest, f, .26)
    for polys, c in ((sea, "2F7C86"), (sand, "E3C98C"), (land, "5E9048"), (ice, OLD)):
        if polys: V = np.concatenate(polys); o = np.cumsum([0] + [len(p) for p in polys[:-1]]); T = np.array([(a, a + k, a + k + 1) for a, p in zip(o, polys) for k in range(1, len(p) - 1)]); A = np.linalg.norm(np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]), axis=1); m.add((V, V / _len(V)[:, None], T[A > 1e-7 * r]), mat, c)
    add(m, merged([placed(rev([(0, -r * .12), (r * .12, 0), (0, r * .12)], 6, 100), (0, r * s, 0)) for s in (-1, 1)]), "brass", BRASS)
@piece("scene_library_globe_small", 420)
def globe_small(m): earth(m, .34, 12)
@piece("scene_library_bunting", 260)
def bunting(m):
    """8.2 m along z: paper stars and little books on a string."""
    z = np.linspace(-4.1, 4.1, 11); y = -.7 * (1 - (z / 4.1) ** 2); add(m, tube(np.c_[0 * z, y, z], [.02], 3, crease=100), "knit", OLD)
    for j in range(1, 6):
        p = np.array([0, -.7 * (1 - ((-4.1 + 8.2 * j / 6) / 4.1) ** 2) - .27, -4.1 + 8.2 * j / 6])
        if j % 2: add(m, placed(star(.28), p, (12 * (-1) ** j, 90, 0)), "glow" if j == 3 else "paper", LAMP if j == 3 else BRASS)
        else: add(m, placed(brick((.09, .34, .44), (0, 0, 0), 0), p), "leather", (WINE, PINE)[j // 2 % 2]); add(m, placed(brick((.055, .30, .47), (0, 0, 0), 0), p), "paper", PAGE)
for k_, h_ in (("a", 4.3), ("b", 5.0)): piece("scene_library_wall_" + k_, 1000)(lambda m, h=h_, k=k_: case(m, 3.0, h, .7, 4, (0, 0, 0), 5 if k == "a" else 9, (.4, 2) if k == "b" else None))
@piece("scene_library_rail", 90)
def rail(m): add(m, brick((.34, .42, 1.0), (0, .12, 0), 0), "wood", WALNUT); add(m, brick((.50, .11, 1.0), (0, .36, 0), 0), "wood", "9A6240"); add(m, brick((.02, .10, .9), (.178, .14, 0), 0), "brass", BRASS); add(m, brick((.02, .10, .9), (-.178, .14, 0), 0), "brass", BRASS)
@piece("scene_library_rail_post", 70)
def rail_post(m): add(m, rev([(.26, -.1), (.27, .46), (.20, .56), (.12, .60), (.16, .72), (0, .86)], 7, 60), "brass", BRASS)
# --- Left lying about ----------------------------------------------------------------------------------------------------------
@piece("scene_library_stray_a", 60)
def stray_a(m): tent(m, .50, (0, 0, 0), WINE)
@piece("scene_library_stray_b", 220)
def stray_b(m): pot(m, .25, (0, 0, 0), NAVY, 9)
@piece("scene_library_stray_c", 240)
def stray_c(m): cup(m, (0, 0, 0), .24)
@piece("scene_library_stray_d", 170)
def stray_d(m):
    for s in (-1, 1): add(m, placed(rev([(.14, -.02), (.185, 0), (.14, .03)], 9, 100), (s * .21, .18, 0), (72, 0, 0)), "brass", BRASS); add(m, stick((s * .38, .20, 0), (s * .35, .03, -.55), .022, 3), "brass", BRASS)
    add(m, stick((-.05, .21, .02), (.05, .21, .02), .024, 3), "brass", BRASS)
@piece("scene_library_stray_e", 110)
def stray_e(m): book(m, (.56, .16, .72), (0, 0, 0), 17, PINE, True)
@piece("scene_library_stray_f", 190)
def stray_f(m): wax(m, (0, 0, 0), .44, .10, 7)
from scene_library_marks import *
