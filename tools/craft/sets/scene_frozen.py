"""Frozen Music Box's scenery: a winter of wool, felt, cotton snow and glass. Leaves, petals and grass are nearly white and take the palette's
colour. Trees are sculpted at 4.2 m, rocks at 4.75 times their unit, everything else at its real size."""
from scene_frozen_kit import *
from shapes import _len
P_ = "scene_frozen_"
# --- Trees ---------------------------------------------------------------------------------------------------
@piece(P_ + "tree_a", 500)
def fir(m):                                                           # broad felt fir, heavy with cotton
    trunk(m, .24, 1.0); 
    for k, (y, R, h, n) in enumerate(((.62, 1.42, 1.45, 8), (1.48, 1.14, 1.30, 7), (2.28, .84, 1.18, 6), (3.02, .55, 1.0, 5))): tier(m, y, R, h, n, k * .5)
    pompom(m, (0, 4.08, 0), .19)
@piece(P_ + "tree_b", 500)
def party_fir(m):                                                     # slim, dressed up with glass and a lit star
    trunk(m, .20, .9, 5)
    for k, (y, R, h, n) in enumerate(((.60, 1.10, 1.70, 6), (1.60, .84, 1.50, 6), (2.55, .56, 1.30, 5))): tier(m, y, R, h, n, k * .55, cover=.56, low=.64)
    for k, (y, R, n) in enumerate(((.60, 1.10, 6), (1.60, .84, 6))):
        for j in range(4): a = (j * 2 + k) * TAU / n * .75 + k * .55 + .0; add(m, placed(orb(.135, 5), (np.sin(a) * R * .95, y - .06, np.cos(a) * R * .95)), "glass", (RED, "F0B447", BLUE, "E88FB0")[(j + k) % 4])
    add(m, placed(star(.36, .13), (0, 4.0, 0)), "glow", LAMP)
@piece(P_ + "tree_c", 500)
def mitten(m):                                                        # a mitten hung out to dry on its stick
    trunk(m, .17, 1.05, 5); f = join(pill((0, 1.7, 0), (.04, 3.10, 0), .88, .74), pill((.62, 1.75, 0), (1.30, 2.55, 0), .34, .33), k=.22); g = lambda p: f(np.c_[p[:, 0], p[:, 1], p[:, 2] * 1.55]) / 1.3
    me = mesh(g, (-1.1, .95, -.75), (1.8, 4.0, .75), .30, .62); leaf(m, me, lambda v: .68 + .32 * step(1.0, 3.2, v[:, 1]), "knit")
    n = 10; w = puffs(n, .07); add(m, skin([loop(.45, .80, 6, squash=(1, .72)), loop(.84, .74, 2 * n, w, (1, .72)), loop(.90, 1.0, 2 * n, w, (1, .72)), loop(.72, 1.28, n, None, (1, .72))], 100), "knit", IVORY, lambda v: .72 + .28 * step(.7, 1.2, v[:, 1]))
    fl = flakes(.50, .10); q = fl[0] + (0, 2.35, .9); p, nn = pull(g, q, .03); add(m, (p, nn, fl[2]), "felt", IVORY)
    cot(m, placed(rev([(.70, 0), (.66, .20), (.38, .40), (0, .46)], 9, 130, puffs(5, .0), (1, .72)), (.03, 3.58, 0)), 3.5, 3.9); cot(m, placed(rev([(.34, 0), (.24, .20), (0, .25)], 7, 130, squash=(1, .8)), (1.36, 2.72, 0), (0, 0, -24)), 2.6, 2.9)
@piece(P_ + "tree_d", 500)
def hat_tree(m): trunk(m, .22, 1.3); beanie(m, (0, 1.12, 0), 1.18, None, 1.85, 8, slouch=.14, lean=(.28, .05), bobble="big", stitch=IVORY)

