"""What stands about in the toymaker's workshop and can be pressed: reels, pots, blocks, the cat, the duck, the globe's foot, the mirror.
prop_ pieces have the ink line (what stands in front, or lives); scene_ pieces stay quiet behind the party. Pivots as in lobby_stage.gd.
Nearly white parts take the colour the game gives them, see DYES."""
from scene_forest_kit import *
from extras_new_kit import egg, dome, sweep, wire, sheet, sculpt, onto, band
from scene_library_kit import book, quads
from shapes import _len
DYES = {"scene_lobby_spool": {"knit": "extra"}, "scene_lobby_pot": {"clay": "extra"}, "scene_lobby_block": {"clay": "extra"}, "scene_lobby_button": {"plastic": "extra"}, "prop_lobby_cushion": {"felt": "extra"}}
OAK, PALE, WALNUT, BRASS, INK, CREAM = "BE8450", "E3B47C", "7E4E36", "E3A93F", "33203A", "F6E6C6"
unit = lambda v: np.array(v, float) / np.linalg.norm(v)
def ringed(y, r, n): a = np.arange(n) * TAU / n; return np.c_[np.sin(a) * r, np.full(n, y), np.cos(a) * r]
def seam(y, r, n, long=.10, w=.022):
    """Big stitches lying in a circle on something flat."""
    out = []
    for q in np.arange(n) * TAU / n: d = long / r / 2; out.append(tube([(np.sin(q + k) * r, y, np.cos(q + k) * r) for k in (-d, 0, d)], [w * .6, w, w * .6], 4))
    return merged(out)

# --- Where the toys stand: a flat reel of thread in the player's colour -------------------------------------------
@piece("prop_lobby_stand", 1700)
def stand(m):
    add(m, rev([(0, .0), (1.16, .0), (1.22, .05), (1.22, .17), (1.15, .225), (.90, .24)], 44, 50), "wood", WALNUT, grade(0, .2, .72))
    add(m, rev([(.90, .455), (1.09, .46), (1.145, .495), (1.145, .57), (1.09, .612), (.98, .612), (.955, .600), (0, .600)], 44, 50), "wood", PALE, lambda v: np.where(np.hypot(v[:, 0], v[:, 2]) < .97, .93, 1.0) * np.where(v[:, 1] < .5, .82, 1))
    add(m, seam(.606, .86, 22, .13, .016), "wood", OAK)
@piece("prop_lobby_stand_thread", 900)
def stand_thread(m):
    p = [(.92, .22)] + [q for y in (.262, .322, .382, .442) for q in ((1.0, y - .024), (1.045, y), (1.0, y + .024))] + [(.92, .475)]
    add(m, rev(p, 34, 120), "knit", "FFFFFF")

