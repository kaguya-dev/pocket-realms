"""The forest's bosses. They ride on the skeleton's bones; what flies off or glows by itself is a piece of its own, already in place.
Pivots are in build/craft/foes_forest_pivots.md."""
from foes_forest_paint import *
from foes_forest import add, metal, skull_head, IVORY, NIGHT
import foes_forest
from foes_forest_toys import bead, wash, chipped
from shapes import _len
GOLD, RED, CREAM, TEAL, SKIN_ = "D0922A", "B8342F", "E6CFA0", "1E8C80", "D49A66"
KINDS = {"plush": "felt", "knit": "felt", "wood": "clay", "ceramic": "clay", "tin": "brass"}
class Worn:
    """Gives every part of a boss the forest's look: two tones, wear, warm instead of white."""
    def __init__(self, m): self.raw, self.parts = m, m.parts
    def add(self, mesh_, mat, color, bone="", tint=None, image=None, uv=None):
        if image is not None or mat == "glow": self.raw.add(mesh_, mat, color, bone, tint, image, uv); return self
        mat = KINDS.get(mat, mat); v, n, _ = (np.asarray(x) for x in mesh_); c = tint(v) if tint else np.tile(rgb(color), (len(v), 1)); pale = step(.80, .97, c.min(1)); c = mix(c * .95, rgb("E3CDA4"), .85 * pale)
        hard = mat == "brass"; ny = n[:, 1] * .85 + n[:, 2] * .25; D = c * (.50 if hard else .54) + [.02, 0, .03]; L = c * (.68 if hard else .80) + rgb("FFF0CC") * (.32 if hard else .20)
        out = mix(mix(D, c, step(-.75, .15, ny)), L, step(.30, .95, ny)); out = mix(out, D, (.42 if hard else .28) * step(.05, .75, noise(v, 2.3))); self.raw.add(mesh_, mat, color, bone, lambda _: out); return self
    def lean(self, mesh_, turn, out):
        """Tilts a finished weapon in the fist and pushes it outward; found by trying: it then misses hat and head in every blow and cheer."""
        v, n, i = (np.asarray(x) for x in mesh_); S = SLOT["r"]; M = euler(turn).T; to = lambda p: np.c_[-p[:, 0], p[:, 2], p[:, 1]]; return to((to(v - S) + [0, out, 0]) @ M) + S, to(to(n) @ M), i
def piece_(name, most, tilt=None, out=.16):
    def keep(f):
        def g(m):
            w = Worn(m)
            if tilt: put = w.add; w.add = lambda mesh_, *a, **k: put(w.lean(mesh_, tilt, out), *a, **k)
            f(w)
        piece(name, most)(g); return f
    return keep
def face(m, f, c, base, paint=None, n=760, h=.046, mat="felt"):
    """A head with its own picture: warm cheeks, handled skin."""
    sk = Skin(f, c)
    def P(p, nn, ao): x = wash(p, nn, ao, rgb(base), .56, .22, .30, dirt="5A2430"); return paint(x, p, nn) if paint else x
    sk.put(m, cut(f, n, h), mat, "head", sk.bake(P))
H = lambda *p: np.array(p, float) + HEAD_AT          # a place given from the head bone, as the look scripts do
C = lambda *p: np.array(p, float) + CHEST_AT
def deg(*r): return tuple(np.degrees(r))
def suit(m, sleeve, cuff, glove, trousers, shoe, fat=1.0, trim=GOLD, mat="felt", gloves=330, shoes=300, stripe=None):
    """Arms, hands, legs and shoes of cloth."""
    for s, t in ((1, "l"), (-1, "r")):
        f = fat
        m.add(along([(0, 0), (.095 * f, .01), (.118 * f, .16), (.100 * f, .46), (.096 * f, .54), (.125 * f, .74), (.135 * f, .90), (.11 * f, 1), (0, 1)], (.16 * s, 1.095, 0), (.70 * s, 1.105, 0), 12), mat, sleeve, arm(s), worn(sleeve, NIGHT, .12))
        m.add(placed(hoop(.135 * f, .048 * f, 14, 5), (.70 * s, 1.105, 0), (0, 0, 90)), mat, cuff, f"lowerarm.{t}")
        foes_forest.hand(m.raw, s, t, "leather", glove, .200 * f, gloves)
        m.add(along([(0, 0), (.150 * f, .02), (.155 * f, .3), (.125 * f, .6), (.120 * f, 1), (0, 1)], (.165 * s, .52, 0), (.171 * s, .17, 0), 11), mat, trousers, leg(s), stripe)
        foes_forest.boot(m.raw, s, t, "leather", shoe, "2B1A22", 1.22 * f, shoes)
def shoulders(m, fringe=7, r=.142):
    """Brass epaulettes that ride on the arms, so nothing cuts into them."""
    for s, t in ((1, "l"), (-1, "r")):
        m.add(placed(lathe([(r * 1.0, -.03), (r * 1.1, .0), (r, .05), (r * .6, .095), (0, .11)], 14, 60), (.365 * s, 1.165, 0), (0, 0, -10 * s), (1.1, 1, 1.1)), "brass", GOLD, f"upperarm.{t}")
        for k in range(fringe): a = np.radians(-75 + 150 * k / (fringe - 1)); c = np.array([.365 * s + np.cos(a) * r * 1.13 * s, 1.145, np.sin(a) * r * 1.13]); m.add(along([(0, 0), (.032, .1), (.036, .8), (0, 1)], c, c + (np.cos(a) * .05 * s, -.10, np.sin(a) * .05), 5), "brass", "E0AC48", f"upperarm.{t}")
