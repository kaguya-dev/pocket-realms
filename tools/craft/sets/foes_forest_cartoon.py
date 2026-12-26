"""Rough cartoon versions, two of each forest skeleton, for the user to choose from. Only shown, never packed (show_*)."""
from foes_forest_kit import *
from shapes import _len
NIGHT, CREAM = "2A1836", "FFF1D2"
def hang(y0=1.10, y1=1.32):
    """Body and head in one: below on the trunk, above on the head."""
    def w(v):
        h = step(y0, y1, v[:, 1]); W = {b: x * (1 - h) for b, x in trunk(v).items()}; W["head"] = h; return W
    return w
def oval(x, y, rx, ry, top=None, tilt=0.0, bottom=None):
    """An eye's outline as a flat shape; top: height where a lid cuts it off, tilt: how the lid leans."""
    def f(p):
        q = p[:, :2] - [x, y]; d = (np.hypot(q[:, 0] / rx, q[:, 1] / ry) - 1) * min(rx, ry)
        if top is not None: d = np.maximum(d, q[:, 1] - top - tilt * q[:, 0])
        if bottom is not None: d = np.maximum(d, bottom - q[:, 1])
        return d
    return f
def poly2(pts): pts = np.array(pts, float); return lambda p: polygon(pts, p[:, :2])
def decal(m, head, flat, lift, color, bone_="head", mat="felt", n=150, h=.026, tint=None):
    """A patch that lies exactly on the surface: nothing can float or sit askew."""
    f = lambda p: np.maximum(np.maximum(head(p) - lift, flat(p)), .06 - p[:, 2]); f2 = lambda p: np.maximum(f(p), -(head(p) + .05))
    m.add(cut(f2, n, h, (-1, .5, 0), (1, 2.6, 1.2)), mat, color, bone_, tint)
def eyes(m, head, spec, iris, white=None, bone_="head", hole=NIGHT, rim=.035):
    """spec per eye: x, y, rx, ry, lid height or None, lid tilt, iris size, iris x, iris y."""
    for x, y, rx, ry, top, tilt, r, ix, iy in spec:
        decal(m, head, oval(x, y, rx + rim, ry + rim, None if top is None else top + rim, tilt), .012, hole, bone_, "felt", 170)
        if white: decal(m, head, oval(x, y, rx, ry, top, tilt), .026, white, bone_, "glow" if white[0] == "*" else "clay", 170)
        lid = None if top is None else top - iy - tilt * 0
        decal(m, head, oval(x + ix, y + iy, r, r * 1.15, lid, tilt), .040, iris, bone_, "glow", 110)
        if white: decal(m, head, oval(x + ix, y + iy, r * .5, r * .62, lid, tilt), .054, NIGHT, bone_, "felt", 70, .02)
def beads(m, head, y, x, rx, ry, lid, tilt, bone_="head"):
    """Small dark sewn eyes like the dolls', with a sly lid, a glint and a thick brow."""
    for s in (-1, 1):
        decal(m, head, oval(x * s, y, rx, ry, lid, tilt * s), .016, NIGHT, bone_, n=130, h=.022)
        decal(m, head, oval(x * s - .022, y + .012, .024, .028), .028, "FFFFFF", bone_, "clay", 50, .013)
        q, nn = lay(head, (x * s, y + lid + .075, 1.5)); m.add(facing(pad(.21, .050, .05, .018), q + nn * .012, nn, np.degrees(np.arctan(tilt)) * s), "felt", NIGHT, bone_)
def stubs(m, sleeve, glove, shoe, fat=1.0, hand_=.165, foot_=1.0, legs=None, cuff=None):
    for s, t in ((1, "l"), (-1, "r")):
        f = fat; m.add(along([(0, 0), (.095 * f, .02), (.10 * f, .4), (.105 * f, .8), (.10 * f, 1), (0, 1)], (.17 * s, 1.09, 0), (.72 * s, 1.105, 0), 10), "felt", sleeve, arm(s))
        m.add(placed(hoop(.115 * f, .045 * f, 12, 5), (.71 * s, 1.105, 0), (0, 0, 90)), "felt", cuff or glove, f"hand.{t}")
        h = hand_; g = join(ball((.85 * s, 1.09, 0), (h, h * .88, h)), pill((.80 * s, 1.11, h * .7), (.88 * s, 1.12, h * 1.25), h * .42, h * .40), *[ball((.95 * s, 1.07, z * h), h * .46) for z in (-.55, 0, .55)], k=.035); m.add(cut(g, 240, .042), "felt", glove, f"hand.{t}")
        m.add(along([(0, 0), (.115 * f, .02), (.10 * f, 1), (0, 1)], (.15 * s, .55, 0), (.171 * s, .15, 0), 9), "felt", legs or sleeve, leg(s))
        q = foot_; shoe_ = both(join(ball((.185 * s, .10, .0), (.13 * q, .115, .14 * q)), ball((.20 * s, .11, .15), (.165 * q, .125, .19 * q)), k=.06), lambda p: .008 - p[:, 1], k=.03); m.add(cut(shoe_, 200, .045), "felt", shoe, f"foot.{t}")