# --- The foot of the globe: a music box with its own key -----------------------------------------------------------
@piece("prop_lobby_globe_foot", 3100)
def globe_foot(m):
    red = "B8443C"
    add(m, rev([(0, .10), (1.78, .10), (1.90, .16), (1.90, .27), (1.80, .33), (1.66, .36), (1.52, .46), (1.46, .60), (1.48, .74), (1.56, .82), (1.56, .90), (1.30, .96), (1.14, .97)], 48, 40), "wood", red, grade(.05, .9, .70))
    for y, r, w in ((.215, 1.885, .045), (.86, 1.55, .040)): add(m, sweep(ringed(y, r, 48), np.c_[np.sin(np.arange(48) * TAU / 48), np.zeros(48), np.cos(np.arange(48) * TAU / 48)], wire(w, 5), True), "brass", BRASS)
    for q in np.arange(5) * TAU / 5 + .3: add(m, egg((np.sin(q) * 1.55, .09, np.cos(q) * 1.55), (.24, .13, .24), 10, 5), "brass", BRASS)
    for k in range(14):
        q = k * TAU / 14 + .1
        if abs(np.sin(q / 2)) > .28: add(m, dome((np.sin(q) * 1.475, .60, np.cos(q) * 1.475), (.055, .055, .04), (np.sin(q), 0, np.cos(q)), 7, 1), "brass", BRASS)
    t = np.linspace(-.36, .36, 9); up = np.array([(np.sin(q) * 1.535, .73, np.cos(q) * 1.535) for q in t]); lo = np.array([(np.sin(q) * 1.545, .46, np.cos(q) * 1.545) for q in t])          # a plate for a name nobody engraved yet
    add(m, sheet(np.stack([up, lo, lo * (.95, 1, .95), up * (.95, 1, .95)], 1), False, True, 40, True), "brass", "F0C25A")
    star = np.c_[outline("star", .10, 5, .5)]; add(m, placed(plate(star, .012), (0, .595, 1.552)), "wood", red)
    for s in (-1, 1): add(m, placed(plate(star * .6, .012), (s * .27, .595, 1.525), (0, s * 10, 0)), "wood", red)
    K = lambda me: placed(me, (1.62, .60, .62), (0, 69, 0))
    add(m, K(placed(rev([(0, -.3), (.07, -.3), (.07, .34), (.11, .36), (.11, .46), (0, .47)], 9), turn=(90, 0, 0))), "brass", BRASS)
    for s in (-1, 1): a = np.arange(14) * TAU / 14; add(m, K(sweep(np.c_[s * (.20 + np.cos(a) * .14), np.sin(a) * .16, 0 * a + .42], np.c_[s * np.cos(a), np.sin(a), 0 * a], wire(.052, 6), True)), "brass", BRASS)

# --- Behind the party --------------------------------------------------------------------------------------------------
@piece("scene_lobby_spool", 2000)
def spool_(m):
    for y in (0, 2.10): add(m, placed(rev([(0, 0), (.95, 0), (1.0, .05), (1.0, .23), (.95, .285), (.86, .30), (.30, .30), (.24, .22), (0, .22)], 30, 45), (0, y, 0)), "wood", PALE, lambda v, y=y: .80 + .20 * step(y - .1, y + .28, v[:, 1]))
    p = [(.70, .28)]
    for k in range(7): y = .41 + k * .255; r = .80 + .05 * np.sin((k + .5) / 7 * np.pi); p += [(r - .035, y - .11), (r + .015, y), (r - .035, y + .11)]
    add(m, rev(p + [(.70, 2.12)], 20, 120), "knit", "FFFFFF", lambda v: .86 + .14 * step(.70, .84, np.hypot(v[:, 0], v[:, 2])))
    add(m, tube(curve([(.55, 1.72, .60), (.80, 1.60, .42), (.98, 1.1, .30), (.90, .55, .55), (1.12, .03, .75), (1.5, .03, .72), (1.72, .03, 1.0)], 16), [.035, .035], 5), "knit", "FFFFFF")
    add(m, tube([(-.62, 2.62, .30), (-.30, .95, .78)], [.034, .012], 5), "tin", "C6CDD8"); add(m, egg((-.63, 2.66, .30), (.10, .10, .10), 9, 6), "ceramic", "C9564A")
@piece("scene_lobby_pot", 830)
def pot_(m):
    add(m, rev([(0, 0), (.44, 0), (.48, .04), (.50, .80), (.545, .82), (.545, .89), (.50, .91), (.45, .885), (.43, .80), (0, .80)], 24, 45), "tin", "D8CFC2", grade(0, .5, .78))
    add(m, rev([(.497, .20), (.512, .22), (.518, .60), (.503, .62)], 24, 60), "clay", "FFFFFF"); add(m, rev([(.44, .835), (.43, .845), (0, .85)], 18, 100), "clay", "F4F4F4")
    for q, l, w in ((.35, .34, .075), (.75, .18, .055), (-.9, .26, .07), (-.62, .13, .05)):
        d = np.array([np.sin(q), 0, np.cos(q)]); add(m, tube([d * .46 + (0, .90, 0), d * .555 + (0, .885, 0), d * .55 + (0, .84 - l * .6, 0), d * .535 + (0, .84 - l, 0)], [w * .8, w, w * .8, w * 1.1], 6), "clay", "FFFFFF")
    add(m, tube([(.10, .70, -.05), (-.38, 1.62, -.30)], [.05, .035], 6), "wood", OAK); add(m, tube([(-.36, 1.58, -.29), (-.41, 1.68, -.315)], [.055, .05], 6), "clay", "FFFFFF")
