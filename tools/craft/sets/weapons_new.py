"""Weapons and charms: household things turned toy weapons. A model and its _1, _2, _3 are worn together, as today:
0 plain, _1 polished trim, _2 brass and a new outline, _3 a small glowing part.
Room around the hand, measured in six poses (x: -x is the side of the arm, where the head is while running; +x is down in Idle, the floor at 0.62):
the hand fills y -.13...20; on -x keep to y > .25 and x > -.22 (two-handed: x > -.07); thin (z under .095) for y .2...6."""
from weapons_new_kit import *
WOOD, DARKWOOD, RED = "D99A55", "9A5B32", "D9402F"
RECIPES, SIDE = {}, {}
# Grips take the item's own wrap colour (LookPlan.WRAP), as today; the loop to the belt stays leather.
DYES = {"weapon_squire_blade": {"3F68C8": "extra"}, "weapon_sword_1handed": {"knit": "extra"}, "weapon_sword_2handed": {"felt": "extra"}, "weapon_axe_2handed": {"felt": "extra"}, "weapon_wand": {"knit": "extra"}, "weapon_staff": {"knit": "extra"},
        "weapon_crayon_staff": {"knit": "extra"}, "weapon_rubber_bow": {"knit": "extra"}, "weapon_hanger_bow": {"6A4FB0": "extra", "8468CC": "extra"}, "charm_hook": {"leather": "fixed"}}
def weapon(name, most=600, side=-1):
    def keep(f):
        RECIPES[name] = f; SIDE[name] = side; piece("weapon_" + name, most)(lambda m: f(Held(m, side))); return f
    return keep

# --- Tin Sword, Squire's Blade: a table knife's idea of a sword ------------------------------------------------
KNIFE = mirror([(.120, .27), (.150, .40), (.185, .74), (.205, 1.00), (.180, 1.19), (.110, 1.34), (0, 1.41)])
@weapon("sword_1handed")
def sword(h):
    h.add(plate(KNIFE, .046, .062, 0), "tin", TIN, tint=edged("A9BCD0", "FAFCFE", .046))
    h.add(plate(mirror([(.030, .32), (.042, .66), (.030, 1.00), (0, 1.06)]), .054, .012), "tin", "71859F")
    # The guard is a wooden clothes peg, spring and all; it curls up on the side of the arm.
    h.add(plate(smooth([(-.178, .385), (-.172, .285), (-.10, .225), (.06, .212), (.27, .222), (.350, .262), (.340, .318), (.20, .320), (0, .318), (-.105, .335), (-.128, .395)], 14), .058, .022), "wood", "E3A75E")
    h.add(placed(hoop(.058, .020, 8, 3), (0, .267, .058)), "tin", "7F8FA3"); h.add(placed(hoop(.058, .020, 8, 3), (0, .267, -.058)), "tin", "7F8FA3")
    h.add(wrap(.048, -.23, .21, 5, 6, .014), "knit", RED)
    h.add(knob(.070, -.275, 8, .85, 5), "wood", "E3A75E")
@weapon("sword_1handed_1", 120)
def sword_1(h):
    h.add(both_faces(placed(button(.085, .016), (0, .267, .068))), "plastic", "F6F0E0"); h.add(both_faces(placed(holes(.085, .017), (0, .267, .068))), "plastic", INK)
    h.add(band(.056, -.205, .055, 7), "tin", STEEL)
@weapon("sword_1handed_2", 240)
def sword_2(h):
    rim = mirror([(.12, .30), (.160, .37), (.170, .47), (.222, .57), (.212, .68), (.240, 1.00), (.220, 1.21), (.135, 1.39), (0, 1.49)])
    h.add(plate(rim, .024, .020, 0), "brass", BRASS)
    h.add(placed(hoop(.080, .030, 8, 3), (.405, .30, 0)), "brass", BRASS); h.add(placed(knob(.038, 0, 6, 1, 4), (-.152, .410, 0)), "brass", BRASS)
@weapon("sword_1handed_3", 130)
def sword_3(h):
    h.add(decal(mirror([(.014, .40), (.022, .68), (.014, .94), (0, .99)]), .0555), "glow", GLOW)
    for y in (.52, .70, .88): h.add(decal(star(.062, 4, .42) + [0, y], .0565), "glow", "7FE3FF")
    h.add(decal(star(.070, 4, .5) + [0, .267], .0870), "glow", GLOW)

# --- Squire's Blade: the good butter knife, with a spoon for a guard and a coat of arms -----------------------------------------
BUTTER = [(-.080, .30), (.085, .30), (.095, .44), (.080, .52), (.165, .62), (.220, .84), (.225, 1.10), (.180, 1.30), (.070, 1.41), (-.060, 1.40), (-.125, 1.28), (-.130, .66), (-.095, .48)]
def crest(r): return np.array([(-.95, .80), (0, 1.0), (.95, .80), (.88, -.10), (.50, -.70), (0, -1.10), (-.50, -.70), (-.88, -.10)]) * r
@weapon("squire_blade")
def squire(h):
    h.add(plate(BUTTER, .044, .050, 0), "tin", "B4CCE8", tint=edged("A6C2E2", "FBFDFF", .044))
    h.add(plate(smooth([(-.165, .385), (-.150, .290), (0, .222), (.24, .235), (.24, .300), (0, .325), (-.115, .390)], 12), .044, .020), "tin", "8FA2B8")
    h.add(placed(knob(.112, 0, 9, .80, 5), (.335, .270, 0), scale=(1, 1, .50)), "tin", "8FA2B8")
    h.add(both_faces(placed(plate(crest(.118), .016, .018, back=False), (0, .320, .046))), "ceramic", "FFF6E2"); h.add(both_faces(placed(decal(crest(.084), 0, False), (0, .322, .0635))), "ceramic", "3F68C8")
    # A porcelain handle with blue rings.
    h.add(lathe([(0, -.33), (.052, -.315), (.070, -.265), (.050, -.18), (.044, -.03), (.052, .13), (.046, .225)], 8, 80), "ceramic", "FFF6E2")
    for y, q in ((-.225, .062), (.165, .052)): h.add(band(q, y, .050, 8, .010), "ceramic", "3F68C8")