def bigfork(m, s=1.0):
    tines = [lock([(x * .8, .72, 0), (x, .92, .02), (x * .96, 1.30, -.04)], [.050, .050, .030], steps=5) for x in (-.21, 0, .21)]
    f = join(pill((0, -.42, 0), (0, .55, 0), .062, .045), ball((0, -.45, 0), (.10, .12, .05)), ball((0, .68, 0), (.27, .13, .05)), *tines, k=.04); m.add(held(cut(f, 560, .032, (-.5, -.7, -.2), (.5, 1.5, .2)), turn=(0, 90, 0)), "tin", "F0F5FA", "handslot.r")
def cap(m, at, r, turn, color="FF4F93"):
    P = lambda q: placed(q, at, turn, r / .4); m.add(P(fluted([(0, 0), (.385, 0), (.43, .03), (.375, .19), (.32, .24), (0, .245)], 28, lambda a, y, q: .030 * np.cos(a * 14) * step(.2, .03, y) * step(.2, .34, q))), "felt", color, "head"); m.add(P(placed(slab(outline("star", .25, inner=.5), .015, .004), (0, .255, 0), (-90, 0, 0))), "felt", "FFFFFF", "head")
def shears(m, t, side, color="F0432E"):
    put = lambda x: held(x, t, (0, 90, 0)); blade = [(.02, .16), (.15, .30), (.175, .62), (.12, 1.15), (0, 1.62), (-.045, 1.1), (-.05, .16)]
    m.add(put(slab([(x * side, y) for x, y in blade][::side], .03, .018)), "tin", "F0F5FA", f"handslot.{t}"); m.add(put(disc((0, .18, 0), (0, 0, 1), .11, .055, 12)), "brass", BRASS, f"handslot.{t}")
    m.add(put(along([(0, 0), (.065, 0), (.065, 1), (0, 1)], (0, -.12, 0), (0, .16, 0), 8)), "clay", color, f"handslot.{t}"); m.add(put(hoop(.165, .062, 14, 6, (0, -.30, 0), (90, 0, 0), 1, 1.15)), "clay", color, f"handslot.{t}")
def crayon(m):
    c = lambda prof, a, b, n=12: held(along(prof, (0, a, 0), (0, b, 0), n, 45))
    m.add(c([(0, 0), (.125, 0), (.135, .03), (.135, .97), (.125, 1), (0, 1)], -.40, .92), "felt", "6FCF1C", "handslot.r"); m.add(c([(.138, 0), (.152, .02), (.152, .98), (.138, 1)], -.22, .72), "felt", "FFD93B", "handslot.r")
    for y in (-.15, .65): m.add(c([(.153, 0), (.160, .1), (.160, .9), (.153, 1)], y - .04, y + .04), "felt", "6A35D0", "handslot.r")
    m.add(c([(.128, 0), (.055, .85), (0, 1)], .91, 1.30), "glow", "7FD40A", "handslot.r")
def star(m, f, p, r, color, roll=0, d=(0, 0, -1), bone_="head"):
    q, nn = lay(f, p, d); m.add(facing(slab(outline("star", r, inner=.5), .02, .006), q, nn, roll), "felt", color, bone_)

