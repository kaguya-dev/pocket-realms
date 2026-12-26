"""The small wind-up companions. Every piece is sculpted where it stands in the resting pet (feet at 0, nose to +z), so all
pieces of a kind put together are the whole pet; the point each moving piece turns around is in PIVOTS and build/craft/pets_pivots.md."""
from extras_new_kit import *
from extras_new_kit import _len
CREAM, INK, BRASS, PINK, WHITE = "FFF1DA", "33203A", "EDB23C", "F58F9C", "FFFFFF"
KEYS = {"beetle": (0, .50, -.06), "pincushion": (0, .30, -.36), "bobbin": (0, .30, -.24), "radio": (0, .62, -.08), "seal": (0, .36, -.14), "teapot": (0, .36, -.40), "checker": (0, .26, -.37), "bookend": (0, .80, -.12)}
UPRIGHT = ("beetle", "radio", "seal", "bookend")
PIVOTS = {}                                                       # piece -> (point, what the game does with it)
MOST = {"body": 1550, "lids": 230, "key": 250, "legs": 265, "wing": 260, "wheels": 380, "flipper": 120, "spring": 200}
def part(kind, name, pivot, how):
    PIVOTS[f"pet_{kind}_{name}"] = (pivot, how); return piece(f"pet_{kind}_{name}", MOST[name.split("_")[0]])
unit = lambda v: np.array(v, float) / np.linalg.norm(v)

def eye(m, c, r, n=(0, 0, 1), white=True):
    c, n = np.array(c, float), unit(n); up = np.array([0, 1., 0]); up = unit(up - n * n[1]); right = np.cross(up, n)
    if white: m.add(dome(c, (r, r * 1.12, r * .42), n, 14, 3), "felt", CREAM)
    p, q = (c + n * r * .30 - up * r * .04, .70) if white else (c, 1.0)
    m.add(dome(p, (r * q, r * q * 1.14, r * .34), n, 14, 3), "plastic", INK); t = p + n * r * .27
    m.add(dome(t + (up * .36 + right * .26) * r * q, (r * q * .30, r * q * .34, r * .14), n, 7, 2), "plastic", WHITE); m.add(dome(t - (up * .42 + right * .30) * r * q, (r * q * .15, r * q * .16, r * .12), n, 5, 1), "plastic", "D9C6DE")
def shut(m, c, r, n, mat, skin, lash=INK):
    """A closed lid over an eye: skin with a smiling lash line."""
    c, n = np.array(c, float), unit(n); up = np.array([0, 1., 0]); up = unit(up - n * n[1]); right = np.cross(up, n); m.add(dome(c - n * r * .06, (r * 1.12, r * 1.24, r * .92), n, 11, 3), mat, skin)
    a = np.linspace(-1.05, 1.05, 6); p = np.array([c + right * np.sin(q) * r * .74 - up * (np.cos(q) * .46 - .12) * r + n * r * (.90 - .34 * np.sin(q) ** 2 - .10) for q in a]); m.add(sweep(p, n, wire(r * .12, 4), scale=[.5, 1, .5]), "felt", lash)
def pair(f, m, x, y, z, r, turn_, *more):
    for s in (-1, 1): f(m, (s * x, y, z), r, (s * turn_, .06, 1), *more)
def cheeks(m, x, y, z, r, turn_=.6, color=PINK, mat="felt"):
    for s in (-1, 1): m.add(dome((s * x, y, z), (r * 1.25, r * .85, r * .30), (s * turn_, 0, 1), 12, 1), mat, color)
def smile(m, y, z, w, deep=.35, r=.009, mat="felt", color=INK, bow=.25):
    t = np.linspace(-1, 1, 7); m.add(sweep(np.c_[t * w, y - (1 - t ** 2) * w * deep, z - t ** 2 * w * bow], (0, 0, 1), wire(r, 4), scale=[.5, 1, .5]), mat, color)
def feet(m, spots, color, size, toe, mat="felt", tall=.20):
    for x, z in spots: m.add(placed(lathe([(0, .0), (size * 1.05, .0), (size * 1.22, .035), (size * .98, .085), (size * .66, .13), (size * .6 if tall < .25 else size * .92, tall)], 9, 70), (x, 0, z)), mat, color); m.add(dome((x, .040, z + size * 1.02), (size * .50, .022, .014), (0, .35, 1), 6, 1), "felt", toe)
