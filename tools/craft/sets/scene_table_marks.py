"""Dicey Heights' landmarks, at their real size, and the little ones for the islets far away."""
from scene_table_kit import *
from shapes import _len
def tower(m):
    B = "B87B4C"
    add(m, brick((4.6, .32, 3.9), (0, .16, .3), .05), "wood", OAK); add(m, placed(flat(card_poly(4.1, 3.3, .04)), (0, .335, .35), (-90, 0, 0)), "felt", FELTG)
    for s in (-1, 1): add(m, brick((.26, .55, 3.9), (s * 2.2, .36, .3), .05), "wood", PINE)
    add(m, brick((4.6, .55, .26), (0, .36, 2.15), .05), "wood", PINE); f = lambda y: 1.0; W = lambda y0, y1, a, b, c, d, col, mat="wood": add(m, skin([np.array([(x * a, y0, z * b - .9) for x, z in ((1, 1), (1, -1), (-1, -1), (-1, 1))], float), np.array([(x * c, y1, z * d - .9) for x, z in ((1, 1), (1, -1), (-1, -1), (-1, 1))], float)], 30), mat, col, Y0(y0 - 1, y1, .78))
    W(.3, 4.35, 1.34, 1.08, 1.16, .92, B)                                 # a cigar box that wanted to be a castle: narrower towards the top
    for k, y in enumerate((1.15, 1.95, 2.75, 3.55)):                      # board joints
        w = 1.34 - .18 * (y - .3) / 4.05 + .008; d = 1.08 - .16 * (y - .3) / 4.05 + .008; add(m, merged([ribbon([(-w, y, d - .9), (w, y, d - .9)], (0, 0, 1), .035), ribbon([(w, y, d - .9), (w, y, -d - .9)], (1, 0, 0), .035), ribbon([(-w, y, -d - .9), (-w, y, d - .9)], (-1, 0, 0), .035)]), "wood", OAK)
    for y, w, d in ((1.98, 2.68, 2.18), (4.40, 2.75, 2.25)): add(m, brick((w, .22, d), (0, y, -.9), .05), "wood", OAK)
    for x in range(4):
        for z in (0, 1): add(m, brick((.46, .46, .40), ((x - 1.5) * .74, 4.70, -1.82 + z * 1.84), .06, (0, 6 * (-1) ** x, 0)), "wood", "D49A64")
    for x in (-1, 1): add(m, brick((.40, .46, .46), (x * 1.11, 4.70, -.9), .06), "wood", "D49A64")
    a = np.linspace(0, np.pi, 9); arch = lambda r, y: np.r_[[(-r, .33), (r, .33)], np.c_[np.cos(a) * r, y + np.sin(a) * r * .8]]; add(m, placed(plate(arch(.92, 1.05), .10, .03), (0, 0, .16)), "wood", OAK); add(m, flat(arch(.74, 1.02), .275), "wood", INK)
    add(m, brick((1.42, .10, 1.25), (0, .60, .72), .02, (27, 0, 0)), "felt", PLUM)
    for i in range(3): c = (i - 1) * .78; add(m, placed(rev([(.33, 0), (.33, .06), (.25, .07)], 10, 40), (c, 2.78, .06), (87, 0, 0)), "wood", OAK); add(m, placed(flat(ring_of(10, .26)), (c, 2.78, .115), (-3, 0, 0)), "glow", "FFD27A"); add(m, placed(sign(i + 1, .19)[0], (c, 2.78, .135), (-3, 0, 0)), "wood", OAK)
    add(m, placed(plate(outline("star", .46, 5, .52), .07, .03), (0, 3.72, .12), (-3, 0, 0)), "wood", BRASS)
    die(m, .80, (-1.15, .74, 1.25), (0, 29, 0), numbers={2: 4}); die(m, .74, (.95, .71, 1.45), (0, -17, 0), NAVY, IVORY, (1, 2, 4), numbers={1: 2}); die(m, .78, (.2, 4.92, -.9), (30, 20, 25), SKY, INK, (1, 2, 3, 4), numbers={1: 5})
