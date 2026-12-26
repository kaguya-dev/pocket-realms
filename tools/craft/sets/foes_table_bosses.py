"""Dicey Heights' four masters. Baron Boardom: a pawn who crowned himself, bored by everybody, his moustache two pencils. Double Dominic: a gentleman made of
dominoes, everything twice. Madame Shuffle: a fortune teller whose hair and skirt are cards. The Half-Painted Dragon paints its own grey half.
Each part lies round the origin of the bone or node that table_baron_look.gd hangs it on."""
from foes_table_kit import *
from shapes import _len
WINE, SILK, NIGHTB, ROSE, FACEC = "8C3F78", "7348AE", "34305E", "E27FAE", "EFC39A"
def ink_foot(m, r, top, sides=18): put(m, lathe([(r, 0), (r, .12), (r * .93, .17)], sides, 45), "wood", INK); put(m, lathe([(r * .95, .15), (r * .6, .215), (0, .24)], sides, 100), "felt", top)
def lids(m, f, x, y, r, c, drop=.45):
    """Heavy eyelids: they cover the upper part of each eye."""
    for s in (-1, 1): mark(m, f, lambda p, s=s: np.maximum(oval(s * x, y, r * 1.5, r * 1.75)(p), y + r * drop - p[:, 1]), .024, c, "clay", 40, r * .30)
def staff(m, c, y0=-.43, y1=1.12, r=.066): put(m, along([(r, 0), (r * .86, .5), (r, 1)], (0, y0, 0), (0, y1, 0), 9), "wood", c, wear=.35); put(m, knob((0, y0 - .03, 0), .115, 9, 5), "brass", GOLDEN)
# --- Baron Boardom ------------------------------------------------------------------------------------------------------------
@piece("toy_baron_keep", 2400)
def b_keep(m):
    ink_foot(m, 1.02, FELTG); f = turned([(0, .18), (.60, .18), (.70, .34), (.77, .62), (.79, .90), (0, .90)], round=.04); f = bumpy(f, lambda p: .016 * np.sin(p[:, 1] * 9 + 2 * np.sin(np.arctan2(p[:, 0], p[:, 2]) * 2))); soft(m, both(f, lambda p: p[:, 1] - .89), 700, LEATHER, "leather", .085, low=(.6, .2), wear=.35)
    put(m, lathe([(.76, .84), (.855, .86), (.875, .93), (.84, 1.0), (.74, .99), (.70, .90), (0, .89)], 24, 60), "leather", OAK, wear=.3); a = np.arange(16) * TAU / 16; put(m, merged([K.ribbon([(np.sin(q) * .875, .915, np.cos(q) * .875), (np.sin(q + .2) * .872, .94, np.cos(q + .2) * .872)], (np.sin(q), 0, np.cos(q)), .03) for q in a]), "clay", "F0D3A0")
    die(m, .40, (0, .56, .70), (-6, 0, 45), IVORY, INK, (2,), 8, {2: 1}); die(m, .30, (-.80, .36, .42), (0, 30, 0), PLUM, IVORY, (1, 2, 4), 5); pawn(m, .52, NAVY, (.82, .18, .36), 8, head=4); pawn(m, .44, BRASS, (.58, .18, .72), 8, ring_=None, head=4)
@piece("toy_baron_chest", 2300)
def b_chest(m):
    f = join(turned([(0, -.44), (.50, -.44), (.545, -.28), (.50, .02), (.42, .26), (.25, .40), (0, .42)], round=.03), ball((0, -.16, .10), (.47, .33, .44)), k=.06); soft(m, f, 560, WINE, "felt", .06, low=(-.1, -.45)); mark(m, f, lambda p: np.maximum(np.abs(p[:, 0]) - .175 + .12 * (p[:, 1] - .2), np.abs(p[:, 1] + .08) - .33), .014, IVORY, "felt", 100, .05)
    for y in (.13, -.05, -.23): q, n = lay(f, (0, y, 1.3)); put(m, disc(q + n * .02, n, .050, .018, 9), "brass", GOLDEN)
    for s in (-1, 1): q, n = onto(f, [(s * (.205 + .03 * k), .25 - k * .16, 1.3) for k in range(5)], (0, 0, -1)); put(m, tube(q + n * .012, [.034], 5, crease=120), "felt", GOLDEN)
    put(m, lathe([(.50, -.44), (.565, -.42), (.565, -.33), (.51, -.31)], 20, 60), "leather", GOLDEN)
    for i in range(9):                                                # the ruff: cards all round
        a = np.degrees((i - 4) * .52 + np.pi); q = np.radians(a); P = card_poly(.36, .52, .16); g = lambda e: placed(placed(e, turn=(35, 0, 0)), (np.sin(q) * .43, .45, np.cos(q) * .43 - .02), (0, a, 0)); put(m, g(plate(P, .016)), "paper", IVORY); w = (NAVY, "C24A5C")[i % 2]; put(m, g(placed(sign(i, .11)[0], (0, .04, .024))), "clay", w); put(m, g(placed(sign(i, .11)[0], (0, .04, -.024), (0, 180, 0))), "clay", w)