def make_key(m, kind):
    """The same little brass key for all: two loops and a shaft into the pet."""
    up = kind in UPRIGHT; at = lambda q: placed(q, KEYS[kind], (90, 0, 0) if up else (0, 0, 0)); m.add(at(placed(lathe([(0, -.13), (.026, -.13), (.026, .10), (0, .10)], 7), turn=(90, 0, 0))), "brass", "C98A2E")
    for s in (-1, 1):
        a = turn(11); c = np.array([s * .082, 0, -.115 - (.02 if up else 0)]); u, v = np.array([1., 0, 0]), np.array([0, 0, 1.]) if up else np.array([0, 1., 0]); m.add(at(sweep([c + (u * np.cos(q) + v * np.sin(q)) * .058 for q in a], [u * np.cos(q) + v * np.sin(q) for q in a], wire(.026, 5), True, 90)), "brass", BRASS)
def turn(n): return np.linspace(0, 2 * np.pi, n, endpoint=False)
for k_ in KEYS: part(k_, "key", KEYS[k_], "turns around its shaft: " + ("y (leave out today's quarter turn around x)" if k_ in UPRIGHT else "z"))(lambda m, k=k_: make_key(m, k))
def body(kind): return part(kind, "body", (0, 0, 0), "the pet itself")
def lids(kind): return part(kind, "lids", (0, 0, 0), "shown while it blinks and sleeps")
def legs(kind, spots, color, size, toe, mat="felt", tall=.20):
    for n, s in (("a", 1), ("b", -1)): part(kind, "legs_" + n, (0, .14, 0), "moves back and forth, and up")(lambda m, s=s: feet(m, spots(s), color, size, toe, mat, tall))
def sides(kind, name, x, y, z, how):
    def keep(f):
        for s in (-1, 1): part(kind, f"{name}_{s}", (s * x, y, z), how)(lambda m, s=s: f(m, s, np.array([s * x, y, z])))
        return f
    return keep

# --- A ladybird whose shell is a big coat button. The starter, everybody has one. ---
SHELL, PLUM = "EE4B38", "56406F"
@body("beetle")
def beetle(m):
    m.add(egg((0, .20, -.04), (.285, .135, .31), 12, 6), "plush", PLUM); tilt = dict(by=(0, .225, -.06), turn=(-6, 0, 0))
    m.add(placed(lathe([(.30, -.035), (.352, -.005), (.362, .045), (.335, .115), (.275, .155), (.235, .125), (.12, .150), (0, .155)], 22, 55), **tilt), "wood", SHELL, "", lambda v: np.outer(np.interp(np.hypot(v[:, 0], v[:, 2] + .06), [.20, .25, .29, .36], [.98, .80, 1.08, .92]), rgb(SHELL)))
    for a in np.radians([45, 135, 225, 315]): m.add(placed(dome((np.sin(a) * .140, .139, np.cos(a) * .140), (.050, .050, .016), (0, 1, 0), 9, 1), **tilt), "wood", INK)
    for a in (45, -45): q = np.radians(a); m.add(placed(tube([(np.sin(q) * k, .146 + (.030 if abs(k) < .1 else 0), np.cos(q) * k) for k in (-.145, -.07, .07, .145)], [.024, .026, .024], 5), **tilt), "felt", CREAM)
    m.add(egg((0, .275, .325), (.225, .195, .175), 16, 9), "plush", PLUM); pair(eye, m, .098, .305, .452, .088, .32); cheeks(m, .165, .215, .432, .030, .8); smile(m, .222, .495, .045, .5, color="D9C6F0")
    for s in (-1, 1): m.add(tube(curve([(s * .07, .43, .33), (s * .09, .53, .35), (s * .16, .58, .39)], 5), [.017, .014], 5), "felt", INK); m.add(egg((s * .172, .590, .40), .044, 8, 5), "wood", BRASS)
@lids("beetle")
def beetle_lids(m): pair(shut, m, .098, .305, .452, .088, .32, "plush", PLUM, "D9C6F0")
legs("beetle", lambda s: [(s * .23, .17), (-s * .27, -.05), (s * .23, -.26)], "3F2E52", .052, "8E78AC")