# --- 1. Minion ----------------------------------------------------------------------------------------------------------
BONE_, PINK = "FFF0CC", "FF4F93"
@piece("show_fc_minion_a", 6500)
def minion_a(m):        # all head, two silly eye holes, rabbit teeth
    head = join(ball((0, 1.72, -.02), (.60, .58, .54)), ball((0, 1.42, .06), (.50, .32, .46)), k=.12); m.add(cut(head, 700, .06), "felt", BONE_, "head", fade("FFF6DE", "F3D9A4", 1.1, 1.7))
    eyes(m, head, [(-.200, 1.66, .135, .175, None, 0, .075, .02, -.02), (.200, 1.67, .105, .140, None, 0, .060, -.015, -.02)], "FF8A00")
    decal(m, head, poly2([(0, 1.47), (-.05, 1.40), (-.01, 1.41), (.02, 1.385), (.05, 1.41)]), .014, NIGHT, n=60)
    decal(m, head, poly2([(-.30, 1.33), (-.15, 1.285), (0, 1.27), (.16, 1.285), (.33, 1.36), (.18, 1.24), (0, 1.21), (-.17, 1.235)]), .014, NIGHT, n=150)
    for x, h, r in ((-.085, .22, -3), (.085, .19, 5)): m.add(pad(.155, h, .07, .025, (x, 1.265 - h / 2 + .03, .535), (8, 0, r)), "clay", "FFFFFF", "head")
    cap(m, (.12, 2.22, -.04), .22, (-6, 0, -16))
    body = ball((0, .76, 0), (.25, .32, .22)); m.add(cut(body, 220, .055), "felt", PINK, trunk, fade("FF6DA6", "E03A7C", .5, 1.0)); m.add(placed(slab(outline("heart", .10, steps=14), .02, .006), (0, .82, .225), (-8, 0, 0)), "felt", CREAM, "chest")
    stubs(m, BONE_, BONE_, BONE_, .95, .17, 1.05, cuff=PINK); bigfork(m); key(m, PINK, .80, -.34)
@piece("show_fc_minion_b", 6500)
def minion_b(m):        # a boiled egg in its cup
    head = join(ball((0, 1.55, 0), (.50, .50, .48)), ball((0, 1.82, 0), (.38, .46, .37)), k=.12)
    zig = lambda p: p[:, 1] - 2.02 - .055 * np.abs(((np.arctan2(p[:, 0], p[:, 2]) * 9 / np.pi) % 2) - 1); shell_ = both(head, zig); m.add(cut(shell_, 760, .05), "felt", "FFF3DA", "head", fade("FFF8E8", "F1D7A6", 1.1, 1.7))
    m.add(cut(both(grow(head, -.035), lambda p: p[:, 1] - 2.10), 260, .06), "felt", "FFB21E", "head")
    cap(m, (.04, 2.035, -.02), .30, (-8, 0, -10))
    eyes(m, head, [(-.185, 1.60, .130, .150, .085, -.35, .070, .015, -.03), (.185, 1.60, .100, .120, .070, .35, .058, -.01, -.02)], "FF8A00")
    decal(m, head, poly2([(-.26, 1.31), (0, 1.25), (.27, 1.34), (.24, 1.24), (.02, 1.13), (-.20, 1.20)]), .014, NIGHT, n=150)
    m.add(pad(.17, .15, .07, .025, (-.06, 1.225, .485), (18, 0, -4)), "clay", "FFFFFF", "head"); m.add(pad(.10, .10, .06, .02, (.12, 1.245, .47), (18, 0, 6)), "clay", "FFFFFF", "head")
    cup = [(0, .44), (.20, .44), (.22, .48), (.17, .56), (.19, .66), (.32, .80), (.375, .95), (.385, 1.06), (.36, 1.09), (.30, 1.05), (0, 1.02)]; m.add(lathe(cup, 20, 60), "felt", PINK, trunk, fade("FF6DA6", "D93577", .5, 1.0)); m.add(hoop(.375, .035, 20, 5, (0, 1.065, 0)), "felt", "FFFFFF", "chest")
    for a in np.radians((-40, 0, 40)): m.add(knob((np.sin(a) * .345, .87, np.cos(a) * .345), (.05, .05, .02), 8, 4, (0, np.degrees(a), 0)), "felt", "FFFFFF", "chest")
    stubs(m, "FFF3DA", "FFF3DA", PINK, .9, .165, 1.1, cuff="FFFFFF"); bigfork(m); key(m, PINK, .80, -.40)

# --- 2. Rogue --------------------------------------------------------------------------------------------------------------
YEL, REDD = "FFC814", "F0432E"
def zipper(m, f, pts, wide, bone_="head"):
    """A grin: dark crescent, big metal teeth from both sides, the puller hanging at one end."""
    pts = np.array(pts); c = curve(pts, 13); w = wide * np.sin(np.linspace(.25, np.pi - .25, 13)); up = c + np.c_[0 * w, w]; dn = c - np.c_[0 * w, w]; decal(m, f, poly2(np.r_[up, dn[::-1]]), .016, NIGHT, bone_, n=230)
    for k in range(1, 12):
        s = 1 if k % 2 else -1; q, nn = lay(f, (c[k, 0], c[k, 1] + s * w[k] * .55, 1.4)); m.add(facing(pad(.055, w[k] * 1.05, .05, .015), q + nn * .015, nn), "tin", "F0F5FA", bone_)
    q, nn = lay(f, (c[-1, 0], c[-1, 1], 1.4)); m.add(facing(pad(.07, .17, .035, .012, (0, -.06, .035)), q, nn, 18), "brass", BRASS, bone_)
