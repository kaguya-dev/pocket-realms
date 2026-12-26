"""Forest: Runaway Piggy Bank, Snapper Chest, Snatchet, and the helpers Pop and Patch. Moving parts are pieces of their own, already in place."""
from foes_forest_kit import *
NIGHT = "2B1D33"
def eye(m, c, r, bone_, white="FFF6E6", mat="clay", look=(0, 0), tall=1.15):
    """A cream button eye with a pupil and a glint, looking to the front."""
    c = np.array(c, float); m.add(knob(c, (r, r * tall, r * .5), 12, 6), mat, white, bone_)
    m.add(knob(c + (look[0], look[1], r * .43), (r * .55, r * .68, r * .15), 12, 4), mat, NIGHT, bone_)
    m.add(knob(c + (look[0] + r * .2, look[1] + r * .28, r * .60), (r * .17, r * .17, r * .08), 6, 3), mat, "FFFFFF", bone_)

# --- Runaway Piggy Bank (no bones) ------------------------------------------------------------------------------
PIG, DEEP = "FF8FBC", "E4568F"
@piece("foe_piggy", 2500)
def piggy(m):
    B = join(ball((0, .85, 0), (.69, .62, .83)), ball((0, .90, .42), (.52, .50, .46)), k=.1); O = np.array([0, .85, 0])
    slot = box((0, 1.46, -.05), (.055, .20, .26), .02)
    ear = twin(move(both(ball((0, .10, 0), (.17, .24, .10)), lambda p: -.045 - p[:, 2] * -1 - .10, k=.02), (.36, 1.30, .36), (28, 18, -32)))
    m.add(cut(join(carve(B, slot, k=.03), ear, k=.05), 760, .055), "clay", PIG, "", lambda v: rgb("F27CAD") + (rgb("FFA3CA") - rgb("F27CAD")) * step(.35, 1.2, v[:, 1])[:, None])
    for x in (-1, 1): m.add(placed(slab([(0, .16), (-.085, .02), (-.05, -.07), (.05, -.07), (.085, .02)], .012, .004), (.375 * x, 1.385, .497), (24, 18 * x, -32 * x)), "clay", DEEP)
    m.add(pad(.10, .44, .012, .003, (0, 1.425, -.05), (90, 0, 0)), "clay", NIGHT)
    m.add(placed(lathe([(.165, -.03), (.185, -.02), (.185, .02), (.165, .03), (0, .03)][0:] + [], 16, 50), (0, 1.53, -.02), (0, 8, 90)), "brass", "FFC23A")        # a coin that did not quite go in
    m.add(placed(lathe([(.165, .03), (0, .03)], 16, 50), (0, 1.53, -.02), (0, 8, -90)), "brass", "FFC23A")
    m.add(placed(lathe([(.27, -.10), (.255, .06), (.215, .10), (0, .085)], 16, 60), (0, .87, .84), (84, 0, 0), (1.08, 1, .9)), "clay", DEEP)
    for x in (-1, 1):
        m.add(knob((.095 * x, .88, .935), (.042, .065, .02), 8, 4), "clay", "8E2F5C")
        c = np.array([.31 * x, 1.10, .735]); m.add(knob(c, (.085, .115, .055), 10, 6, (0, 24 * x, 0)), "clay", NIGHT); m.add(knob(c + (.028, .045, .046), (.027, .032, .014), 6, 3), "clay", "FFFFFF")
        m.add(knob((.445 * x, .90, .64), (.085, .06, .03), 8, 4, (0, 42 * x, 0)), "clay", "F56BA3")
        m.add(pad(.17, .035, .035, .012, (.31 * x, 1.262, .69), (-20, 20 * x, 14 * x)), "clay", "A83A6B")        # worried brows
        for y, z, r in ((1.0, -.22, .15), (.66, .16, .11)):        # painted flowers
            q = np.array([[.9 * x, y, z]])
            for _ in range(16): q = q - .7 * B(q)[:, None] * slope(B, q)
            nn = slope(B, q)[0]; a = np.linspace(0, 2 * np.pi, 20, endpoint=False); o = [(np.cos(t) * r * (.80 + .22 * np.cos(5 * t)), np.sin(t) * r * (.80 + .22 * np.cos(5 * t))) for t in a]
            m.add(facing(slab(o, .012, .004), q[0], nn), "clay", "FFF3DC"); m.add(facing(slab(outline("disc", r * .32, steps=8), .012, .004), q[0] + nn * .012, nn), "clay", "FFC23A")