# --- Forest: a hedgehog that is a pincushion ---
CUSHION, SAND = "DB4560", "F3CFA0"
@body("pincushion")
def pincushion(m):
    a, b = turn(20), np.linspace(-np.pi / 2, np.pi / 2, 9); c = np.array([0, .315, -.075]); P = np.array([[[np.sin(q) * np.cos(w) * .325 * (1 - .13 * abs(np.cos(q * 2.5)) ** 6), np.cos(q) * np.cos(w) * .315 * (1 - .13 * abs(np.cos(q * 2.5)) ** 6), np.sin(w) * .33] for w in b] for q in a]) + c
    m.add(sheet(P, True, False, 180), "plush", CUSHION, "", lambda v: np.outer(1.04 - .34 * np.abs(np.cos(np.arctan2(v[:, 0], v[:, 1] - c[1]) * 2.5)) ** 6, rgb(CUSHION)))
    heads = ("FFD23F", "6FC3FF", "FFF4E0", "8FE07A", "FF9FD0"); back = euler((-35, 0, 0)); n = 0
    for i in range(23):
        up = 1 - (i + .5) / 23 * .80; t = i * 2.399; d = back @ np.array([np.sin(t) * np.sqrt(1 - up * up), up, np.cos(t) * np.sqrt(1 - up * up)])
        if d[2] < -.80 and d[1] < .42 or d[1] < -.1 or d[2] > .72: continue
        p = c + d * .285; q = p + d * .155; m.add(tube([p, q], [.011, .011], 3), "tin", "DDE4EC"); m.add(egg(q, .043, 6, 4), "plastic", heads[n % 5]); n += 1
    m.add(egg((0, .275, .20), (.240, .215, .185), 13, 7), "felt", SAND); m.add(facing(placed(lathe([(.125, -.05), (.092, .05), (.048, .110), (0, .125)], 11, 180), turn=(90, 0, 0)), (0, .245, .36), (0, .06, 1)), "felt", SAND); m.add(egg((0, .268, .488), (.047, .042, .040), 8, 5), "plastic", INK)
    pair(eye, m, .108, .335, .345, .058, .42, False); cheeks(m, .168, .255, .335, .036, .9)
    for s in (-1, 1): m.add(egg((s * .175, .455, .175), (.068, .070, .038), 11, 6), "felt", "D9A878"); m.add(dome((s * .172, .452, .207), (.040, .042, .010), (s * .2, 0, 1), 7, 1), "felt", PINK)
@lids("pincushion")
def pincushion_lids(m): pair(shut, m, .108, .335, .343, .058, .42, "felt", SAND)
legs("pincushion", lambda s: [(s * .15, .16), (-s * .16, -.20)], "D9A878", .066, PINK)

# --- Haunted: a bat around a bobbin of thread ---
THREAD, BATS, LILAC = "8E62D6", "56398C", "C9A6FF"
@body("bobbin")
def bobbin(m):
    for y in (.095, .505): m.add(placed(lathe([(0, 0), (.212, 0), (.234, .018), (.234, .055), (.212, .073), (0, .073)], 16, 45), (0, y, 0)), "wood", "E0A45C")
    rows = [(.185, .165)] + [q for k in range(6) for q in ((.212, .19 + k * .056), (.192, .218 + k * .056))]; m.add(lathe(rows, 16, 180), "knit", THREAD, "", lambda v: np.outer(np.interp(np.hypot(v[:, 0], v[:, 2]), [.192, .212], [.74, 1.05]), rgb(THREAD)))
    pair(eye, m, .092, .385, .178, .084, .42); cheeks(m, .150, .285, .160, .032, 1.0); smile(m, .286, .218, .055, .35, .009)
    for s in (-1, 1):
        m.add(placed(lathe([(0, -.050), (.017, -.004), (0, .002)], 5, 80), (s * .034, .276, .212)), "felt", WHITE)
        ear = np.array([(-.085, -.10), (.085, -.10), (.075, .02), (.012, .155), (-.055, .04)]) * [s, 1]; m.add(placed(slab(ear if s > 0 else ear[::-1], .030, .018, .012), (s * .120, .665, 0), (0, s * 12, -s * 14)), "felt", BATS); m.add(placed(slab((ear if s > 0 else ear[::-1]) * .58, .008, .004), (s * .120, .655, .038), (0, s * 12, -s * 14)), "felt", LILAC)
    m.add(tube(curve([(.16, .20, -.12), (.225, .10, -.09), (.20, .0, -.05), (.245, -.06, -.08)], 8), [.015, .015], 4), "knit", LILAC)
