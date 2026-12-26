"""Dicey Heights' scenery: a games evening on a big table. Trees are sculpted at 4.2 m, dice at one unit, all else at its real size.
In trees, bush, flowers and tuft "felt" takes the palette's colour, the rest keeps its own."""
from scene_table_kit import *
from shapes import _len
LEAF = "FFFFFF"
def leaf(m, me, shade=None): return add(m, me, "felt", LEAF, shade)

# --- What grows -------------------------------------------------------------------------------------------------
@piece("scene_table_tree_a", 500)
def fir(m):                                                           # a model tree: flocked skirts on a paint-black foot, frost from a dry brush
    mini_foot(m, .95, sides=10); add(m, rev([(.17, .2), (.13, 1.2)], 6), "wood", OAK); st = []
    for k, (y, R, h, n) in enumerate(((.75, 1.32, 1.35, 11), (1.70, 1.05, 1.30, 11), (2.60, .76, 1.45, 11))):
        w = lambda a, k=k, R=R: (np.where(np.arange(len(a)) % 2, .90, 1.06), np.where(np.arange(len(a)) % 2, .10, -.04) * R)
        me = skin([loop(R * .45, y + .20, 11), loop(R, y, 22, w, turn=k), loop(R * .55, y + h * .5, 11, turn=k), loop(0, y + h, 1)], 100); leaf(m, me, lambda v, y=y, h=h: .64 + .36 * step(y - .1, y + h * .7, v[:, 1]))
        for j in range(11):
            if j % 2: continue
            a = j * TAU / 11 + k; o = np.array([np.sin(a), .75, np.cos(a)]); o /= np.linalg.norm(o); d = np.array([np.sin(a), 0, np.cos(a)]); s = np.array([d[2], 0, -d[0]]); p = d * R * .86 + (0, y + .22, 0) + o * .09; st.append(ribbon([p - s * .17, p + s * .17], o, .10))
    add(m, merged(st), "wood", "F3F0E4"); add(m, placed(plate(outline("star", .34, 5, .5), .07), (0, 4.16, 0)), "wood", BRASS)
@piece("scene_table_tree_b", 500)
def chips(m):                                                         # chunky counters, stacked by somebody who is winning
    y = 0; g = np.random.default_rng(5)
    for k in range(6):
        h = .50; by = np.array([.10 * np.sin(k * 1.9) + .035 * k, y, .08 * np.cos(k * 2.3)]); R = .84 - .02 * (k % 2); T = (0, k * 23, 0); me = rev([(R, .0), (R, h - .07), (R * .93, h - .01)] + ([(0, h)] if k == 5 else [(R * .70, h - .005)]), 10, 50); y += h
        if k % 3 == 2: add(m, placed(me, by, T), "wood", IVORY, lambda v, b=by: .72 + .28 * step(b[1], b[1] + .2, v[:, 1]))
        else: leaf(m, placed(me, by, T), lambda v, b=by: .66 + .34 * step(b[1], b[1] + .25, v[:, 1]))
        q = [ribbon([(np.sin(a) * (R * .985), .05, np.cos(a) * (R * .985)), (np.sin(a) * (R * .985), h - .05, np.cos(a) * (R + .012))], (np.sin(a), 0, np.cos(a)), .26) for a in np.arange(5) * TAU / 5 + TAU / 20]; add(m, placed(merged(q), by, T), "wood", OAK if k % 3 == 2 else IVORY)
    add(m, placed(rev([(.60, 0), (.55, .035)], 12, 50), by + (0, .495, 0)), "wood", IVORY); add(m, placed(flat(ring_of(12, .56)), by + (0, .535, 0), (-90, 0, 0)), "wood", IVORY); put_sign(m, 1, .44, by + (0, .56, 0), (-90, 0, 0), OAK)
