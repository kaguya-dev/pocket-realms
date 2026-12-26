"""Tic the owl, keeper of the stall: a stuffed pear of knitted wool with a felt face, a tape measure round her neck and brass spectacles.
Each piece lies around the point it turns about, the same points as in game/scripts/shop_tic.gd; craft_lobby.gd puts them together."""
from extras_new_kit import *
from extras_new_kit import _len
WOOL, NUT, CREAM, RIM, INK, BRASS, ORANGE, TAPE, RED, PLUM = "96694A", "643F30", "F0D9AE", "C08E5E", "2C1D36", "E9AE3F", "E58A3A", "F4C64A", "CF4A40", "53355E"
unit = lambda v: np.array(v, float) / np.linalg.norm(v)
def low(color, a, b, dark=.70): return lambda v: np.outer(dark + (1.04 - dark) * step(a, b, v[:, 1]), rgb(color))
def lying(f, pts, half, lift=.012, tall=.016):
    """A ribbon that follows shape f."""
    p, n = onto(f, curve(pts, 3 * len(pts)), lift); return sweep(p, n, tape(half, tall))
def thread(f, pts, r=.012, lift=.004, more=1):
    p, n = onto(f, curve(pts, max(more * len(pts), 3)), lift); return sweep(p, n, wire(r, 4), scale=[.4] + [1] * (len(p) - 2) + [.4])

# --- Body -------------------------------------------------------------------------------------------------------
PEAR = join(ball((0, .50, .01), (.70, .50, .61)), ball((0, .98, 0), (.55, .52, .49)), k=.22)
BIB = both(grow(PEAR, .030), ball((0, .60, .60), (.47, .56, .52)), k=.03)
@piece("prop_tic_body", 4700)
def body(m):
    m.add(sculpt(PEAR, (-.8, -.02, -.7), (.8, 1.5, .7), .05, 1100), "knit", WOOL, "", low(WOOL, .0, .8))
    m.add(sculpt(BIB, (-.5, .0, .1), (.5, 1.2, .7), .035, 800), "felt", CREAM, "", low(CREAM, .1, .7, .80))
    a = np.linspace(0, 2 * np.pi, 25)[:-1]; edge = [(np.sin(q) * .415, .60 + np.cos(q) * .50, .56) for q in a]; m.add(merged([thread(BIB, [p, np.array(p) * (1.13, 1, 1) + (0, (p[1] - .6) * .13, -.03)], .012) for p in edge if p[1] < .98]), "felt", NUT)
    U = []
    for row, (y, many) in enumerate(((.80, 2), (.60, 3), (.40, 2))):                     # feathers, sewn with one thick thread
        for k in range(many): x = (k - (many - 1) / 2) * .235; U.append(thread(BIB, [(x - .062, y + .045, .6), (x - .040, y - .018, .6), (x, y - .042, .6), (x + .040, y - .018, .6), (x + .062, y + .045, .6)], .015))
    m.add(merged(U), "felt", RIM)
    # A mended flank of another cloth.
    D = both(grow(PEAR, .034), move(box((0, 0, 0), (.17, .155, .40), .04), (-.50, .40, .36), (0, -52, 9)), k=.02); m.add(sculpt(D, (-.8, .1, .0), (-.2, .7, .7), .035, 260), "felt", "6F9AA6")
    P = move(box((0, 0, 0), (.16, .145, .4), .02), (-.50, .40, .36), (0, -52, 9)); R = euler((0, -52, 9)); T = []
    for u, w in [(s * .16, t) for s in (-1, 1) for t in (-.085, .0, .085)] + [(t, s * .145) for s in (-1, 1) for t in (-.09, .0, .09)]:
        d = unit((u, 0, 0) if abs(u) > .15 else (0, w, 0)); c = np.array([u, w, .25]); T.append(thread(PEAR, [np.array([-.50, .40, .36]) + (c - d * .045) @ R.T, np.array([-.50, .40, .36]) + (c + d * .045) @ R.T], .013, .030))
    m.add(merged(T), "felt", CREAM)
    # Her tape measure, one end longer than the other.
    Y = grow(PEAR, .018); L = [(.42, 1.22, .20), (.36, 1.10, .40), (.31, .92, .55), (.30, .72, .62), (.33, .55, .62)]; Q = [(-.42, 1.22, .20), (-.35, 1.10, .40), (-.29, .96, .53), (-.25, .84, .58)]
    around_neck = [(np.sin(q) * .50, 1.235, np.cos(q) * .44) for q in np.linspace(1.10, 2 * np.pi - 1.10, 9)]
    m.add(merged([lying(Y, L, .062), lying(Y, Q, .062), lying(Y, around_neck, .062)]), "felt", TAPE, "", low(TAPE, .5, 1.1, .92))
    marks, tips = [], []
    for path in (L, Q):
        p, n = onto(Y, curve(path, 40), .036); d = np.r_[0, np.cumsum(_len(np.diff(p, axis=0)))]
        for k, s in enumerate(np.arange(.10, d[-1] - .05, .058)):
            j = int(np.searchsorted(d, s)); t = unit(p[j] - p[j - 1]); side = np.cross(n[j], t); w = .085 if k % 3 == 0 else .045
            marks.append(tube([p[j] + side * .058, p[j] + side * (.058 - w)], [.0085, .0085], 3))
        t = unit(p[-1] - p[-2]); tips.append(tube([p[-1] - t * .012 - np.cross(n[-1], t) * .066, p[-1] - t * .012 + np.cross(n[-1], t) * .066], [.026, .026], 6))
    m.add(merged(marks), "felt", INK); m.add(merged(tips), "brass", BRASS)
    feet = []
    for s in (-1, 1):
        for t in (-1, 0, 1): feet.append(ball((s * .27 + t * .105, .062, .55 + (.05 if t == 0 else 0)), (.072, .064, .125)))
        feet.append(ball((s * .27, .075, .46), (.15, .075, .12)))
    m.add(sculpt(join(*feet, k=.02), (-.55, -.01, .3), (.55, .16, .75), .03, 620), "felt", ORANGE, "", low(ORANGE, .0, .1, .8))
    tail = join(*[pill((x * .10, .36, -.50), (x * .24, .13 - .02 * (x == 0), -.80), .11, .085) for x in (-1, 0, 1)], k=.015); m.add(sculpt(tail, (-.4, .0, -.95), (.4, .5, -.35), .045, 260), "felt", NUT)

