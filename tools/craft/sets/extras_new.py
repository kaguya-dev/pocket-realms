"""Accessories for the rag doll: around the neck, on the face, on the back, straps and wind-up keys."""
from extras_new_kit import *
from extras_new_kit import _len
import extras_new_back, extras_new_keys
RED, CREAM, GOLD, INK, BROWN = "D9483F", "F7EAD0", "E9AC3A", "2A1A35", "7E4A2C"
X, Y = .19, 1.545                                                 # the eyes
CH = "chest"
DYES = {"neck_bell": {"leather": "neck", "brass": "fixed"}, "neck_medal": {"brass": "fixed", "D9483F": "neck", "F7EAD0": "fixed"}, "neck_headphones": {"wood": "neck", "knit": "fixed"}}
turn_ = lambda n: np.linspace(0, 2 * np.pi, n, endpoint=False)

# --- Around the neck ------------------------------------------------------------------------------------
def collar(r, y, fat, n=22, sides=6, flat=1.0, tilt=.10, deep=.93, bump=None):
    """A soft ring around the neck, lower in front."""
    a = turn_(n); p = np.c_[np.sin(a) * r, y - tilt * r * np.cos(a), np.cos(a) * r * deep + .01]
    k = np.ones(n) if bump is None else bump(a); q = turn_(sides)
    d = np.c_[np.sin(a), 0 * a, np.cos(a)]; return sheet(p[:, None] + fat * k[:, None, None] * (np.cos(q)[None, :, None] * d[:, None] + np.sin(q)[None, :, None] * np.array([0, flat, 0])), True, True, 80)

@piece("neck_scarf", 700)
def scarf(m):
    w, t = striped(collar(.222, 1.150, .094, 24, 7, .95, bump=lambda a: 1 + .07 * np.cos(a * 12)), 7, lambda k: k % 4 == 1, "D9483F", "F7EAD0"); m.add(w, "knit", RED, CH, t)
    m.add(egg((.13, 1.075, .265), (.080, .070, .060), 8, 5), "knit", RED, CH)
    for x, y, lean in ((.135, .80, 0), (.250, .87, .02)):
        p, n = onto(TUNIC, curve([(.13, 1.06, .33), (.13 + (x - .13) * .6, .95, .36), (x, y, .37)], 7), .040 - lean); k = [.5, .8, 1, 1.02, 1, 1, 1.05]
        s, t = crisp(sweep(p, n, band(.066, .026), scale=k), lambda c, y=y: pick((c[:, 1] < y + .09) & (c[:, 1] > y + .04), "D9483F", "F7EAD0")); m.add(s, "knit", RED, CH, t)
        for d in (-.042, 0, .042): e = p[-1] + [d, .012, 0]; m.add(tube([e, e - [-d * .15, .060, -.004]], [.014, .021], 4), "knit", CREAM, CH)

def bow(m, at, normal, s, color, trim, bone=CH):
    """A stuffed bow with creases that run into its knot."""
    loop = carve(join(ball((.125, .0, 0), (.115, .082, .050)), ball((.205, .0, 0), (.052, .110, .045)), k=.06), *[pill((.05, y * .2, .055), (.18, y, .062), .016, .004) for y in (.035, -.035)], k=.02)
    half_ = sculpt(loop, (-.02, -.14, -.07), (.29, .14, .07), .026, 170)
    for q in (half_, flipped(half_)):
        m.add(facing(q, at, normal, 0, s), "felt", color, bone, lambda v: np.where((np.abs(v @ np.array([1., 0, 0]) - at[0]) > .225 * s)[:, None], rgb(trim), rgb(color)))
    m.add(facing(egg((0, 0, .012), (.046, .060, .056), 8, 5), at, normal, 0, s), "felt", trim, bone)
@piece("neck_bow_tie", 700)
def bow_tie(m):
    m.add(collar(.215, 1.150, .034, 20, 5, 1.2), "felt", "B8332F", CH)
    p, n = onto(TUNIC, [(0, 1.045, .35)], .066); bow(m, p[0], (0, .16, 1), .88, RED, CREAM)
    for s in (-1, 1):
        for x, y in ((.130, .032),): m.add(facing(disc((s * x * .88, y * .88, .042), .015, .010, (0, 0, 1), 6), p[0], (0, .16, 1)), "felt", CREAM, CH)