@piece("scene_table_tree_c", 500)
def hand(m):                                                          # five cards in a wooden rack: a bad hand, held up high
    add(m, brick((2.3, .42, .95), (0, .21, 0), .07), "wood", PINE, Y0(0, .4)); add(m, brick((2.36, .12, 1.0), (0, .10, 0), 0), "wood", OAK)
    for i in range(5):
        a = (2 - i) * 17; z = -.24 + i * .115; R = euler((-6, 0, a)); c = np.array([0, .30, z]) + R @ np.array([0, 2.15, 0]); w = 1.42; h = 2.15; P = card_poly(w, h); g = lambda q: placed(q, c, (-6, 0, a)); add(m, g(plate(P, .035)), "wood", IVORY)
        leaf(m, g(flat(card_poly(w * .86, h * .90), .046))); add(m, g(flat(card_poly(w * .70, h * .79), .058)), "wood", IVORY)
        s, b = sign(i, .40); s = g(placed(s, (0, .10 if i != 2 else 0, .072)))
        if i % 2: add(m, s, "wood", INK)
        else: leaf(m, s)
        if b is not None: add(m, g(placed(b, (0, .10 if i != 2 else 0, .072))), "wood", IVORY)
@piece("scene_table_tree_d", 500)
def big_pawn(m):                                                      # a pawn dipped in paint, with a paper crown somebody promoted it with
    pawn(m, 3.55, LEAF, sides=12, mat="felt", head=6); n = 7; w = lambda a: (1, np.where(np.arange(2 * n) % 2, .30, -.02)); add(m, both_sides(skin([loop(.50, 3.22, 2 * n), loop(.56, 3.48, 2 * n, w)], 30)), "wood", "F2C14A")
@piece("scene_table_bush", 200)
def shrub(m):                                                         # lichen on a miniature's foot
    B = [((0, .40, 0), .44, 1.0, "small"), ((.36, .28, .14), .31, .92, "small")]; add(m, rev([(.62, 0), (.62, .07), (.55, .12), (0, .14)], 10, 40), "wood", INK)
    for c, r, t, n in B: me, d = pom(c, r, n, .12, .88, (15, 70 * r, 0), .66, [], .0); leaf(m, me, lambda v, q=d * t: q)
    add(m, merged([placed(rev([(.045, -.03), (.035, .035), (0, .05)], 5, 100), p) for p in ((.12, .72, .28), (-.22, .55, .36), (.42, .50, .36))]), "wood", BRASS)
@piece("scene_table_bush_tokens", 200)
def tokens(m):                                                        # counters that fell over
    for i in range(4):
        a = i * 2.4; c = np.array([np.sin(a), 0, np.cos(a)]) * (.10 + i * .12) + (0, .06 + (3 - i) * .115, 0); T = (4 + 9 * (i == 3) - 60 * (i == 3), i * 60, 5 * i); c = c + ((0, .20, .15) if i == 3 else (0, 0, 0)); me = placed(rev([(.29, -.06), (.31, -.03), (.31, .03), (.28, .06), (0, .06)], 7, 45), c, T)
        if i % 2: add(m, me, "wood", IVORY)
        else: leaf(m, me, None if i else (lambda v: np.full(len(v), .9)))
@piece("scene_table_tuft", 20)
def tuft(m):
    v, t, c = [], [], []
    for i in range(5):
        a = i * 1.9 + .3; w = np.array([np.cos(a), 0, np.sin(a)]); s = np.array([-w[2], 0, w[0]]); h = .22 + .045 * i; b = len(v); v += [w * .03 - s * .055, w * .03 + s * .055, w * .17 + (0, h, 0)]; c += [.72, .72, 1.0]; t += [(b, b + 1, b + 2)]
    v = np.array(v, float); add(m, (v, np.tile((0, 1.0, 0), (len(v), 1)), np.array(t)), "felt", LEAF, lambda _: np.array(c))