def b_stack(m, first):
    put(m, knob((0, .02, 0), (.27, .16, .27), 14, 6), "felt", WINE)
    for i in range(5):
        c = IVORY if (i + first) % 2 else (NAVY, FELTG)[first]; by = (np.sin(i * 2) * .025, .10 + i * .105, np.cos(i * 2) * .025); put(m, placed(lathe([(.235, 0), (.25, .02), (.25, .085), (.23, .103), (0, .103)] if i == 4 else [(.235, 0), (.25, .02), (.25, .085), (.23, .103), (.15, .103)], 10, 50), by), "wood", c)
        put(m, placed(merged([K.ribbon([(np.sin(a) * .254, .012, np.cos(a) * .254), (np.sin(a) * .254, .092, np.cos(a) * .254)], (np.sin(a), 0, np.cos(a)), .07) for a in np.arange(5) * TAU / 5 + i]), by), "clay", OAK if c == IVORY else IVORY)
    put(m, placed(sign(1, .15)[0], (0, .632, 0), (-90, 0, 0)), "clay", GOLDEN)
@piece("toy_baron_tower1", 620)
def b_t1(m): b_stack(m, 1)
@piece("toy_baron_tower-1", 620)
def b_t2(m): b_stack(m, 0)
BH = join(ball((0, .37, 0), (.53, .50, .50)), ball((0, .20, .08), (.45, .30, .44)), k=.08); NOSE = join(ball((0, .315, .56), (.125, .145, .13)), ball((0, .43, .50), (.07, .12, .08)), k=.04)
@piece("toy_baron_helmet", 3300)
def b_helmet(m):
    put(m, lathe([(.24, -.12), (.33, -.08), (.31, .02), (.20, .04)], 16, 90), "felt", WINE); soft(m, BH, 620, SKINW, "wood", .06, low=(.2, -.1), wear=.3); soft(m, NOSE, 130, "E3A86C", "wood", .045, wear=.2); cheeks(m, BH, .33, .24, .07, "C9714E"); mouth(m, BH, [(-.12, .035), (0, .062), (.12, .030)], .016)
    for s in (-1, 1):                                                 # two pencil ends under his nose
        pencil(m, .50, .062, GOLDEN, 7, True, (s * .03, .185, .515), (0, -s * 24, -s * 78 + (4 if s > 0 else 0))); q, n = onto(BH, [(s * x, y, 1.4) for x, y in ((.07, .60 + .03 * (s > 0)), (.20, .655 + .05 * (s > 0)), (.34, .615 + .03 * (s > 0)))], (0, 0, -1)); put(m, tube(q + n * .02, [.026, .055, .022], 6, 6, crease=120), "felt", OAK)
    # A paper crown twice his size; a die where others have a jewel.
    n = 9; w = lambda a: (np.where(np.arange(len(a)) % 2, 1.10, .98), np.where(np.arange(len(a)) % 2, .30, -.04)); T = (-4, 0, -7); g = lambda q: placed(q, (0, .72, -.03), T); band = K.skin([K.loop(.485, 0, 18), K.loop(.55, .24, 18), K.loop(.60, .30, 18, w)], 60); put(m, g(both_sides(band)), "paper", GOLDEN, wear=.2); put(m, g(lathe([(.50, .0), (.525, .02), (.53, .07), (.505, .09)], 18, 60)), "brass", "D9902E")
    put(m, g(lathe([(.50, .16), (.44, .36), (.24, .46), (0, .48)], 14, 100)), "felt", WINE); put(m, g(merged([knob((np.sin(a) * .66, .60, np.cos(a) * .66), .055, 6, 4) for a in (np.arange(9) * 2 + 1) * TAU / 18])), "clay", IVORY); bring(m, lambda q: die(q, .24, (0, 0, 0), (0, 0, 45), IVORY, INK, (2,), 6, {2: 1}), tuple(g((np.array([[0, .15, .555]]), np.array([[0, 0, 1.0]]), np.zeros((0, 3), int)))[0][0]), (-4, 0, 0))
    q, nn = lay(BH, (-.30, .50, 1.3)); put(m, placed(hoop(.105, .018, 14, 4, turn=(90, 0, 0)), (.195, .465, .475), (0, 20, 0)), "brass", GOLDEN); put(m, tube([(.29, .42, .44), (.37, .22, .43), (.38, .02, .40), (.30, -.10, .38)], [.010], 4, 8, crease=100), "brass", GOLDEN)     # an eyeglass
@piece("toy_baron_eyes", 420)
def b_eyes(m): eyes(m, BH, .185, .455, .052, 1.35); lids(m, BH, .185, .455, .052, "BE8450", .30)
GL = dict(cuff=GOLDEN, joint=WINE)
@piece("toy_baron_arm", 300)
def b_arm(m): sleeve(m, WINE, 1.15, WINE)
@piece("toy_baron_fist", 700)
def b_fist(m): glove(m, "F3E9D2", 1.2, GOLDEN, WINE, WINE, 300, None)
@piece("toy_baron_spade", 700)
def b_mace(m):
    staff(m, PINE); put(m, lathe([(.09, 1.02), (.15, 1.06), (.23, 1.20), (.10, 1.24)], 12, 60), "brass", GOLDEN); put(m, lathe([(.073, -.08), (.09, -.04), (.09, .34), (.073, .38)], 9, 60), "leather", WINE); die(m, .80, (0, 1.6, 0), (0, 23, 0), IVORY, INK, (1, 2, 3, 4, 5, 6), 8)
