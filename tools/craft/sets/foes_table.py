"""Dicey Heights' five common toys, one joke each. Pushy Pawn: a pawn who won one boxing match. Card Shark: a card with a shark's grin and a dealer's
visor. Dice cup: it rattles, and dice are all it has for teeth. Rulebook: reads you the rules, then bites. Sand timer: the referee, with a whistle."""
from foes_table_kit import *
from shapes import _len
# --- Pushy Pawn ---------------------------------------------------------------------------------------------------------
PBODY = turned([(0, .0), (.40, .0), (.455, .06), (.44, .15), (.33, .30), (.235, .52), (.20, .74), (.215, .86), (0, .90)], round=.02)
PHEAD = join(ball((0, 1.21, .01), (.345, .325, .325)), ball((0, 1.10, .06), (.30, .20, .28)), k=.08)
def pawn_body(m, c, cross):
    P = [(.40, 0), (.455, .05), (.455, .13), (.37, .24)]; put(m, lathe(P, 18, 60), "wood", PINE, low=(.2, .0), wear=.3); f = PBODY
    put(m, lathe([(.385, .215), (.33, .32), (.24, .54), (.205, .76), (.215, .84)], 18, 90), "wood", c, low=(.7, .2), wear=.2); put(m, lathe([(.18, .82), (.335, .835), (.35, .875), (.33, .92), (.15, .94)], 18, 60), "wood", GOLDEN if cross else c, wear=.2)
    soft(m, PHEAD, 520, c, "wood", .055, low=(1.15, .92), wear=.2); eyes(m, PHEAD, .135, 1.235, .040, 1.4)
    for s in (-1, 1): mark(m, PHEAD, oval(s * .235, 1.115, .055, .036), .008, "E58FA8", "clay", 26, .022)
    if not cross: brows(m, PHEAD, ((.07, 1.375), (.14, 1.40), (.22, 1.36)), .022, INK); mouth(m, PHEAD, [(-.05, 1.105), (0, 1.09), (.05, 1.105)]); return
    brows(m, PHEAD, ((.045, 1.325), (.14, 1.375), (.235, 1.415)), .032, INK, (.0, .025)); mouth(m, PHEAD, [(-.115, 1.075), (-.05, 1.105), (.03, 1.108), (.125, 1.065)]); put(m, placed(pad(.045, .05, .022, .008), (.05, 1.075, .345), (10, 0, 4)), "clay", IVORY)
    # A prize belt much too big for him, a sweat band and a plaster.
    put(m, placed(lathe([(.275, -.075), (.315, -.06), (.305, .06), (.255, .075)], 18, 60), (0, .455, 0), (5, 0, -5)), "leather", INK, wear=.25); q = np.array([0, .455, .325]); put(m, placed(disc((0, 0, 0), (0, 0, 1), .155, .025, 14), q, (-14, 0, 0)), "brass", GOLDEN); put(m, placed(sign(1, .105)[0], q + (0, .012, .04), (-14, 0, 0)), "clay", "C9483C")
    me, _ = wrap(PHEAD, 0, .085, (-9, 4), (0, 1.43, 0), n=18, lift=.022, wob=0); put(m, me, "knit", "E8544A"); q, n = lay(PHEAD, (-.24, 1.36, 1.2)); put(m, facing(pad(.125, .05, .018, .008), q + n * .012, n, 32), "paper", "F0CFA6")
@piece("toy_t_pawn", 2600)
def t_pawn(m): pawn_body(m, PLUM, True)
@piece("toy_t_little8a4a86ff", 1700)
def t_little(m): pawn_body(m, PLUM, False)
@piece("toy_t_pawn_fist", 420)
def t_fist(m):                                                        # a boxing glove, thumb up; the same for both sides
    soft(m, join(ball((0, .0, .05), (.185, .165, .19)), pill((0, .10, .02), (0, .14, .14), .062, .058), k=.035), 220, "D9433A", "leather", .05, low=(.05, -.12)); put(m, placed(lathe([(.10, 0), (.135, .02), (.14, .10), (.10, .12), (0, .115)], 11, 60), (0, .02, -.10), (-90, 0, 0)), "felt", IVORY); put(m, placed(hoop(.142, .014, 11, 4), (0, .02, -.17), (90, 0, 0)), "felt", GOLDEN)