# Small wooden things in the palette's flower colours.
@piece("scene_table_flower_a", 60)
def bit_cube(m): leaf(m, brick((.25, .25, .25), (0, .125, 0), .03), Y0(0, .2))
@piece("scene_table_flower_b", 60)
def bit_house(m): P = [(-.15, 0), (.15, 0), (.15, .20), (0, .36), (-.15, .20)]; leaf(m, plate(P, .13, .02), Y0(0, .25)); add(m, flat([(-.045, 0), (.045, 0), (.045, .11), (-.045, .11)], .136), "wood", OAK)
@piece("scene_table_flower_c", 90)
def bit_pawn(m): leaf(m, rev([(.10, 0), (.105, .03), (.04, .15), (.035, .21), (.075, .23), (.035, .25)], 6, 80), Y0(0, .2)); leaf(m, rev([(.03, .24), (.075, .30), (.05, .37), (0, .385)], 6, 120))
@piece("scene_table_flower_d", 90)
def bit_star(m): leaf(m, placed(plate(outline("star", .19, 5, .55), .055), (0, .16, 0), (-12, 0, 0)))
def lie(m, k):
    if k == 0: die(m, .95, (0, .475, 0), (0, 17, 0), n=6)
    if k == 1: die(m, .78, (-.30, .39, 0), (0, 12, 0), NAVY, IVORY, (1, 2, 4), 5, {1: 3}); die(m, .58, (.48, .29, .28), (0, 48, 0), "F0E0BE", PLUM, (1, 2), 5, {1: 6})
    if k == 2: die(m, .84, (0, .42, 0), (0, 34, 0), IVORY, INK, (2, 3), 5, {2: 4}); die(m, .58, (.05, 1.13, 0), (0, 8, 0), PLUM, IVORY, (1, 2), 5, {1: 5})
    if k == 3:                                                        # one with more sides than most
        me = rev([(0, .0), (.44, .20), (.54, .56), (.30, .95), (0, .98)], 6, 20); add(m, me, "wood", MOSS, Y0(0, .8, .66)); a, _ = sign(1, .20); add(m, placed(a, (0, .99, 0), (-90, 0, 0)), "wood", IVORY)
        for j in range(3): q = (j - 1 + .5) * TAU / 6; o = np.array([np.sin(q), .55, np.cos(q)]); o /= np.linalg.norm(o); add(m, facing(sign((0, 3, 2)[j], .15)[0], (np.sin(q) * .392, .755, np.cos(q) * .392), o), "wood", IVORY)
for k_, l_ in enumerate("abcd"): piece("scene_table_dice_" + l_, 200)(lambda m, k=k_: lie(m, k))

# --- What people made ---------------------------------------------------------------------------------------------
SPACE = [(IVORY, None), (SKY, 0), (IVORY, None), ("B092CE", 1), (IVORY, None), ("94C896", 2)]
def space(m, k):                                                      # squares of card, sewn down at the edge
    c, s = SPACE[k]; add(m, brick((1.54, .10, 1.18), (0, 0, 0), .0), "wood", c, lambda v: np.full(len(v), .80)); add(m, placed(flat(card_poly(1.38, 1.02, .10)), (0, .056, 0), (-90, 0, 0)), "wood", c)
    if s is not None: a, b = sign(s + 1, .33); add(m, placed(a, (0, .062, 0), (-90, 0, 0)), "wood", IVORY)
    else: add(m, merged([ribbon([(x, .061, z), (x + .20, .061, z)], (0, 1, 0), .035) for x in (-.55, -.10, .35) for z in (-.42, .42)]), "wood", "C9A878")
for k_ in range(6): piece(f"scene_table_space_{k_}", 60)(lambda m, k=k_: space(m, k))
@piece("scene_table_lamp", 350)
def lamp(m):                                                          # a reading lamp: a spool, a pencil, a green felt shade
    spool(m, .38, .42, PLUM, 9); pencil(m, 2.2, .085, NAVY, 6, False, (0, .3, 0)); w = lambda a: (np.where(np.arange(len(a)) % 2, .965, 1.0), 0)
    add(m, rev([(.60, 2.06), (.62, 2.12), (.30, 2.62), (.13, 2.70), (0, 2.72)], 14, 60, w), "felt", FELTG, Y0(2.0, 2.5, .72)); add(m, rev([(.625, 2.05), (.64, 2.09), (.60, 2.15)], 14, 60), "wood", BRASS); add(m, placed(rev([(0, -.09), (.09, 0), (0, .10)], 6, 100), (0, 2.80, 0)), "wood", BRASS)
    add(m, rev([(0, 2.03), (.57, 2.09)], 12, 100), "glow", "FFD98A"); add(m, rev([(0, 1.88), (.13, 1.96), (.13, 2.07)], 8, 100), "glow", "FFEBB0")
for n_, c_ in (("navy", NAVY), ("ivory", IVORY), ("plum", PLUM), ("brass", BRASS)):
    piece("scene_table_fence_" + n_, 200)(lambda m, c=c_: pawn(m, .95, c, sides=7, ring_=None, head=4))
    piece("scene_table_bridge_" + n_, 60)(lambda m, c=c_: pencil(m, 1.75, .115, c, 5, True, (0, -.5, 0)))