for k_, (x_, z_) in enumerate([(-.34, -.42), (-.34, .42), (.34, -.42), (.34, .42)]):
    @piece(f"foe_piggy_leg_{k_ + 1}", 130)
    def leg_(m, x=x_, z=z_): m.add(placed(lathe([(0, 0), (.165, 0), (.185, .03), (.175, .12), (.195, .30), (.17, .42), (0, .46)], 11, 60), (x, 0, z)), "clay", PIG, "", lambda v: np.where((v[:, 1] < .10)[:, None], rgb("B23A70"), rgb(PIG)))
@piece("foe_piggy_tail", 200)
def tail_(m):
    a = np.linspace(0, 9.5, 17); r = np.linspace(.03, .115, 17); m.add(tube(np.c_[np.cos(a) * r, 1.08 + np.sin(a) * r, -.72 - np.linspace(0, .30, 17)], [.055, .05, .03], 5, crease=80), "clay", DEEP)
@piece("foe_piggy_key", 360)
def pk(m): key(m, "FFC53D", .773, -.98, 1.25)

# --- Snapper Chest (no bones). The lid turns on its hinge. ------------------------------------------------------------
OAK, OAK2, GOLD = "B4652F", "8F4A22", "F2B030"
def planks(axis, n, size, c0, c1):
    def f(v): return rgb(c0) + (rgb(c1) - rgb(c0)) * (np.floor(v[:, axis] / size + 50) % 2)[:, None]
    return f
def tooth(at, up, s=1.0, lean=0): return placed(lathe([(.082, 0), (.088, .05), (.055, .13), (0, .20)], 7, 80), at, (0 if up else 180, 0, lean), (s, s, .75 * s))
@piece("foe_mimic", 1500)
def mimic(m):
    for k, y in enumerate((.115, .315, .515)):        # three planks, bulging a little
        w = 1.26 + (.05 if k == 1 else 0) + k * .01; m.add(placed(slab([(w / 2, -.43), (w / 2 + .012, .0), (w / 2, .43), (-w / 2, .43), (-w / 2 - .012, 0), (-w / 2, -.43)], .098, .035), (0, y, 0), (-90, 0, 0)), "wood", OAK if k % 2 == 0 else "C4763A", "", worn(OAK if k % 2 == 0 else "C4763A", OAK2, .35))
    m.add(pad(1.14, .70, .03, .008, (0, .612, 0), (-90, 0, 0)), "wood", "6B1238")
    for x in (-.47, .47):
        m.add(pad(.15, .66, .05, .016, (x, .32, .445)), "brass", GOLD); m.add(pad(.15, .66, .05, .016, (x, .32, -.445)), "brass", GOLD)
        for y in (.12, .50): m.add(knob((x, y, .472), (.034, .034, .022), 7, 3), "brass", "FFD980")
    for x in (-1, 1):
        for z in (-.33, .33): m.add(knob((x * .56, .05, z), (.12, .085, .12), 8, 4), "brass", GOLD)
        m.add(placed(hoop(.11, .028, 10, 5), (x * .675, .36, 0), (90, 90, 0)), "brass", GOLD)
    for x, s in ((-.45, .95), (-.24, 1.2), (.385, 1.2)): m.add(tooth((x, .60, .37), True, s, x * -10), "wood", TOOTH)
    for x in (-1, 1): m.add(tooth((x * .555, .60, .10), True, .95), "wood", TOOTH)
@piece("foe_mimic_lid", 1500)
def lid(m):
    a = np.linspace(0, np.pi, 8); arc = np.c_[np.cos(a) * .45, np.sin(a) * .36]; P = lambda q: placed(q, (0, .63, 0), (0, -90, 0))
    for k, x in enumerate((-.525, -.263, 0, .263, .525)): m.add(P(placed(slab(arc * (1 if k % 2 else 1.02), .131, .03), (0, 0, x))), "wood", OAK, "", worn("C4763A" if k % 2 else "D08244", OAK2, .35))
    m.add(pad(1.16, .74, .03, .008, (0, .622, 0), (-90, 0, 0)), "wood", "6B1238")
    for x in (-.47, .47): m.add(P(placed(slab(arc * 1.09, .075, .02), (0, 0, -x))), "brass", GOLD)
    m.add(pad(.26, .27, .09, .03, (0, .665, .475)), "brass", GOLD); m.add(knob((0, .69, .52), (.038, .045, .02), 8, 4), "wood", NIGHT); m.add(pad(.034, .09, .02, .006, (0, .64, .522)), "wood", NIGHT)
    for x, s in ((-.345, 1.2), (-.145, .85), (.315, .8), (.47, 1.1)): m.add(tooth((x, .635, .395), False, s), "wood", TOOTH)
    for x in (-1, 1):
        m.add(knob((.26 * x, 1.00, .22), (.185, .185, .17), 12, 7), "wood", TOOTH); m.add(knob((.245 * x, 1.005, .355), (.085, .105, .045), 10, 5), "glow", "FFA51F"); m.add(knob((.24 * x, 1.0, .392), (.032, .070, .018), 7, 4), "wood", NIGHT)
        m.add(pad(.36, .10, .20, .03, (.265 * x, 1.165, .26), (22, 0, 20 * x)), "wood", OAK2)