@weapon("squire_blade_1", 120)
def squire_1(h):
    h.add(both_faces(placed(decal(star(.056, 5, .5), 0, False), (0, .325, .0650))), "tin", STEEL)
    h.add(decal([(.030, .66), (.058, .66), (.085, 1.08), (.030, 1.22)], .0452), "tin", STEEL); h.add(band(.052, .085, .045, 8, .012), "tin", STEEL)
@weapon("squire_blade_2", 240)
def squire_2(h):
    # A bread knife's waves along the edge, a curl at the tip, and a brass rim for the spoon.
    a = np.linspace(0, 1, 13); ex = np.interp(a, np.linspace(0, 1, 5), [.140, .215, .245, .225, .110]); wave = np.where(np.arange(13) % 2, .058, .004)
    h.add(plate(np.r_[np.c_[ex + wave, .56 + a * .86], [(.02, 1.50), (-.10, 1.53), (-.165, 1.46), (-.115, 1.40), (.02, 1.38), (.05, .58)]], .026, .018, 0), "brass", BRASS)
    h.add(placed(hoop(.104, .024, 10, 3), (.335, .270, 0), scale=(1, .80, 1)), "brass", BRASS)
@weapon("squire_blade_3", 130)
def squire_3(h):
    h.add(decal([(.150, .70), (.172, .74), (.190, .90), (.190, 1.10), (.150, 1.26), (.166, 1.08), (.166, .90)], .0290), "glow", GLOW)
    h.add(both_faces(placed(decal(star(.074, 4, .5), 0, False), (0, .325, .0660))), "glow", GLOW)
    for y in (.78, 1.04): h.add(decal(star(.052, 4, .42) + [-.045, y], .0460), "glow", "7FE3FF")

# --- Ruler Greatsword ------------------------------------------------------------------------------------------
PLANK = [(-.062, .20), (.300, .20), (.300, 1.80), (.265, 1.86), (.07, 1.95), (-.035, 1.95), (-.062, 1.91)]      # to one side of the grip: the other is where the head and the scarf are
@weapon("sword_2handed")
def ruler_sword(h):
    h.add(plate(PLANK, .046, .022), "wood", "F2C45C", tint=lambda v: np.where((v[:, 0] > .27)[:, None], rgb("D99A3C"), rgb("F6CC66")))
    h.add(decal(outline("circle", .045, steps=8) + [.04, 1.83], .0475), "wood", "7A4526")
    # An eraser, pink and blue, with the ruler stuck through it.
    h.add(plate([(-.078, .215), (.12, .205), (.12, .445), (-.070, .440)], .086, .024), "clay", "F27C8E")
    h.add(plate([(.12, .205), (.40, .175), (.47, .215), (.485, .43), (.41, .47), (.12, .445)], .086, .030), "clay", "4F86DB")
    h.add(plate([(.055, .198), (.190, .194), (.190, .456), (.055, .452)], .093, .012), "paper", CREAM)
    h.add(wrap(.050, -.29, .21, 6), "felt", "3A78D6")
    h.add(lathe([(0, -.42), (.056, -.41), (.076, -.36), (.062, -.29), (0, -.28)], 8, 50), "wood", "E9A24B")
@weapon("ruler_greatsword", 200)
def ruler_marks(h):
    z = .0485; x = .118
    for k in range(13):
        y = .56 + k * .098; long_ = .13 if k % 4 == 0 else .062
        h.add(decal(bar(.178 + x, y, .178 + x - long_, y, .024), z), "paper", INK)
    digits = {"1": [(.5, 0, .5, 1), (.5, 1, .22, .76)], "2": [(.1, 1, .9, 1), (.9, 1, .9, .55), (.9, .55, .1, 0), (.1, 0, .95, 0)], "3": [(.1, 1, .9, 1), (.9, 1, .9, 0), (.35, .52, .9, .52), (.1, 0, .9, 0)]}
    for d, y in zip("123", (.80, 1.17, 1.54)):
        for a in digits[d]: h.add(decal(bar(*[x - .125 + a[k] * .12 if k % 2 == 0 else y + a[k] * .15 for k in range(4)], .030), z), "paper", "C8382C")
@weapon("sword_2handed_1", 120)
def ruler_1(h):
    h.add(plate([(.290, .48), (.333, .48), (.333, 1.80), (.290, 1.83)], .060, .010), "tin", STEEL)
    h.add(both_faces(placed(decal(star(.060, 5, .5), 0, False), (.1225, .325, .0945))), "tin", "8FA2B8")
    h.add(band(.060, -.265, .06, 8), "tin", STEEL)
