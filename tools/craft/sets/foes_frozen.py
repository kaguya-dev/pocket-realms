"""Frozen Music Box's four common toys, one joke each. Tin Penguin: a waiter who sledges on his own tray, ears in two pompoms. Pirouette: dizzy
under a bun bigger than her head, in a crocheted snowflake. Snowblower: his horn is larger than he is. Nutcracker: grins with piano keys, and his hat
is a drum. Every part lies where the old shape of frozen_*_look.gd lay."""
from foes_haunted_kit import *
from shapes import _len
COTTON, IVORY, RED, NAVY, BRASS, ORANGE, INK, ICE = "DCE5F2", "F1E4CF", "C9475C", "44589C", "EDB137", "F0953A", "262A4C", "A9D8EE"
def soft(m, f, n, c, mat="felt", h=.035, **kw): me = cut(f, n, h, (-1.8, -1.7, -1.7), (1.8, 2.5, 1.7), scan=.05); put(m, me, mat, c, **kw); return me       # taller than the kit's: Pirouette reaches 2.4
def cotton(m, f, n, c=COTTON, h=.05, **kw): return soft(m, f, n, c, "plush", h, **kw)
def tuft(m, c, r, kind="small", color=COTTON, turn=(10, 20, 0)): me, d = K.pom(np.array(c, float), r, kind, .16, 1.0, turn, .74, under=-1.1); put(m, me, "plush", color)
def bow(m, c, s, color, knot=BRASS, turn=(0, 0, 0)):
    q = [placed(lathe([(.03, 0), (.10, .10), (.11, .20), (.07, .24), (0, .22)], 8, 80, (1, .55)), turn=(0, 0, z)) for z in (-90, 90)]; put(m, placed(merged(q), c, turn, s), "felt", color); put(m, placed(knob((0, 0, .02), (.055, .06, .05), 8, 5), c, turn, s), "brass", knot)
def brows(m, f, x, y, l, r, c=INK, tilt=.35, n=70, lift=.02):
    for s in (-1, 1): mark(m, f, lambda p, s=s: seg(p * [1, 1, 0], (s * (x - l), y - l * tilt * (1 + .25 * s), 0), (s * (x + l), y + l * tilt, 0)) - r, lift, c, "felt", n, r * .8)
def smile(m, f, pts, r, c=INK, n=60, lift=.012): mark(m, f, lambda p: line(p * [1, 1, 0], np.c_[np.array(pts, float), np.zeros(len(pts))]) - r, lift, c, "clay", n, r * .9)
def cone(a, b, r, sides=8, tip=0.0): return along([(r, 0), (r * .86, .3), (r * .5, .75), (tip, 1)], a, b, sides, 120)

# --- Tin Penguin ------------------------------------------------------------------------------------------------------------------------
@piece("toy_frozen_penguin", 5200)
def penguin(m):
    f = join(ball((0, .60, 0), (.51, .55, .47)), ball((0, 1.27, 0), (.42, .39, .39)), k=.15); soft(m, f, 1500, NAVY, "felt", .055)
    layer(m, f, oval(0, .60, .37, .47), .020, 260, IVORY, "plush", .06, .05); layer(m, f, lambda p: np.minimum(oval(.145, 1.29, .155, .19)(p), oval(-.145, 1.29, .155, .19)(p)), .018, 240, IVORY, "plush", .04, .10)
    eyes(m, f, .150, 1.325, .042, 1.35, INK, lift=.030); brows(m, f, .165, 1.445, .060, .018, "2B3870", .30, 60, .035)
    put(m, placed(lathe([(.10, 0), (.085, .10), (.03, .22), (0, .235)], 9, 120, (1.35, .75)), (0, 1.225, .36), (96, 0, 0)), "felt", ORANGE)
    T = lambda q: placed(q, (0, .57, .455), (87, 0, 0)); put(m, T(lathe([(0, .0), (.245, .0), (.315, .055), (.335, .050), (.325, .030), (.25, -.03), (0, -.03)], 20, 45)), "tin", "C2CBDD", wear=.25)          # the tray he slides on
    m.add(T(placed(K.flakes(.17, .035) if hasattr(K, "flakes") else flake(.17, .035), (0, .012, 0), (-90, 0, 0))), "felt", "8094C4")
    for s in (-1, 1):
        put(m, pouch_strap(f, s), "leather", RED); tuft(m, (s * .455, 1.30, 0), .205, "big", RED, (0, 0, 30 * s)); put(m, knob((s * .40, 1.30, 0), (.06, .13, .13), 9, 5), "brass", BRASS)
        foot = join(*[pill((s * .17, .06, .10), (s * (.17 + d), .045, .44 - abs(d) * .3), .085, .065) for d in (-.10, .02, .14)], k=.04); soft(m, both(foot, lambda p: .005 - p[:, 1]), 190, ORANGE, "felt", .035)
        put(m, placed(slab([(-.12, .10), (.12, .10), (.10, -.18), (.0, -.36), (-.10, -.18)], .035, .015), (s * .15, .36, -.45), (28, 0, s * 6)), "felt", "3A4B8A"); put(m, knob((s * .13, .46, -.475), (.035, .035, .02), 6, 4), "brass", BRASS)
    put(m, hoop(.425, .030, 18, 5, (0, 1.30, 0), (90, 0, 0)), "brass", BRASS); bow(m, (0, .965, .425), 1.0, RED)
