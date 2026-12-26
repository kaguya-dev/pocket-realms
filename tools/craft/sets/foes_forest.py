"""The forest's enemies: the four wind-up skeletons here, the other toys in foes_forest_toys, the bosses in foes_forest_bosses."""
from foes_forest_kit import *

# --- Wind-up Skeleton: the plain one. A pink bottle cap, a neckerchief, a dessert fork. --------------------------
PINK = "F0558F"
@piece("foe_minion", 5700)
def minion(m):
    skull(m); ribs(m); limbs(m)
    cap = dict(by=(-.07, 2.045, -.04), turn=(-7, 0, 13))
    rim = [(0, 0), (.385, 0), (.415, .03), (.375, .155), (.325, .195), (0, .20)]
    m.add(placed(fluted(rim, 36, lambda a, y, r: .020 * np.cos(a * 18) * step(.17, .03, y) * step(.2, .34, r)), **cap), "wood", PINK, "head")
    m.add(placed(disc((0, .205, 0), (0, 1, 0), .265, .008, 18), **cap), "wood", "FFF3DC", "head")
    m.add(placed(placed(slab(outline("star", .22, inner=.50), .010, .003), (0, .218, 0), (-90, 0, 0)), **cap), "wood", PINK, "head")
    m.add(hoop(.185, .056, 16, 6, (0, 1.150, 0), (4, 0, 3), wob=lambda a, b: .12 * np.sin(a * 7)), "felt", PINK, "chest", fade("FF7DAE", "D83F7B", 1.10, 1.24))
    ends = join(lock([(.10, 1.13, .19), (.14, 1.05, .28), (.16, .95, .29)], [.04, .07, .085], flat=((0, .2, 1), .4), steps=6), lock([(.08, 1.13, .19), (.03, 1.06, .29), (.0, .99, .30)], [.04, .06, .07], flat=((0, .2, 1), .4), steps=6), ball((.10, 1.13, .215), .058), k=.02)
    m.add(cut(ends, 170, .03), "felt", PINK, "chest", fade("FF7DAE", "D83F7B", .90, 1.12))
@piece("foe_minion_weapon", 620)
def fork(m):
    tines = [lock([(x * .75, .60, 0), (x, .74, .015), (x * .98, 1.06, -.03)], [.032, .032, .018], steps=5) for x in (-.135, -.045, .045, .135)]
    f = join(pill((0, -.30, 0), (0, .46, 0), .040, .030), ball((0, -.33, 0), (.075, .10, .036)), ball((0, .56, 0), (.165, .11, .034)), *tines, k=.03)
    m.add(held(cut(f, 560, .024, (-.3, -.5, -.1), (.3, 1.2, .1)), turn=(0, 90, 0)), "tin", "E6EDF4", "handslot.r")
@piece("foe_minion_key", 360)
def k1(m): key(m, "FF7EB0")