# --- Head: turns about the neck -----------------------------------------------------------------------------------
SKULL = join(ball((0, .235, 0), (.685, .52, .56)), twin(ball((.33, .10, .10), (.33, .33, .40))), k=.14)
DISC = both(grow(SKULL, .034), twin(ball((.245, .195, .52), (.315, .325, .34))), k=.02)
@piece("prop_tic_head", 4400)
def head(m):
    m.add(sculpt(SKULL, (-.75, -.35, -.65), (.75, .85, .65), .05, 1100), "knit", WOOL, "", low(WOOL, -.3, .3, .74))
    face = lambda v: np.array([rgb(CREAM)]) * (1 - step(.235, .325, np.minimum(np.hypot(v[:, 0] - .245, v[:, 1] - .195), np.hypot(v[:, 0] + .245, v[:, 1] - .195))))[:, None] + rgb(RIM) * step(.235, .325, np.minimum(np.hypot(v[:, 0] - .245, v[:, 1] - .195), np.hypot(v[:, 0] + .245, v[:, 1] - .195)))[:, None]
    m.add(sculpt(DISC, (-.6, -.2, .1), (.6, .6, .65), .032, 1000), "felt", CREAM, "", face)
    for s in (-1, 1):
        n = unit((s * .17, .02, 1)); c = np.array([s * .265, .21, .568])                         # a shank button, black as liquorice
        m.add(dome(c, (.116, .124, .072), n, 20, 5), "plastic", INK); up = np.array([0, 1., 0]); r = np.cross(up, n)
        m.add(dome(c + n * .056 + up * .047 - r * .038, (.033, .038, .018), n, 10, 2), "plastic", "FFFFFF"); m.add(dome(c + n * .053 - up * .052 + r * .042, (.017, .018, .014), n, 7, 1), "plastic", "C9A9CF")
        m.add(dome(onto(SKULL, [(s * .475, -.02, .45)], .012)[0][0], (.085, .058, .026), slope(SKULL, np.array([(s * .475, -.02, .45)]))[0], 12, 2), "felt", "E07F67")
    ears = join(lock([(.36, .56, -.03), (.47, .78, -.05), (.60, .99, -.03)], [.19, .125, .022], k=.03), lock([(-.36, .56, -.03), (-.46, .77, -.04), (-.60, .84, .02), (-.70, .73, .08)], [.19, .135, .085, .028], k=.03))
    m.add(sculpt(both(ears, lambda p: -(grow(SKULL, -.03))(p)), (-.95, .4, -.25), (.75, 1.05, .2), .04, 620), "felt", NUT, "", low(NUT, .4, .8, .82))
    m.add(sculpt(lock([(.385, .60, .105), (.47, .76, .055), (.565, .92, .0)], [.095, .062, .012], k=.02), (.2, .5, -.1), (.7, 1, .25), .03, 130), "felt", RIM)
    m.add(sculpt(lock([(-.385, .60, .105), (-.46, .73, .065), (-.575, .795, .085)], [.095, .070, .020], k=.02), (-.85, .5, -.1), (-.2, 1, .25), .03, 130), "felt", RIM)
    for x, l in ((-.055, .11), (.0, .16), (.06, .12)): m.add(tube(curve([(x * .5, .74, .03), (x, .74 + l * .7, .04), (x * 2.1, .74 + l, .09)], 5), [.034, .040, .010], 7), "felt", NUT)     # a tuft she combs every morning
    m.add(sculpt(join(ball((0, .055, .585), (.098, .082, .10)), pill((0, .055, .655), (0, -.055, .695), .058, .016), k=.04), (-.12, -.1, .45), (.12, .16, .78), .024, 300), "felt", ORANGE, "", low(ORANGE, -.08, .1, .82))