@piece("neck_bell", 700)
def bell(m):
    m.add(collar(.220, 1.150, .044, 22, 6, 1.25), "leather", "C23B33", CH)
    for d in range(-70, 71, 28):
        a = np.radians(d)
        if abs(d) > 15: m.add(dome((np.sin(a) * .262, 1.150 - .022 * np.cos(a), np.cos(a) * .247 + .01), (.018, .018, .014), (np.sin(a), 0, np.cos(a)), 6, 2), "brass", GOLD, CH)
    seat = dict(by=(0, .965, .402), turn=(-5, 0, 0))
    m.add(placed(lathe([(.10, -.115), (.150, -.125), (.158, -.100), (.122, -.055), (.105, .020), (.080, .070), (.035, .095), (0, .098)], 16, 50), **seat), "brass", GOLD, CH)
    m.add(placed(lathe([(0, -.090), (.10, -.114)], 12, 50), **seat), "leather", "5A3524", CH)
    m.add(placed(egg((0, -.135, 0), .042, 7, 5), **seat), "brass", "C98A2E", CH); m.add(placed(tube([(np.cos(a) * .034, .098 + np.sin(a) * .04, 0) for a in np.linspace(-.3, np.pi + .3, 7)], [.012, .012], 4), **seat), "brass", GOLD, CH)

@piece("neck_ruff", 700)
def ruff(m):
    """A frill that lies on the shoulders, wide in front and behind, narrow under the ears."""
    n = 65; a = turn_(n); side = np.abs(np.sin(a)) ** 1.5; base = []
    for r, w in ((.195, 0), (.285, .55), (.375, 1)):
        r_ = r - (r - .195) * .45 * side; p, q = onto(BODY, np.c_[np.sin(a) * r_, 1.185 - (r_ - .195) * (1.15 - 1.0 * side), np.cos(a) * r_ * .95], .016); base.append(p + q * (w * (.040 - .022 * side) * (1 + np.sin(a * 13)))[:, None]); up = q
    P = np.stack([*base, base[2] - up * .016, base[1] - [0, .014, 0]], 1); m.add(sheet(P, True, True, 70), "felt", "FBF3E0", CH, lambda v: np.where((np.min(_len(v[:, None] - np.r_[base[2], base[2] - up * .016][None]), 1) < .004)[:, None], rgb("E8C66A"), rgb("FBF3E0")))

@piece("neck_medal", 700)
def medal(m):
    for s in (-1, 1):
        p, n = onto(BODY, curve([(s * .035, .95, .36), (s * .12, 1.04, .32), (s * .19, 1.17, .16), (s * .19, 1.20, .0), (s * .12, 1.18, -.12), (0, 1.13, -.22)], 13), .020)
        for w, h, c in ((.052, .012, RED), (.016, .020, CREAM)): m.add(sweep(p if w > .03 else p[:9], n if w > .03 else n[:9], tape(w, h)), "felt", c, CH)
    p, n = onto(TUNIC, [(0, .905, .4)], .036); c, n = p[0], (0, .08, 1)
    a = turn_(28); w = .140 * (1 + .045 * np.where(np.arange(28) % 2, 1, -1)); P = np.stack([np.c_[np.cos(a) * r_, np.sin(a) * r_, 0 * a + z] for r_, z in ((w, 0), (w * .97, .018), (0 * w + .108, .032), (0 * w + .092, .020))], 1); v, t = P.reshape(-1, 3), [q for i in range(28) for j in range(3) for q in ((i * 4 + j, (i + 1) % 28 * 4 + j, (i + 1) % 28 * 4 + j + 1), (i * 4 + j, (i + 1) % 28 * 4 + j + 1, i * 4 + j + 1))]
    m.add(facing(soften(v, np.array(t), 50), c, n), "brass", GOLD, CH); m.add(disc(c, .096, .022, n, 14), "brass", "C98A2E", CH)       # a bottle cap with a crimped edge
    m.add(facing(slab(outline("star", .076, 5, .52), .016, .008, .010), c + [0, 0, .034], n), "brass", "FFDF7A", CH)