@piece("toy_baron_shield", 800)
def b_cards(m):                                                       # his hand of cards, looks to +x
    for i in range(5): a = np.degrees((2 - i) * .34); q = euler((0, 0, a)) @ [0, .36, 0]; p = Piece("x", 0); card(p, .47, q + (0, -.12, i * .035), (0, 0, a), i, ("C24A5C", INK)[i % 2], NAVY); [m.add(placed((r["v"], r["n"], r["i"]), turn=(0, 90, 0)), r["mat"], "FFFFFF", tint=lambda v, c=r["c"]: c) for r in p.parts]
# --- Double Dominic ----------------------------------------------------------------------------------------------------------------------
@piece("toy_domino_keep", 1500)
def d_keep(m):
    for i in range(3):
        for s in (-1, 1): ac = i % 2 == 0; bring(m, lambda q, i=i, s=s: domino(q, 1.74 - i * .12, (0, 0, 0), (0, 0, 0), 1 + i, 4 - i + (s > 0), ("EAD6AE", IVORY)[i % 2], n=6), (0 if ac else s * .42, .13 + i * .255, s * .42 if ac else 0), (-90, 90 if ac else 0, 0) if ac else (-90, 0, 0))
@piece("toy_domino_chest", 1500)
def d_chest(m):
    B = K.brick; put(m, B((.70, 1.32, .27), (0, 0, .05), .06), "wood", IVORY, low=(-.1, -.6)); put(m, merged([placed(flat(ring_of(8, .062) + np.array(p) * .175 + [0, s * .33 - .03]), (0, 0, .189)) for s in (-1, 1) for p in PIPS[5]]), "clay", INK)
    put(m, B((.78, 1.18, .30), (0, -.03, -.09), .05), "felt", NAVY); L = lambda s: [(s * .39, .52), (s * .17, .50), (s * .09, .02), (s * .20, -.60), (s * .39, -.60)]
    for s in (-1, 1): P = np.array(L(s)); put(m, placed(slab(P, .030, .012), (0, 0, .195)), "felt", NAVY); put(m, placed(slab(np.array([(s * .36, .50), (s * .15, .48), (s * .10, .16), (s * .30, .26)]), .022, .01), (0, 0, .235)), "felt", "5F82C4"); put(m, disc((s * .16, -.12, .235), (0, 0, 1), .04, .02, 8), "brass", GOLDEN); put(m, disc((s * .18, -.32, .235), (0, 0, 1), .04, .02, 8), "brass", GOLDEN)
    put(m, tube([(0, .46 + .02 * np.sin(a), 0) + np.array([np.sin(a) * .34, 0, np.cos(a) * .30 + .03]) for a in np.linspace(0, TAU, 15)], [.105], 7, crease=120), "knit", PLUM); put(m, placed(slab([(-.10, .06), (.10, .06), (.13, -.44), (-.11, -.42)], .035, .015), (.20, .36, .33), (-8, 0, 10)), "knit", PLUM); put(m, tube([(-.17, -.13, .25), (-.06, -.24, .27), (.06, -.24, .27), (.17, -.13, .25)], [.018], 5, 9, crease=100), "brass", GOLDEN)
def d_shoulder(m, k): put(m, knob((0, .02, 0), (.25, .17, .25), 12, 6), "felt", NAVY); domino(m, .74, (0, .40, 0), (0, 0, 0), k, k, both=True)
@piece("toy_domino_tower1", 460)
def d_t1(m): d_shoulder(m, 4)
@piece("toy_domino_tower-1", 460)
def d_t2(m): d_shoulder(m, 2)
DHEAD = box((0, .36, .05), (.53, .37, .26), .07)
@piece("toy_domino_helmet", 2600)
def d_face(m):
    put(m, K.brick((1.06, .74, .52), (0, .36, .05), .07), "wood", IVORY, low=(.3, 0)); soft(m, ball((0, .30, .35), (.125, .11, .11)), 130, "D9785E", "wood", .045)
    for s in (-1, 1): put(m, disc((s * .40, .12, .312), (0, 0, 1), .060, .006, 10), "clay", INK); put(m, disc((s * .40, .27, .312), (0, 0, 1), .060, .006, 10), "clay", INK); put(m, tube([(s * .01, .185, .36), (s * .12, .165, .37), (s * .24, .185, .35), (s * .31, .27, .33), (s * .26, .31, .33)], [.03, .055, .042, .025, .012], 6, 9, crease=120), "felt", INK); put(m, tube([(s * .10, .575 + .02 * s, .33), (s * .23, .63 + .03 * s, .335), (s * .37, .60 + .03 * s, .33)], [.02, .042, .018], 5, 6, crease=120), "felt", INK)
    mouth(m, DHEAD, [(-.09, .075), (.02, .055), (.12, .085)], .014); T = (-6, 0, 5); g = lambda q: placed(q, (0, .74, -.05), T); br = lambda a, y, r: np.where(r > .55, .05 * np.cos(a * 2), 0)
    put(m, g(fluted([(.45, -.02), (.74, -.03), (.78, .01), (.74, .05), (.45, .06)], 24, br, 70)), "felt", NAVY); f = turned([(0, 0), (.47, 0), (.43, .30), (.41, .46), (.30, .52), (0, .47)], round=.03); f = join(carve(f, ball((0, .56, .02), (.13, .13, .34)), k=.06)); soft(m, move(move(f, turn=T), (0, .74, -.05)), 330, NAVY, "felt", .06); put(m, g(lathe([(.47, .05), (.49, .07), (.475, .17), (.44, .18)], 18, 60)), "felt", PLUM)
    bring(m, lambda q: domino(q, .46, (0, 0, 0), (0, 0, 0), 4, 4, "EAD6AE"), (.42, 1.02, .16), (-8, 34, -17))