# --- Card Shark ---------------------------------------------------------------------------------------------------------------
SLAB = move(cut_out([tuple(q) for q in card_poly(1.06, 1.44, .16, 4)], .072, .03), (0, 0, 0))
def grin_line(n=13): x = np.linspace(-1, 1, n); return x * .40 - .03, -.05 - .06 * (1 - x ** 2) + .07 * x ** 2, -.05 - .33 * (1 - x ** 2) ** .8 + .07 * x ** 2
@piece("toy_t_card", 2600)
def t_card(m):
    P = card_poly(1.06, 1.44, .16, 4); put(m, slab(P, .072, .025), "paper", IVORY, low=(-.3, -.8), wear=.18); put(m, placed(flat(card_poly(.88, 1.24, .14, 3)), (0, 0, -.078), (0, 180, 0)), "paper", NAVY); put(m, merged([placed(sign(1, .27)[0], (0, 0, -.092), (0, 180, 0))] + [placed(flat(ring_of(4, .06)), (x * .30, y * .46, -.088), (0, 180, 0)) for x in (-1, 1) for y in (-1, 1)]), "clay", GOLDEN)
    x, hi, lo = grin_line(); gum = np.r_[np.c_[x * 1.08, lo - .045], np.c_[x * 1.08, hi + .035][::-1]]; put(m, placed(slab(gum, .012, .0), (0, 0, .078)), "clay", "A9385A"); put(m, placed(slab(np.r_[np.c_[x, lo], np.c_[x, hi][::-1]], .012, 0), (0, 0, .088)), "clay", NIGHT)
    th = []
    for k in range(6): a, b = (x[2 * k] + .008, x[2 * k + 2] - .008); y = lambda q, L: np.interp(q, x, L); c = (a + b) / 2; th.append(placed(slab([(a, y(a, hi) + .012), (c, y(c, hi) - .135), (b, y(b, hi) + .012)], .018, .008), (0, 0, .10)))
    for k in range(1, 5): a, b = x[2 * k] + .04, x[2 * k + 2] + .04; c = (a + b) / 2; th.append(placed(slab([(a, y(a, lo) - .012), (b, y(b, lo) - .012), (c, y(c, lo) + .10)], .018, .008), (0, 0, .10)))
    put(m, merged(th), "clay", "FFF8E8"); eyes(m, SLAB, .205, .235, .048, 1.35, c=NIGHT); brows(m, SLAB, ((.09, .335), (.20, .385), (.32, .445)), .034, INK, (0, .02))
    # Side view: the edge that leads when it charges has teeth and an eye of its own on both sides of it.
    put(m, merged([placed(lathe([(.075, 0), (0, .19)], 6, 100), (-.52, .02 - k * .14, 0), (0, 0, 90)) for k in range(4)]), "clay", "FFF8E8"); put(m, disc((-.531, .24, 0), (-1, 0, 0), .05, .012, 9), "clay", NIGHT)
    fin = lambda q, by, T: put(m, placed(slab(curve(q, 14), .055, .025), by, T), "felt", "4C70B4", wear=.25); fin([(-.26, -.10), (.27, -.10), (.25, .10), (.33, .47), (.05, .36), (-.16, .13)], (.05, .78, -.01), (0, 0, 0)); fin([(-.02, -.12), (.18, -.15), (.36, -.36), (.27, 0), (.36, .36), (.18, .15), (-.02, .12)], (.53, -.02, 0), (0, 0, 0))
    a = np.linspace(-1.45, 1.45, 12); r = np.c_[np.sin(a) * .47, 0 * a, .07 + np.cos(a) * .36]; b = np.c_[np.sin(a) * .47, 0 * a + .02, 0 * a + .07]; v = np.concatenate([b + (0, .03, 0), r, b]); v[12:24, 1] += -.055; k = np.arange(11); t = np.r_[np.c_[k, k + 12, k + 13], np.c_[k, k + 13, k + 1], np.c_[k + 24, k + 13, k + 12], np.c_[k + 24, k + 25, k + 13]]
    put(m, placed(soften(v, t, 60), (0, .53, 0), (6, 0, 0)), "felt", "2F8C62", wear=.1); put(m, brick((1.10, .085, .20), (0, .55, 0), .02), "felt", "256F4F")       # the dealer's visor
    put(m, merged([placed(sign(1, .085)[0], (.40, -.57, .078)), placed(sign(1, .085)[0], (-.41, .02, .078))]), "clay", PLUM); noodle(m, [(.52, -.16, .02), (.68, -.32, .10), (.60, -.46, .22)], .038, "4C70B4", (-.02, .10, .02), .085); noodle(m, [(-.52, -.26, .02), (-.66, -.40, .10), (-.62, -.50, .22)], .038, "4C70B4", (.02, .10, .02), .085)