@piece("scene_lobby_block", 330)
def block(m):
    """Its middle is the origin. The letter comes from the game."""
    add(m, brick((1.1, 1.1, 1.1), cut=.075), "wood", "EBCB98", grade(-.6, .3, .80)); q = .455; w = .075
    for R in ((0, 0, 0), (0, 90, 0), (0, -90, 0), (-90, 0, 0)):
        for t in (0, 90, 180, 270): add(m, placed(placed(quads([((-q, -q, 0), (q, -q, 0), (q - w, -q + w, 0), (-q + w, -q + w, 0), (0, 0, 1))]), (0, 0, .556), (0, 0, 0)), turn=(0, 0, t)) if R == (0, 0, 0) else placed(placed(placed(quads([((-q, -q, 0), (q, -q, 0), (q - w, -q + w, 0), (-q + w, -q + w, 0), (0, 0, 1))]), (0, 0, .556)), turn=(0, 0, t)), turn=R), "clay", "FFFFFF")
    for R in ((0, 90, 0), (0, -90, 0), (-90, 0, 0)): add(m, placed(placed(plate(outline("star", .24, 5, .5), .008), (0, 0, .555)), turn=R), "clay", "FFFFFF")
@piece("scene_lobby_button", 420)
def coat_button(m):
    add(m, rev([(0, -.07), (.40, -.07), (.43, -.03), (.43, .05), (.385, .085), (.33, .070), (.29, .035), (0, .035)], 24, 45), "plastic", "FFFFFF", lambda v: np.where(np.hypot(v[:, 0], v[:, 2]) < .31, .84, 1.0))
    for a in range(4): q = a * TAU / 4 + .6; add(m, dome((np.sin(q) * .115, .036, np.cos(q) * .115), (.045, .045, .008), (0, 1, 0), 8, 1), "plastic", "8A7A80")
    for a in (0, 1): q = a * TAU / 4 + .6; d = np.array([np.sin(q), 0, np.cos(q)]); add(m, tube([d * -.115 + (0, .035, 0), (0, .075, 0), d * .115 + (0, .035, 0)], [.022, .026, .022], 5), "felt", CREAM)
@piece("scene_lobby_tin", 1100)
def pencil_tin(m):
    add(m, rev([(0, 0), (.84, 0), (.88, .05), (.88, .16), (.84, .20), (.84, 1.72), (.89, 1.76), (.89, 1.88), (.83, 1.90), (.78, 1.84), (.76, 1.2), (0, 1.2)], 28, 40), "tin", "6A93AF", grade(0, 1.2, .74))
    w = 28; a = np.arange(w) * TAU / w; lo, hi = .62 + .09 * np.cos(a * 7), 1.32 + .09 * np.cos(a * 7); P = lambda r, y: np.c_[np.sin(a) * r, y, np.cos(a) * r]; add(m, skin([P(.842, lo - .01), P(.856, lo), P(.856, hi), P(.842, hi + .01)]), "paper", CREAM)
    add(m, placed(plate(outline("star", .27, 5, .5), .010), (.18, .97, .845), (0, 12, 0)), "paper", "CF6A50")
    for i, c in enumerate(("DDA83E", "C9564A", "7FA860", "C97B9B", "8D7BB4")):
        q = TAU * i / 5; h = 2.2 + .35 * ((i * 3) % 5) / 4; pencil(m, h, .16, c, 6, True, (np.sin(q) * .42, .85, np.cos(q) * .42), (np.degrees(np.cos(q) * .20), 0, np.degrees(-np.sin(q) * .20)))