def flake(R, w):
    from scene_frozen_kit import flakes
    return flakes(R, w)
def pouch_strap(f, s):
    P = [(s * .20, .88), (s * .36, .97)]; Q = np.linspace(0, 1, 5); p = np.array([[s * (.24 + .24 * t), .80 + .16 * t, .6 - 1.0 * t] for t in Q]); q, n = onto(f, p * 1.0 + (np.c_[p[:, 0], 0 * Q, p[:, 2]] * .6), -np.c_[p[:, 0], 0 * Q, p[:, 2]] / _len(np.c_[p[:, 0], 0 * Q, p[:, 2]])[:, None]); return K.both_sides(K.ribbon(q + n * .012, n, .06))
@piece("toy_frozen_penguin_wing", 420)
def wing(m): soft(m, join(ball((0, -.20, 0), (.095, .27, .19)), pill((0, -.40, .02), (.0, -.52, .07), .065, .045), k=.06), 260, "4D62AA", "felt", .05); put(m, placed(lathe([(.105, 0), (.125, .02), (.12, .075), (.09, .085)], 10, 60, (1, 1.55)), (0, -.42, .02)), "felt", IVORY)

# --- Pirouette ----------------------------------------------------------------------------------------------------------------------------
SKIN, ROSE, HAIR = "F3D2BE", "E07BA6", "6B4A94"
@piece("toy_frozen_dancer_foot", 700)
def dancer_foot(m):
    put(m, lathe([(.44, 0), (.44, .06), (.36, .11), (.18, .13), (.16, .19), (0, .20)], 20, 45), "wood", RED); put(m, hoop(.435, .030, 20, 5, (0, .035, 0)), "brass", BRASS); put(m, placed(coil(.115, .030, 3.5, .28, 30, 5), (0, .18, 0)), "tin", "AFC3D6", wear=.2)