# --- Snip: a thief in a long yellow hood, half a pair of scissors in each hand. ----------------------------------------
YELLOW = "FFC21F"
@piece("foe_rogue", 5400)
def rogue(m):
    wood, mark = "E2B987", "A9713F"
    skull(m, wood, "12CDBE", tris=440, sock=((.175, 1.655, .43), (.135, .098, .20)), brow=((.05, 1.725, .42), (.31, 1.835, .32)), ball_=.066, clip=lambda p: .02 - p[:, 2], teeth=3, bolts=False, mark=mark, jaw=240)
    out = join(ball((0, 1.76, -.04), (.535, .50, .52)), ball((0, 1.50, -.02), (.47, .32, .44)), lock([(0, 2.05, -.18), (.03, 2.30, -.42), (.10, 2.20, -.78), (.13, 1.93, -.92)], [.34, .24, .14, .06], steps=9), k=.12)
    face = join(ball((0, 1.63, .52), (.375, .315, .55)), ball((0, 1.42, .46), (.31, .25, .5)), k=.08)
    hood = carve(out, face, k=.03)
    hood = both(bumpy(hood, lambda p: .010 * np.sin(np.arctan2(p[:, 0], -p[:, 2]) * 9 + p[:, 1] * 3) * step(.0, -.3, p[:, 2])), lambda p: (1.27 + .42 * np.maximum(.12 - p[:, 2], 0) - p[:, 1]) * .92, k=.03)
    m.add(cut(hood, 900, .042), "felt", YELLOW, "head", fade("FFD23F", "E89A10", 1.25, 1.9))
    q, nn = lay(hood, (.75, 2.02, .55), (-.62, -.12, -.62)); m.add(facing(slab([(-.12, -.10), (.11, -.12), (.13, .10), (-.10, .12)], .018, .006), q, nn, 12), "felt", "E8452F", "head")        # a patch, sewn on in a hurry
    for x, y in ((-.115, -.02), (.12, .0), (.0, .115), (.01, -.115)): m.add(facing(placed(pad(.075 if abs(y) < .05 else .03, .03 if abs(y) < .05 else .075, .02, .007), (x, y, .016)), q, nn, 12), "wood", "FFF3DC", "head")
    m.add(knob((.13, 1.90, -.95), .085, 8, 5), "brass", BRASS, "head")          # a bell at the tip
    ribs(m, wood, None, STEEL, BRASS, mark, rows=((.83, .235),)); limbs(m, wood, STEEL, .92, mark=mark)
    # a short ragged cape, longer behind
    a = np.linspace(0, 2 * np.pi, 22, endpoint=False); prof = [(.19, 1.235), (.32, 1.16), (.40, 1.00), (.43, .86), (.40, .87), (.36, 1.0), (.19, 1.19)]
    cape = fluted(prof, 22, lambda a, y, r: .025 * np.cos(a * 5.5) * step(1.15, .9, y)); v, n, i = cape
    v = v.copy(); low = step(1.12, .86, v[:, 1]); an = np.arctan2(v[:, 0], v[:, 2]); side = np.sin(an) ** 2; v[:, 1] += low * (.21 * side - .13 * (1 - np.cos(an)) / 2 * (1 - side) - .05 * np.cos(an * 11) * (1 - .6 * side)); v[:, 0] *= 1 - .24 * step(1.17, .9, v[:, 1]); v[:, 2] = v[:, 2] * .80 - low * .03
    m.add((v, n, i), "felt", YELLOW, "chest", fade("FFCB32", "DE8A0E", .70, 1.15))
def half_scissors(m, bone_, side):
    blade = [(.02, .20), (.105, .30), (.115, .55), (.075, .92), (.0, 1.16), (-.035, .85), (-.045, .20)]
    put = lambda x: held(x, bone_, (0, 90, 0))
    m.add(put(slab([(x * side, y) for x, y in blade][::side], .022, .014)), "tin", "EEF3F8", f"handslot.{bone_}")
    m.add(put(disc((0, .20, 0), (0, 0, 1), .085, .042, 12)), "brass", BRASS, f"handslot.{bone_}")
    m.add(put(along([(0, 0), (.05, 0), (.055, .5), (.05, 1), (0, 1)], (0, -.12, 0), (0, .18, 0), 8)), "clay", "E8452F", f"handslot.{bone_}")
    m.add(put(hoop(.125, .046, 14, 6, (0, -.24, 0), (90, 0, 0), 1, 1.18)), "clay", "E8452F", f"handslot.{bone_}")
@piece("foe_rogue_weapon", 420)
def snip_r(m): half_scissors(m, "r", 1)
@piece("foe_rogue_weapon_left", 420)
def snip_l(m): half_scissors(m, "l", -1)
@piece("foe_rogue_key", 360)
def k2(m): key(m, "FFD23F", .90, -.44)