@piece("prop_tic_jaw", 120)
def jaw(m): m.add(egg((0, -.028, .085), (.066, .040, .072), 10, 6), "felt", "B9602B")            # turns about 0, 0, .52 of the head
@piece("prop_tic_lid", 260)
def lid(m):
    """Hangs from the top of the eye and is squashed upwards while it is open."""
    c = np.array([0, -.2, -.004]); m.add(dome(c, (.150, .160, .094), (0, 0, 1), 18, 5), "felt", RIM)
    t = np.linspace(-1, 1, 9); p = np.c_[t * .112, -.232 - .050 * (1 - t ** 2), 0 * t]; p[:, 2] = c[2] + .094 * np.sqrt(np.clip(1 - (p[:, 0] / .150) ** 2 - ((p[:, 1] - c[1]) / .160) ** 2, 0, 1)) + .004; m.add(sweep(p, (0, 0, 1), wire(.013, 5), scale=[.5] + [1] * 7 + [.5]), "felt", INK)
for t_, s_ in (("l", 1), ("r", -1)):
    @piece("prop_tic_brow_" + t_, 170)
    def brow(m, s=s_):
        """A feather over each eye; the script leans it inwards, so it is made leaning a little outwards: cross, but kind."""
        x = np.array([-.17, -.06, .06, .17, .27]); p = np.c_[s * x, -.012 + .055 * np.array([-.2, .75, 1.0, .55, -.35]) - .20 * x, .02 - .95 * np.clip(x + .02, 0, 1) ** 1.6]; m.add(tube(curve(p, 9), [.030, .058, .062, .046, .012], 8), "felt", NUT)
    @piece("prop_tic_wing_" + t_, 1100)
    def wing(m, s=s_):
        W = join(ball((s * .035, -.30, .0), (.125, .37, .285)), ball((s * .03, -.60, .03), (.085, .17, .17)), k=.10); m.add(sculpt(W, (-.25, -.85, -.35), (.25, .15, .35), .045, 420), "knit", WOOL, "", low(WOOL, -.7, .1, .72))
        out = []
        for y, many, color, r in ((-.60, 3, NUT, 1.0), (-.40, 3, "7F5239", .95), (-.20, 2, RIM, .85)):
            for k in range(many): z = (k - (many - 1) / 2) * .165 + .01; q = onto(W, [(s * .5, y, z)], .0)[0][0]; m.add(egg(q + np.array([s * .006, -.04, 0]), (.034, .145 * r, .088 * r), 9, 6, (0, s * z * 60, s * (4 + 9 * (y < -.5)))), "felt", color)