def leaf(size, thick=.012, bend=.35):
    """A folded felt leaf, tip down."""
    e = np.array([(0, .13), (.052, .085), (.078, .01), (.060, -.06), (0, -.145), (-.060, -.06), (-.078, .01), (-.052, .085)]) * size; z = -np.abs(e[:, 0]) * bend - (e[:, 1] / size) ** 2 * .9 * size; k = len(e)
    v = np.r_[np.c_[e, z + thick * .5], np.c_[e, z - thick], [(0, .02 * size, thick + .012), (0, 0, -thick)]]
    return solid(v, [(2 * k, j, (j + 1) % k) for j in range(k)] + [(j, j + k, (j + 1) % k) for j in range(k)] + [((j + 1) % k, j + k, (j + 1) % k + k) for j in range(k)] + [(2 * k + 1, (j + 1) % k + k, j + k) for j in range(k)], 45)
@piece("neck_leaves", 700)
def leaves(m):
    spots = [(d * 1.0, .300, 1.030, 1.22) for d in (-62, -31, 0, 31, 62, 128, 158, 202, 232)] + [(d + 16, .225, 1.095, 1.05) for d in range(0, 350, 51)]
    for k, (deg, r, y, size) in enumerate(spots):
        a = np.radians(deg); p, n = onto(BODY, [(np.sin(a) * r, y + .06 * np.abs(np.sin(a)) ** 2, np.cos(a) * r)], .030 if k < 9 else .046); m.add(facing(leaf(size), p[0], n[0] + [0, .12, 0], 9 * (-1) ** k), "felt", ("E08A35", "C8562E", "EDB04A")[(k * 2 + (k > 8)) % 3], CH)
    for s in (-1, 1):                                             # a pair of acorns where it closes
        c = np.array([s * .062, .985, .375]); m.add(egg(c, (.046, .062, .046), 7, 5), "wood", "C98A4A", CH); m.add(placed(lathe([(.030, -.004), (.058, .0), (.050, .035), (0, .052)], 7, 60), c + [0, .012, 0]), "felt", "6E4527", CH)
        m.add(tube([c + [0, .05, 0], (0, 1.105, .33)], [.010, .010], 3), "felt", "6E4527", CH)

@piece("neck_headphones", 700)
def headphones(m):
    a = np.radians(np.linspace(56, 304, 13)); m.add(sweep(np.c_[np.sin(a) * .262, 1.105 + .01 * np.cos(a), np.cos(a) * .255], np.c_[np.sin(a), 0 * a, np.cos(a)], band(.052, .030)), "wood", "3A78D6", CH)
    m.add(sweep(np.c_[np.sin(a) * .248, 1.105 + .01 * np.cos(a), np.cos(a) * .240][2:11], np.c_[np.sin(a), 0 * a, np.cos(a)][2:11], tape(.030, .026)), "knit", "FBEBD0", CH)
    for s in (-1, 1):
        n = np.array([s * .50, .66, .56]); n /= np.linalg.norm(n); c = np.array([s * .272, 1.085, .185]); put = lambda q: facing(placed(q, turn=(90, 0, 0), scale=.80), c, n)
        m.add(put(lathe([(.060, -.060), (.118, -.055), (.132, -.030), (.118, -.004)], 10, 80)), "knit", "FBEBD0", CH)
        m.add(put(lathe([(.118, -.010), (.126, .010), (.112, .045), (.080, .052), (.074, .036), (0, .036)], 11, 50)), "wood", "3A78D6", CH)
        m.add(put(lathe([(.050, .036), (.050, .046), (.030, .046)], 10, 50)), "glow", "7FF0FF", CH); m.add(put(lathe([(.030, .034), (.030, .050), (0, .054)], 8, 50)), "knit", CREAM, CH)

@piece("neck_float", 700)
def duck_float(m):
    """A swimming ring that ran out of pool: small enough to leave the arms and the chin alone."""
    m.add(*(lambda q: (q[0], "felt", "F6C636", CH, q[1]))(striped(collar(.240, 1.045, .086, 24, 8, .95, .30, 1.02), 8, lambda k: k % 4 == 2, "F6C636", "FFF3D6")))
    w = np.radians(28); d, side = np.array([np.sin(w), 0, np.cos(w)]), np.array([np.cos(w), 0, -np.sin(w)]); c = d * .415 + [0, 1.100, 0]
    m.add(tube([d * .32 + [0, 1.02, 0], c], [.075, .065], 7), "felt", "F6C636", CH); m.add(egg(c, (.086, .080, .086), 10, 6), "felt", "F6C636", CH)
    m.add(egg(c + d * .092 + [0, -.018, 0], (.050, .020, .046), 7, 4, (0, 28, 0)), "wood", "F08A2C", CH)
    for s in (-1, 1): m.add(dome(c + (d * .72 + side * s * .60 + [0, .30, 0]) * .080, (.016, .021, .012), d * .72 + side * s * .60, 6, 2), "plastic", INK, CH)
    m.add(tube([c + [0, .07, 0], c + [0, .108, 0] + d * .01, c + [0, .112, 0] + d * .045], [.020, .017, .007], 5), "felt", "F08A2C", CH)