@piece("scene_lobby_lamp", 2100)
def lamp(m):
    """Two rulers, a bobbin for a foot and a thimble for a shade. The bulb is a piece of its own, at (1.30, 4.52, .35), leaning 24 degrees."""
    add(m, rev([(0, 0), (.92, 0), (.98, .06), (.98, .20), (.90, .27), (.40, .32), (.30, .42), (.30, .62), (.20, .68), (0, .68)], 26, 45), "wood", WALNUT, grade(0, .4, .75)); add(m, seam(.285, .78, 14, .14, .022), "felt", CREAM)
    A, B, C = np.array([0, .60, 0]), np.array([-1.15, 2.85, 0]), np.array([1.05, 4.95, .16])
    for a, b, z, c in ((A, B, .10, "DDB05A"), (B, C, -.06, "DDB05A")):
        d = b - a; L = np.linalg.norm(d); turn = np.degrees(np.arctan2(d[1], d[0])); go = lambda me: placed(me, (a + b) / 2 + (0, 0, z), (0, 0, turn)); add(m, go(popsicle(L + .3, .27, .045, 6)), "wood", c)
        add(m, go(merged([brick((.028, .13 if k % 4 == 0 else .08, .012), (-L / 2 + .25 + k * .15, .07 if k % 4 else .05, .050), 0) for k in range(int((L - .4) / .15))])), "wood", WALNUT)
    for p in (A, B, C): add(m, placed(rev([(0, -.20), (.13, -.20), (.17, -.14), (.17, .16), (.12, .22), (0, .22)], 12), p + (0, 0, .02), (90, 0, 0)), "brass", BRASS)
    T = lambda me: placed(me, (1.30, 4.52, .35), (-14, 0, 24)); add(m, T(rev([(.70, -.52), (.755, -.50), (.755, -.40), (.68, -.38), (.55, .34), (.44, .52), (.20, .60), (0, .61)], 24, 40)), "tin", "C9B79A", grade(4.0, 5.0, .85)); add(m, T(rev([(0, .50), (.42, .45), (.52, .32), (.68, -.51)], 18, 100)), "ceramic", "F9E3B0")
    dots = [dome((np.sin(q) * r, y, np.cos(q) * r), (.034, .034, .012), (np.sin(q), .15, np.cos(q)), 6, 1) for y, r in ((.14, .588), (-.12, .632)) for q in np.arange(11) * TAU / 11 + y]; add(m, T(merged(dots)), "tin", "8F7E66")
@piece("scene_lobby_bulb", 160)
def bulb(m): add(m, egg((0, -.24, 0), (.27, .31, .27), 12, 7), "ceramic", "FFE2A0")

# --- The cat ---------------------------------------------------------------------------------------------------------------
FUR, MILK, TAN = "E0924F", "F8E6C8", "C46F35"
def striped_fur(v):
    a = np.sin(v[:, 1] * 21 + 1.2) * step(.12, .30, np.abs(v[:, 0])) * step(.10, -.15, v[:, 2] - .15); return rgb(FUR) * (1 - step(.35, .75, a))[:, None] + rgb(TAN) * step(.35, .75, a)[:, None]