@lids("bobbin")
def bobbin_lids(m): pair(shut, m, .092, .385, .176, .084, .42, "knit", THREAD)
@sides("bobbin", "wing", .17, .34, -.02, "flaps around z")
def bobbin_wing(m, s, at):
    w = np.array([(0, .070), (.09, .155), (.20, .205), (.33, .190), (.45, .130), (.375, .045), (.335, -.075), (.265, -.030), (.20, -.120), (.13, -.050), (.02, -.095)]); c = np.array([.20, .045]); e = (w - c) * [s, 1]; e = e if s < 0 else e[::-1]
    m.add(placed(slab(e, .017, .012, .018), at + [s * c[0], c[1], 0]), "felt", BATS)
    for tip in ((.335, -.065), (.20, -.108)): m.add(tube(curve([at + (s * .20, .190, .014), at + (s * (.20 * .4 + tip[0] * .6), .08, .036), at + (s * tip[0], tip[1], .012)], 4), [.013, .009], 4), "felt", LILAC)
    m.add(tube(curve([at + (s * .0, .066, .010), at + (s * .20, .200, .012), at + (s * .45, .128, .004)], 5), [.020, .010], 4), "felt", LILAC); m.add(egg(at + (s * .20, .215, .0), .027, 6, 4), "wood", BRASS)

# --- Neon: a pup that is a pocket radio on wheels ---
RADIO = "2AAFBE"
@body("radio")
def radio(m):
    m.add(sculpt(box((0, .30, -.05), (.205, .140, .265), .07), (-.22, .14, -.34), (.22, .46, .24), .05, 170), "wood", RADIO); m.add(sculpt(box((0, .235, -.05), (.216, .026, .276), .02), (-.24, .19, -.35), (.24, .28, .25), .045, 110), "wood", CREAM)
    for s in (-1, 1):
        m.add(disc((s * .198, .345, -.13), .088, .030, (s, 0, 0), 11, 0, .35), "wood", CREAM); m.add(dome((s * .212, .345, -.13), (.044, .044, .020), (s, 0, 0), 8, 2), "wood", "FF5B98")
        ear = np.array([(-.050, .085), (.050, .085), (.068, -.06), (.035, -.125), (-.035, -.125), (-.068, -.06)]); m.add(facing(slab(ear, .024, .014, .012), (s * .222, .545, .235), (s, .14, .15), 0), "felt", "FF5B98")
    m.add(sculpt(box((0, .53, .27), (.195, .165, .135), .085), (-.21, .35, .12), (.21, .71, .42), .045, 210), "wood", "46C7D2"); m.add(placed(slab(oval(.158, .108, 14, 4)[:: 1], .016, .010), (0, .552, .400)), "wood", "2E2140")
    for s in (-1, 1): m.add(placed(slab(oval(.031, .050, 9, 3), .008, .004), (s * .072, .565, .418)), "glow", "86FBFF")
    t = np.linspace(-1, 1, 6); m.add(sweep(np.c_[t * .036, .508 - (1 - t ** 2) * .018, 0 * t + .420], (0, 0, 1), wire(.007, 4)), "glow", "86FBFF"); m.add(egg((0, .428, .408), (.050, .034, .032), 8, 5), "felt", INK); cheeks(m, .135, .438, .392, .026, .4, "FF8FB6")
    a, b = np.array([0, .42, -.29]), np.array([0, .70, -.48]); m.add(tube([a, a * .45 + b * .55], [.021, .021], 6), "tin", "D9E2EA"); m.add(tube([a, b], [.012, .012], 5), "tin", "D9E2EA"); m.add(egg(b, .045, 8, 5), "felt", "FFD23F")
@lids("radio")
def radio_lids(m):
    m.add(placed(slab(oval(.125, .068, 12, 4), .008, .004), (0, .562, .4235)), "wood", "2E2140")
    for s in (-1, 1): t = np.linspace(-1, 1, 5); m.add(sweep(np.c_[s * .072 + t * .036, .572 - (1 - t ** 2) * .024, 0 * t + .433], (0, 0, 1), wire(.009, 4)), "glow", "86FBFF")