@piece("neck_cards", 700)
def cards(m):
    """A whole hand of cards, fanned out under the chin and on the back."""
    m.add(collar(.215, 1.130, .046, 18, 5, 1.2), "knit", "7A4FA8", CH); heart, star = outline("heart", .040, steps=10), outline("star", .048, 5, .5)
    q = np.array([(-.062, -.125), (.062, -.125), (.080, -.107), (.080, .107), (.062, .125), (-.062, .125), (-.080, .107), (-.080, -.107)])
    for z, count, wide, top in ((1, 7, 54, 1.080), (-1, 4, 78, 1.080)):
        for k in range(count):
            a = np.radians(np.linspace(-wide, wide, count)[k] if z > 0 else (-80, -50, 50, 80)[k]); p = np.array([[np.sin(a) * .150 * z, top - np.cos(a) * .125, z * .34]]); p, n = onto(TUNIC, p, .020 + .007 * k); c, n = p[0], n[0]; roll = np.degrees(a)
            ring_ = np.r_[np.c_[q, 0 * q[:, 0] + .007], np.c_[q, 0 * q[:, 0] - .007]]; f = [(0, j, j + 1) for j in range(1, 7)] + [t for j in range(8) for t in ((j, j + 8, (j + 1) % 8), ((j + 1) % 8, j + 8, (j + 1) % 8 + 8))] + [(8, 9 + j, 8 + j) for j in range(1, 7)]
            m.add(facing(solid(ring_, f, 40), c, n, roll), "paper", ("FFF6E2", "F3E3C2")[k % 2], CH)
            s = (heart, star)[k % 2] - [0, .055]; v = np.r_[np.c_[s, 0 * s[:, 0]], [(0, -.055, 0)]]; j = np.arange(len(s)); t = np.c_[0 * j + len(s), j, (j + 1) % len(s)]; t = t if np.cross(v[t[:, 1]] - v[-1], v[t[:, 2]] - v[-1])[:, 2].sum() > 0 else t[:, ::-1]
            m.add(facing((v, np.tile([0., 0, 1], (len(v), 1)), t), c + n * .0095, n, roll), "paper", (RED, "3C4A9C")[k % 2], CH)

# --- On the face ----------------------------------------------------------------------------------------
HD = "head"
def rim(m, poly, fat, mat, color, s=1, off=None, y=Y, sides=5):
    off = fat + .006 if off is None else off; p = np.array([front(s * X + s * x, y + q, off) for x, q in poly]); n = np.array([facing_of(k) for k in p]); m.add(sweep(p, n, wire(fat, sides), True, 90), mat, color, HD); return p
def glint(m, s, y=Y, size=1.0, off=.016, dx=.0):
    """One short stroke of light, high on the glass and beside the pupil."""
    p = np.array([front(s * X + dx + x * size, y + q * size, off) for x, q in ((-.094, .012), (-.084, .052), (-.056, .084))]); m.add(sweep(p, (0, 0, 1), wire(.0085, 4), scale=[.4, 1, .4]), "glass", "FFFFFF", HD)
def temples(m, x, y, fat, mat, color, off=None):
    for s in (-1, 1): p, n = onto(HEAD, curve([(s * x, y, .36), (s * .43, y + .015, .22), (s * .50, y + .005, .04)], 6), off or fat + .010); m.add(sweep(p, n, wire(fat, 4)), mat, color, HD)
def bridge(m, fat, mat, color, x=.070, y=Y + .02, off=.022): m.add(sweep([front(-x, y, off), front(0, y + .025, off + .022), front(x, y, off)], (0, 0, 1), wire(fat, 5)), mat, color, HD)

@piece("face_round_glasses", 700)
def round_glasses(m):
    for s in (-1, 1): rim(m, oval(.128, .130, 18), .0175, "brass", GOLD, s); glint(m, s)
    bridge(m, .015, "brass", GOLD); temples(m, .325, Y + .02, .013, "brass", GOLD)