def bigkey(m, z, y=.973, s=1.9, color=GOLD, plate=True):
    m.add(along([(0, 0), (.065 * s, 0), (.065 * s, 1), (0, 1)], (0, y, z + .44 * s), (0, y, z - .04 * s), 10, 50), "brass", color, "chest"); m.add(disc((0, y, z - .03 * s), (0, 0, 1), .10 * s, .06 * s, 14), "brass", color, "chest")
    for x in (-1, 1): m.add(hoop(.150 * s, .060 * s, 18, 7, (.205 * s * x, y, z - .03 * s), (90, 0, 0)), "brass", color, "chest")
    if plate: m.add(disc((0, y, z + .17 * s), (0, 0, 1), .095 * s, .022 * s, 12), "brass", color, "chest")
def sheet(P, cols, rows, thick=.03):
    """Thick cloth with a crisp colour per cell. P(u, v) -> place; returns mesh parts for m.add: (mesh, tint)."""
    V, N, I, out = [], [], [], None
    e = 1e-3
    for a in range(cols):
        for b in range(rows):
            for side in (1, -1):
                base = len(V)
                for u, v in ((a, b), (a + 1, b), (a + 1, b + 1), (a, b + 1)):
                    u, v = u / cols, v / rows; p = np.array(P(u, v)); n = np.cross(np.array(P(u + e, v)) - np.array(P(u - e, v)), np.array(P(u, v + e)) - np.array(P(u, v - e))); n /= max(np.linalg.norm(n), 1e-12)
                    V.append(p + n * side * thick / 2); N.append(n * side)
                I += [(base, base + 1, base + 2), (base, base + 2, base + 3)] if side > 0 else [(base, base + 2, base + 1), (base, base + 3, base + 2)]
    return np.array(V), np.array(N), np.array(I)
def cells(cols, rows, color):
    c = np.array([rgb(color(a, b)) for a in range(cols) for b in range(rows) for _ in range(8)]); return lambda v: c
def brows(m, y, z, x0, x1, tilt, color, r=.055, bone_="head", mat="felt"):
    for s in (1, -1): m.add(placed(lathe([(0, -1), (.6, -.8), (1, -.2), (.95, .3), (.5, .85), (0, 1)], 8, 85), ((x0 + x1) / 2 * s, y, z), (0, 12 * s, 90 * s + tilt * s), (r, (x1 - x0) / 2, r * .8)), mat, color, bone_)

# --- The Grand Winder --------------------------------------------------------------------------------------------
@piece_("boss_winder", 9900)
def winder(m):
    skull_head(m.raw, 1500, GOLD, "A84E00", gold=1); metal(m.raw, placed(hoop(.150, .030, 18, 6), (-.188, 1.650, .445), (84, -14, 0)), "head", GOLD)
    body = pear(1, .95)
    m.add(placed(fluted(PEAR, 26, lambda a, y, r: .007 * np.cos(a * 13) * (r > .2), 70), scale=(1, 1, .95)), "wood", RED, trunk, fade("BE3A36", "8E2430", .55, 1.1))
    m.add(hoop(.412, .040, 26, 5, (0, .60, 0), sz=.95, tall=1.3), "brass", GOLD, trunk); m.add(hoop(.375, .030, 24, 5, (0, .765, 0), sz=.95, tall=1.3), "brass", GOLD, trunk); m.add(hoop(.19, .045, 18, 5, (0, 1.17, 0), sz=.95), "brass", GOLD, "chest")
    q, nn = lay(body, (0, .965, 1)); K = lambda x, z=0: facing(placed(x, (0, 0, z)), q, nn); up = lambda h, r: along([(0, 0), (r * .96, 0), (r, .4), (r * .93, 1), (0, 1)], (0, 0, -.06), (0, 0, h), 22, 50)        # the clock that went quiet
    m.add(K(up(.028, .185)), "brass", GOLD, "chest"); m.add(K(up(.036, .150)), "wood", "E6D2A8", "chest")
    for k in range(12): a = np.radians(30 * k); m.add(K(pad(.018, .040 if k % 3 == 0 else .022, .010, .003, (np.sin(a) * .122, np.cos(a) * .122, .040), (0, 0, -30 * k))), "wood", NIGHT, "chest")
    m.add(K(placed(slab([(-.014, -.02), (.014, -.02), (.020, .05), (0, .09), (-.020, .05)], .006, .002), (0, 0, .046), (0, 0, 55))), "wood", NIGHT, "chest"); m.add(K(placed(slab([(-.010, -.02), (.010, -.02), (.015, .08), (0, .12), (-.015, .08)], .006, .002), (0, 0, .054), (0, 0, -8))), "wood", RED, "chest"); m.add(K(knob((0, 0, .058), (.022, .022, .014), 8, 4)), "brass", GOLD, "chest")
    shoulders(m)
    W = dict(deep=.48, high=.35, wear=.3); r_ = m.raw
    for s, t in ((1, "l"), (-1, "r")):
        add(r_, bone((.20 * s, 1.105, 0), (.43 * s, 1.107, -.012), .078, .112, 9), "clay", IVORY, f"upperarm.{t}", **W); add(r_, bone((.47 * s, 1.107, -.012), (.70 * s, 1.107, 0), .080, .112, 9), "clay", IVORY, f"lowerarm.{t}", **W); metal(r_, disc((.452 * s, 1.107, -.012), (0, 0, 1), .080, .105, 11), f"lowerarm.{t}", GOLD)
        C_ = along([(.115, 0), (.125, .02), (.185, .95), (.172, 1), (.12, .9)], (.54 * s, 1.107, 0), (.73 * s, 1.107, 0), 14); m.add(C_, "felt", RED, f"lowerarm.{t}"); m.add(placed(hoop(.176, .040, 16, 5), (.725 * s, 1.107, 0), (0, 0, 90)), "felt", CREAM, f"lowerarm.{t}"); foes_forest.hand(r_, s, t, "clay", IVORY, .205, 340, **W)
        add(r_, bone((.165 * s, .47, 0), (.172 * s, .20, 0), .092, .118, 9), "clay", IVORY, leg(s), **W); foes_forest.boot(r_, s, t, "felt", "7A2030", "2B1A22", 1.30, 320)
    U = hoop(.265, .105, 26, 7, (0, 1.150, 0), (6, 0, 0), wob=lambda a, b: .16 * np.sin(a * 9) + .08 * np.sin(b * 3 + a * 4)); add(r_, U, "felt", CREAM, "chest", extra=lambda v: .95 * step(.55, .80, np.sin(np.arctan2(v[:, 0], v[:, 2]) * 7) * np.sin(v[:, 1] * 40)))        # moth-eaten ermine
    stache = twin(join(lock([(.02, 1.505, .510), (.15, 1.490, .540), (.33, 1.480, .47), (.47, 1.575, .36), (.45, 1.69, .33)], [.034, .056, .058, .044, .026], steps=9), k=.02))
    m.add(cut(stache, 420, .032), "felt", "5B2C6B", "head", lambda v: mix(np.tile(rgb("5E3276"), (len(v), 1)), rgb("2E1640"), .5 * step(.1, .9, np.sin(v[:, 1] * 95 - np.abs(v[:, 0]) * 70))))