@piece("toy_domino_eyes", 420)
def d_eyes(m): eyes(m, DHEAD, .235, .455, .056, 1.35); lids(m, DHEAD, .235, .455, .056, "D9C092", .45)
@piece("toy_domino_arm", 300)
def d_arm(m): sleeve(m, NAVY, 1.15, NAVY)
@piece("toy_domino_fist", 700)
def d_fist(m): glove(m, "F3E9D2", 1.2, PLUM, NAVY, NAVY, 300, None)
@piece("toy_domino_spade", 560)
def d_hammer(m): staff(m, PINE); put(m, lathe([(.10, 1.05), (.15, 1.08), (.15, 1.26), (.10, 1.29)], 10, 60), "brass", GOLDEN); bring(m, lambda q: domino(q, 1.52, (0, 0, 0), (0, 0, 0), 6, 6, both=True, n=6), (0, 1.55, 0), (0, 0, 90))
@piece("toy_domino_shield", 260)
def d_spare(m): domino(m, 1.12, (0, 0, 0), (0, 90, 0), 3, 4, both=True)
# --- Madame Shuffle --------------------------------------------------------------------------------------------------------------------------
@piece("toy_shuffle_keep", 2600)
def s_skirt(m):
    w = lambda a, y, r: .06 * np.sin(a * 8) * step(.7, .1, y); put(m, fluted([(.86, .02), (.99, .06), (.90, .30), (.68, .62), (.46, .92), (.40, 1.02)], 32, w, 100), "felt", SILK, low=(.6, .0)); a = np.linspace(0, TAU, 25); r = .985 + .06 * np.sin(a * 8); put(m, tube(np.c_[np.sin(a) * r, 0 * a + .07, np.cos(a) * r], [.048], 5, crease=120), "felt", GOLDEN)
    for row in range(2):
        for i in range(10 - row * 2):
            a = 360 * (i + .5 * row) / (10 - row * 2); q = np.radians(a); r = .90 - row * .235; tilted(m, .47 - row * .04, (np.sin(q) * r, .37 + row * .37, np.cos(q) * r), -31, a, i + row)
def tilted(m, w, c, lean, yaw, k, roll=0, back=NIGHTB, both=False):
    p = Piece("x", 0); card(p, w, (0, 0, 0), (0, 0, 0), k, ("C24A5C", INK, SILK)[k % 3], back, None, both)
    for q in p.parts: me = placed(placed(placed((q["v"], q["n"], q["i"]), turn=(0, 0, roll)), turn=(lean, 0, 0)), c, (0, yaw, 0)); m.add(me, q["mat"], "FFFFFF", tint=lambda v, u=q["c"]: u)
@piece("toy_shuffle_chest", 1500)
def s_bodice(m):
    f = join(turned([(0, -.42), (.36, -.42), (.30, -.24), (.34, .02), (.40, .20), (.24, .38), (0, .40)], round=.03), ball((0, .12, .10), (.36, .22, .30)), k=.05); soft(m, f, 460, NIGHTB, "felt", .055, low=(-.1, -.4)); put(m, lathe([(.34, -.42), (.41, -.39), (.39, -.27), (.31, -.25)], 18, 60), "leather", GOLDEN)
    a = np.linspace(0, TAU, 15); put(m, tube(np.c_[np.sin(a) * .39, .29 - .08 * np.cos(a), np.cos(a) * .33 + .03], [.075], 6, crease=120), "plush", ROSE); q, n = lay(f, (0, .06, 1.2)); put(m, facing(placed(slab(outline("star", .13, 5, .5), .025, .01)), q + n * .02, n), "brass", GOLDEN); put(m, knob(q + n * .055, (.045, .045, .03), 8, 4), "clay", SKY)
    for y in (-.10, -.20): q, n = lay(f, (0, y, 1.2)); put(m, disc(q + n * .01, n, .032, .015, 7), "brass", GOLDEN)
@piece("toy_shuffle_tower1", 520)
def s_puff(m):
    soft(m, bumpy(ball((0, .05, 0), (.31, .27, .31)), lambda p: .018 * np.cos(np.arctan2(p[:, 0], p[:, 2]) * 8)), 240, SILK, "felt", .07); put(m, hoop(.19, .045, 12, 5, (0, .27, 0)), "felt", GOLDEN)
    for i in range(3): tilted(m, .30, ((i - 1) * .16, .50 - abs(i - 1) * .05, .02 * i), 0, 0, i, (1 - i) * 22)