@piece("face_square_glasses", 700)
def square_glasses(m):
    for s in (-1, 1):
        rim(m, oval(.132, .110, 20, 5), .024, "wood", "3E3158", s); glint(m, s, size=.86); m.add(dome(front(s * .318, Y + .080, .030), (.013, .013, .010), (s * .5, 0, 1), 5, 2), "brass", GOLD, HD)
    bridge(m, .021, "wood", "3E3158"); temples(m, .335, Y + .03, .018, "wood", "3E3158")
@piece("face_monocle", 700)
def monocle(m):
    rim(m, oval(.130, .134, 20), .023, "brass", GOLD); glint(m, 1); m.add(egg(front(.315, 1.475, .02), .026, 6, 4), "brass", GOLD, HD)
    p, _ = onto(HEAD, curve([(.325, 1.46, .36), (.40, 1.33, .30), (.47, 1.33, .16), (.51, 1.45, .04)], 11), .034)
    for k, q in enumerate(p): m.add(egg(q, .021 if k % 3 else .027, 6, 4), "brass", GOLD if k % 3 else "F6D27A", HD)
@piece("face_eye_patch", 700)
def eye_patch(m):
    e = np.array([(-.120, .070), (-.065, .108), (0, .116), (.065, .108), (.120, .070), (.118, -.01), (.080, -.090), (0, -.132), (-.080, -.090), (-.118, -.01)]); k = len(e); rows = [(1, .007), (1.0, .022), (.80, .034), (.40, .042)]
    v = np.array([front(-X + x * r, Y + y * r, o) for r, o in rows for x, y in e] + [front(-X, Y, .044)]); t = [q for i in range(3) for j in range(k) for q in ((i * k + j, i * k + (j + 1) % k, i * k + k + j), (i * k + (j + 1) % k, i * k + k + (j + 1) % k, i * k + k + j))] + [(3 * k + j, 3 * k + (j + 1) % k, 4 * k) for j in range(k)]
    v_, n_, i_ = soften(v, np.array(t), 60); i_ = i_ if (n_[:, 2].mean() > 0) else i_[:, ::-1]
    if n_[:, 2].mean() < 0: n_ = -n_
    m.add((v_, n_, i_), "leather", "3A2740", HD)
    for a in (45, -45):
        d = np.array([np.cos(np.radians(a)), np.sin(np.radians(a))]) * .045; m.add(sweep([front(-X - d[0], Y - d[1], .042), front(-X, Y, .056), front(-X + d[0], Y + d[1], .042)], (0, 0, 1), wire(.011, 4)), "felt", CREAM, HD)
    path = [(-.27, Y + .085), (-.10, Y + .10), (.06, 1.735), (.20, 1.82)]; p = [front(x, y, .018) for x, y in path] + [reach(yaw, pitch, .020) for yaw, pitch in ((40, 21), (52, 20), (66, 20), (80, 19), (100, 17), (120, 14), (140, 11), (160, 8), (180, 5), (200, 3), (220, 1), (240, -1), (260, -2), (280, -3), (300, -3), (314, -3), (326, -2))]
    p = np.vstack([p, p[:1]])[::-1]; n = np.array([facing_of(q) for q in p]); m.add(sweep(p, n, tape(.020, .010)), "leather", "3A2740", HD)
    m.add(dome(front(.20, 1.82, .02), (.024, .024, .014), facing_of(front(.20, 1.82)), 7, 2), "brass", GOLD, HD)
@piece("face_mask", 700)
def mask(m):
    lobe = lambda p: np.hypot((np.abs(p[:, 0]) - .19) / 1.35, p[:, 1] - Y + .005 - .24 * np.maximum(np.abs(p[:, 0]) - .2, 0)) - .142
    hole = lambda p: np.hypot(np.abs(p[:, 0]) - X, (p[:, 1] - Y) / 1.1) - .094
    f = both(lambda p: np.maximum(HEAD(p) - .034, .007 - HEAD(p)), lobe, lambda p: .05 - p[:, 2], lambda p: -hole(p), k=.012); m.add(sculpt(f, (-.55, 1.33, 0), (.55, 1.80, .6), .028, 380), "felt", "8657C8", HD)
    for s in (-1, 1): rim(m, oval(.100, .110, 14), .012, "brass", GOLD, s, .030, sides=4)
    m.add(facing(slab(outline("star", .055, 5, .5), .010, .005), front(0, 1.655, .034), (0, .1, 1)), "brass", GOLD, HD)