CROWN = dict(by=H(0, .86, -.02), turn=deg(-.06, 0, .1))
@piece_("boss_winder_crown", 900)
def crown(m):
    m.add(placed(lathe([(.39, -.17), (.445, -.17), (.455, -.13), (.415, -.07), (.41, .06), (.445, .10), (.40, .11), (.37, .0)], 24, 45), **CROWN), "brass", GOLD, "head")
    m.add(placed(lathe([(.38, .03), (.36, .12), (.24, .20), (0, .22)], 18, 70), **CROWN), "felt", RED, "head", fade("B02C3C", "741A2C", 2.1, 2.3))
    for k in range(6):
        a = k * np.pi / 3; o = np.array([np.sin(a), 0, np.cos(a)]); m.add(placed(along([(0, 0), (.19, 0), (.135, .35), (.06, .85), (.03, 1), (0, 1)], o * .385 + (0, .0, 0), o * .44 + (0, .36, 0), 9, 70), **CROWN), "brass", GOLD, "head")
@piece_("boss_winder_gems", 520)
def gems(m):
    for k in range(6):
        a = k * np.pi / 3; m.add(placed(knob((np.sin(a) * .44, .40, np.cos(a) * .44), .085, 9, 5), **CROWN), "glow", "075E57" if k % 2 else "7A0C18", "head")
@piece_("boss_winder_mallet", 900, (8, 0, -20))
def mallet(m):
    m.add(held(along([(0, 0), (.09, .01), (.105, .05), (.06, .10), (.065, .5), (.06, .97), (0, 1)], (0, -.38, 0), (0, 1.0, 0), 10)), "wood", "8E4E24", "handslot.r", worn("8E4E24", "5A2C14"))
    A = lambda prof, a, b, n=20, cr=50: held(along(prof, (0, 1.2, a + .07), (0, 1.2, b + .07), n, cr))
    m.add(A([(0, 0), (.30, 0), (.335, .25), (.345, .5), (.335, .75), (.30, 1), (0, 1)], -.29, .29), "wood", TEAL, "handslot.r", worn(TEAL, "11776F", .4))
    for z in (-.31, .31): m.add(A([(0, 0), (.34, 0), (.385, .2), (.385, .8), (.34, 1), (0, 1)], z - .07, z + .07), "brass", GOLD, "handslot.r"); m.add(A([(0, 0), (.22, 0), (.20, 1), (0, 1)], z + np.sign(z) * .065, z + np.sign(z) * .085, 16) if z > 0 else A([(0, 0), (.20, 0), (.22, 1), (0, 1)], z - .085, z - .065, 16), "wood", CREAM, "handslot.r")
    m.add(A([(.345, 0), (.36, .1), (.36, .9), (.345, 1)], -.05, .05, 20, 80), "wood", CREAM, "handslot.r")
@piece_("boss_winder_key", 900)
def wkey(m): bigkey(m, -1.2)