@weapon("sword_2handed_2", 240)
def ruler_2(h):
    # A brass set square makes the wing of the guard, a brass cap the tip.
    h.add(plate([(.28, .445), (.60, .445), (.605, .50), (.28, 1.06)], .040, .014), "brass", BRASS); h.add(decal([(.365, .525), (.505, .525), (.365, .785)], .0415), "wood", "7A4526")
    h.add(plate([(-.072, 1.79), (.343, 1.79), (.343, 1.86), (.14, 2.0), (-.04, 2.0), (-.092, 1.95)], .056, .012), "brass", BRASS)
    h.add(plate([(.44, .20), (.53, .24), (.545, .41), (.455, .455)], .094, .020), "brass", BRASS)
@weapon("sword_2handed_3", 130)
def ruler_3(h):
    for k in range(0, 13, 4): h.add(decal(bar(.31, .56 + k * .098, .148, .56 + k * .098, .034), .0500), "glow", GLOW)
    h.add(decal(star(.085, 4, .42) + [.135, 1.87], .0575), "glow", "7FE3FF"); h.add(decal(star(.075, 5, .5) + [.1225, .325], .0955), "glow", GLOW)

# --- Toy Hatchet: an ice lolly stick, string and a painted block --------------------------------------------------
HATCHET = [(-.095, .52), (-.110, .80), (.12, .80), (.27, .90), (.44, .99), (.49, .86), (.515, .66), (.49, .46), (.44, .33), (.27, .43), (.12, .52)]
@weapon("axe_1handed")
def hatchet(h):
    # The bit looks to +x, the way the arm strikes; on the other side (today's) it would go through the head while running.
    stick = mirror([(.040, -.31), (.068, -.27), (.060, -.10), (.062, .15), (.082, .40), (.082, .92), (.045, .985)])
    h.add(plate(stick, .042, .018), "wood", "EDBE7E")
    h.add(plate(HATCHET, .076, .040, .026), "wood", "DE4B36", tint=lambda v: np.where((v[:, 0] > .38)[:, None], rgb("FFF3DC"), rgb("DE4B36")))
    for y0, y1 in ((.50, .82), (.82, .50)):
        for s in (-1, 1): h.add(tube([(.12, y0, s * .080), (-.11, y1, s * .080)], [.017, .017], 4), "knit", CREAM)
    h.add(placed(band(.090, .47, .07, 8, .010), scale=(1, 1, .8)), "knit", CREAM); h.add(placed(band(.090, .85, .07, 8, .010), scale=(1, 1, .8)), "knit", CREAM)
    h.add(placed(wrap(.066, -.19, .18, 4, 7, .012), scale=(1, 1, .85)), "felt", "3E6FB5")
@weapon("axe_1handed_1", 120)
def hatchet_1(h):
    for y in (.55, .77): h.add(both_faces(placed(decal(outline("circle", .036, steps=6), 0, False), (.195, y, .0775))), "tin", STEEL)
    h.add(plate(np.r_[arc(.06, .66, .490, -38, 38, 6), arc(.06, .66, .410, 32, -32, 4)], .046, .020, 0), "tin", STEEL)
@weapon("axe_1handed_2", 240)
def hatchet_2(h):
    # A brass knob for a hammer, a bigger bit and a brass cap.
    h.add(placed(lathe([(.050, .06), (.045, .11), (.085, .13), (.080, .19), (0, .21)], 7, 40), (0, .66, 0), (0, 0, 90)), "brass", BRASS)
    h.add(plate(np.r_[[(.30, .91)], arc(.06, .66, .535, 44, -44, 8), [(.30, .41)]], .034, .018, 0), "brass", BRASS)
    h.add(lathe([(0, .98), (.050, .985), (.075, 1.03), (.050, 1.08), (0, 1.095)], 7, 50), "brass", BRASS)
@weapon("axe_1handed_3", 120)
def hatchet_3(h):
    h.add(both_faces(placed(plate(outline("heart", .100, steps=12), .010, .014, 0, back=False), (.300, .655, .080))), "glow", "FFB45C")

# --- Crate Cleaver: the lid of a sardine tin on a broom handle, held by a piece of crate --------------------------------
SARDINE = [(-.060, .50), (.02, .40), (.42, .40), (.51, .48), (.53, .84), (.51, 1.20), (.42, 1.28), (.02, 1.28), (-.060, 1.18)]
def rim_of(poly, a, b, z):
    """A line all around, between two insets of an outline, on both faces."""
    p, q = inset(np.array(poly), a), inset(np.array(poly), b); n = len(p); t = []
    for k in range(n): j = (k + 1) % n; t += [(k, j, n + k), (j, n + j, n + k)]
    v = np.r_[p, q]; t = np.array(t); return both_faces((np.c_[v, np.full(2 * n, z)], np.tile([0., 0, 1], (2 * n, 1)), t))