@piece("face_bat_glasses", 700)
def bat_glasses(m):
    half_ = [(0, .026), (.05, .045), (.080, .108), (.19, .118), (.29, .128), (.395, .175), (.405, .075), (.385, .005), (.350, .022), (.322, -.078), (.262, -.092), (.21, -.150), (.155, -.108), (.10, -.112), (.06, -.040), (0, -.020)]
    out = np.array(half_ + [(-x, y) for x, y in half_[-2:0:-1]]); bent = lambda x: np.where(np.abs(x) < .28, np.interp(np.abs(x), np.linspace(0, .28, 8), [front(max(q, .05), Y, .030)[2] for q in np.linspace(0, .28, 8)]), front(.28, Y, .030)[2] - (np.abs(x) - .28) * .62)
    f = lambda p: np.maximum(np.maximum(polygon(out, np.c_[p[:, 0], p[:, 1] - Y]), .098 - np.hypot(np.abs(p[:, 0]) - X, p[:, 1] - Y)), (np.abs(p[:, 2] - bent(p[:, 0])) - .017) * .85) - .003
    m.add(sculpt(f, (-.46, 1.36, .15), (.46, 1.80, .60), .024, 420), "felt", "5C3F92", HD)
    for s in (-1, 1): p = np.array([(s * X + x, Y + y, bent(np.array([s * X + x]))[0] + .016) for x, y in oval(.100, .102, 14)]); m.add(sweep(p, (0, 0, 1), wire(.014, 4), True, 90), "wood", "9A78D8", HD); glint(m, s, size=.75, off=.02)
@piece("face_visor", 700)
def visor(m):
    yaws = np.linspace(-41, 41, 12); pt = lambda yaw, y, off: reach(yaw, np.degrees(np.arctan2(y - 1.66, .47)), off)
    P = np.array([[pt(w, Y + d, o) for d, o in ((-.105, .008), (-.105, .040), (0, .052), (.105, .040), (.105, .008))] for w in yaws]); m.add(sheet(P, False, True, 60, True), "wood", "2B2145", HD)
    for s in (-1, 1):
        p = np.array([pt(w, Y + s * .110, .034) for w in yaws[::1]]); m.add(sweep(p, np.array([facing_of(q) for q in p]), wire(.022, 4), crease=90), "tin", "4FD0E8", HD)
        c = pt(s * 40, Y, .040); m.add(disc(c, .070, .036, (s, 0, .95), 10), "tin", "4FD0E8", HD); m.add(disc(c + np.array([s, 0, .95]) * .024, .036, .014, (s, 0, .95), 8), "glow", "FFE27A", HD)
        for dx, dy in ((-2, -.4), (-1, .6), (0, 1.1), (1, .6), (2, -.4)):
            q = front(s * X + dx * .036, Y - .005 + dy * .036, .056); m.add(facing(_square(.019), q, facing_of(q)), "glow", "7DF3FF", HD)
    p = np.array([reach(w, -13, .044) for w in np.linspace(48, 312, 16)]); m.add(sweep(p, np.array([facing_of(q) for q in p]), tape(.030, .012)), "knit", "2B2145", HD)
def _square(r): return np.array([(-r, -r, 0), (r, -r, 0), (r, r, 0), (-r, r, 0)]), np.tile([0., 0, 1], (4, 1)), np.array([(0, 1, 2), (0, 2, 3)])
@piece("face_snorkel", 700)
def snorkel(m):
    e = oval(.345, .150, 28, 4.2); p = np.array([front(x, Y + y, .042) for x, y in e]); n = np.array([facing_of(q) for q in p]); m.add(sweep(p, n, wire(.036, 6), True, 90), "clay", "EE7238", HD)
    nose = both(ball((0, 1.462, .470), (.082, .088, .085)), lambda p: .008 - HEAD(p), k=.01); m.add(sculpt(nose, (-.12, 1.36, .36), (.12, 1.57, .57), .030, 110), "clay", "D95F2B", HD)
    for x in (-.29, .10): q = [front(x, Y + .02, .020), front(x + .022, Y + .075, .020), front(x + .062, Y + .104, .020)]; m.add(sweep(q, (0, 0, 1), wire(.011, 4), scale=[.4, 1, .4]), "glass", "FFFFFF", HD)
    p = np.array([reach(w, -11, .024) for w in np.linspace(52, 308, 17)]); m.add(sweep(p, np.array([facing_of(q) for q in p]), tape(.032, .014)), "knit", "3B3350", HD)
    for s in (-1, 1): m.add(disc(reach(s * 53, -11, .036), .046, .022, facing_of(reach(s * 53, -11)), 8), "brass", GOLD, HD)