CAT = join(ball((0, .26, 0), (.44, .32, .40)), ball((0, .60, .02), (.30, .34, .28)), k=.14)
@piece("prop_lobby_cat_body", 1750)
def cat_body(m):
    m.add(sculpt(both(CAT, lambda p: -p[:, 1]), (-.5, -.02, -.45), (.5, 1, .5), .035, 760), "plush", FUR, "", striped_fur)
    m.add(sculpt(both(grow(CAT, .018), ball((0, .42, .36), (.21, .36, .26))), (-.3, 0, 0), (.3, .85, .5), .03, 260), "felt", MILK)
    for s in (-1, 1): m.add(egg((s * .19, .075, .38), (.125, .085, .165), 11, 6), "felt", MILK)
    P = both(grow(CAT, .022), move(box((0, 0, 0), (.13, .13, .3), .02), (.30, .42, .14), (0, 63, 6))); m.add(sculpt(P, (.0, .2, -.2), (.6, .7, .5), .03, 140), "felt", "6FA6BC")
    c, R = np.array([.30, .42, .14]), euler((0, 63, 6)); T = []
    for u, w in [(s * .13, t) for s in (-1, 1) for t in (-.06, .06)] + [(t, s * .13) for s in (-1, 1) for t in (-.06, .06)]:
        d = unit((u, 0, 0) if abs(u) > .12 else (0, w, 0)); p, n = onto(CAT, [c + (np.array([u, w, .2]) + d * k) @ R.T for k in (-.035, .035)], .026); T.append(tube(p, [.011, .011], 4))
    m.add(merged(T), "felt", MILK)
    a = np.arange(16) * TAU / 16; m.add(sweep(np.c_[np.sin(a) * .235, .835 + 0 * a, .03 + np.cos(a) * .225], np.c_[np.sin(a), 0 * a, np.cos(a)], wire(.040, 6), True), "felt", "3E8E86"); m.add(egg((0, .77, .275), (.065, .065, .055), 10, 6), "brass", BRASS)
FACE = join(ball((0, 0, 0), (.415, .335, .335)), twin(ball((.17, -.08, .10), (.19, .17, .20))), k=.08)
@piece("prop_lobby_cat_head", 1500)
def cat_head(m):
    top = lambda v: rgb(FUR) * (1 - step(.3, .7, np.sin(np.abs(v[:, 0]) * 38 + 1.57) * step(.12, .20, v[:, 1])))[:, None] + rgb(TAN) * step(.3, .7, np.sin(np.abs(v[:, 0]) * 38 + 1.57) * step(.12, .20, v[:, 1]))[:, None]
    m.add(sculpt(FACE, (-.45, -.36, -.36), (.45, .36, .36), .032, 700), "plush", FUR, "", top)
    m.add(sculpt(both(grow(FACE, .020), ball((0, -.13, .30), (.20, .125, .20))), (-.3, -.3, 0), (.3, .1, .5), .025, 170), "felt", MILK)
    for s, c in ((-1, FUR), (1, "D98A9B")):
        e = lock([(s * .20, .20, -.01), (s * .27, .36, -.01), (s * .335, .50, .0)], [.125, .085, .022], k=.02); m.add(sculpt(e, (min(0, s * .6), .05, -.2), (max(0, s * .6), .6, .2), .032, 150), "felt", c)
        m.add(tube([(s * .235, .27, .095), (s * .295, .41, .055)], [.050, .014], 6), "felt", MILK if s > 0 else "D98A9B")
    m.add(dome((0, -.055, .352), (.042, .030, .026), (0, .1, 1), 9, 2), "felt", "B5525E")
    for s in (-1, 1):
        m.add(tube(curve([(0, -.085, .362), (s * .035, -.135, .352), (s * .085, -.118, .336)], 5), [.010, .009], 4), "felt", INK)
        for i in (0, 1): m.add(tube([(s * .20, -.115 + i * .055, .30), (s * .44, -.15 + i * .11, .26)], [.011, .006], 4), "felt", INK)
@piece("prop_lobby_cat_eye", 90)
def cat_eye(m): m.add(dome((0, 0, -.004), (.043, .056, .026), (0, 0, 1), 12, 2), "plastic", INK); m.add(dome((-.013, .020, .018), (.014, .016, .008), (0, 0, 1), 6, 1), "plastic", "FFFFFF")
@piece("prop_lobby_cat_tail", 260)
def cat_tail(m):
    p = curve([(0, 0, 0), (.22, .03, .02), (.40, .22, .02), (.40, .46, .0), (.26, .62, .0)], 13); r = np.interp(np.linspace(0, 1, 13), [0, .6, .9, 1], [.085, .10, .085, .04]); k = np.arange(13)
    m.add(tube(p, r, 9, crease=100), "plush", FUR, "", lambda v: np.array([rgb(MILK) if q > 9.4 else rgb(TAN) if int(q) % 4 == 2 else rgb(FUR) for q in np.argmin(((v[:, None] - p[None]) ** 2).sum(-1), 1)]))