PIECES["toy_shuffle_tower-1"] = PIECES["toy_shuffle_tower1"]
SH = join(ball((0, .36, .04), (.43, .44, .41)), ball((0, .22, .10), (.35, .28, .34)), k=.07)
@piece("toy_shuffle_helmet", 3600)
def s_head(m):
    put(m, along([(.13, 0), (.14, 1)], (0, -.14, 0), (0, .06, 0), 9), "clay", FACEC); soft(m, SH, 560, FACEC, "clay", .055, low=(.2, -.1), wear=.08); hair = carve(ball((0, .46, -.06), (.52, .48, .47)), both(ball((0, .28, .52), (.375, .40, .44))), k=.04); hair = join(hair, twin(ball((.40, .16, .02), (.13, .24, .18))), k=.06); soft(m, hair, 460, NIGHTB, "hair", .06, wear=.25)
    for i in range(7): a = (3 - i) * .40; q = euler((-7, 0, np.degrees(a))) @ [0, .66, 0]; tilted(m, .54, q + (0, .52, -.24 - i * .016), -7, 0, i, np.degrees(a), both=True)
    put(m, placed(hoop(.485, .055, 18, 5, sz=.92), (0, .66, -.03), (-9, 0, 0)), "felt", GOLDEN); q = np.array([0, .735, .44]); put(m, knob(q, (.10, .125, .06), 10, 5), "clay", ROSE); soft(m, ball((0, .275, .47), (.045, .038, .04)), 50, "E0A67E", "clay", .03); cheeks(m, SH, .26, .215, .068, ROSE)
    mark(m, SH, lambda p: np.maximum(oval(.02, .145, .085, .045)(p), -oval(.02, .185, .07, .03)(p)), .014, "A9325E", "clay", 60, .018); put(m, disc((.20, .135, .425), (.3, 0, 1), .014, .008, 6), "clay", NIGHT); brows(m, SH, ((.07, .515), (.17, .575), (.29, .555)), .020, NIGHTB, (.0, .03))
    for s in (-1, 1): bring(m, lambda q: die(q, .16, (0, 0, 0), (17, 28, 11), IVORY, INK, (2, 3, 4), 5), (s * .50, .0, .10)); put(m, stick((s * .47, .22, .10), (s * .50, .08, .10), .014, 5), "brass", GOLDEN)
@piece("toy_shuffle_eyes", 520)
def s_eyes(m):
    eyes(m, SH, .170, .395, .050, 1.35); lids(m, SH, .170, .395, .050, SILK, .40)
    for s in (-1, 1):
        for k in range(2): q, n = onto(SH, [(s * (.225 + .0 * k), .42 + .035 * k, 1.2), (s * (.285 - .01 * k), .435 + .06 * k, 1.2)], (0, 0, -1)); put(m, tube(q + n * .015, [.013, .006], 4, crease=100), "felt", NIGHT)
@piece("toy_shuffle_arm", 300)
def s_arm(m): sleeve(m, FACEC, .92, SILK)
@piece("toy_shuffle_fist", 700)
def s_fist(m): glove(m, NIGHTB, 1.0, GOLDEN, NIGHTB, NIGHTB, 300, None)
@piece("toy_shuffle_spade", 420)
def s_rake(m): staff(m, PINE, y1=1.62, r=.055); put(m, knob((0, 1.58, 0), .11, 9, 5), "brass", GOLDEN); put(m, K.brick((1.08, .36, .11), (0, 1.79, 0), .03), "wood", PINE, wear=.3); put(m, K.brick((1.16, .085, .16), (0, 1.99, 0), .02), "brass", GOLDEN); put(m, merged([placed(sign(1, .12)[0], (0, 1.79, z), (0, y, 0)) for z, y in ((.062, 0), (-.062, 180))]), "clay", PLUM)
@piece("toy_shuffle_shield", 700)
def s_deck(m):
    for i in range(4):
        p = Piece("x", 0); tilted(p, .62, (0, .05, i * .07), 0, 0, i, 8 * (i - 1.5), SILK, True); [m.add(placed((r["v"], r["n"], r["i"]), turn=(0, 90, 0)), r["mat"], "FFFFFF", tint=lambda v, c=r["c"]: c) for r in p.parts]
# --- The Half-Painted Dragon --------------------------------------------------------------------------------------------------------------------
SCALEC, BELLYC, WINGC, GREYC = "319384", "EFD79A", "9259B8", "A9A5B8"
def half(c, x, y, edge=0.0, seed=0.0):
    """Paint left of the ragged edge (its own left, +x), grey undercoat on the other side."""
    e = edge + .035 * np.sin(y * 13 + seed) + .025 * np.sin(y * 31 + seed); g = c.mean(1, keepdims=True) * .60 + .27; return np.where((x > e)[:, None], c, g * [1, .985, 1.08])
def scaly(m, f, n, h, belly=None, edge=0.0, low=None, halfed=True, box_=BOX):
    me = cut(f, n, h, *box_, scan=.06); v = me[0]; c = tone(me, SCALEC, low=low)(v)
    if belly is not None: b = belly(v); c[b] = tone(me, BELLYC, low=low)(v)[b]
    m.add(me, "clay", "FFFFFF", tint=lambda _: half(c, v[:, 0], v[:, 1], edge) if halfed else c)