# --- Doodler: a tall crooked felt hat full of scribbles, a robe, a crayon as long as itself. ------------------------------
PURPLE, LIME, LIT = "7B45D6", "A6E22E", "7FD40A"
def skirt(v):
    """The hem swings with the legs, so knees and feet stay under it."""
    k = step(.66, .32, v[:, 1]) * .62; left = step(-.16, .16, v[:, 0]); W = {b: w * (1 - k) for b, w in trunk(v).items()}; W["upperleg.l"] = k * left; W["upperleg.r"] = k * (1 - left); return W
@piece("foe_mage", 5200)
def mage(m):
    wood, mark = "F3EEE4", "B7A6D8"
    skull(m, wood, LIT, tris=520, ring_=BRASS, ball_=.074, brow=((.08, 1.84, .37), (.30, 1.82, .31)), teeth=2, bolts=False, mark=mark, jaw=260, clip=lambda p: p[:, 1] - 2.0)
    at = dict(by=(0, 1.90, -.03), turn=(-9, 0, 5))
    brim = fluted([(0, -.02), (.42, -.03), (.80, -.075), (.835, -.045), (.80, -.02), (.44, .045), (0, .05)], 26, lambda a, y, r: 0 * r); v, n, i = brim
    v = v.copy(); r = np.hypot(v[:, 0], v[:, 2]); v[:, 1] += step(.4, .8, r) * .055 * np.sin(np.arctan2(v[:, 0], v[:, 2]) * 3 + 1); m.add(placed((v, n, i), **at), "felt", PURPLE, "head", lambda v: rgb("5B2BB0") + (rgb("8D55EA") - rgb("5B2BB0")) * step(.35, .8, np.hypot(v[:, 0], v[:, 2]))[:, None])
    cone = lock([(0, .0, 0), (0, .30, -.02), (.05, .60, -.10), (.20, .80, -.26), (.40, .78, -.40)], [.45, .34, .22, .13, .055], steps=9)
    cone = both(bumpy(cone, lambda p: .016 * np.sin(p[:, 1] * 24 + p[:, 0] * 5) * step(.25, .5, p[:, 1])), lambda p: -.02 - p[:, 1])
    m.add(placed(cut(cone, 480, .045, (-.6, -.1, -.7), (.7, 1.1, .6)), **at), "felt", PURPLE, "head", fade("9A62F2", "6A35C6", 1.95, 2.55))
    m.add(placed(hoop(.435, .050, 18, 5, (0, .075, 0), tall=1.35), **at), "felt", LIME, "head")
    skin = lambda p: cone(p)
    for q, s, r in (((.02, .33, .6), .115, 8), ((-.5, .30, .22), .09, -20), ((.5, .36, .12), .09, 25), ((.05, .42, -.6), .10, 0)):      # stars drawn by a child
        q = np.array([q], float)
        for _ in range(16): q = q - .7 * skin(q)[:, None] * slope(skin, q)
        m.add(placed(facing(slab(outline("star", s, inner=.45), .014, .004), q[0], slope(skin, q)[0], r), **at), "felt", "FFE45C", "head")
    robe = fluted([(0, .27), (.37, .25), (.425, .28), (.40, .42), (.33, .66), (.275, .85), (.235, 1.0), (.18, 1.14), (.12, 1.18), (0, 1.18)], 24, lambda a, y, r: .035 * np.cos(a * 6) * step(.75, .3, y) * step(.1, .3, r))
    m.add(robe, "felt", PURPLE, skirt, lambda v: np.where((v[:, 1] < .30)[:, None], rgb(LIME), fade("8D55EA", "5F2FB8", .3, 1.1)(v)))
    m.add(hoop(.415, .040, 24, 5, (0, .285, 0), wob=lambda a, b: 0 * a), "felt", LIME, skirt)
    m.add(hoop(.285, .040, 18, 5, (0, .76, 0), tall=1.3), "felt", "FFE45C", trunk)
    m.add(disc((0, .76, .322), (0, 0, 1), .085, .03, 12), "brass", BRASS, "spine")
    m.add(hoop(.17, .058, 14, 6, (0, 1.150, 0), (3, 0, 0), wob=lambda a, b: .15 * np.sin(a * 6)), "felt", "5B2BB0", "chest")
    limbs(m, wood, BRASS, .95, upper=False, mark=mark, shin=False, elbow=False)
    for s in (1, -1):        # wide sleeves
        m.add(along([(0, 0), (.115, .02), (.115, .35), (.125, .72), (.150, 1), (.12, .97), (.0, .9)], (.17 * s, 1.09, 0), (.70 * s, 1.105, 0), 12), "felt", PURPLE, arm(s), lambda v: np.where((np.abs(v[:, 0]) > .66)[:, None], rgb(LIME), rgb("8D55EA")))