@piece("toy_frozen_dancer", 5200)
def dancer(m):
    put(m, tube([(0, 1.02, 0), (0, .74, 0), (0, .52, 0)], [.115, .095, .080], 10, crease=120), "felt", IVORY); soft(m, join(pill((0, .58, 0), (0, .45, .01), .088, .060)), 130, ROSE, "felt", .04)
    put(m, tube([(.06, .98, .04), (.26, .84, .14), (.27, .80, .14), (.09, .68, .13)], [.10, .088, .085, .070], 9, crease=120), "felt", IVORY); soft(m, pill((.10, .67, .13), (-.02, .60, .12), .080, .058), 120, ROSE, "felt", .04)
    body = turned([(0, .96), (.20, .96), (.165, 1.06), (.20, 1.24), (.17, 1.36), (.09, 1.42), (0, 1.43)], round=.02); soft(m, body, 420, ROSE, "felt", .045); put(m, hoop(.185, .035, 14, 5, (0, 1.05, 0)), "brass", BRASS)
    put(m, lathe([(.155, 1.36), (.10, 1.40), (.075, 1.50)], 10, 100), "felt", SKIN); put(m, merged([placed(K.orb(.022, 5) if hasattr(K, "orb") else knob((0, 0, 0), .024, 5, 4), (0, y, .195)) for y in (1.14, 1.21, 1.28)]), "brass", BRASS)
    for s in (-1, 1):
        put(m, tube([(s * .14, 1.33, 0), (s * .38, 1.43, .03), (s * .56, 1.66, .06), (s * .52, 1.92, .08), (s * .38, 2.08, .08)], [.085, .075, .068, .064, .058], 8, 9, crease=120), "felt", SKIN); tuft(m, (s * .20, 1.35, 0), .10, "small", ROSE)
        soft(m, join(ball((s * .335, 2.13, .08), (.085, .075, .07)), pill((s * .37, 2.12, .08), (s * .40, 2.22, .09), .032, .028), k=.02), 110, SKIN, "felt", .03); put(m, hoop(.068, .022, 9, 4, (s * .40, 2.06, .08), (0, 0, s * 42)), "brass", BRASS)
    h = ball((0, 1.70, .02), (.375, .325, .335)); soft(m, h, 480, SKIN, "felt", .05); hair = carve(grow(ball((0, 1.72, 0), (.375, .335, .35)), .030), lambda p: np.maximum(np.hypot(p[:, 0] / .32, (p[:, 1] - 1.62) / .23) - 1, .05 - p[:, 2]) * .22, k=.03); soft(m, both(hair, lambda p: 1.47 - p[:, 1]), 620, HAIR, "knit", .05)
    c = np.array([0, 2.13, -.09]); put(m, knob(c, (.245, .225, .235), 14, 8), "knit", HAIR); L = []          # a ball of wool for a bun, the needle still in it
    for t, z in ((20, 0), (75, 30), (-35, 60)):
        for off in (-.4, .05, .45): a = np.linspace(0, TAU, 15); q = np.sqrt(1 - off * off); p = np.c_[np.cos(a) * q, np.full(15, off), np.sin(a) * q] @ euler((z, 0, t)).T; L.append(K.ribbon(c + p * [.252, .232, .242], p, .022))
    m.add(merged(L), "knit", "9470C2"); put(m, tube([(-.42, 2.34, -.10), (.42, 2.00, -.08)], [.020], 5), "wood", "E2B277"); put(m, knob((-.43, 2.345, -.10), .045, 7, 5), "wood", RED); put(m, hoop(.20, .034, 14, 5, (0, 1.98, -.06), (8, 0, 0)), "brass", BRASS)
    for s in (-1, 1): smile(m, h, [(s * .10, 1.70), (s * .145, 1.678), (s * .195, 1.70), (s * .225, 1.735)], .012, HAIR, 60); mark(m, h, oval(s * .225, 1.605, .052, .034), .008, "EE93A4", "clay", 40, .018)          # eyes closed: she knows she is good
    mark(m, h, oval(0, 1.585, .030, .026), .012, RED, "clay", 40, .013); brows(m, h, .16, 1.80, .042, .011, HAIR, .30, 44, .012)
@piece("toy_frozen_dancer_skirt", 760)
def skirt(m):                                                         # two crocheted snowflakes, stiff with starch; the waist is 0,0,0
    for R, y, n, c, t in ((.70, 0, 6, "F0B9D2", 0), (.52, .055, 6, "F6E3EA", TAU / 12), (.33, .10, 6, ROSE, 0)):
        N = n * 6; prof = np.array([1.0, .80, .90, .56, .90, .80]); w = lambda a: (prof[np.round(a * N / TAU).astype(int) % 6], .05 * (prof[np.round(a * N / TAU).astype(int) % 6] - .8)); put(m, K.skin([K.loop(.10, y - .03, 12, turn=t), K.loop(R * .985, y - .125, N, w, turn=t), K.loop(R, y - .09, N, w, turn=t), K.loop(.12, y + .035, 12, turn=t)], 60), "knit", c, wear=.10)
    put(m, merged([knob((np.sin(a) * .69, -.05, np.cos(a) * .69), .034, 6, 4) for a in np.arange(6) * TAU / 6]), "glass", ICE)