@piece("show_fc_rogue_a", 6500)
def rogue_a(m):        # a sock with bad plans
    f = join(ball((0, 1.62, 0), (.50, .46, .46)), pill((0, 1.35, 0), (0, .62, 0), .36, .29), lock([(0, 1.85, -.03), (-.04, 2.22, -.05), (-.32, 2.44, -.06), (-.64, 2.30, -.02), (-.74, 2.06, .02)], [.42, .30, .23, .20, .19], steps=10), k=.12); W = hang(1.0, 1.35)
    toe = lambda v: (step(-.50, -.56, v[:, 0]) * step(1.7, 1.8, v[:, 1]))[:, None]
    m.add(cut(both(f, lambda p: .46 - p[:, 1]), 1200, .055), "felt", YEL, W, lambda v: fade("FFD02A", "F2A60C", .5, 1.5)(v) * (1 - toe(v)) + rgb(REDD) * toe(v))
    for y, c in ((.50, REDD), (.60, "FFFFFF"), (.70, REDD)): m.add(hoop(.315 + (y - .5) * .08, .055, 18, 6, (0, y, 0)), "felt", c, trunk)
    beads(m, f, 1.70, .185, .080, .105, .05, .30)
    zipper(m, f, [(-.36, 1.52), (-.12, 1.38), (.14, 1.37), (.38, 1.56)], .085)
    stubs(m, YEL, REDD, REDD, .85, .16, 1.05, cuff="FFFFFF"); shears(m, "r", 1); shears(m, "l", -1); key(m, YEL, .85, -.44)
@piece("show_fc_rogue_b", 6500)
def rogue_b(m):        # a coin purse that wants yours
    f = join(ball((0, 1.50, 0), (.68, .36, .42)), ball((0, 1.80, -.02), (.50, .30, .34)), k=.10); m.add(cut(f, 760, .06), "felt", YEL, "head", fade("FFD63C", "EFA00C", 1.2, 1.8))
    zipper(m, f, [(-.55, 1.62), (-.25, 1.43), (.25, 1.43), (.55, 1.62)], .11)
    a = np.radians(np.linspace(-98, 98, 15)); m.add(tube(np.c_[np.sin(a) * .52, 2.02 + .06 * np.cos(a * 2) * 0, np.cos(a) * .0], [.0001], 4), "brass", BRASS, "head") if False else None
    b = np.linspace(0, np.pi, 13); m.add(tube(np.c_[np.cos(b) * .56, 1.72 + np.sin(b) * .40, 0 * b - .02], [.058], 6, crease=80), "brass", BRASS, "head")
    for x in (-1, 1): m.add(along([(0, 0), (.045, 0), (.045, 1), (0, 1)], (.07 * x, 2.10, -.02), (-.07 * x, 2.24, -.02 + .05 * x), 7), "brass", BRASS, "head"); m.add(knob((-.10 * x, 2.30, -.02 + .05 * x), .105, 10, 6), "brass", BRASS, "head")
    beads(m, f, 1.80, .185, .078, .100, .045, .30)
    body = ball((0, .80, 0), (.29, .36, .25)); m.add(cut(body, 220, .055), "felt", REDD, trunk, fade("FF5A3E", "CF2E22", .5, 1.0))
    m.add(disc((0, .84, .25), (0, 0, 1), .12, .03, 14), "brass", "FFD23A", "chest")
    stubs(m, YEL, REDD, "8A2A1E", .9, .16, 1.05); shears(m, "r", 1); shears(m, "l", -1); key(m, YEL, .85, -.36)