for n_, z_ in (("1", .17), ("-1", -.19)):
    @part("radio", "wheels_" + n_, (0, .12, z_), "turns around x")
    def radio_wheels(m, z=z_):
        for s in (-1, 1):
            c = np.array([s * .175, .12, z]); m.add(placed(lathe([(0, 0), (.110, 0), (.124, .016), (.124, .046), (.104, .064), (.074, .064), (.066, .046), (0, .046)], 14, 45), c, (0, 0, -90 * s)), "wood", "FFC53D")
            for a in np.radians([45, 135, 225, 315]): m.add(dome(c + [s * .046, np.sin(a) * .032, np.cos(a) * .032], (.013, .013, .008), (s, 0, 0), 5, 1), "wood", INK)

# --- Frozen: a seal cut from an old slipper, with its own scarf and a bobble ---
FELT, DEEP = "86AFD8", "6A93C0"
@body("seal")
def seal(m):
    v, n, i = lathe([(0, -.46), (.07, -.43), (.125, -.30), (.205, -.10), (.240, .10), (.205, .27), (.10, .36), (0, .38)], 14, 180); m.add(placed((v * [1, 1, .88], n, i), (0, .175, -.10), (97, 0, 0)), "plush", FELT); m.add(egg((0, .135, .075), (.185, .120, .225), 10, 6), "felt", CREAM)
    m.add(egg((0, .415, .225), (.222, .205, .205), 14, 8), "plush", FELT)
    for s in (-1, 1): m.add(egg((s * .048, .362, .398), (.068, .054, .050), 8, 5), "felt", CREAM); m.add(egg((s * .062, .215, -.555), (.075, .030, .120), 8, 4, (-10, s * 32, 0)), "plush", DEEP); m.add(tube([(s * .085, .365, .435), (s * .165, .385, .420)], [.007, .004], 3), "felt", INK); m.add(tube([(s * .085, .350, .435), (s * .165, .345, .420)], [.007, .004], 3), "felt", INK)
    m.add(egg((0, .402, .440), (.044, .031, .030), 8, 5), "plastic", INK); pair(eye, m, .115, .455, .378, .060, .42, False); cheeks(m, .180, .375, .330, .032, 1.0)
    a = turn(16); q = sweep(np.c_[np.sin(a) * .185, .285 - .085 * np.cos(a), np.cos(a) * .175 + .115], np.c_[np.sin(a), 0 * a, np.cos(a)], band(.046, .040), True, 90); q, t = striped(q, 6, lambda k: k % 4 < 2, CREAM, "E2474F"); m.add(q, "knit", "E2474F", "", t)
    q, t = striped(sweep(curve([(.115, .235, .305), (.145, .160, .345), (.160, .070, .350)], 7), (.3, 0, 1), band(.050, .022), scale=[.7, 1, 1.05]), 6, lambda k: k == 4, "E2474F", CREAM); m.add(q, "knit", "E2474F", "", t)
    m.add(around_((0, .655, .20), .105, bumpy(ball((0, .655, .20), .076), lambda p: .014 * np.sin(p[:, 0] * 75) * np.sin(p[:, 1] * 75 + 1) * np.sin(p[:, 2] * 75)), .030, 150), "knit", "FFD25E"); m.add(placed(lathe([(.108, -.03), (.095, .012), (.04, .03), (0, .034)], 10, 60), (0, .590, .205)), "knit", "E2474F")
@lids("seal")
def seal_lids(m): pair(shut, m, .115, .455, .376, .062, .42, "plush", FELT)
@sides("seal", "flipper", .24, .16, .06, "paddles around x and z")
def seal_flipper(m, s, at): m.add(egg(at + (s * .070, -.095, .01), (.145, .032, .085), 10, 5, (0, s * 18, -s * 14)), "plush", DEEP)