@piece("toy_t_card_legs", 460)
def t_card_legs(m): boots(m, .21, 0, .14, .95, INK, "4C70B4", -.24, 150)
# --- Dice cup ----------------------------------------------------------------------------------------------------------------------
CUP = turned([(0, .17), (.38, .17), (.50, .30), (.555, .55), (.54, .85), (.565, 1.06), (0, 1.06)], round=.03)
@piece("toy_t_cup", 2900)
def t_cup(m):
    f = bumpy(CUP, lambda p: .012 * np.sin(p[:, 1] * 11 + 2 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 2))); body = carve(f, lambda p: CUP(p - [0, .25, 0]) + .07); soft(m, both(f, lambda p: p[:, 1] - 1.055), 640, LEATHER, "leather", .07, low=(.6, .2), wear=.34)
    put(m, lathe([(.55, 1.0), (.625, 1.02), (.64, 1.09), (.62, 1.16), (.54, 1.16), (.50, 1.08), (0, 1.07)], 20, 60), "leather", OAK, wear=.3); put(m, lathe([(.50, 1.085), (0, 1.086)], 14, 60), "clay", INK); put(m, lathe([(.36, .16), (.47, .19), (.525, .30), (.50, .35)], 20, 80), "leather", OAK, wear=.3)
    a = np.arange(14) * TAU / 14 + .1; put(m, merged([K.ribbon([(np.sin(q) * .642, 1.065, np.cos(q) * .642), (np.sin(q + .22) * .642, 1.085, np.cos(q + .22) * .642)], (np.sin(q), 0, np.cos(q)), .026) for q in a]), "clay", "F0D3A0")
    g = lambda q: (oval(0, .455, .235, .145, top=.525))(q); mark(m, f, lambda p: g(p) - .028, .008, OAK, "leather", 70, .035); mark(m, f, g, .016, NIGHT, "clay", 80, .032)
    for s in (-1, 1): die(m, .135, (s * .088, .478, .548), (4, s * 6, s * 5), IVORY, INK, (2,), 5, {2: 2 + (s > 0)})
    eyes(m, f, .19, .745, .056, 1.4); brows(m, f, ((.075, .865), (.19, .905), (.30, .885)), .040, OAK, (.045, -.02), mat="leather"); cheeks(m, f, .335, .60, .062, "D9764E")
    q, n = lay(f, (.40, .88, 1.3)); put(m, facing(pad(.17, .15, .022, .008), q + n * .012, n, 14), "leather", "C98A56"); boots(m, .21, .02, .22, 1.12); noodle(m, [(.54, .66, .05), (.74, .52, .12), (.62, .36, .30)], .052, LEATHER, (-.03, .12, 0), .10, "leather", OAK); noodle(m, [(-.54, .66, .05), (-.76, .60, .16), (-.72, .80, .30)], .052, LEATHER, (.10, .06, 0), .10, "leather", OAK)
@piece("toy_t_cup_dice", 460)
def t_dice(m):
    for i, (x, y, z, s, c, k, T) in enumerate(((-.21, .05, .13, .34, IVORY, INK, (12, 20, 14)), (.20, .05, .16, .32, SKY, INK, (-8, 40, -18)), (.03, .28, .0, .33, IVORY, PLUM, (14, 12, 10)), (.04, .03, -.24, .32, GOLDEN, INK, (10, 60, -20)))): die(m, s, (x, y, z), T, c, k, (1, 2) if i < 3 else (1, 5), 5, {1: (3, 2, 5, 1)[i], 2: (1, 4, 3, 2)[i], 5: 1})