# --- 3. Mage ------------------------------------------------------------------------------------------------------------------
PUR, LIM, LIT = "7A3FE0", "A8E82C", "8FE000"
@piece("show_fc_mage_a", 6500)
def mage_a(m):        # a hat, a collar, boots, and nobody in between
    dark = ball((0, 1.42, .0), (.40, .36, .38)); m.add(cut(dark, 260, .06), "felt", "1C1028", "head")
    eyes(m, dark, [(-.165, 1.47, .1, .1, .075, -.30, .085, 0, 0), (.165, 1.47, .1, .1, .075, .30, .085, 0, 0)], LIT, hole="1C1028", rim=.0)
    def brim(a, v): r = .36 + .66 * v; up = np.clip(np.cos(a), 0, 1) ** 1.5; return (np.sin(a) * r * (1 - .10 * up * v), 1.70 + v * (-.14 + .62 * up) + .06 * np.sin(a * 3 + 1) * v, np.cos(a) * r * (1 - .42 * up * v))
    V = [np.array([brim(a, v) for v in np.linspace(0, 1, 5)]) for a in np.linspace(0, 2 * np.pi, 29)[:-1]]; n = 28; pts = np.concatenate(V); T = [t for i in range(n) for j in range(4) for t in ((i * 5 + j, i * 5 + j + 1, (i + 1) % n * 5 + j), ((i + 1) % n * 5 + j, i * 5 + j + 1, (i + 1) % n * 5 + j + 1))]; T = np.array(T); N_ = np.zeros_like(pts); fn = np.cross(pts[T[:, 1]] - pts[T[:, 0]], pts[T[:, 2]] - pts[T[:, 0]]); [np.add.at(N_, T[:, k], fn) for k in range(3)]; N_ /= _len(N_)[:, None]; s = np.sign(N_[:, 1].mean()); N_ *= s; T = T if s > 0 else T[:, ::-1]
    m.add((pts + N_ * .03, N_, T), "felt", PUR, "head", lambda v: np.tile(rgb("8E55F2"), (len(v), 1))); m.add((pts - N_ * .03, -N_, T[:, ::-1]), "felt", "4A1FA0", "head"); m.add(tube(np.array([brim(a, 1) for a in np.linspace(0, 2 * np.pi, 33)]), [.052], 6, crease=80), "felt", LIM, "head")
    cone = lock([(0, 1.70, -.04), (0, 2.05, -.08), (.10, 2.45, -.22), (.40, 2.55, -.42), (.62, 2.25, -.46)], [.46, .38, .27, .19, .10], steps=10); cone = both(cone, lambda p: (1.68 - p[:, 1]) if True else 0); m.add(cut(cone, 560, .06), "felt", PUR, "head", fade("9A62F8", "6A30CC", 1.7, 2.5)); m.add(knob((.64, 2.14, -.46), .12, 10, 6), "felt", LIM, "head")
    star(m, cone, (0, 2.12, 1), .20, "FFE23F", 10); 
    robe = [(0, .40), (.34, .38), (.40, .42), (.36, .60), (.28, .85), (.25, 1.0), (.34, 1.14), (.40, 1.22), (.33, 1.20), (.2, 1.08), (0, 1.06)]; m.add(lathe(robe, 20, 60), "felt", PUR, trunk, fade("8E55F2", "5A28B4", .4, 1.1)); m.add(hoop(.395, .045, 20, 5, (0, 1.215, 0)), "felt", LIM, "chest"); m.add(hoop(.385, .045, 20, 5, (0, .42, 0)), "felt", LIM, trunk)
    stubs(m, PUR, "FFE23F", "FFB21E", .95, .16, 1.2, legs="4A1FA0", cuff=LIM); crayon(m); key(m, LIM, .85, -.38)