@piece("prop_lobby_cat_paw", 220)
def cat_paw(m): m.add(tube([(0, .02, 0), (0, -.16, .015), (0, -.30, .03)], [.075, .095, .085], 9, crease=100), "plush", FUR); m.add(egg((0, -.325, .045), (.105, .085, .125), 10, 6), "felt", MILK)
@piece("prop_lobby_cat_mug", 300)
def mug(m): add(m, rev([(0, 0), (.13, 0), (.155, .03), (.165, .33), (.15, .35), (.135, .33), (.125, .26), (0, .26)], 16, 45), "ceramic", "3E9A92"); a = np.linspace(-1.5, 1.5, 7); add(m, tube(np.c_[.155 + np.cos(a) * .105, .175 + np.sin(a) * .095, 0 * a], [.026, .026], 6), "ceramic", "3E9A92")
@piece("prop_lobby_cat_cube", 120)
def cube(m): add(m, brick((.32, .32, .32), (0, .16, 0), .035), "wood", "D9859B"); add(m, placed(plate(outline("star", .10, 5, .5), .006), (0, .16, .162)), "wood", CREAM)
@piece("prop_lobby_cat_thimble", 220)
def thimble(m): add(m, rev([(0, 0), (.165, 0), (.18, .02), (.18, .06), (.155, .075), (.125, .28), (.09, .35), (0, .37)], 16, 40), "tin", "C6CDD8")

# --- The duck ----------------------------------------------------------------------------------------------------------------
@piece("prop_lobby_duck", 2100)
def duck(m):
    Y = "F0BE3A"; B = join(ball((0, .33, 0), (.45, .33, .55)), pill((0, .44, -.42), (0, .66, -.70), .15, .06), k=.10); H = ball((0, .90, .20), (.345, .335, .33)); D = join(both(B, lambda p: -p[:, 1]), H, k=.09)
    m.add(sculpt(D, (-.5, -.02, -.8), (.5, 1.3, .6), .042, 950), "plastic", Y, "", low_(Y, 0, .6))
    for s in (-1, 1): m.add(sculpt(join(ball((s * .43, .38, -.05), (.085, .17, .28)), pill((s * .45, .40, -.22), (s * .49, .52, -.40), .085, .04), k=.05), (s * .47 - .2, .1, -.55), (s * .47 + .2, .7, .3), .04, 170), "plastic", "F7D05E"); m.add(dome((s * .135, .965, .483), (.046, .058, .028), (s * .38, .18, 1), 12, 2), "plastic", INK); m.add(dome((s * .135 - .012, .985, .508), (.015, .017, .008), (s * .38, .18, 1), 6, 1), "plastic", "FFFFFF")
    m.add(sculpt(join(ball((0, .850, .57), (.155, .045, .155)), ball((0, .795, .545), (.125, .035, .12)), k=.012), (-.2, .7, .35), (.2, .95, .78), .028, 240), "plastic", "E57B32")
    for x, y, l in ((-.03, 1.22, .10), (.03, 1.23, .14)): m.add(tube(curve([(x, y - .04, .16), (x * 1.2, y + l * .6, .13), (x * 2.5, y + l, .19)], 5), [.032, .034, .010], 6), "plastic", Y)
    for s in (-1, 1): m.add(tube([(s * .03, .575, .545), (s * .12, .59, .55), (s * .215, .60, .52)], [.032, .062, .080], 8), "felt", "BF4740")
    m.add(egg((0, .575, .565), (.052, .052, .045), 9, 5), "felt", "8F2F35")
def low_(color, a, b, dark=.74): return lambda v: np.outer(dark + (1 - dark) * step(a, b, v[:, 1]), rgb(color))