def tdie(m, c, k): die(m, .5, (0, 0, 0), color=c, ink=k, show=(1, 2, 3, 4, 5, 6), n=5)
for h_, c_, k_ in (("fff2d8ff", IVORY, INK), ("7fc4d8ff", SKY, INK), ("e8b04aff", GOLDEN, INK)): piece("toy_t_die" + h_, 200)(lambda m, c=c_, k=k_: tdie(m, c, k))
# --- Rulebook ----------------------------------------------------------------------------------------------------------------------------
@piece("toy_t_book_spine", 700)
def t_spine(m):
    a = np.linspace(-1.5, 1.5, 8); P = np.c_[np.sin(a) * .27, -np.cos(a) * .16 - .33]; v = np.concatenate([np.c_[P[:, 0], np.full(8, y), P[:, 1]] for y in (.23, 1.87)]); put(m, both_sides(soften(v, np.r_[np.c_[np.arange(7), np.arange(1, 8), np.arange(8, 15)], np.c_[np.arange(1, 8), np.arange(9, 16), np.arange(8, 15)]][:, ::-1], 90)), "leather", "2F7355", wear=.25)
    for y in (.46, 1.05, 1.64): put(m, tube(np.c_[P[:, 0] * 1.04, np.full(8, y), P[:, 1] * 1.04 + .01], [.052], 5, crease=100), "leather", GOLDEN)
    boots(m, .25, -.10, .26, 1.45, OAK, "2F7355")
def t_cover(m, s):
    g = lambda y: y; put(m, brick((.105, 1.72, 1.14), (s * .205, .83, .52), .035), "leather", FELTG, low=(.6, 0), wear=.3); put(m, brick((.17, 1.52, 1.0), (s * .073, .83, .49), .02), "paper", "EBD9B0", low=(.3, 0)); put(m, merged([brick((.176, .016, 1.006), (s * .073, .22 + i * .175, .49), 0) for i in range(8)]), "paper", "BFA878")
    for y in (.05, 1.61): put(m, brick((.15, .21, .23), (s * .205, y, .99), .03), "brass", GOLDEN)
    # The face lies on the pages' front edge, one half each: reading glasses, a stern brow, notes for teeth.
    z = .995; put(m, facing(flat(ring_of(12, .125)), (s * .135, 1.20, z + .012), (0, 0, 1)), "clay", "FFF6E2"); put(m, placed(hoop(.135, .026, 14, 5, turn=(90, 0, 0)), (s * .135, 1.20, z + .02)), "brass", "B8462F"); put(m, facing(flat(ring_of(9, .050) * [1, 1.35]), (s * .120, 1.19, z + .024), (0, 0, 1)), "clay", NIGHT); put(m, facing(flat(ring_of(5, .017)), (s * .120 + .016, 1.215, z + .031), (0, 0, 1)), "clay", "FFF6E6")
    put(m, tube([(s * .02, 1.365, z + .03), (s * .14, 1.425, z + .045), (s * .29, 1.475, z + .02)], [.026, .048, .022], 6, 5, crease=120), "felt", "245C44"); put(m, tube([(s * .27, 1.22, z), (s * .285, 1.24, .86), (s * .275, 1.22, .72)], [.018], 4, crease=100), "brass", "B8462F")
    put(m, merged([placed(slab([(-.085, .0), (.085, .0), (.03, -.24), (-.02, -.23)], .014, .005), (s * (.075), .985 - k * .20, z + .02 + .05 * (k % 2)), (0, 0, s * 78)) for k in range(4)]), "paper", "FFD85A"); put(m, brick((.10, .78, .02), (s * .05, .68, z - .002), 0), "clay", "A9385A")
    put(m, placed(slab([(-.075, 0), (.075, 0), (.075, -.42), (0, -.34), (-.075, -.42)], .012, .004), (s * .06, .10, .74), (0, 90, 4)), "felt", PLUM)
    a, b = sign(2 if s > 0 else 1, .31); L = lambda q, d: placed(q, (s * (.262 + d), .95, .52), (0, s * 90, 0)); put(m, L(ring_plate(.40), 0), "leather", "2F7355"); put(m, L(a, .016), "brass", GOLDEN)
    if b is not None: put(m, L(b, .016), "leather", "2F7355")