@piece("foe_mage_weapon", 420)
def crayon(m):
    c = lambda prof, a, b, n=12: held(along(prof, (0, a, 0), (0, b, 0), n, 45))
    m.add(c([(0, 0), (.095, 0), (.105, .03), (.105, .97), (.095, 1), (0, 1)], -.34, .86), "wood", "6FBF1E", "handslot.r")
    m.add(c([(.108, 0), (.120, .02), (.120, .98), (.108, 1)], -.20, .70), "paper", "FFDF4A", "handslot.r")
    for y in (-.15, .64): m.add(c([(.121, 0), (.127, .1), (.127, .9), (.121, 1)], y - .035, y + .035), "paper", "7B45D6", "handslot.r")
    m.add(c([(.098, 0), (.040, .85), (0, 1)], .85, 1.16), "glow", LIT, "handslot.r")
@piece("foe_mage_key", 360)
def k3(m): key(m, "B9E35A", .92, -.36)

# --- Tin Brute: a can with arms, a saucepan on its head, a pot lid and a pizza cutter. ----------------------------------------
BLUE = "3FA9E0"
@piece("foe_warrior", 5550)
def warrior(m):
    wood, mark = "D9D2C4", "8E8AA0"
    skull(m, wood, "FF3410", tris=440, clip=lambda p: p[:, 1] - 1.86, sock=((.185, 1.655, .43), (.135, .115, .20)), brow=((.05, 1.735, .43), (.32, 1.80, .32)), ball_=.072, teeth=5, mark=mark, jaw=240)
    pot = dict(by=(0, 1.80, -.03), turn=(-5, 0, 0))
    m.add(placed(lathe([(.47, -.03), (.515, .0), (.515, .36), (.47, .45), (.38, .475), (0, .48)], 24, 50), **pot), "clay", BLUE, "head", fade("57C2F4", "2C86C6", 1.8, 2.3))
    m.add(placed(hoop(.535, .042, 24, 5, (0, -.005, 0)), **pot), "clay", "F4F1E6", "head")
    m.add(placed(along([(0, 0), (.055, 0), (.050, .3), (.070, .85), (.045, 1), (0, 1)], (0, .27, -.48), (0, .36, -1.02), 8), **pot), "wood", "5A3527", "head")
    for s in (1, -1):        # clothes pegs for horns
        for d in (-1, 1):
            m.add(placed(placed(slab([(.052, 0), (.052, .26), (.030, .34), (.062, .44), (.030, .58), (-.030, .58), (-.030, 0)][::d] if d > 0 else [(-x, y) for x, y in [(.052, 0), (.052, .26), (.030, .34), (.062, .44), (.030, .58), (-.030, .58), (-.030, 0)]][::-1], .055, .014), (d * .040, 0, 0), (0, 0, -d * 3)), (s * .49, 2.06, -.05), (0, 90 if False else 0, -s * 52)), "wood", "F2C27A" if d > 0 else "E3AC5E", "head")
        m.add(placed(hoop(.075, .020, 10, 4, (0, .27, 0), sz=.95), (s * .49, 2.06, -.05), (0, 0, -s * 52)), "brass", STEEL, "head")
        m.add(disc((s * .515, 2.03, -.045), (s, .35, 0), .085, .03, 10), "brass", STEEL, "head")
    can_ = [(0, .50), (.33, .50), (.365, .53), (.345, .56)] + [q for k in range(2) for q in ((.345, .60 + k * .07), (.362, .635 + k * .07))] + [(.345, .74), (.345, 1.06), (.365, 1.09), (.345, 1.13), (0, 1.12)]
    m.add(placed(lathe(can_, 18, 40), scale=(.80, 1, .92)), "brass", "C3CEDA", trunk)
    m.add(placed(lathe([(.347, .755), (.362, .765), (.362, 1.045), (.347, 1.055)], 18, 40), scale=(.80, 1, .92)), "clay", BLUE, trunk)
    for y in (.785, 1.025): m.add(placed(lathe([(.36, y - .018), (.368, y - .014), (.368, y + .014), (.36, y + .018)], 18, 80), scale=(.80, 1, .92)), "clay", "FFF3DC", trunk)
    m.add(placed(slab(outline("star", .125, inner=.5), .014, .004), (0, .905, .345)), "clay", "FFD23F", "chest")
    m.add(hoop(.18, .045, 14, 5, (0, 1.15, 0)), "brass", STEEL, "chest")
    hips(m, wood, mark); limbs(m, wood, STEEL, 1.22, mark=mark, hands=150, feet=130)
    for s in (1, -1):
        m.add(placed(lathe([(.180, -.02), (.190, .015), (.17, .08), (.11, .13), (0, .15)], 14, 50), (s * .385, 1.13, 0), (0, 0, -s * 24)), "clay", BLUE, f"upperarm.{'l' if s > 0 else 'r'}")      # jar lids on the shoulders