# --- Desert: a tortoise that carries a teapot ---
CHINA, GLAZE, SKIN = "F8F0E0", "3B78C2", "8CBF66"
@body("teapot")
def teapot(m):
    c = np.array([0, 0, -.07]); q, t = crisp(placed(lathe([(0, .13), (.27, .13), (.335, .17), (.352, .215), (.348, .27), (.330, .32), (.285, .39), (.292, .405), (.205, .465), (.205, .487), (.12, .535), (0, .55)], 20, 50), c), lambda p: pick(np.where(p[:, 1] < .213, 1, np.where((p[:, 1] > .385) & (p[:, 1] < .405) | (p[:, 1] > .465) & (p[:, 1] < .487), 1, 0)), CHINA, GLAZE)); m.add(q, "ceramic", CHINA, "", t)
    m.add(egg((0, .580, -.07), (.054, .050, .054), 9, 5), "ceramic", GLAZE)
    for k in range(7):
        a = np.radians(-150 + k * 50); d = np.array([np.sin(a), 0, np.cos(a)])
        if abs(abs(np.degrees(a)) - 90) < 18: continue
        p = c + d * .336 + [0, .30, 0]; n = d + [0, .22, 0]
        for j in range(5): b = 2 * np.pi * j / 5; x = np.cross((0, 1, 0), d); m.add(dome(p + (x * np.cos(b) + np.array([0, 1, 0]) * np.sin(b)) * .026 - d * abs(np.sin(b)) * .002, (.017, .017, .008), n, 5, 1), "ceramic", "E8744E")
        m.add(dome(p, (.014, .014, .014), n, 5, 1), "ceramic", "FFD25E")
    m.add(tube(curve([(.29, .25, -.07), (.39, .29, -.07), (.43, .40, -.07), (.50, .49, -.07)], 8), [.085, .068, .050, .046], 8), "ceramic", CHINA); m.add(placed(lathe([(.030, -.012), (.056, -.010), (.056, .012), (.036, .014), (0, -.01)], 9, 60), (.500, .492, -.07), (0, 0, -38)), "ceramic", GLAZE)
    a = np.linspace(-1.5, 1.5, 9); m.add(tube(np.c_[-.315 - np.cos(a) * .135, .315 + np.sin(a) * .135, 0 * a - .07], [.032, .036, .032], 6), "ceramic", GLAZE)
    m.add(tube([(0, .20, .18), (0, .24, .30), (0, .30, .36)], [.095, .085, .09], 9), "felt", SKIN); m.add(egg((0, .325, .385), (.180, .160, .158), 13, 8), "felt", SKIN); pair(eye, m, .088, .365, .490, .070, .36); cheeks(m, .130, .280, .485, .030, .7); smile(m, .278, .540, .050, .45)
@lids("teapot")
def teapot_lids(m): pair(shut, m, .088, .365, .490, .070, .36, "felt", SKIN)
legs("teapot", lambda s: [(s * .21, .15), (-s * .21, -.27)], "79AB56", .080, "CFE8A8")

# --- Table: a frog made of two counters. Its mouth is the gap between them. ---
COUNTER = "46A864"
def counter(m, r, h, base, n=26, **at):
    q, t = striped(sheet(np.stack([np.c_[np.sin(turn(n)) * r_, 0 * turn(n) + y, np.cos(turn(n)) * r_] for r_, y in ((r * .88, 0), (r, h * .22), (r, h * .78), (r * .90, h))], 1), True, False, 45), 3, lambda k: k % 2, "3B9356", COUNTER); q = placed(q, **at); m.add(q, "wood", COUNTER, "", t)
@body("checker")
def checker(m):
    counter(m, .325, .125, 0, by=(0, .05, 0)); m.add(placed(lathe([(0, .0), (.286, .0)], 16), (0, .052, 0), (180, 0, 0)), "wood", "3B9356"); m.add(placed(lathe([(.300, 0), (.285, .010), (0, .012)], 18), (0, .170, 0)), "felt", "D8546A"); m.add(egg((.02, .186, .235), (.085, .016, .100), 9, 4), "felt", PINK)
    at = dict(by=(0, .225, -.02), turn=(-9, 0, 0)); counter(m, .325, .125, 0, **at); m.add(placed(lathe([(.292, .124), (.245, .128), (.235, .108), (.150, .108), (.140, .128), (0, .132)], 20, 45), **at), "wood", "62C27C"); m.add(placed(placed(lathe([(0, 0), (.29, 0)], 16), turn=(180, 0, 0)), **at), "felt", "8F2F48")
    m.add(dome((0, .150, .270), (.150, .070, .062), (0, -.25, 1), 11, 2), "felt", CREAM)
    for s in (-1, 1): m.add(egg((s * .158, .405, .125), (.118, .112, .108), 10, 6), "wood", COUNTER); m.add(placed(lathe([(0, 0), (.090, 0), (.096, .022), (.060, .085), (0, .11)], 8, 80), (s * .19, 0, .235)), "wood", "3B9356"); a = s * .70; m.add(dome((np.sin(a) * .318, .305, np.cos(a) * .318 - .02), (.044, .030, .012), (np.sin(a), 0, np.cos(a)), 8, 1), "felt", PINK); m.add(dome((s * .035, .362, .305), (.010, .010, .008), (0, .5, 1), 5, 1), "wood", INK)
    pair(eye, m, .160, .420, .208, .088, .20)