@piece("foe_mimic_tongue", 420)
def tongue(m):
    f = lock([(.08, .62, .10), (.08, .655, .42), (.08, .60, .68), (.08, .40, .86)], [.13, .145, .165, .125], flat=((0, 1, .35), .28), steps=9)
    m.add(cut(f, 300, .045), "felt", "FF5F9E", "", lambda v: rgb("FF6FA8") + (rgb("C22F6E") - rgb("FF6FA8")) * (1 - step(.0, .035, np.abs(v[:, 0] - .08)))[:, None])
@piece("foe_mimic_key", 360)
def mk(m): key(m, "FFC53D", .523, -.68, 1.25)

# --- Snatchet: a felt magpie coat, a cardboard mask, scissors as tall as himself. No key, only the hole. ----------------
COAT, SHEEN, BELLY, CARD, BEAK, WOOL, STRIPE, GLOWS = "34429A", "22AFA4", "FFF3E0", "EBCB93", "FF9326", "FFC42E", "E0452F", "6FFBEA"
def stripes(c0, c1, n, axis=None):
    return lambda v: np.where((np.floor((np.arctan2(v[:, 0], v[:, 2]) / (2 * np.pi) if axis is None else v[:, axis]) * n + 50) % 2 == 0)[:, None], rgb(c0), rgb(c1))
@piece("foe_snatchet", 4300)
def snatchet(m):
    body = join(ball((0, .86, 0), (.285, .33, .32)), ball((0, .60, .0), (.405, .27, .37)), k=.10)
    m.add(cut(body, 420, .055), "felt", COAT, trunk, fade("4254B8", "2A3580", .4, 1.1))
    belly = both(grow(body, .018), ball((0, .66, .40), (.26, .34, .32)), k=.02); m.add(cut(belly, 170, .05), "felt", BELLY, trunk)
    for y in (.94, .82): q, nn = lay(grow(body, .018), (0, y, 1)); m.add(disc(q, nn, .052, .022, 9), "brass", BRASS, "chest")
    m.add(disc((0, .913, -.330), (0, 0, -1), .20, .035, 16), "brass", BRASS, "chest"); m.add(disc((0, .95, -.370), (0, 0, -1), .062, .012, 9), "clay", NIGHT, "chest"); m.add(pad(.07, .15, .02, .004, (0, .87, -.370)), "clay", NIGHT, "chest")
    for k in range(12):        # a knitted scarf of two wools
        a0 = 2 * np.pi * k / 12; a = np.linspace(a0, a0 + 2 * np.pi / 12, 3); c = np.c_[np.sin(a) * .225, 1.150 - np.cos(a) * .015, np.cos(a) * .225]
        m.add(tube(c, [.072, .082, .072], 7, crease=80), "knit", WOOL if k % 2 else STRIPE, "chest")
    hood = join(ball((0, 1.665, -.05), (.54, .53, .50)), *[lock([(x * .1, 2.12, -.15), (x * .55, 2.36, -.24), (x * 1.0, 2.44, -.44)], [.12, .11, .055], flat=((1, 0, 0), .8), steps=6) for x in (-.24, 0, .24)], k=.05)
    hood = both(hood, lambda p: (1.255 + .30 * np.maximum(-p[:, 2], 0) - p[:, 1]) * .95, k=.03); m.add(cut(hood, 620, .055), "felt", COAT, "head", lambda v: fade("4254B8", "2A3580", 1.2, 1.9)(v) + (rgb(SHEEN) - rgb("4254B8")) * step(2.14, 2.24, v[:, 1])[:, None])
    for s, t in ((1, "l"), (-1, "r")):
        m.add(along([(0, 0), (.11, .02), (.115, .3), (.092, .55), (.105, .8), (.115, .97), (0, 1)], (.17 * s, 1.09, 0), (.71 * s, 1.107, 0), 10), "felt", COAT, arm(s), lambda v: np.where((np.abs(np.abs(v[:, 0]) - .34) < .06)[:, None], rgb(BELLY), rgb("3E4EAE")))
        hand = join(ball((.81 * s, 1.095, 0), (.125, .10, .115)), pill((.77 * s, 1.11, .075), (.84 * s, 1.10, .15), .05, .045), k=.04); m.add(cut(hand, 170, .038), "felt", BELLY, f"hand.{t}")
        m.add(along([(0, 0), (.075, .0), (.060, .5), (.065, 1), (0, 1)], (.171 * s, .46, 0), (.171 * s, .10, 0), 7), "felt", BEAK, leg(s))
        foot = join(ball((.175 * s, .075, .05), (.12, .075, .13)), *[pill((.175 * s, .065, .08), (.175 * s + x, .045, .27), .06, .045) for x in (-.115, 0, .115)], k=.03); m.add(cut(foot, 170, .035), "felt", BEAK, f"foot.{t}")