@weapon("axe_2handed", 640)
def cleaver(h):
    h.add(lathe([(0, -.43), (.070, -.40), (.055, -.29), (.055, 1.24), (.072, 1.27), (0, 1.33)], 7, 45), "wood", "C9854A")
    h.add(plate(SARDINE, .050, .036, .012), "tin", TIN, tint=edged("ABBDD0", "FAFCFE", .050))
    h.add(rim_of(SARDINE, .075, .105, .0512), "tin", "71859F"); h.add(rim_of(SARDINE, .150, .172, .0512), "tin", "EEF4F9")
    h.add(both_faces(placed(hoop(.075, .020, 9, 3), (.355, .84, .056))), "tin", "71859F")      # what you pull
    h.add(plate([(-.068, .70), (.150, .70), (.150, 1.08), (-.068, 1.08)], .090, .022), "wood", "E0A45C")
    h.add(both_faces(merged([decal(outline("circle", .024, steps=6) + [x, y], .0912, False) for x in (-.035, .110) for y in (.76, 1.02)])), "tin", "5D6C80")
    h.add(wrap(.058, -.22, .27, 6, 7, .014), "felt", "B5402F")
@weapon("axe_2handed_1", 120)
def cleaver_1(h):
    h.add(both_faces(placed(button(.080, .016), (.0375, .89, .094))), "plastic", "F6F0E0"); h.add(both_faces(placed(holes(.080, .0172), (.0375, .89, .094))), "plastic", INK)
    h.add(band(.062, .325, .08, 7), "tin", STEEL)
@weapon("axe_2handed_2", 240)
def cleaver_2(h):
    # Teeth like a bottle cap's all along the edge, and the key that rolls the tin open on top.
    y = np.linspace(.33, 1.35, 13); x = np.where(np.arange(13) % 2, .605, .525); x[[0, -1]] = .44; x[[1, -2]] = .56
    h.add(plate(np.r_[np.c_[x, y], [(.10, 1.36), (.10, .32)]], .028, .022, 0), "brass", BRASS)
    for q in (-1, 1): h.add(placed(hoop(.062, .024, 7, 3), (q * .070 + .01, 1.41, 0)), "brass", BRASS)
@weapon("axe_2handed_3", 100)
def cleaver_3(h):
    h.add(decal([(.452, .52), (.480, .52), (.497, .84), (.480, 1.16), (.452, 1.16), (.466, .84)], .0530), "glow", GLOW)
    h.add(decal(star(.105, 5, .5) + [.0375, .89], .1125), "glow", "7FE3FF"); h.add(decal(outline("circle", .052, steps=8) + [.355, .84], .0530), "glow", GLOW)

# --- Letter Openers: paper knives with a wax seal --------------------------------------------------------------------
OPENER = [(-.075, .28), (.075, .28), (.105, .42), (.118, .58), (.105, .75), (.070, .90), (.030, 1.0), (-.030, .90), (-.092, .71), (-.105, .54), (-.095, .40)]
@weapon("dagger", 420)
def opener(h):
    h.add(plate(OPENER, .036, .040, 0), "tin", TIN, tint=edged("ABBDD0", "FAFCFE", .036))
    seal = [(np.cos(a) * r * .86, np.sin(a) * r * .86 + .300) for a, r in zip(np.arange(14) * 2 * np.pi / 14, [.150, .128, .144, .132, .152, .126, .140, .150, .130, .146, .128, .150, .134, .142])]
    h.add(plate(seal, .068, .028), "clay", "C8302C")
    h.add(both_faces(placed(plate(outline("heart", .070, steps=12), .008, .012, 0, back=False), (0, .295, .071))), "clay", "F0705C")
    h.add(lathe([(0, -.20), (.050, -.195), (.066, -.15), (.050, -.02), (.048, .19), (0, .20)], 8, 60), "wood", "D9A066")
    h.add(band(.050, .165, .06, 8, .012), "knit", "3F68B0")
@weapon("dagger_1", 120)
def opener_1(h):
    h.add(lathe([(0, -.262), (.046, -.255), (.066, -.215), (.062, -.17), (.05, -.165)], 8, 50), "tin", STEEL)
    h.add(plate(mirror([(.012, .43), (.022, .56), (.012, .75), (0, .79)]), .046, .010), "tin", STEEL)
@weapon("dagger_2", 240)
def opener_2(h):
    rim = [(-.06, .30), (.06, .30), (.140, .45), (.122, .51), (.160, .60), (.145, .77), (.100, .94), (.035, 1.07), (-.055, .95), (-.130, .73), (-.145, .58), (-.112, .50), (-.130, .43)]
    h.add(plate(rim, .016, .008), "brass", BRASS)
    for s in (-1, 1): h.add(tube([(s * .10, .315, 0), (s * .155, .325, 0), (s * .172, .41, 0), (s * .138, .455, 0)], [.034, .032, .026, .018], 5, 6), "brass", BRASS)
@weapon("dagger_3", 130)
def opener_3(h):
    h.add(both_faces(placed(plate(outline("heart", .080, steps=12), .010, .014, 0, back=False), (0, .295, .076))), "glow", "FFB45C")
    for y in (.52, .68): h.add(decal(star(.048, 4, .42) + [0, y], .0475), "glow", "7FE3FF")