# --- The mirror's corner -------------------------------------------------------------------------------------------------------
@piece("prop_lobby_mirror", 4200)
def mirror(m):
    """Around the middle of the glass, which is an oval of 1.98 x 3.44 at z = .03."""
    a = np.arange(56) * TAU / 56; path = np.c_[np.sin(a) * 1.035, np.cos(a) * 1.785, 0 * a]; out = np.c_[np.sin(a) * 1.785, np.cos(a) * 1.035, 0 * a]; out /= _len(out)[:, None]
    add(m, sweep(path, (0, 0, 1), np.array([(-.10, -.08), (.12, -.08), (.145, -.01), (.10, .055), (.045, .04), (.01, .10), (-.055, .10), (-.10, .045)]), True, 45), "wood", "D9A03A", grade(-1.9, 1.4, .80))
    beads = [dome(p + o * .078 + (0, 0, .048), (.030, .030, .026), (0, 0, 1), 6, 1) for p, o in zip(path[::2], out[::2])]; add(m, merged(beads), "brass", "F4CE72")
    b = np.c_[np.sin(a) * .99, np.cos(a) * 1.73, 0 * a - .05]; add(m, fan(b[::-1], (0, 0, -.12)), "wood", WALNUT)
    heart = np.array([(0, -.30), (-.17, -.14), (-.30, .03), (-.28, .19), (-.15, .25), (0, .14), (.15, .25), (.28, .19), (.30, .03), (.17, -.14)])[::-1]; add(m, placed(plate(heart * .82, .085, .05), (0, 2.03, .03)), "felt", "C9483F")
    h = np.array([(0, -.21), (-.12, -.09), (-.20, .03), (-.18, .13), (-.10, .165), (0, .09), (.10, .165), (.18, .13), (.20, .03), (.12, -.09)]); add(m, placed(merged([tube([np.r_[(h[k] * .72 + h[(k + 1) % 10] * .28) * .95, 0], np.r_[(h[k] * .28 + h[(k + 1) % 10] * .72) * .95, 0]], [.013, .013], 4) for k in range(10)]), (0, 2.03, .120)), "felt", CREAM)
    for s in (-1, 1):
        t = np.linspace(0, 1, 13); q = t * 4.6; r = .20 * (1 - t * .72); c = np.array([s * .47, 1.80, .0]); add(m, tube(np.c_[c[0] + s * np.cos(q + 2.4) * r * -1, c[1] + np.sin(q + 2.4) * r, 0 * q + .02], [.060, .050, .040], 7), "wood", "D9A03A")
        add(m, egg((s * 1.17, -.05, .0), (.10, .13, .11), 10, 6), "wood", "C9483F"); add(m, tube([(s * 1.20, -.05, -.05), (s * 1.24, -1.0, -.10), (s * 1.28, -2.02, -.06)], [.075, .090, .105], 9), "wood", OAK); add(m, egg((s * 1.28, -1.98, .02), (.17, .10, .30), 10, 5), "wood", WALNUT)
    add(m, stick((-1.24, -1.86, -.08), (1.24, -1.86, -.08), .065, 8), "wood", OAK)
@piece("prop_lobby_pad", 1350)
def pad(m):
    """A reel's end to turn round on; its top is y 0."""
    add(m, rev([(0, -.27), (.98, -.27), (1.03, -.23), (1.03, -.06), (.98, -.012), (.88, -.012), (.86, -.002), (0, .0)], 44, 45), "wood", PALE, lambda v: np.where(v[:, 1] < -.1, .82, 1.0)); add(m, seam(.002, .74, 20, .13, .014), "wood", OAK)
    a = np.arange(40) * TAU / 40; add(m, sweep(np.c_[np.sin(a) * 1.035, 0 * a - .145, np.cos(a) * 1.035], np.c_[np.sin(a), 0 * a, np.cos(a)], np.array([(.055, 0), (.045, .02), (-.045, .02), (-.055, 0)]), True), "felt", "C9483F")