@piece("prop_tic_glasses", 900)
def glasses(m):
    for s, R in ((1, .218), (-1, .204)):
        a = np.linspace(0, 2 * np.pi, 27)[:-1]; m.add(sweep(np.c_[s * .262 + np.cos(a) * R, np.sin(a) * R, 0 * a], np.c_[np.cos(a), np.sin(a), 0 * a], wire(.024, 6), True), "brass", BRASS)
        m.add(tube(curve([(s * (.262 + R), .02, 0), (s * .505, .03, -.05), (s * .53, .03, -.20), (s * .54, .02, -.36)], 8), [.017, .017], 5), "brass", BRASS)
    m.add(tube(curve([(-.062, .02, 0), (-.03, .058, .02), (.03, .058, .02), (.050, .02, 0)], 7), [.021, .021], 6), "brass", BRASS)
@piece("prop_tic_key", 650)
def key(m):
    """Her bow lies in the x-y plane at 0, the shaft goes in along +z."""
    m.add(placed(lathe([(0, -.05), (.105, -.045), (.115, .0), (.105, .045), (.062, .07), (.062, .30), (.085, .31), (.085, .35), (.060, .36), (.060, .72), (0, .72)], 12), turn=(90, 0, 0)), "brass", BRASS)
    for s in (-1, 1): a = np.linspace(0, 2 * np.pi, 19)[:-1]; k = 1 + .10 * np.cos(a); m.add(sweep(np.c_[s * (.225 + np.cos(a) * .165 * k), np.sin(a) * .185 * k, 0 * a], np.c_[s * np.cos(a), np.sin(a), 0 * a], np.array([(.045, 0), (.03, .05), (-.03, .05), (-.045, 0), (-.03, -.05), (.03, -.05)]), True), "brass", BRASS)
@piece("prop_tic_stamp", 320)
def stamp(m):
    m.add(lathe([(0, -.075), (.155, -.075), (.165, -.03), (.10, -.01), (.058, .03), (.050, .08), (.095, .13), (.105, .18), (.07, .235), (0, .25)], 14, 60), "wood", RED); m.add(lathe([(0, -.13), (.15, -.13), (.15, -.07), (0, -.07)], 14), "felt", PLUM)

# The whole bird for photographs only.
@piece("show_tic", 20000)
def show(m):
    seen = {}
    def put(name, by=(0, 0, 0), turn=(0, 0, 0), scale=1.0):
        q = Piece(name, 9999); PIECES[name][0](q)
        for p in q.parts: v, n, i = placed((p["v"], p["n"], p["i"]), by, turn, scale); m.parts.append(dict(p, v=v, n=n, i=i))
    H = np.array([0, 1.42, .04]); put("prop_tic_body"); put("prop_tic_head", H); put("prop_tic_jaw", H + (0, 0, .52)); put("prop_tic_glasses", H + (.01, .19, .665), (-3, 0, 5.7)); put("prop_tic_key", (.76, 1.12, -.57), (0, -53, 0))
    for t, s in (("l", 1), ("r", -1)): put("prop_tic_brow_" + t, H + (s * .27, .475, .55), (0, 0, s * 16)); put("prop_tic_wing_" + t, (s * .62, 1.02, .02), (0, 0, s * 3.4))