@piece("scene_table_cord", 60)
def cord(m): t = np.linspace(-1, 1, 6); add(m, tube(np.c_[0 * t, .60 - .10 * (1 - t * t), t * .5], [.04], 4, crease=100), "knit", "F0D9A8")
@piece("scene_table_bridge_rope", 60)
def rope(m): t = np.linspace(-1, 1, 6); add(m, tube(np.c_[0 * t, -.16 * (1 - t * t), t * 1.2], [.038], 4, crease=100), "knit", "F0D9A8")
@piece("scene_table_bridge_plank", 60)
def plank(m): add(m, brick((3.4, .17, .98), cut=.05), "wood", IVORY, lambda v: .70 + .30 * step(-.09, .07, v[:, 1])); add(m, ribbon([(0, .091, -.40), (0, .091, .40)], (0, 1, 0), .06), "wood", OAK)
for k_ in range(1, 7): piece(f"scene_table_pips_{k_}", 60)(lambda m, k=k_: add(m, merged([placed(flat(ring_of(6, .10) + np.array(q) * .27), (0, .091, 0), (-90, 0, 0)) for q in PIPS[k]]), "wood", INK))
WHEEL = [NAVY, IVORY, PLUM, SKY, BRASS, IVORY]
@piece("scene_table_spin_stand", 260)
def spin_stand(m):
    mini_foot(m, .34, sides=8); add(m, stick((0, .05, 0), (0, .9, 0), .06, 6), "wood", PINE); g = lambda q: placed(q, (0, 1.4, 0), (90, 0, 0)); add(m, g(rev([(.56, -.06), (.64, -.05), (.64, .03), (.56, .04)], 14, 50)), "wood", OAK); add(m, placed(flat(ring_of(14, .58)), (0, 1.4, -.05), (0, 180, 0)), "wood", OAK)
    for k in range(6): a = np.linspace(k, k + 1, 4) * TAU / 6; add(m, flat(np.r_[[(0, 0)], np.c_[np.cos(a), np.sin(a)] * .57] + [0, 1.4], .035), "wood", WHEEL[k])
@piece("scene_table_spin_arrow", 90)
def spin_arrow(m): add(m, plate([(-.045, -.30), (.045, -.30), (.045, .24), (.15, .24), (0, .52), (-.15, .24), (-.045, .24)], .02), "wood", INK); add(m, placed(rev([(.10, 0), (.07, .05), (0, .06)], 8, 60), (0, 0, .02), (90, 0, 0)), "wood", BRASS)
@piece("scene_table_bunting", 270)
def bunting(m):                                                       # 8.2 m along z, cards on a washing line
    t = np.linspace(-1, 1, 9); y = lambda q: -.70 * (1 - q * q); add(m, tube(np.c_[0 * t, y(t), t * 4.1], [.035], 3, crease=100), "knit", "F0D9A8")
    for k in range(6):
        q = (k + 1) / 7 * 2 - 1; c = np.array([0, y(q) - .37, q * 4.1]); T = (9 * np.sin(k * 2.1), 90, 0); P = card_poly(.52, .74); s = sign(k, .15)[0]
        add(m, placed(merged([flat(P, .012), placed(flat(P, .012), turn=(0, 180, 0))]), c, T), "wood", IVORY); add(m, placed(merged([placed(s, (0, 0, .024)), placed(s, (0, 0, -.024), (0, 180, 0))]) if k % 2 else placed(s, (0, 0, .024)), c, T), "wood", (NAVY, PLUM, FELTG)[k % 3])
@piece("scene_table_frame", 40)
def frame(m): add(m, brick((.34, .56, 1.0), (0, 0, 0), 0), "wood", OAK, lambda v: .72 + .28 * step(-.3, .3, v[:, 1])); add(m, brick((.54, .11, 1.0), (0, .30, 0), 0), "wood", "A46A48")
@piece("scene_table_frame_post", 80)
def frame_post(m): add(m, rev([(.32, -.3), (.32, .38), (.24, .47), (0, .52)], 8, 45), "wood", BRASS, Y0(-.3, .4))