@piece("foe_warrior_weapon", 620)
def cutter(m):
    t = (0, 62, 0)
    m.add(held(disc((0, .92, 0), (0, 0, 1), .40, .028, 26, .9), turn=t), "tin", "EEF3F8", "handslot.r")
    m.add(held(disc((0, .92, 0), (0, 0, 1), .10, .10, 12), turn=t), "brass", BRASS, "handslot.r")
    for d in (-1, 1): m.add(held(pad(.10, .56, .03, .012, (0, .70, d * .062), (d * -5, 0, 0)), turn=t), "tin", "AEBBC8", "handslot.r")
    m.add(held(along([(0, 0), (.075, .02), (.085, .12), (.060, .3), (.075, .6), (.060, .9), (.085, .95), (.08, 1), (0, 1)], (0, -.38, 0), (0, .46, 0), 10), turn=t), "wood", "E8452F", "handslot.r")
@piece("foe_warrior_shield", 570)
def lid(m):
    q = lambda prof, n=26: held(placed(lathe(prof, n, 45), (0, 0, .13), (90, 0, 0)), "l")
    m.add(q([(0, -.03), (.50, -.03), (.555, -.015), (.56, .02), (.50, .035), (.46, .05), (.30, .10), (0, .125)]), "clay", BLUE, "handslot.l", lambda v: np.where((np.hypot(v[:, 0] - .883, v[:, 2]) > .52)[:, None], rgb("F4F1E6"), rgb("46B2EA")))
    m.add(q([(.375, .083), (.372, .095), (.315, .112), (.312, .098)]), "clay", "F4F1E6", "handslot.l")
    m.add(q([(0, .11), (.07, .11), (.055, .16), (.105, .20), (.095, .25), (0, .27)], 12), "wood", "5A3527", "handslot.l")
@piece("foe_warrior_key", 360)
def k4(m): key(m, "5FD0E8", .90, -.44, 1.0)

import foes_forest_toys, foes_forest_bosses