# --- Snowblower ------------------------------------------------------------------------------------------------------------------------------
@piece("toy_frozen_snowman", 5200)
def snowman(m):
    f = join(ball((0, .52, 0), (.62, .56, .60)), ball((0, 1.31, .03), (.45, .42, .43)), k=.10); g = lambda p: f(p) + .022 * noise(p, 3.2) - .010; cotton(m, both(g, lambda p: .0 - p[:, 1]), 1500, h=.06)
    puff = join(*[ball((s * .235, 1.215, .355), (.150, .125, .11)) for s in (-1, 1)], k=.02); soft(m, puff, 220, "F1B9C0", "plush", .04)          # cheeks full of air
    eyes(m, f, .165, 1.415, .045, 1.2, INK, lift=.022); brows(m, f, .18, 1.545, .070, .024, "4A3F5E", .42, 60, .03); put(m, cone((0, 1.33, .40), (.03, 1.37, .80), .075, 8), "felt", ORANGE)
    put(m, hoop(.37, .105, 20, 7, (0, .985, .01), (4, 0, 0)), "knit", "2D9C97"); put(m, hoop(.375, .098, 20, 7, (0, 1.05, .0), (-5, 0, 4)), "knit", IVORY); put(m, K.brick((.19, .40, .07), (.30, .80, .52), .03, (-14, 24, 6)), "knit", "2D9C97"); put(m, K.brick((.195, .08, .078), (.312, .665, .555), .02, (-14, 24, 6)), "knit", IVORY)
    put(m, merged([disc((-.10, y, z), (0, .08, 1), .062, .022, 10) for y, z in ((.60, .615), (.38, .600))]), "wood", RED)
    T = lambda q: placed(q, (.13, 1.665, -.02), (-4, 0, -14)); put(m, T(lathe([(.30, -.02), (.44, -.01), (.46, .03), (.42, .05), (.30, .04)], 18, 60)), "felt", "4A4270"); put(m, T(lathe([(.31, .03), (.315, .16), (.25, .30), (.12, .37), (0, .38)], 16, 100)), "felt", "554C80"); put(m, T(hoop(.315, .034, 16, 5, (0, .075, 0))), "felt", RED); put(m, T(cone((.30, .06, .12), (.42, .42, .02), .055, 6)), "felt", IVORY)
    put(m, hoop(.71, .105, 30, 8, (0, .70, 0), (7, 0, 35)), "brass", BRASS); put(m, tube([(-.50, .58, .50), (-.28, .82, .66), (-.10, 1.06, .62), (0, 1.17, .50)], [.055, .055, .055, .07], 7, 8, crease=120), "brass", BRASS); put(m, knob((0, 1.185, .485), (.085, .07, .05), 9, 5), "brass", "C98430")
    for k in range(3): x, y = .22 - k * .15, .76 - k * .105; put(m, tube([(x, y, .76), (x - .08, y + .12, .77)], [.050], 7), "brass", "C98430"); put(m, disc((x - .10, y + .15, .775), (-.55, .83, 0), .058, .018, 8), "wood", IVORY)
@piece("toy_frozen_snowman_bell", 1500)
def horn(m):
    put(m, tube([(-.17, -1.16, -.06), (-.13, -.60, -.06), (-.10, .06, -.06), (-.10, .26, -.02), (-.10, .33, .09)], [.10, .11, .125, .14, .15], 10, 9, crease=120), "brass", BRASS); g = lambda q: placed(q, (-.10, .30, .04), (60, 0, 0), .80)
    put(m, g(lathe([(.14, 0), (.19, .16), (.31, .32), (.52, .43), (.72, .47), (.745, .50), (.72, .525)], 26, 70)), "brass", BRASS); put(m, g(lathe([(.72, .525), (.50, .475), (.29, .36), (.15, .17), (0, .10)], 26, 80)), "brass", "B4692E", low=(1, 0)); put(m, g(merged([placed(knob((0, 0, 0), .05, 7, 4), (np.sin(a) * .735, .505, np.cos(a) * .735)) for a in np.arange(8) * TAU / 8])), "wood", RED)
    q = np.array([-.09, .44, -.02]); put(m, placed(knob((0, 0, 0), (.20, .075, .15), 9, 5), q), "plush", COTTON)