# --- Left lying about ------------------------------------------------------------------------------------------------
@piece("scene_table_stray_a", 90)
def stray_card(m): card(m, .82, (0, .04, 0), (-88, 0, 0), 0, PLUM, both=False, frame=SKY)
@piece("scene_table_stray_b", 300)
def stray_dominoes(m):
    for k in range(3): domino(m, .64, ((k - 1) * .13, .32, .34 - k * .30), (0, 11 * (k - 1), 0), 1 + k, 4 - k, n=5)
@piece("scene_table_stray_c", 200)
def stray_glass(m):                                                   # a little sand timer
    for y in (0, .86): add(m, rev([(.27, y), (.28, y + .03), (.28, y + .10), (.25, y + .13), (0, y + .13)], 8, 45), "wood", PINE)
    add(m, rev([(.18, .12), (.20, .30), (.045, .49), (.20, .68), (.18, .87)], 7, 100), "wood", "CDE6EC"); add(m, rev([(.205, .13), (.21, .24), (.06, .40)], 8, 100), "wood", "E58FB4")
@piece("scene_table_stray_d", 120)
def stray_button(m): add(m, placed(rev([(.33, -.06), (.36, 0), (.33, .06), (.25, .035), (0, .035)], 11, 45), (0, .30, 0), (72, 0, 0)), "wood", "5DA9C2"); add(m, placed(merged([placed(flat(ring_of(5, .055) + [x * .10, z * .10], .045)) for x in (-1, 1) for z in (-1, 1)]), (0, .30, 0), (-18, 0, 0)), "wood", INK)
@piece("scene_table_stray_e", 120)
def stray_jigsaw(m): jigsaw(m, .58, (0, .36, 0), (-22, 0, 8), FELTG)
@piece("scene_table_stray_f", 60)
def stray_pencil(m): pencil(m, 1.3, .11, NAVY, 6, True, (-.6, .11, 0), (0, 0, -90))
@piece("scene_table_stray_g", 180)
def stray_die(m): die(m, .44, (0, .22, 0), (0, 23, 0), SKY, INK, (1, 2, 3), 6, {1: 4, 2: 1})
@piece("scene_table_stand", 300)
def stand(m):                                                         # the cushion the last piece turns above
    add(m, rev([(.95, 0), (.95, .16), (.86, .22), (.62, .25), (.60, .36)], 14, 45), "wood", PINE, Y0(0, .2)); add(m, rev([(.60, .34), (.70, .43), (.60, .53), (0, .50)], 14, 100), "felt", PLUM, Y0(.3, .5)); add(m, rev([(.70, .42), (.73, .435), (.70, .455)], 14, 100), "wood", BRASS)
@piece("scene_table_last_piece", 130)
def last_piece(m): jigsaw(m, .95, (0, 0, 0), (0, 0, 0), BRASS, half=.08, n=7)
@piece("scene_table_mug", 800)
def mug(m):                                                           # radius 1: the dressing scales it. A knitted cosy round the cocoa
    add(m, rev([(1.5, 0), (1.5, .07), (1.42, .09), (0, .09)], 16, 45), "wood", PINE); w = lambda a: (np.where(np.arange(len(a)) % 2, .96, 1.02), 0)
    add(m, rev([(.86, .09), (.98, .25), (1.0, 1.9), (.95, 1.95), (.88, 1.90), (.86, 1.70)], 16, 60), "wood", NAVY, Y0(0, 1.2)); add(m, rev([(1.02, .42), (1.08, .50), (1.08, 1.45), (1.02, 1.52)], 20, 60, w), "knit", IVORY, Y0(.3, 1.3, .8)); add(m, rev([(1.10, .84), (1.13, .90), (1.13, 1.06), (1.10, 1.12)], 20, 60, w), "knit", PLUM)
    add(m, rev([(.87, 1.70), (.4, 1.73), (0, 1.72)], 16, 100), "wood", "7C4630"); a = np.linspace(.1, np.pi - .1, 7); add(m, tube(np.c_[.94 + np.sin(a) * .62, 1.05 + np.cos(a) * .55, 0 * a], [.14], 6, crease=100), "wood", NAVY)
    for i in range(4): a = i * 1.8; add(m, brick((.34, .28, .34), (np.sin(a) * .45, 1.78, np.cos(a) * .45), .07, (8, i * 40, 9)), "felt", "FFF1E2")