@piece("foe_snatchet_coat", 520)
def coat_tails(m):
    for k in range(5):
        s = k - 2; L = 1 - abs(s) * .17; o = [(-.055, 0), (.055, 0), (.10, -.45 * L), (.085, -.74 * L), (0, -.90 * L), (-.085, -.74 * L), (-.10, -.45 * L)]
        m.add(placed(slab(np.array(o)[::-1], .022, .012, .014), (s * .10, .69, -.30 - .03 * (2 - abs(s)) * (1 if s % 2 == 0 else .4)), (42, 0, s * 13)), "felt", SHEEN if s % 2 == 0 else COAT, "chest", fade(SHEEN if s % 2 == 0 else COAT, "1D8F96" if s % 2 == 0 else "2A3580", .2, .6))
@piece("foe_snatchet_tail", 300)
def scarf_tail(m):
    for k in range(5): m.add(pad(.23 - k * .006, .195, .075, .02, (-.26, 1.095 - k * .183, -.30 - .02 * k)), "knit", WOOL if k % 2 else STRIPE, "chest")
    for x in (-.07, 0, .07): m.add(pad(.045, .12, .045, .015, (-.26 + x, .20, -.39)), "knit", WOOL, "chest")
@piece("foe_snatchet_mask", 1150)
def mask(m):
    q = np.radians([90, 70, 50, 30, 10]); arc = [(np.cos(x), np.sin(x)) for x in q]        # a dish of cardboard with a thick cut edge
    m.add(placed(lathe([(.88, .10), (1.03, .12)] + [(1.03 * r if r > .9 else r, .16 + .84 * h) for r, h in arc[::-1]][0:4] + [(0, 1.0)], 20, 60), (0, 1.665, .13), (90, 0, 0), (.49, .41, .47)), "paper", CARD, "head", worn(CARD, "C79A5B", .3))
    for x, c in ((-1, (-.205, 1.745, .53)), (1, (.205, 1.745, .53))): m.add(knob(c, (.185, .175, .075), 12, 5, (-10, 24 * x, 0)), "felt", "2A3580", "head")
    m.add(facing(slab(outline("disc", .088, steps=12), .02, .006), (-.215, 1.752, .600), (-.35, .16, 1)), "glow", GLOWS, "head")
    m.add(facing(slab(outline("star", .125, inner=.48), .02, .006), (.215, 1.752, .600), (.35, .16, 1), 8), "glow", GLOWS, "head")
    m.add(placed(lathe([(0, -.03), (.165, 0), (.135, .30), (.06, .60), (0, .72)], 9, 60), (0, 1.565, .50), (99, 0, 0), (1, 1, .9)), "felt", BEAK, "head")
    m.add(placed(lathe([(0, -.03), (.115, 0), (.085, .25), (0, .44)], 8, 60), (0, 1.455, .50), (97, 0, 0), (1, 1, .7)), "felt", "D96A12", "head")
    for x, a in ((-1, -4), (1, 24)): m.add(pad(.23, .05, .03, .01, (.23 * x, 1.965, .455), (-34, 20 * x, a)), "felt", NIGHT, "head")
    for k in range(9):        # big careful stitches along the edge
        a = np.pi * (-.05 + k * .1375); c = np.array([np.cos(a) * .49, 1.65 + np.sin(a) * .465, .27]); m.add(pad(.075, .024, .024, .008, c, (0, 0, np.degrees(a))), "felt", STRIPE, "head")
    m.add(facing(pad(.16, .13, .02, .006), (-.30, 1.44, .475), (-.55, -.35, 1), 10), "felt", "8ED6C8", "head")