def pair(m, make, mat, c):
    """The same small thing on both sides, painted on its left only."""
    G = tuple(rgb(c).mean() * .60 + .27 for _ in range(3)); hx = "%02X%02X%02X" % tuple(int(255 * q) for q in G)
    for s in (1, -1): put(m, make(s), mat, c if s > 0 else hx)
@piece("toy_dragon_keep", 2900)
def r_legs(m):
    ink_foot(m, 1.1, "6B8B56"); T = lock([(0, .62, -.40), (.55, .42, -.78), (1.05, .36, -.55), (1.15, .38, .05), (.98, .52, .42)], [.36, .27, .20, .13, .04], steps=9); two = [ball((s * x, y, z), r) for s in (-1, 1) for (x, y, z), r in (((.42, .50, .05), (.36, .42, .46)), ((.47, .27, .46), (.23, .14, .32)))]
    scaly(m, join(ball((0, .74, -.08), (.52, .44, .46)), T, *two, k=.09), 1250, .075, lambda v: (np.abs(v[:, 0]) < .30) & (v[:, 2] > .22) & (v[:, 1] > .5), low=(.7, .2), box_=((-1.4, .1, -1.3), (1.6, 1.4, 1.2)))
    pair(m, lambda s: merged([placed(lathe([(.075, -.05), (.05, .08), (0, .17)], 6, 100), (s * (.47 + (k - 1) * .145), .25, .74 - .03 * abs(k - 1)), (84, 0, 0)) for k in range(3)]), "clay", IVORY); put(m, placed(slab([(-.16, 0), (.16, 0), (.19, .16), (0, .38), (-.19, .16)], .04, .015), (.98, .50, .42), (0, 30, -15)), "clay", WINGC)
@piece("toy_dragon_chest", 1500)
def r_belly(m):
    f = join(ball((0, -.05, -.03), (.53, .52, .46)), ball((0, .26, .02), (.36, .24, .34)), k=.10); bel = join(ball((0, -.06, .12), (.40, .46, .40))); scaly(m, join(f, bel, k=.03), 640, .06, lambda v: (np.abs(v[:, 0]) < .30) & (v[:, 2] > .16), low=(-.1, -.5))
    for y in (.20, .03, -.14, -.31): q, n = onto(join(f, bel, k=.03), [(x, y - .04 * (1 - (x / .3) ** 2), 1.3) for x in (-.27, -.14, 0, .14, .27)], (0, 0, -1)); put(m, K.ribbon(q + n * .010, n, .024), "clay", "B99A5C")
    put(m, merged([placed(slab([(-.13, 0), (.13, 0), (0, .25)], .045, .015), (0, .28 - k * .26, -.43 - .05 * (k == 1)), (0, 90, 0)) for k in range(3)]), "clay", WINGC)
def r_wing(m, s):
    b, w, t = (SCALEC, WINGC, BELLYC) if s > 0 else (GREYC, "C2BECC", "CFCBD6"); put(m, knob((0, 0, 0), .21, 10, 6), "clay", b); tips = [np.array(q, float) for q in ((s * .38, 1.32, -.30), (s * 1.12, 1.0, -.35), (s * 1.20, .28, -.30))]
    for q in tips: put(m, tube([(0, 0, 0), q * .5 + (0, .05, 0), q], [.095, .07, .04], 6, 6, crease=120), "clay", b); put(m, along([(.05, 0), (0, 1)], q, q * 1.13, 6), "clay", t)
    for i in range(2):
        A, B = tips[i], tips[i + 1]; pt = lambda u, v: (A * (1 - u)[:, None] + B * u[:, None]) * (.06 + v * (.94 - .24 * np.sin(u * np.pi)))[:, None] + np.c_[0 * u, 0 * u, .05 * np.sin(u * np.pi) * v]; (v, n, k), _ = sheet(pt, 6, 3); put(m, both_sides((v, n, k)), "felt", w, low=(1.0, .1))
    if s > 0: put(m, placed(merged([flat(ring_of(8, r) + [x, y], .0) for x, y, r in ((.62, .62, .07), (.42, .86, .05), (.80, .38, .05))]), (0, 0, -.18)), "clay", GOLDEN)