@piece("show_fc_mage_b", 6500)
def mage_b(m):        # the hat itself is the wizard
    f = join(lock([(0, 1.28, 0), (0, 1.62, 0), (-.03, 2.02, -.05), (-.20, 2.38, -.18), (-.52, 2.42, -.22)], [.56, .50, .34, .21, .10], steps=11), k=.02); g = both(f, lambda p: 1.14 - p[:, 1]); m.add(cut(g, 760, .06), "felt", PUR, "head", fade("9A62F8", "6A30CC", 1.2, 2.2))
    m.add(knob((-.60, 2.36, -.22), .12, 10, 6), "felt", "FFE23F", "head")
    br = fluted([(0, 1.10), (.50, 1.08), (.86, 1.02), (.92, 1.06), (.88, 1.10), (.55, 1.19), (0, 1.2)], 28, lambda a, y, r: 0 * r); v, n, i = br; v = v.copy(); r = np.hypot(v[:, 0], v[:, 2]); v[:, 1] += step(.5, .9, r) * (.07 * np.sin(np.arctan2(v[:, 0], v[:, 2]) * 3 + .6) + .03); m.add((v, n, i), "felt", PUR, "head", lambda v: np.tile(rgb("7236D4"), (len(v), 1)))
    a = np.linspace(0, 2 * np.pi, 33); m.add(tube(np.c_[np.sin(a) * .915, 1.09 + .07 * np.sin(a * 3 + .6), np.cos(a) * .915], [.050], 6, crease=80), "felt", LIM, "head")
    eyes(m, f, [(-.195, 1.60, .095, .120, .060, -.35, .070, 0, -.015), (.195, 1.60, .095, .120, .060, .35, .070, 0, -.015)], LIT)
    decal(m, f, poly2([(-.30, 1.37), (-.15, 1.29), (0, 1.33), (.15, 1.29), (.33, 1.39), (.20, 1.22), (0, 1.25), (-.18, 1.21)]), .016, NIGHT, n=170)
    for x in (-.10, .13): q, nn = lay(f, (x, 1.265, 1.4)); m.add(facing(slab([(-.045, .04), (.045, .04), (0, -.06)][::-1], .02, .006), q + nn * .02, nn), "clay", "FFFFFF", "head")
    star(m, f, (.25, 1.98, 1), .13, "FFE23F", -15); star(m, f, (-.62, 1.55, 1), .10, "FFE23F", 12, (.35, 0, -1))
    m.add(lathe([(0, .40), (.24, .40), (.28, .5), (.27, .8), (.24, 1.05), (0, 1.12)], 16, 60), "felt", "3A1A80", trunk); m.add(hoop(.275, .05, 16, 5, (0, .72, 0)), "felt", "FFE23F", trunk)
    stubs(m, "3A1A80", "FFE23F", "FFB21E", .95, .16, 1.25, cuff=LIM); crayon(m); key(m, LIM, .80, -.36)

# --- 4. Warrior -----------------------------------------------------------------------------------------------------------------
BLU, ENAMEL = "2FA0EA", "FFFBEF"
def horns(m, x, y, z, lean, s=1.25):
    for d in (1, -1):
        for e in (-1, 1):
            o = np.array([(.052, 0), (.052, .26), (.030, .34), (.062, .44), (.030, .58), (-.030, .58), (-.030, 0)]) * [e, 1]; m.add(placed(placed(slab(o if e > 0 else o[::-1], .065, .014), (e * .045, 0, 0), (0, 0, -e * 4)), (d * x, y, z), (0, 0, -d * lean), s), "wood", "FFC46B" if e > 0 else "EFA544", "head")
        m.add(placed(placed(hoop(.085, .024, 10, 4, (0, .27, 0)), (0, 0, 0)), (d * x, y, z), (0, 0, -d * lean), s), "tin", STEEL, "head")
def gear_(m):
    t = (0, 62, 0); A = lambda q, *c: m.add(held(q, turn=t), *c, "handslot.r"); A(disc((0, 1.05, 0), (0, 0, 1), .50, .035, 26, .9), "tin", "F0F5FA"); A(disc((0, 1.05, 0), (0, 0, 1), .13, .13, 12), "brass", BRASS)
    for d in (-1, 1): A(pad(.12, .62, .035, .012, (0, .80, d * .075), (d * -5, 0, 0)), "tin", "AEBBC8")
    A(along([(0, 0), (.10, .02), (.11, .12), (.075, .3), (.10, .6), (.08, .9), (.11, .95), (0, 1)], (0, -.42, 0), (0, .52, 0), 10), "felt", REDD)
    q = lambda prof, n=24: held(placed(lathe(prof, n, 45), (0, 0, .17), (90, 0, 0)), "l"); m.add(q([(0, -.03), (.58, -.03), (.64, .0), (.58, .045), (.34, .12), (0, .15)]), "felt", BLU, "handslot.l"); m.add(held(placed(hoop(.60, .05, 24, 5), (0, 0, .18), (90, 0, 0)), "l"), "felt", ENAMEL, "handslot.l"); m.add(q([(0, .13), (.09, .13), (.07, .19), (.14, .24), (.12, .31), (0, .33)], 12), "felt", "5A2E22", "handslot.l")