@piece("scene_lobby_corner", 3600)
def corner(m):
    """Floor, a rag rug of coiled cord, and the pile of books Tic sits on. Its origin is ShopStall.MIRROR."""
    for i in range(12): z = -2.4 + i * .78; c = np.array([.94, 1.0, .90, .97])[i % 4]; add(m, quads([((-10, 0, z + .02), (14, 0, z + .02), (14, 0, z + .76), (-10, 0, z + .76), (0, 1, 0)), ((-10, 0, z + .76), (14, 0, z + .76), (14, -.05, z + .78), (-10, -.05, z + .78), (0, 1, 1))], 20), "wood", "9C6540", lambda v, c=c: np.full(len(v), c))
    cols = ("A54A6B", "A54A6B", "D9A48C", "A54A6B", "8C3F60", "8C3F60", "D9A48C", "A54A6B", "A54A6B")
    for k, c in enumerate(cols):
        r = 2.08 - k * .175; n = 40; a = np.arange(n) * TAU / n; add(m, sweep(np.c_[np.sin(a) * r, np.full(n, .03), np.cos(a) * r] + (-.55, 0, .2), (0, 1, 0), np.array([(.09, -.02), (.055, .035), (-.055, .035), (-.09, -.02)]), True, 100), "knit", c)
    for i, (c, t) in enumerate((("6B5291", 6), ("B8483F", -9), ("3B7F6E", 5), ("C9943A", -3))): book(m, (1.62 - .09 * i, .25, 1.12), (-2.75, i * .25, .1), t, c, bands=2, lines=1)
@piece("scene_lobby_corner_wall", 1300)
def corner_wall(m):
    for i in range(24):
        x = -9.5 + i * 1.02; c = (.96, 1.02, .93, 1.0, .97)[i % 5]; q = [((x, -.2, 0), (x + .96, -.2, 0), (x + .96, 11, 0), (x, 11, 0), (0, 0, 1)), ((x + .96, -.2, 0), (x + 1.02, -.2, -.07), (x + 1.02, 11, -.07), (x + .96, 11, 0), (1, 0, 1)), ((x, -.2, 0), (x, 11, 0), (x - .001, 11, -.07), (x - .001, -.2, -.07), (-1, 0, 1))]
        add(m, placed(quads(q, 20), (0, 0, -2.2)), "wood", "44727A", lambda v, c=c: c * (.80 + .20 * step(-.2, 2.4, v[:, 1])))
    add(m, brick((25, .42, .16), (2.5, .2, -2.12), .04), "wood", "B98B5C"); add(m, brick((25, .10, .20), (2.5, .44, -2.12), .03), "wood", "D0A372")
@piece("prop_lobby_cushion", 340)
def cushion(m):
    a, b = np.linspace(0, TAU, 21)[:-1], np.linspace(-np.pi / 2, np.pi / 2, 7); R = lambda q: 1 + .07 * np.cos(q * 4 + np.pi)
    add(m, skin([np.array([(0, -.095, 0.)])] + [np.c_[np.sin(a) * .60 * np.cos(w) ** .7 * R(a), np.full(20, np.sin(w) * .10), np.cos(a) * .40 * np.cos(w) ** .7 * R(a)] for w in b[1:-1]] + [np.array([(0, .075, 0.)])], 100), "felt", "FFFFFF")
    for q in np.pi / 4 + np.arange(4) * np.pi / 2: add(m, egg((np.sin(q) * .60, 0, np.cos(q) * .40), (.045, .045, .045), 6, 4), "wood", BRASS)

@piece("show_lobby_cat", 6000)
def show_cat(m):
    def put(name, by=(0, 0, 0)):
        q = Piece(name, 9999); PIECES[name][0](q)
        for p in q.parts: v, n, i = placed((p["v"], p["n"], p["i"]), by); m.parts.append(dict(p, v=v, n=n, i=i))
    put("prop_lobby_cat_body"); put("prop_lobby_cat_head", (0, .98, .08)); put("prop_lobby_cat_tail", (.34, .1, -.16)); put("prop_lobby_cat_paw", (-.24, .42, .26)); put("prop_lobby_cat_mug", (-.72, 0, .2))
    for s in (-1, 1): put("prop_lobby_cat_eye", (s * .145, 1.02, .418))