# --- Nutcracker ----------------------------------------------------------------------------------------------------------------------------------
COAT, FACE, BEARD = "C9404E", "F0C3A0", "E9EAF1"
@piece("toy_cracker_body", 2300)
def cracker_body(m):                                                  # round the chest bone
    q = (1, .86); L = lambda pr, n=20, c=80: lathe(pr, n, c, q); put(m, L([(.30, -.66), (.56, -.64), (.575, -.58), (.50, -.36), (.52, -.10), (.50, .14), (.36, .27), (.17, .31)]), "felt", COAT); put(m, L([(.565, -.655), (.595, -.63), (.595, -.57), (.56, -.55)], 20, 60), "plush", IVORY); put(m, L([(.515, -.41), (.535, -.39), (.535, -.29), (.51, -.27)], 20, 50), "leather", "3A3560"); put(m, K.brick((.24, .20, .07), (0, -.34, .465), .03), "brass", BRASS)
    put(m, placed(slab([(-.17, -.22), (.17, -.22), (.25, .20), (-.25, .20)], .05, .03), (0, -.02, .405), (4, 0, 0)), "felt", IVORY); put(m, merged([tube([(-.24 - .02 * k, -.16 + .12 * k, .475), (0, -.18 + .12 * k, .50), (.24 + .02 * k, -.16 + .12 * k, .475)], [.024], 5, 5, crease=120) for k in range(3)]), "brass", BRASS); put(m, merged([knob((s * (.25 + .02 * k), -.16 + .12 * k, .465), .045, 7, 4) for k in range(3) for s in (-1, 1)]), "brass", BRASS)
    for s in (-1, 1): put(m, placed(lathe([(.235, -.07), (.25, -.02), (.19, .06), (0, .09)], 12, 80), (s * .50, .22, 0), (0, 0, -s * 14)), "brass", BRASS); put(m, merged([placed(cone((0, 0, 0), (0, -.13, 0), .045, 5, .02), (s * .52 + np.sin(a) * .20, .175 - .05 * abs(np.sin(a)) * (np.sin(a) * s > 0), np.cos(a) * .20)) for a in np.arange(8) * TAU / 8]), "felt", "F6CB6A")
@piece("toy_cracker_head", 3000)
def cracker_head(m):                                                  # round the head bone, shown at 0.9
    put(m, lathe([(.33, .07), (.41, .15), (.43, .45), (.42, .74)], 20, 80, (1, .94)), "wood", FACE, wear=.10); f = lambda p: np.hypot(p[:, 0], p[:, 2] / .94) - .428; put(m, K.brick((.50, .23, .14), (0, .10, .315), .03), "wood", INK)
    put(m, merged([K.brick((.078, .125, .10), (x, .215, .400 - abs(x) * .14), .015) for x in np.linspace(-.205, .205, 6)]), "clay", "F5EBD7", wear=.05); put(m, merged([K.brick((.034, .070, .05), (x, .245, .453 - abs(x) * .14), 0) for x in np.linspace(-.205, .205, 6)[[0, 1, 3, 4]] + .041]), "clay", INK)          # piano keys
    eyes(m, f, .165, .545, .046, 1.3, INK, lift=.015); brows(m, f, .175, .665, .085, .030, "4A4270", .36, 80, .03); put(m, knob((0, .435, .455), (.085, .095, .10), 10, 6), "wood", "E58F78")
    for s in (-1, 1):
        mark(m, f, oval(s * .27, .425, .062, .046), .012, "E77D76", "clay", 44, .02); put(m, tube([(s * .02, .385, .455), (s * .18, .355, .455), (s * .34, .395, .385), (s * .44, .50, .30), (s * .37, .56, .30)], [.045, .062, .058, .042, .022], 8, 10, crease=120), "plush", BEARD)
        put(m, merged([placed(lathe([(0, -.15), (.095, -.14), (.105, 0), (.095, .14), (0, .15)], 9, 70), (s * .43, y, -.06), (90, 0, 0)) for y in (.16, .34, .52)]), "plush", BEARD)
    put(m, lathe([(.47, .69), (.485, .71), (.485, .80), (.45, .82)], 22, 50), "brass", BRASS); put(m, lathe([(.450, .80), (.450, 1.17)], 22), "wood", NAVY, wear=.2); put(m, lathe([(.45, 1.15), (.485, 1.17), (.485, 1.26), (.46, 1.28)], 22, 50), "brass", BRASS); z = np.arange(17); a = z * TAU / 16
    put(m, tube(np.c_[np.sin(a) * .462, np.where(z % 2, 1.15, .82), np.cos(a) * .462], [.018], 4, crease=20), "knit", IVORY); put(m, placed(lathe([(.30, -.03), (.50, -.02), (.51, .015), (.30, .03)], 16, 60, (1, 1)), (0, .715, .13), (14, 0, 0)), "leather", "3A3560")
    put(m, knob((0, .36, -.17), (.41, .35, .30), 12, 6), "plush", BEARD)
    cap = K.skin([K.loop(.485, 1.265, 18, K_puffs(9, .07)), K.loop(.47, 1.36, 18, K_puffs(9, .05)), K.loop(.32, 1.47, 10), K.loop(0, 1.50, 1)], 130); put(m, cap, "plush", COTTON); put(m, lathe([(.10, 1.45), (.085, 1.49), (.08, 1.68), (.05, 1.70)], 9, 70), "clay", IVORY); m.add(lathe([(0, 1.69), (.055, 1.76), (.035, 1.85), (0, 1.94)], 7, 120), "glow", "FFB93C")