@piece("toy_dragon_tower1", 700)
def r_w1(m): r_wing(m, 1)
@piece("toy_dragon_tower-1", 700)
def r_w2(m): r_wing(m, -1)
RH = join(ball((0, .42, .0), (.50, .42, .43)), ball((0, .22, .40), (.35, .22, .36)), *[ball((s * .15, .32, .66), (.10, .09, .09)) for s in (-1, 1)], k=.08)
@piece("toy_dragon_helmet", 3300)
def r_head(m):
    jaw = ball((0, .04, .33), (.31, .13, .33)); scaly(m, RH, 900, .055, None, low=(.2, -.05)); me = cut(jaw, 170, .06, *BOX, scan=.05); c = tone(me, BELLYC)(me[0]); m.add(me, "clay", "FFFFFF", tint=lambda v: half(c, v[:, 0], v[:, 1]))
    pair(m, lambda s: tube([(s * .24, .74, -.08), (s * .40, .98, -.22), (s * .42, 1.24, -.42)], [.115, .085, .015], 8, 7, crease=120), "clay", BELLYC); pair(m, lambda s: placed(slab([(0, -.12), (.34, .16), (.16, .10), (.20, .30), (.02, .14)] if s > 0 else [(-.02, .14), (-.20, .30), (-.16, .10), (-.34, .16), (0, -.12)], .03, .01), (s * .44, .42, -.12), (0, s * 22, 0)), "felt", WINGC)
    pair(m, lambda s: merged([placed(lathe([(.042, 0), (.03, .07), (0, .13)], 6, 100), (s * (.15 + k * .10), .115, .70 - k * .10), (180, 0, 0)) for k in range(2)]), "clay", "FFF6E6")
    for s in (-1, 1): q, n = lay(RH, (s * .13, .345, 1.4)); put(m, disc(q + n * .004, n, .030, .006, 7), "clay", INK); q, n = onto(RH, [(s * x, y, 1.4) for x, y in ((.09, .60), (.21, .665), (.34, .67))], (0, 0, -1)); put(m, tube(q + n * .02, [.026, .05, .022], 6, 6, crease=120), "clay", "1F5F58" if s > 0 else "7F7B90")
    put(m, merged([placed(slab([(-.12, 0), (.12, 0), (0, .26)], .04, .015), (0, .80 - .20 * k, -.12 - .15 * k), (0, 90, 0)) for k in range(3)]), "clay", WINGC)
    q, n = lay(RH, (.0, .30, 1.4)); put(m, facing(flat(ring_of(9, .075) * [1.2, .8] + [.03, 0]), q + (0, -.02, .02), n), "clay", "D9543F")                 # a blob of wet paint on its nose
@piece("toy_dragon_eyes", 420)
def r_eyes(m): eyes(m, RH, .205, .525, .058, 1.35)
@piece("toy_dragon_arm", 300)
def r_arm(m): sleeve(m, SCALEC, 1.1, SCALEC)
@piece("toy_dragon_fist", 700)
def r_claw(m):
    put(m, knob((0, 0, 0), .14, 9, 5), "clay", SCALEC); put(m, along([(.12, 0), (.175, .6), (.15, 1)], (0, .02, 0), (0, .28, 0), 10), "clay", SCALEC); f = join(ball((0, .37, 0), (.18, .15, .16)), *[pill((x, .42, .02), (x * 1.2, .53, .05), .065) for x in (-.105, 0, .105)], pill((0, .33, .10), (0, .42, .19), .06, .05), k=.03); soft(m, f, 280, SCALEC, "clay", .045); put(m, merged([placed(lathe([(.045, 0), (0, .13)], 6, 100), (x * 1.2, .555, .055), (14, 0, 0)) for x in (-.105, 0, .105)]), "clay", BELLYC)
@piece("toy_dragon_spade", 560)
def r_brush(m):
    put(m, along([(.045, 0), (.085, .35), (.075, .8), (.10, 1)], (0, -.48, 0), (0, 1.2, 0), 10), "wood", NAVY, wear=.25); put(m, lathe([(.105, 1.14), (.15, 1.20), (.13, 1.30), (.16, 1.42), (.145, 1.50)], 12, 70), "brass", GOLDEN); f = join(ball((0, 1.68, 0), (.215, .25, .215)), pill((0, 1.75, 0), (.05, 2.12, 0), .15, .02), k=.05); me = cut(f, 260, .055, (-.4, 1.3, -.4), (.4, 2.3, .4)); y = me[0][:, 1] + .03 * np.sin(np.arctan2(me[0][:, 0], me[0][:, 2]) * 5)
    d, c = tone(me, OAK)(me[0]), tone(me, SCALEC)(me[0]); m.add(me, "plush", "FFFFFF", tint=lambda _: np.where((y > 1.62)[:, None], c, d))
@piece("toy_dragon_shield", 520)
def r_palette(m):
    a = np.linspace(0, TAU, 19)[:-1]; P = np.c_[np.cos(a) * .60 * (1 + .06 * np.cos(2 * a)), np.sin(a) * .50 + .04 * np.cos(a * 3)]; g = lambda q: placed(q, turn=(0, 90, 0)); put(m, g(slab(P, .045, .018)), "wood", PINE, wear=.35); put(m, g(flat(ring_of(9, .10) + [-.30, -.18], .050)), "clay", INK)
    for i, c in enumerate((SCALEC, WINGC, GOLDEN, NAVY, ROSE)): q = i * .80 + .3; put(m, g(placed(knob((0, 0, 0), (.115, .10, .055), 9, 4), (np.cos(q) * .38, np.sin(q) * .31, .055))), "clay", c)
# --- What they throw and set up -----------------------------------------------------------------------------------------------------------------------
@piece("toy_t_giant_die", 330)
def giant(m): die(m, 1.7, (0, 0, 0), show=(1, 2, 3, 4, 5, 6), n=9)
@piece("toy_t_big_domino", 200)
def big_domino(m): bring(m, lambda q: domino(q, 2.7, (0, 0, 0), (0, 0, 0), 5, 3, n=6), (0, 1.35, 0), (0, 0, 0), (1.4, 1, 1))
def flyer(m, k):
    p = Piece("x", 0); card(p, 1.5, (0, 0, 0), (0, 0, 0), k + 1, (PLUM, INK)[k], (NAVY, WINE)[k], (GOLDEN, SKY)[k], small=True)
    for q in p.parts: m.add(placed((q["v"], q["n"], q["i"]), turn=(-90, 0, 0)), q["mat"], "FFFFFF", tint=lambda v, c=q["c"]: c)