@piece("scene_table_dicetower", 2200)
def dicetower(m): tower(m)
@piece("scene_table_cards", 1500)
def cards(m):                                                         # three storeys, held up by nobody breathing; tape where it slipped
    w, tall = 1.12, 1.12 * 1.45; lean = np.degrees(.36); rise = tall * np.cos(.36) + .05; st = tall * np.sin(.36) * 2; backs = (NAVY, PLUM, FELTG)
    for row in range(3):
        many = 3 - row
        for i in range(many):
            x = (i - (many - 1) / 2) * st
            for s in (-1, 1):
                c = np.array([x + s * st * .25, row * rise + tall * np.cos(.36) * .5, 0]); R = euler((0, 0, s * lean)) @ euler((0, s * 90, 0)); P = card_poly(w * 1.4, tall, .08); k = i + row; g = lambda q, d: ((q[0] + d) @ R.T + c, q[1] @ R.T, q[2]); add(m, g(plate(P, .03), 0), "wood", IVORY)
                add(m, g(flat(card_poly(w * 1.24, tall * .88, .08)), (0, 0, .036)), "wood", backs[k % 3]); add(m, g(flat(card_poly(w * 1.06, tall * .76, .08)), (0, 0, .042)), "wood", IVORY); q, b = sign(k, .33); add(m, g(q, (0, 0, .052)), "wood", backs[(k + 1) % 3])
            # The long edge that looks to the camera is only a line, so each card wears a thick painted edge there.
            for s in (-1, 1): a = np.array([x + s * st * .5, row * rise + .02, w * .70]); b = np.array([x, row * rise + tall * np.cos(.36), w * .70]); add(m, stick(a, b, .055, 5), "wood", backs[(i + row) % 3])
            if i < many - 1: add(m, brick((tall * .98, .055, w * 1.42), (x + st / 2, (row + 1) * rise - .02, 0), 0), "wood", IVORY); add(m, brick((tall * 1.0, .075, .06), (x + st / 2, (row + 1) * rise - .02, w * .71), 0), "wood", BRASS)
    card(m, 1.25, (2.35, .05, 1.35), (-89, 29, 0), 3, NAVY, both=False, frame=PLUM); add(m, placed(plate(outline("star", .30, 5, .5), .05), (0, 3 * rise + .24, .0)), "wood", BRASS); card(m, 1.1, (-2.35, .62, 1.1), (-38, 20, 0), 1, PLUM, NAVY, SKY); die(m, .5, (-2.30, .25, .72), (0, 30, 0), PINE, IVORY, (1, 2, 4))