# --- Spark Wand: one big match -----------------------------------------------------------------------------------------
MATCH = [(0, -.25, 0), (0, .15, 0), (.022, .34, 0), (.060, .52, 0), (.060, .62, 0)]
@weapon("wand", 400)
def wand(h):
    h.add(placed(tube(MATCH, [.064, .062, .064, .064, .062], 4, 7, crease=30)), "wood", "F0C98E", tint=fade(1, [(.30, "F0C98E"), (.52, "C98A4E"), (.60, "6B3B2A")]))
    h.add(placed(lathe([(0, -.115), (.076, -.10), (.122, -.02), (.126, .05), (.085, .135), (0, .180)], 9, 80), (.062, .69, 0)), "clay", "E8412F", tint=fade(1, [(.62, "C22E26"), (.74, "F0553A"), (.84, "FFA24A")]))
    h.add(wrap(.064, -.16, .16, 5, 6, .014), "knit", "F3C04A")
    h.add(knob(.074, -.235, 8, .8, 4), "wood", "A5623C")
@weapon("wand_1", 160)
def wand_1(h):
    for y in (-.175, .175): h.add(band(.070, y, .055, 8, .014), "tin", STEEL)
    h.add(placed(band(.074, 0, .08, 8, .024), (.052, .535, 0), (0, 0, -8)), "tin", STEEL)
@weapon("wand_2", 200)
def wand_2(h):
    # A star biscuit cutter around the match head.
    p, q = star(.285, 5, .56), star(.225, 5, .56); c = np.array([.062, .70]); n = 10; z = .050
    v = np.array([(x + c[0], y + c[1], d) for r, d in ((p, z), (p, -z), (q, -z), (q, z)) for x, y in r]); t = []
    for k in range(4):
        for a in range(n): b = (a + 1) % n; A, B = k * n, ((k + 1) % 4) * n; t += [(A + a, B + a, A + b), (A + b, B + a, B + b)]
    h.add(soften(v, np.array(t), 25), "brass", BRASS)
@weapon("wand_3", 120)
def wand_3(h):
    for x, y, r in ((-.19, .92, .070), (.31, .96, .058), (.33, .52, .050)):
        for t in (0, 90): h.add(placed(decal(star(r, 4, .4), .001), (x, y, 0), (0, t, 0)), "glow", "FFD23F")
    h.add(placed(knob(.050, 0, 6, 1.4, 4), (.062, .855, 0)), "glow", "FFF0B0")

# --- Staffs: a whisk with a marble in it, and a fat crayon ------------------------------------------------------------------
def pole(h, top):
    h.add(lathe([(0, -.90), (.070, -.85), (.056, -.74), (.056, top)], 7, 45), "wood", "C9854A")
    h.add(wrap(.062, -.18, .18, 5), "knit", "7A55C8")
    h.add(lathe([(.05, top - .16), (.095, top - .12), (.112, top + .01), (0, top + .035)], 7, 40), "wood", "A5623C")
@weapon("staff", 620)
def staff(h):
    pole(h, .68)
    h.add(placed(knob(.158, 0, 10, 1.12, 7), (0, 1.0, 0)), "glass", "56C46A", tint=lambda v: np.where((np.sin(v[:, 0] * 16 + v[:, 1] * 11 + np.sin(v[:, 2] * 14)) > .35)[:, None], rgb("E9F9B0"), rgb("35A95C")))
    for k in range(3):
        a = np.radians(k * 60); loop = np.array([(-.05, .68), (-.19, .88), (-.185, 1.12), (0, 1.25), (.185, 1.12), (.19, .88), (.05, .68)])
        h.add(tube([(np.cos(a) * x, y, np.sin(a) * x) for x, y in loop], [.022, .022], 3, 9, up=(np.sin(a), 0, -np.cos(a))), "tin", STEEL)
@weapon("crayon_staff", 420)
def crayon(h):
    pole(h, .66)
    h.add(lathe([(0, .68), (.148, .69), (.148, 1.20), (.126, 1.225), (.046, 1.425), (0, 1.445)], 11, 35), "clay", "F0508E")
    h.add(lathe([(.146, .75), (.157, .76), (.157, 1.14), (.146, 1.15)], 11, 35), "paper", CREAM)
    for y in (.80, 1.10): h.add(lathe([(.1600, y - .022), (.1600, y + .022)], 11, 35), "paper", INK)
@weapon("staff_1", 200)
def staff_1(h):
    for y in (-.20, .20): h.add(band(.070, y, .06, 8), "tin", STEEL)
    h.add(lathe([(0, -.965), (.040, -.955), (.085, -.88), (.082, -.80), (.05, -.79)], 8, 50), "tin", STEEL)
@weapon("staff_2", 260)
def staff_2(h):
    # Brass petals hold what is on top.
    h.add(band(.108, .60, .08, 8, .02), "brass", BRASS)
    for k in range(4):
        a = 45 + k * 90; petal = placed(plate(smooth([(-.050, 0), (.050, 0), (.085, .16), (0, .34), (-.085, .16)], 7), .018, .020, 0), (0, .60, .100), (9, 0, 0)); h.add(placed(petal, turn=(0, a, 0)), "brass", BRASS)
@weapon("staff_3", 150)
def staff_3(h):
    h.add(placed(hoop(.262, .015, 14, 3), (0, 1.06, 0), (0, 12, 0)), "glow", "FFC93C")
    for a, y in ((35, 0), (215, 0)):
        p = (np.cos(np.radians(a)) * .262, 1.06 + np.sin(np.radians(a)) * .262, 0); [h.add(placed(decal(star(.090, 4, .42), .001), p, (0, t, 0)), "glow", "FFD23F") for t in (0, 90)]