def scissor(m, s):
    P = lambda q: held(placed(placed(q, turn=(0, 0, 0)), (0, .52, s * .03)))
    blade = [(-.03, -.05), (.045, .05), (.145, .30), (.150, .55), (.085, .90), (.0, 1.10), (-.035, .85), (-.045, .30)]
    m.add(P(slab([(x * s, y) for x, y in blade][::s], .022, .014)), "tin", "EEF3F8", "handslot.r")
    m.add(P(along([(0, 0), (.060, 0), (.055, .6), (.075, 1), (0, 1)], (0, .03, 0), (-s * .12, -.28, 0), 8)), "clay", SHEEN, "handslot.r")
    m.add(P(placed(hoop(.155, .056, 14, 6, sz=1.25), (-s * .17, -.46, 0), (90, 0, 0))), "clay", SHEEN if s > 0 else "158D88", "handslot.r")
    if s > 0: m.add(P(disc((0, 0, .03), (0, 0, 1), .075, .03, 10)), "brass", BRASS, "handslot.r")
@piece("foe_snatchet_blade_a", 420)
def sa(m): scissor(m, 1)
@piece("foe_snatchet_blade_b", 420)
def sb(m): scissor(m, -1)

# --- Pop and Patch: round tin helpers, friendly at first sight. -----------------------------------------------------------
def helper(m, main, deep, light_):
    B = [(0, .37), (.29, .37), (.33, .39), (.415, .48), (.43, .58), (.42, .66), (.37, .78), (.31, .89), (.27, 1.0), (.25, 1.10), (.20, 1.17), (0, 1.18)]
    m.add(placed(lathe(B, 20, 50), scale=(1, 1, 1.06)), "clay", main, trunk, fade(light_, deep, .4, 1.1))
    m.add(hoop(.418, .036, 20, 5, (0, .655, 0), sz=1.06, tall=1.2), "clay", "FFF3DC", trunk); m.add(hoop(.20, .045, 14, 5, (0, 1.18, 0)), "brass", BRASS, "chest")
    m.add(lathe([(0, 1.26), (.38, 1.27), (.52, 1.40), (.585, 1.60), (.585, 1.72), (.52, 1.90), (.38, 2.06), (.18, 2.13), (0, 2.14)], 20, 60), "tin", "D5E0EA", "head")
    m.add(placed(hoop(.588, .018, 20, 4), (0, 1.52, 0)), "brass", BRASS, "head")
    for x, s in ((1, "l"), (-1, "r")):
        eye(m, (.225 * x, 1.70, .525), .185, "head", look=(-.02 * x, 0)); m.add(knob((.430 * x, 1.50, .43), (.085, .055, .03), 8, 4, (0, 42 * x, 0)), "clay", "FF8D9C", "head")
        m.add(disc((.61 * x, 1.66, 0), (x, 0, 0), .14, .06, 12), "brass", BRASS, "head")
        m.add(along([(0, 0), (.080, .02), (.078, .3), (.066, .5), (.080, .75), (.100, .95), (0, 1)], (.42 * x, 1.06, 0), (.72 * x, 1.107, 0), 8), "clay", main, arm(x), lambda v: rgb(light_) + 0 * v)
        hand = join(ball((.82 * x, 1.09, 0), (.13, .115, .13)), pill((.78 * x, 1.11, .08), (.85 * x, 1.10, .155), .055, .05), k=.04); m.add(cut(hand, 170, .04), "clay", "FFF3DC", f"hand.{s}")
        m.add(along([(0, 0), (.085, 0), (.085, 1), (0, 1)], (.171 * x, .44, 0), (.171 * x, .12, 0), 8), "brass", STEEL, leg(x))
        foot = both(ball((.18 * x, .09, .06), (.18, .15, .25)), lambda p: .01 - p[:, 1], k=.04); m.add(cut(foot, 130, .05), "clay", deep, f"foot.{s}")
    a = np.radians(np.linspace(-34, 34, 7)); m.add(tube(np.c_[np.sin(a) * .575, 1.415 + np.abs(a) ** 2 * .12, np.cos(a) * .545], [.012, .018, .012], 4, crease=80), "clay", NIGHT, "head")