@piece("scene_table_box", 2600)
def box_(m):                                                          # everything fits in here, or used to
    for s, c in (((4.0, 1.25, .16), (0, .62, 1.3)), ((4.0, 1.25, .16), (0, .62, -1.3)), ((.16, 1.25, 2.7), (-1.95, .62, 0)), ((.16, 1.25, 2.7), (1.95, .62, 0))): add(m, brick(s, c, .03), "wood", NAVY, Y0(0, 1.1))
    for x in (-1, 1): add(m, brick((.36, 1.30, .05), (x * 1.86, .63, 1.39), 0, (0, 0, 2 * x)), "wood", "E2CFA2")   # packing tape at the corners
    add(m, brick((3.8, .6, 2.5), (0, .3, 0), 0), "wood", "D9C39A")
    for i in range(5): put_sign(m, i, .30, ((i - 2) * .66, .62, 1.392), (0, 0, 0), (BRASS, IVORY)[i % 2], NAVY)
    pawn(m, 1.95, PLUM, (-1.3, .55, .2), 11, head=6); pawn(m, 1.6, BRASS, (-.55, .55, .62), 10, ring_=None, head=6); die(m, .98, (.42, 1.18, .52), (20, 22, 6), numbers={2: 4})
    for i in range(4): card(m, .95, (1.02 + i * .17, 1.36 + i * .04, .02 - i * .11), (0, 0, -14 + i * 13), i, (PLUM, INK)[i % 2], both=False, frame=(SKY, FELTG)[i % 2])
    T = (-18, 0, 0); g = lambda q: placed(q, (0, 1.95, -1.95), T); add(m, g(brick((4.3, 3.0, .5), cut=.06)), "wood", "4C6FB0", Y0(.4, 3)); add(m, g(flat(card_poly(3.95, 2.65, .04), .258)), "wood", "5E3468")
    add(m, g(flat(ring_of(16, .74) + [1.10, .22], .268)), "wood", "F2C04C"); hill = lambda x0, x1, y, h: np.r_[[(x1, -1.32), (x0, -1.32)][::-1], np.c_[np.linspace(x1, x0, 9), y + h * np.sin(np.linspace(0, np.pi, 9))]]
    add(m, g(flat(hill(-1.97, 1.97, -1.0, .45), .276)), "wood", "3A7D5C"); add(m, g(flat(np.array([(0, 0), (.52, 0), (.52, .1), (.36, .15), (.30, .55), (.42, .58), (.40, .66), (.12, .66), (.10, .58), (.22, .55), (.16, .15), (0, .1)]) * 1.1 + [.86, -.78], .286)), "wood", INK); add(m, g(flat(ring_of(8, .19) + [1.15, .08], .290)), "wood", INK)
    die(m, .55, (2.45, .275, 1.55), (0, 24, 0), PLUM, IVORY, (1, 2, 4), numbers={1: 3})
def glass_wood(m):
    for y in (0, 4.3): add(m, rev([(1.32, y), (1.42, y + .10), (1.42, y + .30), (1.30, y + .42), (0, y + .42)], 14, 45), "wood", PINE, Y0(y, y + .3)); add(m, rev([(1.435, y + .15), (1.46, y + .20), (1.435, y + .25)], 14, 60), "wood", PLUM)
    for i in range(4): a = np.pi / 4 + i * np.pi / 2; add(m, placed(rev([(.10, .4), (.16, .62), (.09, .9), (.10, 2.2), (.19, 2.37), (.10, 2.54), (.09, 3.8), (.16, 4.1), (.10, 4.32)], 7, 80), (np.sin(a) * 1.2, 0, np.cos(a) * 1.2)), "wood", BRASS)
    s = "E7A6CC"; add(m, rev([(.96, .42), (.94, .85), (.5, 1.25), (0, 1.55)], 12, 100), "wood", s, Y0(.4, 1.5)); add(m, rev([(.05, 1.4), (.05, 2.35), (.72, 3.15), (.80, 3.45), (.55, 3.38), (0, 3.22)], 12, 80), "wood", s, Y0(2, 3.5))
    # A handkerchief round the neck keeps the draught off, and somebody fell asleep on the sand.
    add(m, rev([(.14, 2.24), (.30, 2.28), (.34, 2.38), (.30, 2.47), (.14, 2.52)], 10, 100), "felt", PLUM); add(m, placed(plate([(-.10, .05), (.10, .05), (.26, -.5), (0, -.36), (-.2, -.55)], .03), (0, 2.32, .34), (12, 0, 5)), "felt", PLUM); add(m, placed(rev([(0, -.13), (.13, 0), (0, .13)], 7, 100), (0, 4.86, 0)), "wood", BRASS)