@piece("face_snorkel_tube", 700)
def snorkel_tube(m):
    p = curve([(-.09, 1.325, .500), (-.28, 1.330, .490), (-.46, 1.450, .41), (-.640, 1.58, .22), (-.720, 1.76, -.04), (-.720, 2.02, -.16), (-.69, 2.28, -.20)], 20)
    q, t = crisp(tube(p, [.040, .046], 8), lambda c: pick((c[:, 1] > 2.02) & (c[:, 1] < 2.13), "EE7238", "FFF3E0")); m.add(q, "clay", "EE7238", HD, t)
    m.add(placed(lathe([(.044, -.06), (.066, -.05), (.066, .05), (.050, .062), (.034, .050), (.030, .0), (0, .0)], 12, 45), p[-1], (4, 0, 5)), "clay", "FFF3E0", HD); m.add(dome((-.075, 1.330, .490), (.066, .036, .032), (-.15, 0, 1), 8, 2), "leather", "3B3350", HD)
    for y in (1.86, 1.90): m.add(placed(lathe([(.044, -.016), (.058, 0), (.044, .016)], 8, 80), (-.724, y, -.095)), "knit", "3B3350", HD)
@piece("face_reading", 700)
def reading(m):
    low = Y - .048; lens = [(-.126, .030), (-.105, .044), (0, .046), (.105, .044), (.126, .030)] + [(np.cos(a) * .130, np.sin(a) * .100 + .018) for a in np.radians(np.linspace(-14, -166, 7))]
    for s in (-1, 1):
        rim(m, lens, .020, "wood", "A83250", s, .028, low); m.add(sweep([front(s * X - .085, low - .012, .024), front(s * X - .060, low - .052, .024)], (0, 0, 1), wire(.008, 4)), "glass", "FFFFFF", HD)
        p, _ = onto(HEAD, curve([(s * .325, low + .035, .36), (s * .40, 1.36, .30), (s * .44, 1.25, .16), (s * .40, 1.20, -.02)], 8), .034)
        for k, q in enumerate(p): m.add(egg(q, .028 if k % 3 == 1 else .019, 5, 4), "wood" if k % 3 == 1 else "brass", "4FC0B8" if k % 3 == 1 else GOLD, HD)
    bridge(m, .018, "wood", "A83250", y=low + .030, off=.026); temples(m, .325, low + .040, .015, "wood", "A83250")
@piece("face_carrot", 700)
def carrot(m):
    r = [(0, -.03), (.100, -.02), (.108, .03), (.094, .06), (.099, .075), (.080, .15), (.084, .165), (.063, .23), (.066, .245), (.042, .31), (.044, .322), (.018, .38), (0, .392)]
    v, n, i = lathe(r, 12, 55); v = v + np.c_[.10 * np.maximum(v[:, 1], 0) ** 2, 0 * v[:, 0], .28 * np.maximum(v[:, 1], 0) ** 2]
    m.add(placed((v, n, i), (0, 1.468, .470), (94, 0, 0)), "felt", "F2822F", HD, lambda q: np.outer(np.interp(q[:, 2], [.45, .85], [.95, 1.08]), rgb("F2822F")))
    for z, a, l in ((.545, 60, .05), (.63, -40, .042), (.715, 30, .035), (.60, 170, .045)):
        a = np.radians(a); R = .098 - (z - .47) * .215; d = np.array([np.sin(a), np.cos(a), 0]); s = np.array([np.cos(a), -np.sin(a), 0]); c = np.array([0, 1.468, z]) + d * R; m.add(tube([c - s * l * .8 - d * .012, c + d * .004, c + s * l * .8 - d * .012], [.006, .009, .006], 4), "felt", "B4521C", HD)