# --- Bows (left hand): limbs along z, the string on the +y side; its ends are ArcherBow.TIPS ------------------------------------
RUBBER = [(0.0, -0.050), (0.20, -0.075), (0.42, -0.020), (0.62, 0.120), (0.74, 0.290), (0.83, 0.300)]
HANGER = [(0.0, -0.110), (0.20, -0.070), (0.42, 0.040), (0.62, 0.170), (0.72, 0.270)]
def ways(line): up = [np.array([0, y, z]) for z, y in line]; return [p * [1, 1, -1] for p in up[::-1]] + up[1:]
def on(line, z): c = curve([(0, y, q) for q, y in line], 40); return np.interp(z, c[:, 2], c[:, 1])
def lean(line, z): return np.degrees(np.arctan2(on(line, z + .03) - on(line, z - .03), .06))
def cuff(line, z, r, h_, sides=7, fat=.02, flat=1.0):
    """A band around a limb, square to it."""
    s, z = np.sign(z), abs(z); return placed(placed(band(r, 0, h_, sides, fat), scale=(1, 1, flat)), (0, on(line, z), s * z), (90 - s * lean(line, z), 0, 0))
@weapon("rubber_bow", 620, 1)
def rubber(h):
    h.add(tube(ways(RUBBER), [.044, .074, .094, .100, .080, .100, .094, .074, .044], 7, 17, .72, (0, 1, 0), 80), "clay", "F2743E")
    for s in (-1, 1):
        h.add(cuff(RUBBER, s * .235, .088, .075, 7, .02, .85), "paper", CREAM)
        # Push pins hold the band.
        h.add(placed(lathe([(0, -.055), (.086, -.045), (.046, -.005), (.046, .045), (.076, .085), (0, .100)], 7, 45), (0, .300, s * .84), (90 * s, 0, 0)), "plastic", "D9303A")
    h.add(placed(wrap(.094, -.17, .17, 4, 6, .020), (0, -.055, 0), (90, 0, 0)), "knit", "5A4A8C")
    h.add(placed(plate([(-.045, -.035), (.050, -.035), (.050, .035), (-.045, .035)], .018, .010), (.105, -.080, .175)), "paper", "E3A75E")
def puffs(v):
    """Quilted satin: every other ring of the padding is a seam."""
    c = curve(ways(HANGER), 17); near = np.argmin(((v[:, None] - c[None]) ** 2).sum(-1), 1); return np.where((near % 2 == 1)[:, None], rgb("F79BC0"), rgb("D9608F"))
@weapon("hanger_bow", 600, 1)
def hanger(h):
    h.add(tube(ways(HANGER), [.060, .108, .096, .132, .108, .138, .112, .138, .108, .138, .112, .138, .108, .132, .096, .108, .060], 7, 17, 1.0, (0, 1, 0), 80), "felt", "EE86AE", tint=puffs)
    for s in (-1, 1):
        h.add(placed(knob(.078, 0, 7, 1, 5), (0, .275, s * .735)), "plastic", "FFC53D")
        h.add(placed(plate(smooth([(0, -.02), (.10, -.075), (.155, 0), (.10, .075), (0, .02)], 7), .036, .024, 0), (0, -.235, 0), (0, -90 * s, 0)), "felt", "6A4FB0")
    h.add(placed(knob(.050, 0, 6, 1, 4), (0, -.235, 0)), "felt", "8468CC")
    hook = [(0, -.16, 0), (0, -.32, 0), (0, -.38, .06), (0, -.42, .16), (0, -.52, .22), (0, -.62, .15), (0, -.62, .03), (0, -.575, -.03)]
    h.add(tube(hook, [.036, .036], 5, 11), "tin", "BCC9D8")
def bow_trims(name, line, r, face, deep):
    @weapon(name + "_1", 160, 1)
    def one(h):
        for s in (-1, 1): h.add(cuff(line, s * .60, r, .085, 7, .026, .85), "tin", STEEL)
    @weapon(name + "_2", 330, 1)
    def two(h):
        # A brass target at the grip, and curled brass leaves that widen the limbs.
        for s in (-1, 1):
            for R, z, c, mat in ((.130, 0, BRASS, "brass"), (.088, .014, "FBF1DF", "paper"), (.046, .024, "D9303A", "clay")): h.add(facing(decal(outline("circle", R, steps=9), z, False) if R < .1 else plate(outline("circle", R, steps=10), .012, .014, 0, back=False), (s * deep, line[0][1], 0), (s, 0, 0)), mat, c)
            z = .34; leaf = plate(np.array([1.25, 1.3]) * smooth([(0, -.02), (.12, .02), (.26, .20), (.10, .15), (0, .08)], 8), .030, .014, 0)
            y = on(line, z); h.add(placed(placed(leaf, (0, 0, 0), (0, -90, 0)) if s > 0 else placed(leaf, (0, 0, 0), (0, 90, 0)), (0, y - face, s * z), scale=(1, -1, 1)), "brass", BRASS)
    @weapon(name + "_3", 150, 1)
    def three(h):
        for z in (.38, .62):
            for s in (-1, 1):
                for side in (-1, 1): h.add(facing(decal(star(.078, 4, .45), 0, False), (side * (deep - .012) * (1.0 if z < .6 else .80), on(line, z), s * z), (side, 0, 0)), "glow", GLOW)
        for s in (-1, 1): h.add(placed(knob(.058, 0, 6, 1, 4), (0, line[-1][1] + .02, s * (line[-1][0] + .115))), "glow", GLOW)