# --- Small plants ------------------------------------------------------------------------------------------------
@piece(P_ + "bush", 200)
def holly(m):
    for c, r, n in (((0, .32, 0), .50, 7), ((.44, .20, .06), .33, 5), ((-.40, .20, .08), .34, 5)):
        c = np.array(c); leaf(m, placed(rev([(r * .9, -c[1]), (r, 0), (r * .8, r * .5)], n + 1, 130), c), lambda v: .66 + .34 * step(0, .55, v[:, 1]), "plush"); cot(m, placed(rev([(r * .95, r * .30), (r * .74, r * .72), (0, r * .98)], n * 1 + 1, 130, puffs((n + 1) // 2, .10, -.04)), c), c[1], c[1] + r * .7)
    add(m, merged([placed(rev([(0, -.07), (.075, 0), (0, .07)], 5, 170), (np.sin(a) * r + x, y, np.cos(a) * r + .03)) for a, r, x, y in ((-.15, .52, 0, .30), (.18, .53, 0, .25), (.02, .55, 0, .19), (.5, .36, .42, .19), (-.4, .36, -.40, .18))]), "wood", RED)
@piece(P_ + "bush_baubles", 200)
def baubles(m):                                                       # glass balls somebody left in a drift
    drift(m, .82, .16, 7, squash=(1.1, .85), rows=1); bauble(m, (-.10, .42, -.05), .37, "7FB4E6", 8); bauble(m, (.46, .28, .14), .23, "A894E6", 6); bauble(m, (-.52, .25, .22), .18, "F2B65A", 6, False)
@piece(P_ + "flower_a", 60)
def snowdrop(m):
    v = np.array([(-.03, 0, 0), (.03, 0, 0), (.02, .34, 0), (0, .30, 0), (.13, .31, .01), (-.02, 0, .02), (.05, 0, .02), (-.12, .22, .06)], float); m.add((v, np.tile((0, 1.0, 0), (8, 1)), np.array([(0, 1, 2), (3, 4, 2), (5, 6, 7)])), "wood", "5FAE98")
    w = puffs(4, .0, .07); leaf(m, placed(skin([loop(.115, .13, 8, w), loop(.085, .25, 4), loop(0, .33, 1)], 120), (.13, 0, 0)), lambda v: .78 + .22 * step(.13, .3, v[:, 1]))
@piece(P_ + "flower_b", 60)
def frost_star(m):
    v = np.array([(-.03, 0, 0), (.03, 0, 0), (0, .27, 0), (0, 0, -.03), (0, 0, .03)], float); m.add((v, np.tile((0, 1.0, 0), (5, 1)), np.array([(0, 1, 2), (3, 4, 2)])), "wood", "5FAE98"); w = lambda a: (np.where(np.round(a * 12 / TAU).astype(int) % 2 == 0, 1.0, .42), np.where(np.round(a * 12 / TAU).astype(int) % 2 == 0, .06, 0))
    leaf(m, skin([loop(0, .26, 1), loop(.24, .32, 12, w)][::-1], 120), lambda v: .80 + .20 * step(.02, .15, np.hypot(v[:, 0], v[:, 2]))); add(m, rev([(.06, .28), (.05, .34), (0, .36)], 6, 90), "wood", BRASS)
@piece(P_ + "tuft", 20)
def tuft(m):
    v, t, c = [], [], []
    for i in range(6): a = i * 1.75 + .3; w = np.array([np.cos(a), 0, np.sin(a)]); s = np.array([-w[2], 0, w[0]]); h = .20 + .04 * i; b = len(v); v += [w * .05 - s * .06, w * .05 + s * .06, w * .20 + (0, h, 0)]; c += [.76, .76, 1.0]; t += [(b, b + 1, b + 2)]
    v = np.array(v, float); add(m, (v, np.tile((0, 1.0, 0), (len(v), 1)), np.array(t)), "felt", "FFFFFF", lambda _: np.array(c))
@piece(P_ + "bell", 200)
def bell(m):                                                          # a jingle bell off somebody's sleigh
    g = lambda q: placed(q, (0, .20, 0), (8, 0, 12)); add(m, g(rev([(0, -.20), (.15, -.14), (.20, -.02), (.20, .03), (.14, .15), (0, .20)], 10, 100)), "brass", BRASS); add(m, g(rev([(.20, -.03), (.225, 0), (.20, .03)], 10, 100)), "brass", "D88E34"); add(m, g(merged([ribbon([(np.sin(a) * .197, y, np.cos(a) * .197 * 1.0) for a, y in ((q - .28, -.07), (q, -.085), (q + .28, -.07))], (np.sin(q), -.3, np.cos(q)), .035) for q in (0, TAU / 2)])), "wood", INK); add(m, g(tube([(-.05, .19, 0), (0, .27, 0), (.05, .19, 0)], [.022], 4)), "brass", BRASS)
@piece(P_ + "snowman", 200)
def snowman(m):                                                       # as tall as a boot, and proud of it
    for y, r, n in ((.13, .19, 8), (.38, .13, 8)): cot(m, placed(orb(r, n, .92), (0, y, 0)), y - r, y + r * .5)
    add(m, rev([(.10, .245), (.155, .27), (.15, .31), (.09, .325)], 8, 100), "knit", RED); add(m, brick((.06, .15, .03), (.08, .21, .15), 0, (-14, 0, 10)), "knit", RED); add(m, placed(rev([(.026, 0), (0, .13)], 4, 120), (0, .385, .12), (80, 0, 0)), "clay", "F0913C"); add(m, merged([facing(dot(.016, 5), (s * .047, .42, .118), (s * .3, .2, 1)) for s in (-1, 1)] + [facing(dot(.018, 5), (0, y, z), (0, .1, 1)) for y, z in ((.17, .186), (.10, .186))]), "wood", INK)

# --- Where the forest has rocks: 4.75 times their unit -------------------------------------------------------------------
@piece(P_ + "rock_a", 200)
def crystals(m): drift(m, .95, .20, 7, rows=1); [crystal(m, *q) for q in (((0, .05, -.05), .36, 1.45, (0, 10, 5)), ((.40, .03, .10), .24, .95, (8, 40, -22), "A08FDC", "D6CDF3"), ((-.36, .03, .20), .22, .78, (14, 0, 24)), ((.05, .02, .42), .16, .52, (24, 0, 0)))]
@piece(P_ + "rock_b", 200)
def cubes(m):                                                         # ice cubes out of the tray
    drift(m, 1.0, .18, 7, rows=1); [(frost(m, brick(s, c, .09, (0, t, 0)), c[1] - s[0] / 2, c[1] + s[0] / 2, "74B3E0", "C6E4F2")) for s, c, t in (((.80, .72, .80), (-.24, .42, 0), 18), ((.62, .56, .62), (.46, .34, .22), -24), ((.52, .48, .52), (-.10, 1.00, .04), 48))]; cot(m, placed(rev([(.30, 0), (.24, .11), (0, .15)], 7, 130), (-.10, 1.22, .04)), 1.2, 1.32)
@piece(P_ + "rock_c", 200)
def crystals_c(m): drift(m, .95, .20, 7, rows=1); [crystal(m, *q) for q in (((-.12, .05, 0), .30, 1.62, (0, 0, 9), "9584D6", "D9D0F4"), ((.30, .03, .06), .27, 1.10, (4, 20, -16)), ((-.48, .03, .14), .19, .70, (8, 0, 30), "9584D6", "D9D0F4"), ((.10, .02, .44), .18, .56, (22, 0, -6)))]
@piece(P_ + "rock_d", 200)
def yarn(m):                                                          # a ball of wool, needles still in it
    c = np.array([0, .62, 0]); r = .62; drift(m, .92, .14, 7, rows=1); add(m, placed(orb(r, 9), c), "knit", "6FA8DC", grade(0, 1.2, .64)); L = []
    for ax, tw in ((20, 0), (62, 40), (-40, 80)):
        for off in (-.09, .13): a = np.linspace(-1.35, 1.35, 5); R = np.sqrt(1 - off ** 2); p = np.c_[np.sin(a) * R, np.full(5, off), np.cos(a) * R] @ euler((0, tw - 30, ax)).T; L.append(ribbon(c + p * r * 1.03, p, .075))
    add(m, merged(L), "knit", "A9D0F0"); [add(m, stick(a, b, .035, 3), "wood", "E2B277") or add(m, placed(orb(.075, 5), b), "wood", RED) for a, b in (((.0, .8, 0), (-.62, 1.62, .25)), ((.1, .8, 0), (.50, 1.70, .10)))]

# --- Things people made ------------------------------------------------------------------------------------------------------
def up(me): return placed(me, turn=(-90, 0, 0))
@piece(P_ + "stone_a", 100)
def stone_a(m): add(m, rev([(.46, -.05), (.45, .03), (0, .045)], 13, 60), "felt", "7FAFDC", lambda v: np.where(np.hypot(v[:, 0], v[:, 2]) > .43, .86, 1.0)); add(m, placed(up(flakes(.31, .055)), (0, .062, 0)), "felt", IVORY)
@piece(P_ + "stone_b", 100)
def stone_b(m): add(m, rev([(.44, -.05), (.43, .03), (.33, .055), (.30, .035), (0, .035)], 12, 60), "wood", IVORY, lambda v: .88 + .12 * step(.2, .4, np.hypot(v[:, 0], v[:, 2]))); add(m, merged([placed(up(dot(.055, 4)), (x, .04, z)) for x in (-.11, .11) for z in (-.11, .11)]), "wood", "7C86B8")
@piece(P_ + "icicles", 130)
def icicles(m):
    g = []; frost(m, merged([placed(rev([(0, -l), (.085, -l * .45), (.15, .0)], 4, 100), ((k - 2) * .36, 0, .05 * (k % 2))) for k, l in enumerate((.9, 1.5, 1.1, 1.8, .7))]), -1.6, 0, PALE, "86BDE4"); a = np.linspace(-1, 1, 7); cot(m, tube(np.c_[a * .95, .02 + .05 * np.cos(a * 9), 0 * a], [.06, .15, .13, .17, .13, .15, .06], 4, crease=120), -.1, .12)
@piece(P_ + "lamp", 350)
def lamp(m):                                                          # an old street lamp, wrapped up against the cold
    drift(m, .42, .16, 6, rows=1); add(m, rev([(.17, .1), (.16, .32), (.075, .42), (.065, 1.68), (.13, 1.74), (.24, 1.84), (.24, 1.90)], 6, 60), "wood", NAVY, grade(0, 1.6, .72)); add(m, rev([(.17, 1.90), (.23, 2.05), (.22, 2.24), (.15, 2.34)], 6, 100), "glow", LAMP)
    add(m, merged([stick((np.sin(a) * .235, 1.88, np.cos(a) * .235), (np.sin(a) * .25, 2.34, np.cos(a) * .25), .026, 3) for a in np.arange(4) * TAU / 4 + TAU / 8]), "brass", BRASS); add(m, rev([(.40, 2.31), (.36, 2.38)], 8, 60), "wood", NAVY); cot(m, rev([(.37, 2.36), (.33, 2.50), (.16, 2.64), (0, 2.66)], 8, 130, puffs(4, .06)), 2.3, 2.55); add(m, rev([(.05, 2.64), (.06, 2.74), (0, 2.84)], 5, 100), "brass", BRASS)
    for k, y in enumerate((1.09, 1.24)): add(m, placed(rev([(.08, -.075), (.16, 0), (.08, .075)], 7, 130), (0, y, 0), (0, 0, (-6, 5, -4)[k])), "knit", (RED, IVORY, RED)[k])
    for k in range(3): add(m, brick((.15, .16, .055), (.06 + .02 * k, .98 - .155 * k, .14 + .015 * k), 0, (-6, 0, 7)), "knit", (RED, IVORY, RED)[k])
@piece(P_ + "fence_post", 100)
def fence_post(m): add(m, rev([(.16, 0), (.13, .12), (.12, .92), (.19, .96)], 7, 45), "wood", IVORY, grade(0, .9, .74)); cot(m, rev([(.21, .95), (.22, 1.05), (.13, 1.20), (0, 1.24)], 7, 130), .85, 1.12)
@piece(P_ + "fence_rail", 100)
def fence_rail(m):
    add(m, brick((.10, .09, 1.0), (0, .30, 0), 0), "wood", "C9D6EA"); add(m, brick((.10, .09, 1.0), (0, .68, 0), 0), "wood", "C9D6EA"); cot(m, placed(rev([(.10, -.5), (.12, -.15), (.10, .15), (.09, .5)], 4, 130, turn=TAU / 8), (0, .74, 0), (90, 0, 0)), .68, .80)
    for k in range(4): add(m, brick((.07, .62, .11), (.045 * (-1) ** k, .42, -.375 + .25 * k), 0), "wood", (IVORY, "8FB9E2")[k % 2])
@piece(P_ + "bridge_key", 60)
def bridge_key(m): add(m, brick((3.1, .2, .67), (0, -.08, 0), .04), "wood", IVORY, grade(-.2, 0, .80))
@piece(P_ + "bridge_black", 60)
def bridge_black(m): add(m, brick((1.75, .10, .36), (0, .05, 0), .035), "wood", "39457C")
@piece(P_ + "bridge_beam", 60)
def bridge_beam(m): add(m, brick((.17, .30, 1.0), (0, -.10, 0), 0), "felt", RED); cot(m, brick((.21, .07, 1.0), (0, .075, 0), 0), 0, .11)
@piece(P_ + "bridge_post", 120)
def bridge_post(m): add(m, rev([(.13, -.5), (.10, .2), (.10, 1.10), (.18, 1.14)], 6, 40), "wood", NAVY, grade(-.4, 1, .72)); cot(m, rev([(.20, 1.13), (.22, 1.24), (.12, 1.38), (0, 1.41)], 6, 130), 1.05, 1.3)
@piece(P_ + "bridge_stave", 60)
def bridge_stave(m): add(m, merged([tube([(0, .4 + k * .2, -.5), (0, .4 + k * .2, .5)], [.026], 3, crease=100) for k in range(4)]), "knit", BRASS)
@piece(P_ + "bridge_note", 60)
def bridge_note(m): add(m, placed(orb(.125, 6), (0, 0, 0), (25, 0, 0), (.6, .85, 1.15)), "felt", RED); add(m, brick((.045, .46, .045), (0, .24, .105), 0), "felt", RED)
@piece(P_ + "flake_pole", 90)
def flake_pole(m): cot(m, rev([(.26, 0), (.20, .10), (0, .15)], 7, 130), 0, .12); add(m, rev([(.05, .1), (.04, 1.42), (0, 1.46)], 5, 60), "wood", RED)
@piece(P_ + "flake", 260)
def flake(m):                                                         # crocheted, stiff with starch
    b = [brick((.085, 1.24, .06), (0, 0, 0), 0, (0, 0, a)) for a in (0, 60, 120)]
    for k in range(6):
        for s in (-1, 1): e = euler((0, 0, 60 * k)); b.append(placed(brick((.065, .24, .055), (0, .11, 0), 0, (0, 0, 0)), e @ np.array([0, .36, 0]), (0, 0, 60 * k + s * 52)))
    add(m, merged(b), "knit", "DCEBF6"); add(m, placed(rev([(.12, 0), (.10, .06), (0, .08)], 8, 90), (0, 0, .02), (90, 0, 0)), "wood", BRASS)
@piece(P_ + "bunting", 420)
def bunting(m):                                                       # lights, glass and mittens on 8.2 m of string along z
    at = lambda t: np.array([0, -.7 * 4 * t * (1 - t), (t - .5) * 8.2]); add(m, tube([at(q) for q in np.linspace(0, 1, 9)], [.035], 3, crease=100), "knit", BRASS); L = []
    for j in range(1, 12):
        p = at(j / 12.0)
        if j % 2: L.append(placed(rev([(0, -.30), (.09, -.18), (.05, -.02)], 5, 120), p))
        elif j % 4 == 2: bauble(m, p + (0, -.24, 0), .17, (RED, BLUE, "E88FB0")[j // 4], 6, False)
        else: c = ("6FA8DC", "E0A23C")[j // 8]; g = lambda q: placed(q, p + (0, -.05, 0)); add(m, g(merged([brick((.09, .34, .24), (0, -.28, 0), .04), brick((.08, .20, .11), (0, -.26, .15), 0, (-38, 0, 0))])), "knit", c); add(m, g(brick((.12, .13, .27), (0, -.07, 0), 0)), "knit", IVORY)
    add(m, merged(L), "glow", LAMP)
for k_, (a_, b_) in enumerate(((RED, "F2C268"), (BLUE, IVORY), (MINT, "F2C268"), (LILAC, "F3CBDD"))):
    def f_(m, a=a_, b=b_): gift(m, (0, 0, 0), (.62, .50, .62), a, b)
    piece(P_ + f"gift_{k_}", 130)(f_)
@piece(P_ + "cane", 140)
def cane(m):
    p = curve([(0, -.05, 0), (0, .40, 0), (0, .80, 0), (.08, 1.02, 0), (.22, 1.08, 0), (.36, 1.0, 0), (.38, .82, 0)], 13); me = tube(p, [.078], 5, crease=100); s = np.r_[0, np.cumsum(_len(np.diff(p, axis=0)))]
    me, c = dyed(me, lambda q: np.where((np.argmin(((q[:, None] - (p[:-1] + p[1:])[None] / 2) ** 2).sum(-1), 1) % 2 == 0)[:, None], rgb(RED), rgb(IVORY))); add(m, me, "clay", c)
@piece("toy_i_crate0", 200)
def crate0(m): gift(m, (0, 0, 0), (.86, .80, .86), BLUE, IVORY)
@piece("toy_i_crate1", 300)
def crate1(m):                                                        # a hat box, and a mitten caught in its lid
    add(m, rev([(.42, 0), (.44, .06), (.44, .62)], 12, 60), "paper", RED, grade(0, .6, .74)); add(m, rev([(.44, .58), (.50, .60), (.50, .78), (.44, .84), (0, .86)], 12, 60), "paper", "F2C268"); add(m, merged([brick((.13, .60, .04), (np.sin(a) * .43, .31, np.cos(a) * .43), 0, (0, np.degrees(a), 0)) for a in (0, TAU / 3, TAU * 2 / 3)]), "felt", IVORY); add(m, placed(merged([brick((.20, .26, .06), (0, -.13, 0), .025), brick((.09, .15, .05), (.13, -.10, 0), 0, (0, 0, 35))]), (.24, .60, .47), (-8, 28, 0)), "knit", BLUE)
    add(m, merged([placed(rev([(0, 0), (.12, .12), (.09, .25), (0, .28)], 5, 100, squash=(1, .6)), (0, .85, 0), (0, 0, q)) for q in (-58, 58)]), "felt", IVORY)
@piece("toy_i_crate2", 260)
def crate2(m): bauble(m, (0, .46, 0), .46, LILAC, 12, True, IVORY); cot(m, rev([(.40, 0), (.30, .09), (.2, .12)], 9, 130), 0, .1)
@piece(P_ + "cloud_big", 200)
def cloud_big(m): cloudy(m, [((-.3, .7, 0), (3.1, 2.6, 2.9)), ((-4.0, -.6, .2), (2.6, 2.0, 2.4)), ((3.7, -.3, -.2), (2.8, 2.3, 2.5))], 1.95)
@piece(P_ + "cloud_small", 200)
def cloud_small(m): cloudy(m, [((-.7, .4, 0), (2.7, 2.4, 2.6)), ((2.4, -.6, .2), (2.1, 1.8, 2.0))], 1.6)
def cloudy(m, balls, h):
    f = join(*[ball(c, r) for c, r in balls], k=1.1); lo = np.min([np.array(c) - r for c, r in balls], 0); hi = np.max([np.array(c) + r for c, r in balls], 0); cot(m, mesh(f, lo, hi, h), lo[1], hi[1] * .6, low="8FAEDB", high="DDE5F2")
from scene_frozen_marks import *
from scene_frozen_view import *