@piece("scene_table_cookies", 420)
def cookies(m):
    for i in range(3):
        c = np.array([.05 * np.sin(i * 2), .10 + i * .20, .05 * np.cos(i * 3)]); add(m, placed(rev([(.46, -.09), (.52, -.02), (.42, .07), (0, .10)], 11, 100, lambda a, i=i: (1 + .04 * np.sin(a * 3 + i), 0)), c), "wood", "D9A05E", Y0(c[1] - .1, c[1] + .08))
        add(m, placed(merged([placed(rev([(.075, 0), (.05, .05), (0, .06)], 5, 100), (np.sin(k * 2.4 + i) * (.15 + .045 * k), .085 - .006 * k, np.cos(k * 2.4 + i) * (.15 + .045 * k))) for k in range(6 if i == 2 else 3, -1, -1)]), c), "wood", OAK)

# --- Small life, and far away ---------------------------------------------------------------------------------------------
@piece("scene_table_wing", 24)
def wing(m):                                                          # half a folded card, along +x; mirrored by turning it
    v = lambda x0, x1, z, y: np.array([(x0, y, z), (x1, y, z), (x1, y, -z), (x0, y, -z)], float); quad = lambda q, n=1: (q, np.tile((0, 1.0, 0), (4, 1)), np.array([(0, 1, 2), (0, 2, 3)]))
    add(m, both_sides(quad(v(0, .30, .22, 0))), "wood", IVORY); add(m, quad(v(.05, .25, .16, .006)), "wood", PLUM); a = v(.10, .20, .06, .010); a[:, 2] *= 1.2; add(m, quad(a), "wood", BRASS)
@piece("scene_table_walker_a", 170)
def walker_a(m): pawn(m, .5, SKY, sides=7, ring_=None, head=4)
@piece("scene_table_walker_b", 170)
def walker_b(m): pawn(m, .5, BRASS, sides=7, ring_=None, head=4)
@piece("scene_table_clock", 420)
def clock(m):                                                         # a chess clock, late as always
    add(m, brick((1.05, .56, .30), (0, .34, 0), .05), "wood", PINE, Y0(0, .5)); add(m, brick((1.16, .08, .38), (0, .05, 0), 0), "wood", OAK)
    for s, a in ((-1, .9), (1, -2.2)):
        c = np.array([s * .25, .35, .15]); add(m, placed(rev([(.215, 0), (.215, .035), (.18, .04)], 12, 40), c, (90, 0, 0)), "wood", BRASS); add(m, placed(flat(ring_of(12, .185), .036), c), "wood", IVORY); add(m, placed(merged([strip([(0, 0), (np.sin(a) * .14, np.cos(a) * .14)], .025, .045), strip([(0, 0), (np.sin(a + 2) * .09, np.cos(a + 2) * .09)], .035, .045)]), c), "wood", PLUM)
        add(m, placed(rev([(.06, 0), (.06, .14 if s > 0 else .07), (0, .16 if s > 0 else .09)], 7, 60), (s * .25, .61, 0)), "wood", BRASS)
def cloudy(m, balls, h):                                              # stuffing pulled out of a cushion, flat below
    for k, (c, r) in enumerate(balls): me, d = pom((0, 0, 0), 1.0, "small", .16, 1, (20 * k, 50 * k, 0), .84, [], -.9); v = me[0] * r + c; v[:, 1] = np.maximum(v[:, 1], -h); add(m, (v, me[1], me[2]), "plush", "FFF3E4", lambda _, q=d: q)
@piece("scene_table_cloud_big", 200)
def cloud_big(m): cloudy(m, [((-.3, .7, 0), (3.1, 2.6, 2.9)), ((-4.0, -.6, .2), (2.6, 2.0, 2.4)), ((3.7, -.3, -.2), (2.8, 2.3, 2.5))], 1.95)
@piece("scene_table_cloud_small", 200)
def cloud_small(m): cloudy(m, [((-.7, .4, 0), (2.7, 2.4, 2.6)), ((2.4, -.6, .2), (2.1, 1.8, 2.0))], 1.6)
from scene_table_marks import *                                     # the landmarks belong to this set