# --- Sergeant Rattatat -----------------------------------------------------------------------------------------------
COAT, PLUM = "2B55B0", "43205E"
@piece_("boss_drummer", 9300)
def drummer(m):
    suit(m, COAT, GOLD, CREAM, CREAM, PLUM, 1.0)
    body = pear(1, .88); coat = [(0, .42), (.36, .42), (.41, .44)] + PEAR[3:]
    m.add(placed(lathe(coat, 22, 60), scale=(1, 1, .88)), "felt", COAT, trunk, fade("3364C8", "21428E", .4, 1.1)); m.add(hoop(.405, .032, 22, 5, (0, .455, 0), sz=.88), "brass", GOLD, trunk); m.add(hoop(.185, .045, 14, 5, (0, 1.18, 0)), "brass", GOLD, "chest")
    for s in (1, -1):
        pts = [lay(grow(body, .012), ((.17 - .36 * a) * s, 1.13 - .50 * a, 1))[0] for a in np.linspace(0, 1, 8)]; m.add(tube(np.array(pts), [.050], 6, flat=.45, crease=80), "felt", CREAM, "chest")
    shoulders(m, 5)
    tilt = 10; at = np.array([0, .41, .80]); D = lambda q: placed(q, at, (tilt, 0, 0))        # the drum on his belly
    m.add(D(lathe([(0, -.17), (.34, -.16), (.36, .0), (.34, .16)], 22, 60)), "wood", RED, "chest", worn(RED, "9A1F30", .35))
    for y in (-.15, .15): m.add(D(lathe([(.34, y - .04), (.39, y - .03), (.39, y + .03), (.34, y + .04)], 22, 50)), "brass", GOLD, "chest")
    m.add(D(lathe([(.35, .175), (.31, .190), (0, .195)], 22, 60)), "wood", CREAM, "chest"); m.add(D(placed(slab(outline("star", .16, inner=.5), .006, .002), (0, .20, 0), (-90, 0, 0))), "wood", GOLD, "chest")
    for k in range(12): a0, a1 = 2 * np.pi * k / 12, 2 * np.pi * (k + 1) / 12; u = 1 if k % 2 else -1; m.add(D(tube(np.array([(np.sin(a0) * .368, -.12 * u, np.cos(a0) * .368), (np.sin(a1) * .368, .12 * u, np.cos(a1) * .368)]), [.018], 4, crease=95)), "felt", CREAM, "chest")
    for x in (-.20, .20): m.add(tube(np.array([lay(body, (x, .66, 1))[0] - (0, 0, .02), (x * 1.05, .635, .44), (x * 1.1, .575, .50)]), [.030], 5, crease=80), "felt", CREAM, "chest")        # the drum hangs on two straps
    # the flag on his back
    m.add(along([(0, 0), (.04, 0), (.036, 1), (0, 1)], C(.17, -.30, -.36), C(.57, 1.56, -.62), 7), "wood", "8E4E24", "chest"); m.add(knob(C(.58, 1.60, -.62), .095, 9, 5), "brass", GOLD, "chest")
    f = lambda u, v: tuple(C(.53 + u * .98 - v * .06, 1.50 - (v * .66 * (1 - u) + (.33) * u * (.55 + .9 * v)), -.62 + np.sin(u * 6) * .08)); m.add(sheet(f, 8, 2), "felt", RED, "chest", cells(8, 2, lambda a, b: RED if (a // 2) % 2 == 0 else CREAM))
    # a nutcracker's face
    hd = join(ball(H(0, .43, 0), (.480, .455, .450)), box(H(0, .135, .14), (.235, .13, .26), .07), twin(ball(H(.28, .28, .24), (.15, .12, .15))), k=.07); maw = box(H(0, .085, .44), (.185, .092, .20), .03); f = carve(hd, maw, k=.012)
    def wood(c, p, n):
        c = mix(c, rgb(SKIN_) * .62, .45 * step(.55, .95, np.sin(p[:, 0] * 34 + 2.2 * np.sin(p[:, 1] * 5) + 1.5 * noise(p, 1.2)))); c = mix(c, rgb("B8442F"), .75 * np.max([step(.105, .070, _len((p - H(.300 * s, .335, .37)) * [1, 1.1, .5])) for s in (-1, 1)], 0)); split = np.array([lay(hd, (x, y, 1.5))[0] for x, y in ((-.33, 2.0), (-.29, 1.90), (-.33, 1.83), (-.28, 1.76))]); k = line(p, split); c = mix(c, rgb("F0C594"), .7 * step(.028, .018, k)); c = mix(c, rgb("4A2620"), step(.013, .008, k)); return mix(c, rgb("2A1018"), step(.012, -.008, maw(p)))
    face(m.raw, f, H(0, .40, 0), SKIN_, wood, 900, .044, "clay"); bead(m.raw, hd, .185, H(0, .515, 0)[1], .062, 1.25, bone_="head", lift=.016)
    wig = [ball(H(np.sin(a) * .455, .30 + .06 * np.cos(k * 2.0), -.02 + np.cos(a) * .420), .150) for k, a in enumerate(np.radians(np.linspace(82, 278, 8)))] + [ball(H(np.sin(a) * .43, .09 + .02 * (k % 2), -.04 + np.cos(a) * .37), .115) for k, a in enumerate(np.radians(np.linspace(100, 260, 6)))]
    m.add(cut(join(*wig, k=.02), 620, .045), "felt", CREAM, "head", lambda v: mix(np.tile(rgb(CREAM), (len(v), 1)), rgb("A98C5E"), .6 * step(.0, .9, np.sin(v[:, 1] * 60 + np.arctan2(v[:, 0], v[:, 2]) * 6))))
    for k, x in enumerate((-.135, -.045, .045, .135)): T = pad(.080, .092, .06, .016, H(x, .128, .405)); add(m.raw, T, "clay", "DFC795", "head", extra=lambda v: .7 * step(H(0, .14, 0)[1], H(0, .18, 0)[1], v[:, 1])); T = pad(.080, .062, .06, .014, H(x, .030, .395)); add(m.raw, T, "clay", "C9AC78", "head")
    m.add(cut(both(join(box(H(0, -.045, .27), (.205, .062, .185), .035), k=.01), lambda p: p[:, 1] - H(0, .012, 0)[1], k=.015), 150, .045), "wood", "C08450", "head")        # the jaw is its own block, hung on two pins
    for x in (-1, 1): metal(m.raw, disc(H(.222 * x, -.015, .20), (x, 0, 0), .040, .025, 9), "head", GOLD)
    m.add(knob(H(0, .37, .47), (.095, .080, .095), 10, 6), "wood", "C24A36", "head")
    stache = twin(lock([H(.0, .275, .47), H(.15, .235, .52), H(.31, .30, .45), H(.41, .42, .36)], [.055, .078, .055, .022], steps=7)); m.add(cut(stache, 260, .034), "felt", PLUM, "head")
    brows(m, H(0, .618, 0)[1], .425, .06, .31, -24, PLUM, .060); m.add(cut(join(ball(H(0, -.13, .40), (.105, .10, .07)), ball(H(0, -.23, .40), (.05, .09, .04)), k=.05), 110, .045), "felt", CREAM, "head")
HAT = dict(by=H(0, .66, -.02), turn=deg(-.08, 0, .05))
@piece_("boss_drummer_hat", 1500)
def bearskin(m):
    P = lambda q: placed(q, **HAT)
    m.add(P(lathe([(.42, -.10), (.445, -.06), (.44, .30), (.505, .82), (.47, .875), (0, .89)], 22, 50)), "felt", PLUM, "head", lambda v: mix(fade("5A3080", "361850", 2.0, 2.9)(v), rgb("241038"), .5 * step(.1, .9, np.sin(v[:, 1] * 46 + 2 * np.sin(np.arctan2(v[:, 0], v[:, 2]) * 9)))))
    for y, r in ((.02, .455), (.83, .515)): m.add(P(hoop(r, .036, 22, 5, (0, y, 0), tall=1.7)), "brass", GOLD, "head")
    m.add(P(cut(both(ball((0, -.02, .27), (.42, .10, .42)), grow(ball((0, -.09, .27), (.40, .10, .40)), 0) if False else half((0, -.05, 0), (0, -1, -.1))), 150, .05)), "clay", "2E1640", "head")
    for x in (-1, 1): m.add(P(tube(np.array([(.46 * x, .72, .10), (.34 * x, .50, .385), (.0, .30, .51)]), [.032], 5, 8, crease=80)), "brass", "E0AC48", "head")
    for k in range(4): r = .215 - k * .028; m.add(P(knob((0, .98 + k * .20, .20 + k * .035), (r, r * .92, r), 10, 6)), "plush", RED if k % 2 == 0 else CREAM, "head")
@piece_("boss_drummer_star", 260)
def dstar(m):
    m.add(placed(placed(slab(outline("star", .19, inner=.55), .035, .015, .02), (0, .40, .50), (-4, 0, 0)), **HAT), "brass", GOLD, "head"); m.add(placed(knob((0, .40, .55), (.075, .075, .05), 10, 5), **HAT), "glow", "7A0C18", "head")
def stick(m, t):
    lean = (0, 0, 0) if t == "r" else (60, 0, 0); held = lambda q, t: globals()["held"](q, t, lean)        # the left one points outward: with both hands on one side they would cross
    m.add(held(along([(0, 0), (.075, .02), (.08, .06), (.05, .10), (.062, .5), (.05, 1), (0, 1)], (0, -.16, 0), (0, .95, 0), 9), t), "wood", "C98A4E", f"handslot.{t}")
    m.add(held(knob((0, 1.08, 0), .25, 14, 8), t), "plush", CREAM, f"handslot.{t}"); m.add(held(hoop(.236, .050, 16, 5, (0, 1.08, 0)), t), "felt", RED, f"handslot.{t}")
@piece_("boss_drummer_mallet", 560, (16, 0, -20))
def dr(m): stick(m, "r")
@piece_("boss_drummer_mallet_left", 560)
def dl(m): stick(m, "l")
@piece_("boss_drummer_key", 900)
def dkey(m): bigkey(m, -1.2)

# --- Captain Bubblebeard ---------------------------------------------------------------------------------------------------
NAVY, FOAM, SILVER, DUCK = "1F5F86", "CFE3E4", "9AA8B6", "E0A620"
@piece_("boss_pirate", 9700)
def pirate(m):
    suit(m, NAVY, GOLD, "CC8456", CREAM, "4A2338", 1.12)
    P_ = np.array(PEAR); w = lambda y: float(np.interp(y, P_[3:9, 1], P_[3:9, 0])) if y > .63 else .40; ys = np.linspace(.42, 1.14, 8); Z = lambda q: placed(q, scale=(.95, 1, .93))
    m.add(Z(lathe([(0, .39), (.36, .40), (w(ys[0]), ys[0])], 20, 60)), "felt", CREAM, trunk)
    for k in range(7): a, b = ys[k], ys[k + 1]; m.add(Z(lathe([(w(a), a), (w((a + b) / 2) + .008, (a + b) / 2), (w(b), b)], 20, 180)), "felt", RED if k % 2 else CREAM, trunk)
    m.add(Z(lathe([(w(ys[7]), ys[7]), (.15, 1.19), (0, 1.20)], 20, 60)), "felt", RED, trunk)
    ry, rr = [.29, .42, .55, .65, .74, .85, .96, 1.06, 1.18], [.515, .475, .44, .425, .405, .355, .295, .262, .225]
    def coat(u, v): y = 1.18 - max(v, 0) * .89; a = (u - .5) * (4.7 - .5 * v) + np.pi; r = np.interp(y, ry, rr) + .016 * np.sin(u * 40) * max(v, 0); return (np.sin(a) * r, y, np.cos(a) * r * (1.0 + .10 * max(v, 0)))
    g = lambda u, v: coat(1 - u, v)
    m.add(sheet(g, 20, 7, .04), "felt", NAVY, trunk, lambda v: rgb("25709E") * np.ones((len(v), 1)) * (.80 + .25 * step(.3, 1.2, v[:, 1]))[:, None])
    u = np.linspace(0, 1, 25); m.add(tube(np.array([g(x, 1) for x in u]), [.040], 5, crease=80), "brass", GOLD, trunk)
    for e in (0, 1): m.add(tube(np.array([g(e, x) for x in np.linspace(0, 1, 9)]), [.032], 5, crease=80), "brass", GOLD, trunk)
    m.add(hoop(.395, .028, 22, 5, (0, .60, .0), sz=.93, tall=2.0), "leather", "6A3324", trunk); m.add(cut(carve(box((0, .60, .412), (.12, .095, .03), .02), box((0, .60, .44), (.065, .045, .08), .01)), 130, .03), "brass", GOLD, "spine")
    shoulders(m, 5)
    hd = join(ball(H(0, .44, 0), (.490, .445, .445)), twin(ball(H(.30, .36, .24), (.13, .11, .14))), k=.06); scar = np.array([lay(hd, (x, y, 1.5))[0] for x, y in ((.31, 1.94), (.28, 1.86), (.30, 1.70), (.27, 1.62))])
    def tan(c, p, n): c = mix(c, rgb("B84A36"), .6 * np.max([step(.17, .05, _len(p - H(.31 * s, .355, .34))) for s in (-1, 1)], 0)); c = mix(c, rgb("F0B890"), step(.018, .012, line(p, scar))); return c
    face(m.raw, hd, H(0, .43, 0), "CC8456", tan, 640, .05); m.add(knob(H(0, .39, .47), (.140, .115, .12), 11, 6), "felt", "B8503A", "head"); bead(m.raw, hd, .185, H(0, .545, 0)[1], .062, 1.25, mat="leather", bone_="head", lift=.014)
    cloth = both(grow(hd, .030), lambda p: H(0, .655, 0)[1] - .36 * step(.22, -.30, p[:, 2]) - p[:, 1], k=.02); knot = H(-.10, .30, -.47); cloth = join(cloth, ball(knot, (.085, .075, .07)), lock([knot, knot + [-.10, -.10, -.07], knot + [-.15, -.27, -.05]], [.05, .075, .055], flat=((0, 0, 1), .45), steps=5), lock([knot, knot + [.07, -.12, -.08], knot + [.06, -.30, -.09]], [.05, .075, .055], flat=((0, 0, 1), .45), steps=5), k=.02)
    m.add(cut(cloth, 620, .05), "felt", RED, "head", lambda v: mix(np.tile(rgb(RED), (len(v), 1)), rgb("E6CFA0"), step(.72, .80, np.sin(np.arctan2(v[:, 0], v[:, 2]) * 11) * np.sin(v[:, 1] * 38))))
    foam = [(0, .04, .36, .225), (-.22, .07, .33, .19), (.22, .07, .33, .19), (-.39, .20, .20, .165), (.39, .20, .20, .165), (-.13, -.07, .38, .165), (.14, -.06, .38, .16), (.0, -.15, .37, .115), (-.455, .37, .05, .12), (.455, .37, .05, .12), (-.29, .0, .34, .115), (.30, .0, .34, .11), (.13, .235, .43, .105), (-.13, .235, .43, .105), (.29, .27, .37, .08), (-.29, .27, .37, .08)]
    m.add(cut(join(*[ball(H(*b[:3]), b[3]) for b in foam], k=.014), 1150, .036), "plush", FOAM, "head", lambda v: rgb(FOAM) + (rgb("5FA9C8") - rgb(FOAM)) * (np.maximum(step(1.42, .85, v[:, 1]) * .9, .5 * step(.2, .8, noise(v, 3))))[:, None])
    for q, r in ((H(.44, .05, .34), .05), (H(-.30, -.12, .42), .045), (H(.15, -.19, .47), .038)): m.add(knob(q, r, 8, 5), "plush", "BDEBFA", "head")
    m.add(knob(H(-.175, .545, .41), (.135, .12, .055), 10, 5, (0, -22, 0)), "leather", NIGHT, "head"); m.add(placed(hoop(.462, .022, 20, 4, sz=.93), H(0, .585, 0), (0, 0, 9)), "leather", NIGHT, "head")
    brows(m, H(0, .715, 0)[1], .40, .07, .30, -22, FOAM, .06, mat="plush")
PH = dict(by=H(0, .74, -.03), turn=deg(-.12, 0, .08))
@piece_("boss_pirate_hat", 1500)
def tricorn(m):
    P = lambda q: placed(q, **PH)
    m.add(P(lathe([(.45, -.06), (.47, .02), (.44, .22), (.33, .38), (0, .44)], 20, 70)), "felt", "1B5A86", "head")
    def brim(u, v): a = 2 * np.pi * u; c = .5 - .5 * np.cos(3 * a + np.pi) if False else .5 + .5 * np.cos(a * 3 + np.pi); r = .43 + (.30 + .36 * c) * v; return (np.sin(a) * r, v * (.50 - .36 * c) + .0, np.cos(a) * r)
    m.add(P(sheet(brim, 30, 3, .05)), "felt", NAVY, "head", lambda v: np.tile(rgb("25709E"), (len(v), 1)) * (.78 + .3 * step(.45, 1.0, np.hypot(v[:, 0], v[:, 2])))[:, None])
    u = np.linspace(0, 1, 37); m.add(P(tube(np.array([brim(x, 1) for x in u]), [.045], 5, crease=80)), "brass", GOLD, "head")
    d = np.array([0, .545, .0])        # the duck, on top where every bath can see it
    duck = join(ball(d + (0, -.01, 0), (.19, .165, .25)), ball(d + (0, .22, .12), .165), pill(d + (0, .06, -.18), d + (0, .17, -.31), .085, .03), k=.05); m.add(P(cut(duck, 330, .045)), "felt", DUCK, "head", fade("EDBE38", "C98A14", 2.45, 2.65))
    m.add(P(knob(d + (0, .19, .29), (.095, .035, .085), 8, 4)), "felt", "FF7A1F", "head")
    for x in (-1, 1): m.add(P(knob(d + (.075 * x, .265, .255), (.030, .036, .02), 6, 4)), "felt", NIGHT, "head"); m.add(P(knob(d + (.175 * x, .02, -.03), (.035, .085, .14), 8, 4)), "felt", "F2B21A", "head")
@piece_("boss_pirate_badge", 420)
def badge(m):
    P = lambda q: placed(placed(q, (0, .28, .70), (-24, 0, 0)), **PH)        # a bath duck's skull: round, with a bill
    m.add(P(knob((0, .02, 0), (.165, .155, .05), 14, 6)), "clay", "E6D2A8", "head"); m.add(P(pad(.15, .10, .07, .02, (0, -.13, 0))), "clay", "E6D2A8", "head")
    for x in (-1, 1): m.add(P(knob((.062 * x, .03, .045), (.045, .052, .022), 9, 4)), "glow", "8E3A00", "head"); m.add(P(placed(along([(0, 0), (.026, .05), (.026, .95), (0, 1)], (-.23 * x, -.20, -.03), (.23 * x, .02 - .10, -.03), 6))), "clay", "E6D2A8", "head")
def anchor(m, bone_="handslot.r", put=lambda q: held(placed(q, scale=.85), turn=(0, 135, 0))):        # flat side up and down, so the flukes pass beside the hat
    A = lambda prof, a, b, n=9: put(along(prof, a, b, n)); R = .45
    m.add(A([(0, 0), (.098, .02), (.088, .5), (.115, .97), (0, 1)], (0, -.30, 0), (0, 1.36, 0)), "tin", SILVER, bone_); m.add(put(placed(hoop(.145, .048, 16, 6), (0, -.43, 0), (0, 0, 90))), "brass", GOLD, bone_)
    m.add(A([(0, 0), (.075, .02), (.055, .1), (.065, .5), (.055, .9), (.075, .98), (0, 1)], (0, .26, -.20), (0, .26, .20)), "wood", "8E4E24", bone_)
    a = np.radians(np.linspace(-74, 74, 11)); m.add(put(tube(np.c_[0 * a, .89 + np.cos(a) * R, np.sin(a) * R], [.088, .145, .088], 8, crease=80)), "tin", SILVER, bone_)
    for z in (-1, 1): m.add(put(placed(slab([(.0, .20), (-.20, -.10), (0, -.03), (.20, -.10)], .055, .02), (0, .90, R * z), (0, 90, 0))), "tin", "B9C3CE", bone_)
    m.add(put(placed(hoop(.105, .034, 12, 5, tall=1.8), (0, .44, 0), (0, 0, 14))), "felt", RED, bone_)
@piece_("boss_pirate_mallet", 900, (4, 0, -30), .20)
def panchor(m): anchor(m)
@piece_("boss_pirate_hook", 460)
def hook(m):
    m.add(held(lathe([(0, -.10), (.19, -.10), (.21, -.06), (.16, .10), (.10, .14), (0, .15)], 14, 50), "l"), "brass", GOLD, "handslot.l")
    a = np.linspace(-.4, 3.3, 11); p = np.r_[[(0, .10, 0), (0, .24, 0)], np.c_[.19 - np.cos(a) * .19, .42 + np.sin(a) * .19, 0 * a][1:]]; m.add(held(placed(tube(p, [.062, .062, .058, .02], 7, crease=80), turn=(0, 90, 0)), "l"), "tin", "B9C3CE", "handslot.l")
@piece_("boss_pirate_key", 900)
def pkey(m): bigkey(m, -1.2)

# --- Chef Flapjack ------------------------------------------------------------------------------------------------------------
WHITE, CSKIN, ORANGE, PAN, CAKE, SYRUP = "E4D3B2", "D8946A", "D06A1E", "4A4258", "C9852E", "7A2E0E"
@piece_("boss_chef", 9400)
def chef(m):
    suit(m, WHITE, ORANGE, CSKIN, "42529A", "5B2A46", 1.08, WHITE)
    B = join(ball((0, .655, .0), (.430, .255, .365)), ball((0, .93, 0), (.265, .28, .255)), k=.11); m.add(cut(B, 560, .06), "felt", WHITE, trunk, fade(WHITE, "C4AE8A", .4, .8))
    gx = np.linspace(-1, 1, 9); gy = np.linspace(0, 1, 8); grid = {}
    for a, x in enumerate(gx):
        for b, y in enumerate(gy): t = x * (.62 + .45 * np.sin(y * np.pi * .8)); grid[a, b] = lay(grow(B, .022), (np.sin(t) * 1.5, .98 - y * .50, np.cos(t) * 1.5 + .03), (-np.sin(t), 0, -np.cos(t)))[0]
    def apron(u, v):        # lies on the belly
        a, b = np.clip(u, 0, 1) * 8, np.clip(v, 0, 1) * 7; i, j = min(int(a), 7), min(int(b), 6); a -= i; b -= j; return (grid[i, j] * (1 - a) + grid[i + 1, j] * a) * (1 - b) + (grid[i, j + 1] * (1 - a) + grid[i + 1, j + 1] * a) * b
    AV, AN, AI = sheet(lambda u, v: apron(u, 1 - v), 8, 7, .03); out = slope(B, AV); side = np.where((AN * out).sum(1) > 0, 1, -1); m.add((AV, out * side[:, None], AI), "felt", ORANGE, trunk, cells(8, 7, lambda a, b: "6E2E14" if (a, b) in ((2, 4), (5, 2)) else ORANGE if (a + b) % 2 == 0 else "E8C98C"))
    e = [apron(0, v) for v in np.linspace(0, 1, 8)] + [apron(u, 1) for u in np.linspace(0, 1, 9)][1:] + [apron(1, v) for v in np.linspace(1, 0, 8)][1:]; m.add(tube(np.array(e), [.028], 5, crease=80), "felt", "FFF3DC", trunk)
    m.add(hoop(.185, .060, 16, 6, (0, 1.150, .0), wob=lambda a, b: .08 * np.sin(a * 8)), "felt", RED, "chest"); knot = join(ball((0, 1.125, .245), .066), twin(ball((.115, 1.105, .25), (.095, .06, .048))), k=.03); m.add(cut(knot, 170, .035), "felt", RED, "chest")
    for k in range(5): m.add(placed(lathe([(0, -.09), (.40, -.085), (.455, -.03), (.455, .03), (.40, .085), (0, .09)], 16, 60), C(np.sin(k * 2.) * .05, -.50 + k * .195, -.93 + np.cos(k * 2.6) * .03), (np.sin(k * 3) * 3, 0, np.cos(k * 5) * 3)), "felt", CAKE, "chest", lambda v: rgb("9A5420") + (rgb("E0A450") - rgb("9A5420")) * step(.44, .36, np.hypot(v[:, 0], v[:, 2] + .93))[:, None])
    syrup = join(ball(C(0, .39, -.93), (.37, .07, .37)), *[pill(C(np.sin(a) * .36, .385, -.93 + np.cos(a) * .36), C(np.sin(a) * .465, .385 - l, -.93 + np.cos(a) * .465), .06, .065) for a, l in ((.5, .30), (2.1, .42), (3.3, .24), (4.4, .46), (5.4, .20))], k=.05); m.add(cut(syrup, 420, .045), "ceramic", SYRUP, "chest")
    m.add(pad(.25, .25, .15, .03, C(0, .525, -.93), (-90, 28, 0)), "felt", "E8C040", "chest")
    hd = join(ball(H(0, .43, 0), (.515, .455, .455)), ball(H(0, .10, .22), (.290, .16, .21)), twin(ball(H(.31, .31, .22), (.16, .13, .16))), k=.06); maw = ball(H(0, .085, .47), (.150, .075, .15)); f = carve(hd, maw, k=.02)
    def cook(c, p, n): c = mix(c, rgb("C04A34"), .6 * np.max([step(.17, .05, _len(p - H(.34 * s, .33, .34))) for s in (-1, 1)], 0)); c = mix(c, rgb("EFE2C8"), .8 * step(.10, .06, _len(p - lay(hd, (-.33, 1.93, 1.5))[0]) + .03 * noise(p, 9))); c = mix(c, rgb("8A5A44"), .30 * step(1.42, 1.32, p[:, 1]) * step(.0, .3, p[:, 2])); return mix(c, rgb("3A0E1C"), step(.012, -.008, maw(p)))
    face(m.raw, f, H(0, .40, 0), CSKIN, cook, 900, .046); bead(m.raw, hd, .185, H(0, .525, 0)[1], .062, 1.25, mat="leather", bone_="head", lift=.014)
    tufts = twin(join(*[ball(H(.455 - .03 * k, .50 - .13 * k, -.03 - .10 * k), .115 - .012 * k) for k in range(4)], lock([H(.46, .42, .02), H(.57, .40, .0), H(.62, .52, -.03)], [.075, .055, .02], steps=5), k=.03)); nape = join(*[ball(H(np.sin(a) * .40, .20 + .03 * np.cos(k * 3), -.03 - abs(np.cos(a)) * .36), .115) for k, a in enumerate(np.radians(np.linspace(115, 245, 6)))], k=.03); m.add(cut(join(tufts, nape, k=.03), 620, .045), "felt", "4B2446", "head")
    for k, x in enumerate((-.062, .004, .068)): T = fang(H(x, .165, .395), H(x, .075 + .012 * k, .400), .037); add(m.raw, T, "brass" if k == 2 else "leather", GOLD if k == 2 else "DFC795", "head", extra=lambda v: .7 * step(H(0, .12, 0)[1], H(0, .15, 0)[1], v[:, 1]))
    stache = twin(lock([H(.0, .245, .47), H(.17, .185, .50), H(.36, .23, .42), H(.49, .39, .33), H(.42, .47, .34)], [.055, .082, .055, .034, .018], steps=9)); m.add(cut(stache, 380, .030), "felt", "4B2446", "head")
    for x in (-1, 1): pass
    brows(m, H(0, .640, 0)[1], .420, .06, .31, -26, "4B2446", .058)
CH = dict(by=H(0, .74, -.03), turn=deg(-.1, 0, .12))
@piece_("boss_chef_hat", 1200)
def toque(m):
    P = lambda q: placed(q, **CH)
    m.add(P(fluted([(.40, -.11), (.43, -.10), (.42, .10), (.45, .34), (.35, .36)], 28, lambda a, y, r: .010 * np.cos(a * 14), 80)), "felt", "F4EEE2", "head"); m.add(P(hoop(.432, .045, 22, 5, (0, -.06, 0), tall=1.4)), "felt", ORANGE, "head")
    puff = join(ball((0, .60, 0), (.46, .34, .46)), *[ball((np.sin(k * 2 * np.pi / 7) * .36, .50 + .05 * (k % 2), np.cos(k * 2 * np.pi / 7) * .36), .29) for k in range(7)], k=.035); m.add(P(cut(puff, 700, .06, (-.9, -.1, -.9), (.9, 1.3, .9))), "felt", WHITE, "head", fade("EADBBD", "BFA888", 2.25, 2.6))
@piece_("boss_chef_nose", 160)
def nose(m): m.add(knob(H(0, .37, .49), (.125, .115, .115), 12, 6), "glow", "8E1408", "head")
@piece_("boss_chef_mallet", 900, (8, 0, -20))
def pan(m):
    F = lambda prof, n=24, c=50: held(placed(lathe(prof, n, c), (0, 1.22, 0), (90, 0, 0)))
    m.add(held(along([(0, 0), (.08, .01), (.095, .15), (.065, .5), (.080, .95), (0, 1)], (0, -.38, 0), (0, .56, 0), 9)), "wood", "8E4E24", "handslot.r", worn("8E4E24", "5A2C14")); m.add(held(along([(0, 0), (.065, 0), (.07, 1), (0, 1)], (0, .5, 0), (0, .76, 0), 8)), "tin", PAN, "handslot.r")
    m.add(F([(0, -.09), (.46, -.085), (.51, -.05), (.60, .08), (.585, .105), (.555, .09), (.49, -.02), (0, -.025)]), "tin", "5E5870", "handslot.r")
    m.add(F([(.40, -.02), (.445, .02), (.445, .07), (.40, .10), (0, .11)], 20), "felt", CAKE, "handslot.r", None); m.add(F([(.335, .10), (.30, .118), (0, .122)], 18), "felt", "DDA85A", "handslot.r")
    m.add(held(pad(.17, .17, .09, .025, (.05, 1.26, .16), (0, 0, 24))), "felt", "E8C040", "handslot.r")
@piece_("boss_chef_whisk", 700)
def whisk(m):
    m.add(held(along([(0, 0), (.075, .03), (.085, .2), (.06, .5), (.075, .93), (0, 1)], (0, -.28, 0), (0, .30, 0), 9), "l", (45, 0, 0)), "wood", ORANGE, "handslot.l")
    b = np.linspace(-np.pi / 2 + .12, 3 * np.pi / 2 - .12, 13)
    for k in range(4): t = k * np.pi / 4; r = np.cos(b) * .225; m.add(held(tube(np.c_[r * np.cos(t), .62 + np.sin(b) * .34 , r * np.sin(t)], [.026], 4, crease=95), "l", (45, 0, 0)), "tin", "E6EDF4", "handslot.l")
@piece_("boss_chef_key", 900)
def ckey(m): bigkey(m, -1.62, .923, 1.9, GOLD, False)