@piece("scene_table_hourglass", 1400)
def hourglass(m): glass_wood(m)
@piece("scene_table_hourglass_pane", 200)
def pane(m): add(m, rev([(1.02, .42), (1.06, 1.1), (.70, 1.9), (.13, 2.37), (.70, 2.84), (1.06, 3.6), (1.02, 4.3)], 14, 100), "glass", "CDE9F2")
SKINC, BEL = "35988A", "F0D79A"
@piece("scene_table_dragon", 3500)
def dragon(m):                                                        # the left half has been done for years
    mini_foot(m, 2.5, top="6B8B56", sides=18); T = lambda f: join(f, move(f, scale=1.0)); two = lambda c, r: [ball((s * c[0], c[1], c[2]), r) for s in (-1, 1)]
    neck = lock([(0, 2.35, -.05), (0, 3.0, .35), (0, 3.5, .30), (0, 4.0, .35)], [.62, .46, .40, .42], steps=8); tail = lock([(0, 1.05, -.9), (-.9, .92, -1.55), (-1.9, .86, -1.2), (-2.05, .90, -.25), (-1.8, 1.05, .15)], [.62, .46, .34, .22, .08], steps=10)
    f = join(ball((0, 1.75, -.15), (1.12, 1.12, 1.0)), neck, ball((0, 4.28, .55), (.70, .58, .66)), ball((0, 4.08, 1.18), (.46, .33, .46)), *two((.88, 1.05, .15), (.50, .60, .66)), *two((.98, .66, .75), (.34, .24, .50)), *two((.62, 2.05, .85), (.20, .42, .22)), *two((.60, 1.76, 1.10), (.17, .15, .20)), tail, k=.14)
    belly = lambda v: (np.abs(v[:, 0]) < .56 - .10 * np.abs(v[:, 1] - 1.7)) & (v[:, 2] > .38) & (v[:, 1] < 3.75) & (v[:, 1] > .85)
    def paint(v):
        a = np.tile(rgb(SKINC), (len(v), 1)); b = belly(v); a[b] = rgb(BEL); a *= (.62 + .38 * step(.5, 3.2, v[:, 1]))[:, None]; g = a.mean(1, keepdims=True) * .55 + .33; edge = .02 + .07 * np.sin(v[:, 1] * 9) + .05 * np.sin(v[:, 1] * 23); done = v[:, 0] < edge; tail_ = (v[:, 0] < 0); return np.where((done | tail_)[:, None], a, g * [1, .985, 1.07])
    add(m, cut(f, 1900, .095, (-2.6, .3, -2.3), (1.7, 5.1, 1.9), scan=.10), "wood", "FFFFFF", tint=paint); both_ = lambda s, c: c if s < 0 else PRIMER
    for s in (-1, 1):
        add(m, tube([(s * .34, 4.70, .35), (s * .52, 5.05, .10), (s * .50, 5.40, -.18)], [.16, .12, .02], 6, crease=100), "wood", both_(s, BRASS)); add(m, merged([placed(rev([(.08, -.05), (.05, .10), (0, .20)], 5, 100), (s * (.98 + (k - 1) * .20), .60, 1.18), (80, 0, 0)) for k in range(3)]), "wood", both_(s, IVORY))
        c = np.array([s * .33, 4.44, 1.10]); n = np.array([s * .42, .30, 1.0]); add(m, facing(flat(ring_of(9, .13) * [1, 1.25]), c, n), "wood", INK if s < 0 else "8F8BA0"); add(m, facing(flat(ring_of(5, .045) + [.03, .06], .012), c, n), "wood", IVORY); add(m, stick((s * .16, 4.62, 1.13), (s * .52, 4.72, .92), .05, 5), "wood", both_(s, "1F5F5C")); add(m, facing(flat(ring_of(5, .045)), (s * .15, 4.17, 1.62), (s * .3, .3, 1)), "wood", INK if s < 0 else "8F8BA0")
        r = np.array([s * .7, 2.55, -.70]); tips = [np.array(q) * (s, 1, 1) for q in ((1.45, 4.75, -1.0), (2.65, 3.95, -1.1), (2.75, 2.55, -1.0))]
        for q in tips: add(m, tube([r, (r + q) / 2 + (0, .14, 0), q], [.12, .09, .04], 5, crease=100), "wood", both_(s, SKINC))
        o = [r, tips[0], (tips[0] + tips[1]) / 2 * .86 + r * .14, tips[1], (tips[1] + tips[2]) / 2 * .86 + r * .14, tips[2]]; v = np.array(o); t = np.array([(0, k, k + 1) for k in range(1, 5)]); t = t if s < 0 else t[:, ::-1]; add(m, both_sides(soften(v, t, 60)), "wood", both_(s, "9A5AA8"), lambda v: .75 + .25 * step(2.5, 4.5, v[:, 1]))
    add(m, merged([placed(plate([(-.18, 0), (.18, 0), (.0, .34)], .06), (0, y, z), (0, 90, 0)) for y, z in ((4.80, .15), (4.45, -.12), (3.95, -.10), (3.40, -.10), (2.85, -.50), (2.45, -.95))]), "wood", "9A5AA8")
    T = (0, 17, -86); g = lambda q: placed(q, (.5, .24, 2.65), T); add(m, g(rev([(.05, 0), (.11, .7), (.10, 1.5)], 7, 60)), "wood", NAVY); add(m, g(rev([(.11, 1.5), (.13, 1.85)], 7, 60)), "wood", BRASS); add(m, g(rev([(.13, 1.85), (.17, 2.05), (0, 2.45)], 7, 100)), "wood", SKINC)
    for c, col in (((-2.1, 0, 1.9), SKINC), ((-1.45, 0, 2.45), "9A5AA8")): add(m, placed(rev([(.30, 0), (.33, .06), (.33, .40)], 10, 60), c), "wood", IVORY); add(m, placed(rev([(.35, .36), (.36, .50), (.28, .50), (0, .46)], 10, 45), c), "wood", col)