def ring_plate(r): return flat(ring_of(14, r), .004)
@piece("toy_t_book_left", 1100)
def t_left(m): t_cover(m, -1)
@piece("toy_t_book_right", 1100)
def t_right(m): t_cover(m, 1)
# --- Sand timer -----------------------------------------------------------------------------------------------------------------------------
@piece("toy_t_glass", 2700)
def t_glass(m):
    for s in (-1, 1): put(m, lathe([(.44, s * .72 - .085), (.50, s * .72 - .05), (.50, s * .72 + .05), (.45, s * .72 + .085), (0, s * .72 + .085)], 18, 50), "wood", PINE, wear=.3); put(m, lathe([(0, .57), (.44, .57), (.45, .64)] if s > 0 else [(.45, -.64), (.44, -.57), (0, -.57)], 16, 50), "wood", OAK)
    put(m, lathe([(.37, -.58), (.385, -.42), (.24, -.17), (.055, 0), (.24, .17), (.385, .42), (.37, .58)], 16, 100), "clay", "CBE6EC", low=(-.1, -.6), wear=.05)
    for a in (90, -90, 180): x, z = np.sin(np.radians(a)) * .42, np.cos(np.radians(a)) * .42; put(m, placed(lathe([(.045, -.62), (.07, -.50), (.042, -.38), (.045, -.06), (.075, 0), (.045, .06), (.042, .38), (.07, .50), (.045, .62)], 7, 80), (x, 0, z)), "wood", PINE, wear=.25)
    f = move(ball((0, 0, 0), (.375, .275, .15)), (0, .27, .30), (-4, 0, 0)); soft(m, f, 340, GOLDEN, "brass", .05, wear=.1); eyes(m, f, .150, .310, .042, 1.35, n=60); brows(m, f, ((.045, .375), (.14, .408), (.225, .42)), .038, OAK, (0, .02))
    for s in (-1, 1): put(m, tube([(s * .015, .195, .46), (s * .11, .205, .47), (s * .20, .155, .44), (s * .245, .19, .40)], [.028, .052, .036, .010], 6, 7, crease=120), "felt", "F4EAD6")
    # A whistle on a cord, a bow tie on the narrow waist: tonight he is the referee.
    put(m, placed(merged([slab([(0, 0), (.15, .075), (.15, -.075)], .035, .015), slab([(0, 0), (-.15, -.075), (-.15, .075)], .035, .015), knob((0, 0, .0), .045, 8, 4)]), (0, -.015, .115)), "felt", INK); put(m, tube([(-.36, .10, .16), (-.22, -.22, .38), (-.05, -.32, .42)], [.015], 4, 8, crease=100), "felt", "D9433A"); put(m, tube([(.36, .10, .16), (.20, -.20, .38), (.0, -.32, .42)], [.015], 4, 8, crease=100), "felt", "D9433A")
    soft(m, join(can((-.02, -.385, .43), .078, .035, .012, (0, 0, 1)), box((.075, -.342, .43), (.075, .032, .035), .01), k=.01), 130, "D9433A", "clay", .035); put(m, facing(flat(ring_of(7, .024)), (-.02, -.385, .468), (0, 0, 1)), "clay", NIGHT)
    noodle(m, [(.43, .02, .02), (.66, -.12, .08), (.52, -.26, .22)], .045, PINE, (-.02, .11, .0), .092, "wood", "F6F0E0"); noodle(m, [(-.43, .02, .02), (-.66, .06, .10), (-.70, .28, .16)], .045, PINE, (.09, .06, 0), .092, "wood", "F6F0E0")
@piece("toy_t_glass_sand", 100)
def t_sand(m): put(m, lathe([(.05, 0), (.27, .19), (.41, .43), (.40, .53), (0, .50)], 14, 80), "felt", "E27FB8")
@piece("toy_t_glass_heap", 90)
def t_heap(m): put(m, lathe([(.40, .0), (.415, .16), (.27, .42), (.075, .575)], 14, 80), "felt", "E27FB8")
@piece("toy_t_glass_feet", 420)
def t_feet(m): boots(m, .20, 0, .22, 1.05)
# --- A square of the board that turns over: nearly white, it takes the colour of the board; its secret side shows a button or star ---------
@piece("toy_t_flip_tile", 190)
def t_tile(m):
    w = 2.48; put(m, brick((w, .20, w), (0, 0, 0), .05), "wood", "FFFFFF", wear=.25)
    for s in (1, -1):
        T = (-90 * s, 0, 0); put(m, placed(flat(card_poly(w * .80, w * .80, .10, 3)), (0, s * .106, 0), T), "felt", "E9E4DC"); put(m, merged([placed(flat(outline("star", .26, 4, .5)), (x * .74, s * .112, z * .74), T) for x in (-1, 1) for z in (-1, 1)]), "clay", "C9B79A")
    put(m, placed(sign(2, .52)[0], (0, -.113, 0), (90, 0, 0)), "clay", "A98F6C")