bow_trims("rubber_bow", RUBBER, .080, .055, .112)
bow_trims("hanger_bow", HANGER, .108, .095, .136)

# --- Crunchy Leek ----------------------------------------------------------------------------------------------------------------
@weapon("leek", 520)
def leek(h):
    tones = fade(1, [(.0, "FBF8E4"), (.32, "E2F0B4"), (.62, "7CC25A"), (1.0, "2F9448"), (1.35, "1F7A40")])
    h.add(lathe([(0, -.34), (.068, -.335), (.088, -.27), (.072, -.18), (.060, 0), (.066, .30), (.094, .56), (.076, .70), (0, .72)], 9, 70), "felt", "FFFFFF", tint=tones)
    for k in range(5):
        a = k * 2 * np.pi / 5; h.add(tube([(np.sin(a) * .05, -.32, np.cos(a) * .05), (np.sin(a) * .10, -.43, np.cos(a) * .10)], [.018, .008], 3), "knit", "EAD9AC")
    for s, tall, out, z in ((-1, 1.14, .24, .045), (1, 1.22, .36, -.045), (-1, 1.40, .10, -.02), (1, 1.0, .46, .055)):
        path = [(s * .02, .46, z * .3), (s * .08, .72, z), (s * out * .62, tall * .84, z * 1.6), (s * out, tall, z * 2.2)]
        h.add(tube(path, [.080, .120, .100, .014], 5, 6, .30, (0, 0, 1), 60), "felt", "FFFFFF", tint=tones)
    h.add(band(.080, .40, .085, 10, .014), "clay", "FF5A3C")
@weapon("leek_1", 120)
def leek_1(h):
    h.add(band(.064, .245, .06, 10, .014), "tin", STEEL)
    h.add(placed(plate([(-.070, -.10), (.070, -.10), (.070, .05), (0, .11), (-.070, .05)], .012, .008), (.03, .27, .098), (-8, 0, 14)), "paper", CREAM); h.add(placed(decal(outline("circle", .020, steps=6) + [0, .055], .0130, False), (.03, .27, .098), (-8, 0, 14)), "paper", "D9402F")
@weapon("leek_2", 300)
def leek_2(h):
    # First prize: a rosette with ribbons, and a brass collar of leaves.
    for s in (-1, 1):
        t = (0, 0 if s > 0 else 180, 0)
        h.add(placed(plate(star(.170, 8, .76), .020, .016, back=False), (0, .71, s * .088), t), "brass", BRASS); h.add(placed(plate(outline("circle", .082, steps=8), .012, .016, 0, back=False), (0, .71, s * .110), t), "felt", "D9303A")
        for x in (-1, 1): h.add(placed(decal([(x * .02, .02), (x * .08, 0), (x * .15, -.20), (x * .095, -.165), (x * .04, -.21)], 0, False), (0, .67, s * .092), t), "felt", "D9303A")
@weapon("leek_3", 120)
def leek_3(h):
    for x, y, r in ((-.23, 1.06, .085), (.38, .84, .085)):
        for t in (0, 90): h.add(placed(decal(star(r, 4, .42), .010), (x, y, .0), (0, t, 0)), "glow", "B4F25A")
    h.add(knob(.050, -.365, 6, 1, 4), "glow", "B4F25A")

# --- Charms: hang from the origin and face +z; the game moves them to the belt -----------------------------------------------------
DROP = np.array([0, -.215, 0])
def charm(name, most=260):
    def keep(f):
        def made(m): f(lambda mesh_, mat, color, tint=None: m.add(mesh_, mat, color, "hips", tint=tint))
        RECIPES["charm_" + name] = f; piece("charm_" + name, most)(made); return f
    return keep
@charm("hook", 180)
def c_hook(a):
    # A soft leather tab, sewn to the belt; it droops over the ring, so the charm hangs clear of the skirt of the tunic.
    a(tube([(0, .062, -.208), (0, .070, -.150), (0, .058, -.080), (0, .026, -.022), (0, -.018, .006), (0, -.034, -.012)], [.046, .044, .040, .034, .030, .022], 6, 7, .24, (0, 1, 0), 100), "leather", "A4683C")
    a(placed(hoop(.040, .015, 7, 4), (0, -.030, 0), (0, 90, 0)), "brass", BRASS); a(placed(hoop(.034, .013, 6, 3), (0, -.078, 0)), "brass", BRASS)
@charm("lucky_coin")
def c_coin(a):
    a(placed(lathe([(0, -.026), (.140, -.026), (.158, 0), (.140, .026), (.118, .026), (.112, .012), (0, .012)], 14, 40), DROP, (90, 0, 0)), "brass", "F7C23E")
    a(placed(plate(star(.092, 5, .5), .030, .012, back=False), DROP), "brass", "D98A1E")
@charm("spare_spring", 350)
def c_spring(a):
    t = np.linspace(0, 1, 25); w = t * 2 * np.pi * 2.5; a(tube(np.c_[np.cos(w) * .086, -.112 - .212 * t, np.sin(w) * .086], [.026, .026], 5, crease=120), "tin", STEEL)
    for y in (-.098, -.338): a(lathe([(0, y - .024), (.108, y - .018), (.108, y + .018), (0, y + .024)], 12, 40), "plastic", "F0603F")