@piece("scene_table_scores", 900)
def scores(m):                                                        # a pad on a prop, as filled in by the winner
    L = (-12.6, 0, 0); at = np.array([0, 2.0, 0]); g = lambda q, d=(0, 0, 0): placed(placed(q, d), at, L)
    for i in range(3): add(m, g(brick((3.0, 3.8, .08), (.05 * i - .05, .03 * i, -.09 * i), 0, (0, 0, 1.2 * i))), "wood", (IVORY, "E4D2AC", "D6C39C")[i])
    add(m, g(brick((3.25, 4.05, .2), (0, 0, -.34), .05)), "wood", NAVY); curl = np.array([(1.50, -1.9), (1.50, -1.35), (.95, -1.9)]); add(m, g(fan(np.c_[curl, [.05, .05, .05]], (1.22, -1.62, .20), (0, 0, 1))), "wood", "D6C39C")
    for i in range(9): add(m, g(placed(tube([(0, -.16, .05), (0, .02, .13), (0, .14, -.05), (0, .02, -.22)], [.045], 4, crease=100), ((i - 4) * .33, 1.92, 0))), "wood", BRASS)
    add(m, g(merged([strip([(-1.35, .95 - k * .48), (1.35, .95 - k * .48)], .03, .046) for k in range(6)])), "wood", SKY); add(m, g(strip([(.25, -1.7), (.25, 1.4)], .035, .048)), "wood", "C98FB4"); add(m, g(merged([ribbon([(.45 + .5 * np.cos(a), -.27 + .22 * np.sin(a), .05) for a in np.linspace(0, 6.8, 14)], (0, 0, 1), .045)]), (.45, 0, 0)), "wood", "D9573F")
    add(m, brick((.5, 3.0, .2), (0, 1.4, -1.2), .05, (20, 0, 0)), "wood", PINE); add(m, brick((.95, .42, .52), (-1.75, .21, 1.3), .10, (0, 28, 0)), "wood", "E58FA8"); add(m, placed(brick((.45, .46, .56), (.18, .0, 0), .03), (-1.75, .22, 1.3), (0, 28, 0)), "wood", SKY)
    pencil(m, 4.2, .29, BRASS, 7, True, (2.15, 0, .5), (0, 0, -8)); add(m, placed(rev([(.30, .0), (.31, .30)], 7, 40), (2.15, 0, .5), (0, 0, -8)), "wood", "E58FA8")