@piece("show_fc_warrior_a", 6500)
def warrior_a(m):        # a pot on two legs, somebody angry looks out
    dark = ball((0, 1.32, 0), (.52, .36, .50)); m.add(cut(dark, 280, .065), "felt", "1C1028", "head")
    eyes(m, dark, [(-.20, 1.36, .1, .1, .06, -.42, .105, 0, -.01), (.20, 1.36, .1, .1, .06, .42, .105, 0, -.01)], "FF3A10", hole="1C1028", rim=0)
    pot = dict(by=(0, 1.62, -.06), turn=(-15, 0, 0)); m.add(placed(lathe([(.56, -.04), (.655, .0), (.66, .50), (.60, .62), (.46, .66), (0, .67)], 24, 50), **pot), "felt", BLU, "head", fade("55BDFA", "1F7FCB", 1.6, 2.2)); m.add(placed(hoop(.665, .06, 26, 6, (0, -.01, 0)), **pot), "felt", ENAMEL, "head"); m.add(placed(lathe([(0, .03), (.6, .0)][::-1], 20, 60), **pot), "felt", "1C1028", "head")
    m.add(placed(along([(0, 0), (.075, 0), (.065, .3), (.095, .85), (.06, 1), (0, 1)], (0, .36, -.62), (0, .46, -1.22), 9), **pot), "felt", "5A2E22", "head"); horns(m, .60, 1.98, -.10, 50)
    bowl = [(0, .42), (.26, .42), (.36, .52), (.41, .74), (.40, .98), (.36, 1.08), (0, 1.1)]; m.add(lathe(bowl, 20, 60), "felt", BLU, trunk, fade("3FACF0", "1B6FB4", .4, 1.0)); m.add(hoop(.40, .055, 22, 6, (0, 1.05, 0)), "felt", ENAMEL, "chest"); m.add(hoop(.415, .035, 20, 5, (0, .72, 0)), "felt", ENAMEL, trunk)
    stubs(m, "8C93A8", REDD, "5A2E22", 1.15, .215, 1.25, cuff=ENAMEL); gear_(m); key(m, "2FD0E8", .82, -.52)
@piece("show_fc_warrior_b", 6500)
def warrior_b(m):        # a tin can that opened itself, badly
    f = both(can((0, 1.55, 0), .56, .46, .05), lambda p: p[:, 1] - 3); m.add(lathe([(0, 1.10), (.52, 1.10), (.58, 1.13), (.55, 1.17), (.56, 1.20), (.56, 1.95), (.585, 1.99), (.56, 2.03), (.50, 2.0), (.48, 1.9), (0, 1.9)], 24, 45), "tin", "D3DDE6", "head"); m.add(lathe([(.561, 1.22), (.572, 1.23), (.572, 1.91), (.561, 1.92)], 24, 45), "felt", BLU, "head"); m.add(lathe([(0, 1.905), (.49, 1.905)][::-1], 20, 60), "felt", "1C1028", "head")
    for y in (1.235, 1.905): m.add(hoop(.565, .024, 24, 4, (0, y, 0)), "felt", ENAMEL, "head")
    F = lambda p: np.hypot(p[:, 0], p[:, 2]) - .572
    eyes(m, F, [(-.200, 1.66, .105, .105, .050, -.40, .078, 0, -.015), (.200, 1.66, .105, .105, .050, .40, .078, 0, -.015)], "FF3A10")
    for s in (1, -1): q, nn = lay(F, (.20 * s, 1.795, 1.5)); m.add(facing(pad(.27, .070, .06, .022), q + nn * .02, nn, 21 * s), "felt", NIGHT, "head")
    decal(m, F, poly2([(-.36, 1.46), (0, 1.40), (.36, 1.46), (.33, 1.31), (.18, 1.27), (-.18, 1.27), (-.33, 1.31)]), .016, NIGHT, n=200)
    for k in range(6):
        x = -.27 + k * .108; s = 1 if k % 2 else -1; q, nn = lay(F, (x, 1.355 + s * -.0, 1.5)); m.add(facing(slab([(-.058, .06), (.058, .06), (0, -.075)][::-1] if s > 0 else [(-.058, -.06), (.058, -.06), (0, .075)], .022, .006), q + nn * .02, nn), "tin", "FFFFFF", "head")
    o = [(np.sin(t) * .56 * (1 + .05 * (-1) ** k), np.cos(t) * .56 * (1 + .05 * (-1) ** k)) for k, t in enumerate(np.linspace(0, -2 * np.pi, 33)[:-1])]; m.add(placed(slab(np.array(o)[::-1], .03, .01), (0, 2.46, -.68), (-22, 0, 7)), "tin", "E6EDF4", "head"); m.add(placed(placed(hoop(.36, .025, 20, 4), turn=(90, 0, 0)), (0, 2.46, -.65), (-22, 0, 7)), "tin", "C2CDD8", "head")
    horns(m, .55, 1.86, -.05, 58, 1.1)
    m.add(lathe([(0, .42), (.30, .42), (.36, .5), (.37, .72), (.33, .98), (.26, 1.08), (0, 1.1)], 18, 60), "felt", "C93A2A", trunk, fade("E84A34", "B02C20", .45, 1.0)); m.add(hoop(.365, .055, 18, 5, (0, .66, 0)), "felt", "5A2E22", trunk); m.add(disc((0, .66, .40), (0, 0, 1), .10, .035, 12), "brass", BRASS, "spine")
    stubs(m, "8C93A8", BLU, "5A2E22", 1.15, .215, 1.25, cuff=ENAMEL); gear_(m); key(m, "2FD0E8", .82, -.47)