@piece("toy_t_flyer0", 200)
def fl0(m): flyer(m, 0)
@piece("toy_t_flyer1", 200)
def fl1(m): flyer(m, 1)
@piece("toy_t_hand", 200)
def clock_hand(m):                                                    # a clock's hand of 1 m that points to +z; the game stretches it
    P = np.array([(-.20, .0), (.20, .0), (.16, .70), (.46, .66), (0, 1.0), (-.46, .66), (-.16, .70)]) * [-1, 1]; put(m, placed(slab(P[::-1], .10, .02), turn=(90, 0, 0)), "wood", NAVY); put(m, placed(slab(np.array([(-.07, .06), (.07, .06), (.05, .74), (-.05, .74)]), .125, .01), turn=(90, 0, 0)), "wood", GOLDEN); put(m, placed(lathe([(.24, -.12), (.24, .13), (.18, .15), (0, .15)], 10, 60), (0, 0, .03), scale=(1, 1, .12)), "brass", GOLDEN)
@piece("toy_t_white_flag", 160)
def white_flag(m): put(m, along([(.045, 0), (.045, 1)], (0, 0, 0), (0, 1.1, 0), 7), "wood", PINE); put(m, knob((0, 1.13, 0), .08, 8, 4), "brass", GOLDEN); (v, n, k), _ = sheet(lambda u, w: np.c_[.03 + u * .72, 1.06 - w * .50, .06 * np.sin(u * 6)], 7, 1); put(m, both_sides((v, n, k)), "felt", "F8F1E2")
# Crates: games on top of each other, a tin for counters, a cup full to the brim.
@piece("toy_t_crate0", 420)
def crate0(m):
    for (w, h, d), y, c, l, a in (((.94, .40, .78), .20, NAVY, "5B7EC0", 0), ((.84, .34, .68), .57, FELTG, "5FB088", 17)):
        g = lambda q: placed(q, (0, y, 0), (0, a, 0)); put(m, g(K.brick((w, h, d), cut=.03)), "wood", c, wear=.3); put(m, g(K.brick((w * 1.04, h * .52, d * 1.04), (0, h * .25, 0), .03)), "wood", l, wear=.25); T = [((0, 0, d * .53), 0), ((w * .53, 0, 0), 90), ((0, 0, -d * .53), 180), ((-w * .53, 0, 0), -90)]; put(m, g(merged([placed(sign(1 + k % 2 * 2, .11)[0], np.array(p) + (0, h * .24, 0), (0, t, 0)) for k, (p, t) in enumerate(T)])), "clay", IVORY)
    put(m, placed(flat(card_poly(.62, .48)), (0, .753, 0), (-90, 17, 0)), "clay", IVORY); put(m, placed(sign(1, .18)[0], (0, .760, 0), (-90, 17, 0)), "clay", PLUM)
@piece("toy_t_crate1", 480)
def crate1(m):
    put(m, lathe([(.41, 0), (.44, .03), (.44, .56)], 18, 60), "tin", PLUM, wear=.3); put(m, lathe([(.445, .16), (.452, .18), (.452, .38), (.445, .40)], 18, 60), "tin", IVORY); put(m, lathe([(.48, .55), (.485, .70), (.40, .76), (0, .78)], 18, 50), "tin", "B062A8", wear=.25); put(m, lathe([(.49, .555), (.50, .58), (.49, .605)], 18, 60), "brass", GOLDEN); put(m, placed(lathe([(.09, 0), (.12, .06), (.08, .13), (0, .14)], 9, 90), (0, .775, 0)), "brass", GOLDEN)
    put(m, merged([placed(sign(k, .085)[0], (np.sin(a) * .456, .28, np.cos(a) * .456), (0, np.degrees(a), 0)) for k, a in enumerate(np.arange(6) * TAU / 6)]), "clay", NAVY)
@piece("toy_t_crate2", 520)
def crate2(m):
    put(m, lathe([(.31, 0), (.35, .05), (.40, .62)], 16, 80), "leather", LEATHER, low=(.4, 0), wear=.35); put(m, lathe([(.40, .56), (.445, .60), (.445, .70), (.41, .73), (.36, .71), (.34, .60), (0, .60)], 16, 60), "leather", OAK, wear=.3); put(m, lathe([(.325, .06), (.37, .10), (.365, .16), (.34, .18)], 16, 60), "leather", OAK); die(m, .34, (-.11, .75, .07), (20, 15, 22), IVORY, INK, (1, 2, 3), 5, {1: 4}); die(m, .30, (.16, .73, -.09), (-16, 40, 12), SKY, INK, (1, 2, 4), 5, {1: 2}); q = np.array([0, .36, .385]); put(m, placed(sign(1, .15)[0], q, (-5, 0, 0)), "brass", GOLDEN)