# --- Straps: they lie on the shoulders and pass under the arms -------------------------------------------
STRAPS = {"backpack": ((-1, 1), "8A5232"), "quiver": ((1,), "6D3A24"), "wings": ((-1, 1), "F0E0BE")}
def on_cloth(v):
    """Below the arms a strap bends with the belly, on the shoulders with the sleeve it lies on."""
    k = step(.97, 1.08, v[:, 1]); left = v[:, 0] > 0; out = {b: w * (1 - k) for b, w in trunk(v).items()}
    for s, mine in ((1, left), (-1, ~left)):
        for b, w in arm(s)(v).items(): out[b] = out.get(b, 0) + w * k * mine
    return {b: w for b, w in out.items() if np.max(w) > 0}
def straps(m, kind, front_only):
    sides, color = STRAPS[kind]
    for s in sides:
        p = [(s * .17, 1.00, -.33), (s * .20, 1.12, -.22), (s * .228, 1.22, -.04), (s * .225, 1.18, .12), (s * .20, 1.05, .30), (s * .21, .96, .34), (s * .28, .89, .25), (s * .36, .860, .05), (s * .33, .860, -.14), (s * .18, .865, -.32)]
        if kind == "quiver": p = [(-.06, 1.05, -.30), (.09, 1.15, -.20), (.215, 1.22, -.04), (.19, 1.17, .12), (.10, 1.05, .30), (-.05, .955, .34), (-.21, .885, .28), (-.36, .860, .05), (-.33, .87, -.12), (-.20, .90, -.30)]
        if front_only: p = [(p[1][0], 1.16, -.15)] + p[2:8] + [(p[7][0], .860, -.03)]
        q, n = onto(BODY, curve(p, 17 if not front_only else 13), .020); m.add(sweep(q, n, band(.042 if kind != "wings" else .032, .016)), "leather" if kind != "wings" else "felt", color, on_cloth)
        b, bn = onto(BODY, [p[4 if not front_only else 3]], .034)
        if kind == "wings": m.add(facing(slab(outline("heart", .052, steps=12), .014, .008), b[0], bn[0]), "felt", RED, on_cloth)
        else: button(m, b[0], .044 if kind == "backpack" else .055, bn[0], GOLD, "brass", on_cloth, "7E4A2C", 9)
for k_ in STRAPS:
    for f_ in (False, True): piece(f"strap_{k_}{'_front' if f_ else ''}", 700)(lambda m, k=k_, f=f_: straps(m, k, f))

# --- The head comes down on the neck in some poses: nothing worn there may stand higher than this ----------
_R, _A = np.array([0, .1, .2, .25, .3, .35, .4, .45]), np.arange(0, 361, 30)
_LOW = np.array([[115, 114, 115, 116, 118, 121, 126, 132], [115, 114, 116, 118, 120, 123, 128, 135], [115, 115, 117, 119, 122, 126, 131, 139], [115, 115, 116, 118, 121, 125, 130, 137], [115, 113, 114, 116, 118, 121, 125, 131], [115, 113, 113, 114, 116, 118, 122, 127], [115, 112, 112, 113, 115, 118, 121, 125],
                 [115, 113, 113, 114, 116, 118, 122, 127], [115, 113, 114, 116, 118, 121, 125, 131], [115, 114, 115, 117, 119, 122, 127, 133], [115, 113, 114, 116, 118, 121, 125, 130], [115, 113, 114, 115, 117, 120, 124, 130], [115, 114, 115, 116, 118, 121, 126, 132]]) / 100 - .012
def under_head(v):
    r, a = np.hypot(v[:, 0], v[:, 2]), np.degrees(np.arctan2(v[:, 0], v[:, 2])) % 360; k = np.minimum((a // 30).astype(int), 11); t = a / 30 - k; row = _LOW[k] * (1 - t)[:, None] + _LOW[k + 1] * t[:, None]
    j = np.clip(np.searchsorted(_R, r) - 1, 0, 6); u = np.clip((r - _R[j]) / (_R[j + 1] - _R[j]), 0, 1.5); q = np.arange(len(v)); return np.c_[v[:, 0], np.minimum(v[:, 1], row[q, j] * (1 - u) + row[q, j + 1] * u), v[:, 2]]
def lowered(f):
    def g(m):
        f(m)
        for p in m.parts: p["v"] = under_head(p["v"])
    return g
for n_ in [n for n in PIECES if n.startswith(("neck_", "strap_"))]: PIECES[n_] = (lowered(PIECES[n_][0]), PIECES[n_][1])