@charm("ruby_gear")
def c_gear(a):
    a(placed(plate(outline("gear", .172, 7, .74), .036, .016), DROP), "glass", "E0304E")
    a(placed(lathe([(0, -.072), (.082, -.034), (.082, .034), (0, .072)], 7, 20), DROP, (90, 0, 0)), "glass", "FF8C9E")
@charm("tiny_top")
def c_top(a):
    a(placed(lathe([(0, -.185), (.030, -.150), (.105, -.045)], 11, 60), DROP), "wood", "F7C23E"); a(placed(lathe([(.105, -.045), (.160, .015), (.158, .035)], 11, 60), DROP), "wood", "3E8FDC")
    a(placed(lathe([(.158, .035), (.120, .070), (.045, .090)], 11, 60), DROP), "wood", "E8504F"); a(placed(lathe([(.034, .085), (.034, .150), (0, .165)], 6, 50), DROP), "wood", "F7C23E")
@charm("loaded_die")
def c_die(a):
    turn = euler((14, 28, 9)); s = .106; b = .024
    cube = plate([(-s, -s), (s, -s), (s, s), (-s, s)], s, b); a(placed(cube, DROP, (14, 28, 9)), "wood", "FFF3DC")
    dots = {1: [(0, 0)], 3: [(-1, 1), (0, 0), (1, -1)], 5: [(-1, 1), (1, 1), (0, 0), (-1, -1), (1, -1)], 6: [(x, y) for x in (-1, 1) for y in (-1, 0, 1)]}
    for n, k in (((0, 0, 1), 6), ((0, 0, -1), 6), ((1, 0, 0), 5), ((-1, 0, 0), 6), ((0, 1, 0), 3), ((0, -1, 0), 1)):
        z = np.array(n, float); x = np.array([0, 0, -1.]) if n[0] else np.array([1., 0, 0]); y = np.cross(z, x)
        a(merged([facing(decal(outline("circle", .023, steps=6), 0, False), turn @ (z * (s + .0015) + (x * p + y * q) * .050) + DROP, turn @ z) for p, q in dots[k]]), "clay", "D9303A" if k == 1 else INK)
@charm("marble_heart", 330)
def c_heart(a):
    v = lambda p: np.where((np.sin(p[:, 0] * 26 + np.sin(p[:, 1] * 22) * 1.6) > .3)[:, None], rgb("FFE9EE"), rgb("F0608A"))
    a(mesh(move(cut_out(outline("heart", .165), .070, .066), DROP), DROP - [.18, .18, .09], DROP + [.18, .18, .09], .040, .75), "glass", "F0608A", tint=v)
@charm("band_ball", 350)
def c_ball(a):
    a(placed(knob(.122, 0, 9, 1, 6), DROP), "clay", "E8463C")
    for k, (axis, c) in enumerate([((70, 0, 20), "FFC53D"), ((10, 0, -25), "3E8FDC"), ((95, 40, 0), "5CC25A"), ((40, 90, 30), "FBF1DF")]): a(placed(hoop(.123 + .002 * k, .020, 11, 3), DROP, axis), "clay", c)
@charm("trusty_towel", 290)
def c_towel(a):
    for z, long_, t in ((.030, .27, 4), (-.030, .21, -4)):
        for y0, y1, c in ((-long_, -long_ + .045, CREAM), (-long_ + .045, -long_ + .085, "33A9BE"), (-long_ + .085, -long_ + .125, CREAM), (-long_ + .125, 0, "4FC3D6")):
            y = (y0 + y1) / 2; a(placed(placed(slab([(-.12, y0 - y), (.12, y0 - y), (.12, y1 - y), (-.12, y1 - y)], .018), (0, y, 0)), (0, -.115, z), (t, 0, 0)), "knit", c)
    a(placed(lathe([(.042, -.122), (.052, 0), (.042, .122)], 7, 60), (0, -.118, 0), (0, 0, 90)), "knit", "4FC3D6")
@charm("1", 80)
def c_1(a):
    # On the rings, above whatever hangs there.
    for s in (-1, 1): a(placed(plate(np.array([(0, -.018), (s * .110, -.046), (s * .125, .052), (0, .020)]), .024, .018, 0), (0, -.034, .042)), "felt", "E8557F")
    a(placed(knob(.030, 0, 5, 1, 3), (0, -.034, .052)), "felt", "FF86A6")
@charm("2", 120)
def c_2(a):
    # Beads, threaded where the ring of light will be.
    for s in (-1, 1):
        for t, r in ((68, .028), (90, .036), (112, .028)): a(placed(knob(r, 0, 5, 1, 4), DROP + [s * np.sin(np.radians(t)) * .194, np.cos(np.radians(t)) * .194, 0]), "brass", BRASS)
@charm("3", 140)
def c_3(a):
    a(placed(hoop(.188, .011, 14, 3), DROP), "glow", "FFC93C")
    for t in np.radians([45, 135, 225, 315]): a(placed(decal(star(.052, 4, .42), .013), DROP + [np.sin(t) * .188, np.cos(t) * .188, 0]), "glow", "FFD96A")