# --- Today's four, for the comparison -----------------------------------------------------------------------------------------------
def today(name, cloth, right, left=None):
    import json, struct, io, zipfile; from PIL import Image
    base = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../game/assets/enemies/"); types = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}; num = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
    def read(path):
        if path.endswith("glb"): b = open(path, "rb").read(); L = struct.unpack("<I", b[12:16])[0]; return json.loads(b[20:20 + L]), b[28 + L:]
        return json.load(open(path)), open(path.replace(".gltf", ".bin"), "rb").read()
    def acc(j, blob, k): a = j["accessors"][k]; v = j["bufferViews"][a["bufferView"]]; o = v.get("byteOffset", 0) + a.get("byteOffset", 0); c = num[a["type"]]; return np.frombuffer(blob, types[a["componentType"]], a["count"] * c, o).reshape(-1, c)
    def make(m):
        def parts(path, slot=None):
            j, blob = read(path); P = {c: i for i, x in enumerate(j["nodes"]) for c in x.get("children", [])}
            tex = Image.open(base + ("skeleton_texture.png" if slot else f"Skeleton_{name}_skeleton_texture.png")).convert("RGB"); px = np.asarray(tex) / 255.
            for i, x in enumerate(j["nodes"]):
                if "mesh" not in x: continue
                for p in j["meshes"][x["mesh"]]["primitives"]:
                    A = p["attributes"]; v, n, t = acc(j, blob, A["POSITION"]).astype(float), acc(j, blob, A["NORMAL"]).astype(float), acc(j, blob, p["indices"]).reshape(-1, 3).astype(int); glow = j["materials"][p["material"]]["name"] == "Glow"; b = "head"
                    if slot: v, n, _ = held((v, n, t), slot); b = f"handslot.{slot}"
                    elif "JOINTS_0" in A:
                        J, w = acc(j, blob, A["JOINTS_0"]), acc(j, blob, A["WEIGHTS_0"]).astype(float); w = w / w.sum(1)[:, None]; names = [j["nodes"][q]["name"] for q in j["skins"][x["skin"]]["joints"]]; D = {}
                        for c in range(4):
                            for q in np.unique(J[:, c]): D.setdefault(names[q], np.zeros(len(v))); D[names[q]] += w[:, c] * (J[:, c] == q)
                        D = {k_: d for k_, d in D.items() if d.max() > .001}; b = lambda _, D=D: D
                    else: b = j["nodes"][P[i]]["name"]; at = {"head": HEAD_AT, "chest": CHEST_AT}[b]; v = v * x.get("scale", [1, 1, 1]) + x.get("translation", [0, 0, 0]) + at
                    uv = acc(j, blob, A["TEXCOORD_0"]) if "TEXCOORD_0" in A else np.zeros((len(v), 2)); c = px[(np.clip(uv[:, 1] % 1, 0, .999) * px.shape[0]).astype(int), (np.clip(uv[:, 0] % 1, 0, .999) * px.shape[1]).astype(int)]
                    if any(x["name"].endswith(e) for e in ("Cloak", "Hood", "Cape", "Hat", "Helmet")): c = np.tile(rgb(cloth), (len(v), 1))
                    if glow: c = np.tile(rgb("FFD02E"), (len(v), 1))
                    m.add((v, n, t), "glow" if glow else "clay", "FFFFFF", b, lambda _, c=c: c)
        parts(base + f"Skeleton_{name}.glb"); parts(base + right + ".gltf", "r"); left and parts(base + left + ".gltf", "l")
    return make
piece("show_fc_old_minion", 9999)(today("Minion", "FF8FB8", "Skeleton_Blade")); piece("show_fc_old_rogue", 9999)(today("Rogue", "FFCF3A", "Skeleton_Blade", "Skeleton_Blade")); piece("show_fc_old_mage", 9999)(today("Mage", "9A5CF0", "Skeleton_Staff")); piece("show_fc_old_warrior", 9999)(today("Warrior", "5FC6E6", "Skeleton_Axe", "Skeleton_Shield_Large_A"))