@lids("checker")
def checker_lids(m): pair(shut, m, .160, .420, .206, .088, .20, "wood", COUNTER)
@sides("checker", "spring", .25, .13, -.14, "the hind leg swings around x")
def checker_spring(m, s, at): m.add(egg(at + (s * .050, .020, .02), (.092, .122, .160), 9, 6), "wood", COUNTER); m.add(egg(at + (s * .080, -.098, .115), (.082, .032, .135), 9, 4, (0, s * 14, 0)), "wood", "3B9356")

# --- Library: half of a pair of bookends. It holds up whatever stands beside it, and looks for the other half. ---
BLUE, PALE = "7C9CD0", "B4CAEC"
@body("bookend")
def bookend(m):
    m.add(egg((0, .335, -.105), (.262, .248, .300), 13, 8), "clay", BLUE); m.add(egg((0, .455, .230), (.222, .218, .205), 14, 8), "clay", BLUE)
    for s in (-1, 1):
        n = unit((-s * .38, .0, 1)) * [-1, 1, 1]; c = np.array([s * .285, .480, .165]); e = oval(.172, .192, 14, 2.3); m.add(facing(slab(e, .034, .024, .012), c, n), "clay", BLUE); m.add(facing(slab(e * .70, .010, .006, .004), c + n * .042, n), "clay", "F3B0C0")
    t = np.linspace(0, 1, 11); m.add(tube(np.c_[0 * t, .405 - .250 * np.sin(t * 2.35) + .03 * t, .395 + .215 * t], [.082, .070, .058, .050], 9), "clay", BLUE); m.add(egg((0, .258, .612), (.050, .040, .040), 7, 4), "clay", PALE)
    pair(eye, m, .108, .500, .398, .058, .42, False); cheeks(m, .150, .395, .388, .034, .8, "F58F9C", "clay")
    for k, (w, d, col, yaw) in enumerate(((.350, .280, "2A8A73", 6), (.300, .250, "E3A63A", -10))):
        at = dict(by=(0, .628 + k * .100, -.120), turn=(0, yaw, 0))
        for y in (-.038, .038): m.add(placed(placed(slab([(-w / 2, -d / 2), (w / 2, -d / 2), (w / 2, d / 2), (-w / 2, d / 2)], .011, .005), turn=(90, 0, 0)), **at) if y > 9 else placed(placed(slab([(-w / 2, -d / 2), (w / 2, -d / 2), (w / 2, d / 2), (-w / 2, d / 2)], .011, .005), (0, y, 0), (-90, 0, 0)), **at), "leather", col)
        m.add(placed(placed(slab([(-w * .46, -d * .45), (w * .46, -d * .45), (w * .46, d * .45), (-w * .46, d * .45)], .030), (.006, 0, 0), (-90, 0, 0)), **at), "paper", "FFF3DC"); m.add(placed(tube([(-w / 2, 0, -d / 2), (-w / 2, 0, d / 2)], [.046, .046], 7), **at), "leather", col)
    m.add(sweep(curve([(.02, .575, -.27), (.02, .50, -.415), (.03, .38, -.43), (.05, .27, -.41)], 7), (0, .2, -1), tape(.030, .008)), "leather", "D9506A")
@lids("bookend")
def bookend_lids(m): pair(shut, m, .108, .500, .396, .060, .42, "clay", BLUE)
legs("bookend", lambda s: [(s * .135, .08), (-s * .135, -.26)], BLUE, .082, PALE, "clay", .30)