@piece("scene_table_puzzle", 2400)
def puzzle(m):                                                        # a thousand pieces and one hole
    s = 1.02; add(m, brick((5.0, .36, 1.3), (0, .18, 0), .06), "wood", OAK); add(m, brick((4.15, 4.15, .10), (0, 2.39, -.18), .0), "wood", "D9C39A")
    def col(x, y): return MOSS if y == 0 else ("5FA873" if x % 2 else "4F9A72") if y == 1 else "F6CF7C" if (x, y) == (3, 3) else ("7FC2DA", "95CFE2")[(x + y) % 2]
    for x in range(4):
        for y in range(4):
            if (x, y) == (1, 2): add(m, flat(np.array([(-.5, -.5), (.5, -.5), (.5, .5), (-.5, .5)]) * s + [(x - 1.5) * s, .86 + y * s], -.05), "wood", INK); continue
            hole = lambda a, b: (a, b) == (1, 2); d = lambda a, b, k: 0 if not (0 <= a < 4 and 0 <= b < 4) else (-k if hole(a, b) else k)
            jigsaw(m, s * .985, ((x - 1.5) * s, .86 + y * s, .0), (0, 0, 0), col(x, y), (d(x + 1, y, 1), d(x, y + 1, 1), d(x - 1, y, -1), d(x, y - 1, -1)), .075, n=5)
    z = .088; add(m, placed(merged([flat(ring_of(10, .30))]), (1.5 * s, .86 + 3 * s, z)), "wood", "E9973A"); P = lambda x, y: (x, y, z); add(m, flat(np.array([(-.62, 0), (.62, 0), (.62, .72), (-.62, .72)]) + [.62, 1.55], z), "wood", "D9573F"); add(m, flat(np.array([(-.82, 0), (.82, 0), (0, .62)]) + [.62, 2.27], z + .004), "wood", PLUM); add(m, flat(np.array([(-.15, 0), (.15, 0), (.15, .42), (-.15, .42)]) + [.62, 1.55], z + .008), "wood", INK)
    for x in (-1, 1): add(m, brick((.26, 2.7, .18), (x * 1.5, 1.25, -.62), .0, (17, 0, 0)), "wood", PINE)
    for i in range(3): jigsaw(m, .62, (1.9 - i * 1.5, .07, 1.35 + .25 * (i % 2)), (-90, i * 74, 0), (PLUM, SKY, MOSS)[i], n=5)
@piece("scene_table_home_things", 1100)
def home_things(m): die(m, 2.6, (5.4, 1.3, 1.6), (0, 20, 0), numbers={1: 5, 2: 3}, n=9); pawn(m, 4.2, PLUM, (-5.8, 0, 2.6), 14, head=6); pawn(m, 3.2, BRASS, (-3.7, 0, 4.8), 14, ring_=None, head=6)
# Far away, on an islet of radius 2.7.
@piece("scene_table_islet_die", 400)
def islet_die(m): die(m, 1.62, (-.68, .81, 0), (0, 23, 0), show=(1, 2, 3, 4), n=5); pawn(m, 2.0, PLUM, (1.1, 0, .68), 8, head=4)
@piece("scene_table_islet_dominoes", 460)
def islet_dominoes(m):
    for i in range(6): a = (i - 2.5) * .36; domino(m, 1.22, (np.sin(a) * 1.62, .61, 2.43 - np.cos(a) * 2.03), (0, 90 - np.degrees(a), 0), 1 + i % 3, 3 - i % 3, n=4)
@piece("scene_table_islet_pawns", 400)
def islet_pawns(m): pawn(m, 2.43, NAVY, (-.95, 0, 0), 7, ring_=None, head=4); pawn(m, 1.9, BRASS, (.95, 0, .27), 7, ring_=None, head=4)