def K_puffs(n, d): return lambda a: (np.where(np.round(a * n * 2 / TAU).astype(int) % 2 == 0, 1.0, 1 - d), np.where(np.round(a * n * 2 / TAU).astype(int) % 2 == 0, -.035, 0))
@piece("toy_cracker_jaw", 700)
def cracker_jaw(m):
    put(m, K.brick((.46, .13, .17), (0, -.075, .02), .03), "wood", "E3AE8C"); put(m, merged([K.brick((.078, .085, .09), (x, .015, .055 - abs(x) * .14), .012) for x in np.linspace(-.205, .205, 6)]), "clay", "F5EBD7", wear=.05); f = join(*[pill((x, -.12, .06 - abs(x) * .2), (x * .85, -.27 - .13 * (1 - abs(x) / .2), .08 - abs(x) * .2), .075, .045) for x in (-.2, -.1, 0, .1, .2)], k=.02); soft(m, f, 330, BEARD, "plush", .04)
@piece("toy_cracker_arm", 260)
def cracker_arm(m): sleeve(m, COAT, 1.12, BRASS, IVORY)
@piece("toy_cracker_hand", 900)
def cracker_hand(m):
    glove(m, IVORY, 1.12, BRASS, COAT, BRASS, 330, BRASS); put(m, tube([(0, .40, -.20), (0, .40, .74)], [.040, .034], 7), "wood", "C98A4E"); put(m, knob((0, .40, .82), (.135, .135, .15), 11, 7), "felt", RED)
@piece("toy_cracker_thigh", 120)
def cracker_thigh(m): thigh(m, IVORY, 1.2)
@piece("toy_cracker_boot", 520)
def cracker_boot(m): shoe(m, "3F3A66", 1.2, BRASS, IVORY, BRASS)

# --- To look at ------------------------------------------------------------------------------------------------------------------------------------------
import foes_haunted_show as S
@piece("zz_ff_penguin", 99999)
def s_penguin(m): S.bring(m, "toy_frozen_penguin"); [S.bring(m, "toy_frozen_penguin_wing", (s * .42, .98, 0), (0, 0, s * 28)) for s in (-1, 1)]
@piece("zz_ff_dancer", 99999)
def s_dancer(m): S.bring(m, "toy_frozen_dancer_foot"); S.bring(m, "toy_frozen_dancer"); S.bring(m, "toy_frozen_dancer_skirt", (0, .98, 0))
@piece("zz_ff_snowman", 99999)
def s_snowman(m): S.bring(m, "toy_frozen_snowman"); S.bring(m, "toy_frozen_snowman_bell", (-.42, 1.62, -.12))
@piece("zz_ff_cracker", 99999)
def s_cracker(m): S.bring(m, "toy_cracker_body", (0, .973, 0)); S.bring(m, "toy_cracker_head", (0, 1.241, 0), size=.9); S.bring(m, "toy_cracker_jaw", (0, 1.441, .325), size=.9); S.limbs_of(m, "cracker", (0, 0, 0), 1, shoe_="boot")