@piece("foe_pop", 3500)
def pop(m):
    helper(m, "E8432F", "B52A2A", "F25A3E")
    for y in (.79, .91, 1.03): q, nn = lay(lambda p: turned([(0, .37), (.415, .48), (.43, .58), (.37, .78), (.31, .89), (.27, 1.0), (.25, 1.10), (0, 1.18)])(p / [1, 1, 1.06]), (0, y, 1)); m.add(disc(q, nn, .052, .025, 9), "brass", BRASS, "chest")
    m.add(placed(lathe([(0, 0), (.46, 0), (.485, .03), (.46, .07), (.17, .36), (.105, .42), (.09, .68), (.07, .69), (0, .62)], 18, 45), (.05, 2.06, 0), (-4, 0, -9)), "clay", "E8432F", "head", fade("FF6A48", "D8382C", 2.05, 2.3))
@piece("foe_pop_weapon", 420)
def popgun(m):
    c = lambda prof, a, b, n=12: held(along(prof, (0, a, 0), (0, b, 0), n, 45))
    m.add(c([(0, 0), (.07, 0), (.13, .12), (.105, .5), (.12, 1), (0, 1)], -.34, .30), "wood", "B5652F", "handslot.r")
    m.add(c([(0, 0), (.135, 0), (.125, .06), (.125, .72), (.185, 1), (.15, 1.0), (.13, .85), (0, .85)], .28, .96, 14), "brass", BRASS, "handslot.r")
    m.add(c([(0, 0), (.115, 0), (.13, .8), (.11, 1), (0, 1)], .84, 1.06, 10), "wood", "E6BD84", "handslot.r")
@piece("foe_patch", 3500)
def patch(m):
    helper(m, "5FD6BC", "2FA58F", "7CE8D0")
    plus = lambda a, w, d: slab([(w, -a), (w, -w), (a, -w), (a, w), (w, w), (w, a), (-w, a), (-w, w), (-a, w), (-a, -w), (-w, -w), (-w, -a)], d, .008)
    m.add(placed(plus(.135, .048, .03), (0, .90, .345), (-24, 0, 0)), "clay", "E8432F", "chest")
    m.add(placed(lathe([(0, 0), (.42, 0), (.45, .03), (.52, .20), (.49, .29), (.30, .36), (0, .37)], 18, 50), (0, 2.03, -.02), (-8, 0, 5)), "clay", "FFF8EA", "head"); m.add(placed(hoop(.435, .034, 18, 4), (0, 2.055, -.02), (-8, 0, 5)), "clay", "5FD6BC", "head")
    m.add(placed(plus(.13, .046, .025), (0, 2.19, .465), (-6, 0, 5)), "clay", "E8432F", "head"); m.add(placed(placed(plus(.20, .07, .012), turn=(-90, 0, 0)), (-.03, 2.405, -.07), (-8, 0, 5)), "clay", "E8432F", "head")
@piece("foe_patch_weapon", 450)
def oilcan(m):
    P = lambda q: held(placed(q, (0, -.05, .1)))
    m.add(P(lathe([(0, 0), (.22, 0), (.245, .03), (.245, .22), (.20, .28), (.06, .40), (.045, .44), (.03, .78), (0, .79)], 16, 45)), "clay", "E8432F", "handslot.r", lambda v: np.where((v[:, 2] > .33)[:, None], rgb(BRASS), rgb("E8432F")))
    m.add(P(placed(hoop(.11, .028, 12, 5), (.0, .16, .27), (0, 0, 90))), "brass", BRASS, "handslot.r"); m.add(P(lathe([(.247, .09), (.255, .10), (.255, .15), (.247, .16)], 16, 50)), "clay", "FFF3DC", "handslot.r")
@piece("foe_pop_key", 360)
def ok1(m): key(m, "FFC53D", .92, -.42)
@piece("foe_patch_key", 360)
def ok2(m): key(m, "FF7EB0", .92, -.42)
for side_, x_ in (("l", 1), ("r", -1)):
    @piece(f"foe_helper_lid_{side_}", 180)
    def lid_(m, x=x_): m.add(knob((.23 * x, 1.695, .525), (.205, .225, .135), 12, 6), "tin", "B9C7D4", "head"); m.add(pad(.30, .035, .03, .01, (.23 * x, 1.62, .645), (20, 0, 0)), "clay", NIGHT, "head")
