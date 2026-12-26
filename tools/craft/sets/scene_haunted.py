"""Haunted Hollow's scenery, cosy and spooky: warm candle light against violet. Leaves, petals and grass are nearly white ("felt", "plush")
and take the palette's colour; the rest keeps its own. Trees are sculpted at 4.2 m, everything else at its real size."""
from scene_haunted_kit import *
from shapes import _len
LEAF = "FFFFFF"
DYES = {"scene_haunted_tree_c": {"felt": "extra"}, "scene_haunted_tree_d": {"felt": "extra"}}
def leaf(m, me, shade, mat="felt"): return add(m, me, mat, LEAF, shade if callable(shade) else (lambda v: np.ones(len(v)) * shade))
def eyes(m, c, r, gap, look=(0, 0, 1), glow="FFD45A"):
    """Two shy eyes in the dark: small ovals, never staring."""
    for s in (-1, 1): add(m, facing(rev_disc(r * .8, r * 1.15), np.array(c, float) + (s * gap, 0, 0), look), "glow", glow)
def rev_disc(rx, ry, n=7): a = np.arange(n) * TAU / n; return fan(np.c_[np.cos(a) * rx, np.sin(a) * ry, np.zeros(n)], (0, 0, .02), (0, 0, 1))

# --- Trees -----------------------------------------------------------------------------------------------------------
def drop(c, s, turn=0.0, lean=0.0):
    """A felt leaf, two-sided and folded along its rib."""
    q = np.array([(0, 0, 0), (-.34, -.34, .05), (0, -.86, 0), (.34, -.34, .05), (0, -.36, -.04)]) * s; t = np.array([(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)]); v, n, i = placed(soften(q, t[:, ::-1], 100), c, (lean, turn, 0)); return v, n, i
def crooked(m, bend, twigs, n):
    x = bend; P = [(0, -.1, 0), (x * .15, .45, 0), (x * 1.0, 1.25, .08), (x * .55, 1.95, 0), (-x * .35, 2.65, -.06), (x * .05, 3.35, 0)]; Q = curve(P, 7)
    add(m, tube(Q, [.46, .34, .29, .25, .20, .13], 6, crease=100), "wood", BARK, grade(-.1, 2.6, .66))
    for k in range(3): a = k * 2.1 + .4; d = np.array([np.sin(a), 0, np.cos(a)]); add(m, tube([d * .1 + (0, .36, 0), d * .50 + (0, .10, 0), d * .84 + (0, -.05, 0)], [.22, .15, .05], 3, crease=100), "wood", BARK, lambda v: np.full(len(v), .72))
    leaves = []
    for k, (y, a, long, lift, curl) in enumerate(twigs):
        a *= np.sign(bend); d = np.array([np.sin(a), 0, np.cos(a)]); p = np.array([np.interp(y, Q[:, 1], Q[:, 0]), y, np.interp(y, Q[:, 1], Q[:, 2])]); pts = [p]
        for s in range(4): e = lift + curl * s / 4; pts.append(pts[-1] + (d * np.cos(e) + np.array([0, np.sin(e), 0])) * long / 4)
        add(m, tube(pts, [.18, .13, .06], 3, crease=100), "wood", BARK, lambda v: np.full(len(v), .95))
        for j, s in ((2, .78), (3, .92), (4, .80)): leaves.append(drop(pts[j] + np.array([0, .02, 0]), s * 1.0, 60 * k + 90 * j, (-1) ** j * 18))
    me = merged(leaves); g = np.concatenate([np.full(len(q[0]), .80 + .20 * ((k * 7) % 5) / 4) for k, q in enumerate(leaves)]); two = both_sides(me); leaf(m, two, lambda v: np.r_[g, g * .86])
    a = np.array([x * .62, 1.72, .30]); add(m, facing(rev_disc(.15, .19), a + (0, 0, -.01), (0, 0, 1)), "wood", NIGHT)          # a knot hole
T1 = [(1.30, 1.35, 1.75, .05, 1.9), (1.95, -1.45, 2.05, .10, 2.0), (2.45, 2.5, 1.7, .30, -1.6), (2.75, .25, 1.6, .55, 1.5), (3.15, -.95, 1.7, .75, -2.0), (3.25, 1.75, 1.75, .70, -2.2)]
@piece("scene_haunted_tree_a", 500)
def crooked_a(m): crooked(m, .52, T1, 0)
@piece("scene_haunted_tree_b", 500)
def crooked_b(m): crooked(m, -.46, [(y, a + .5, l * .96, u, c) for y, a, l, u, c in T1], 1)
@piece("scene_haunted_tree_c", 500)
def owl_tree(m):                                                      # a drooping crown, and somebody small who lives in it
    add(m, tube([(0, -.1, 0), (.14, .6, 0), (-.05, 1.6, 0)], [.42, .27, .24], 7, crease=100), "wood", BARK, grade(-.1, 1.4, .66)); n = 9; w = lambda d, u=0.0: lambda a: (np.where(np.round(a * n * 2 / TAU).astype(int) % 2 == 0, 1 - d, 1.0), np.where(np.round(a * n * 2 / TAU).astype(int) % 2 == 0, u, 0))
    prof = [(.55, 1.30, 0, 0), (1.18, .72, .12, .34), (1.36, 1.02, .14, .20), (1.30, 1.75, .13, 0), (1.04, 2.65, .12, 0), (.66, 3.42, .10, 0), (.26, 3.98, 0, 0), (0, 4.10, 0, 0)]
    me = skin([loop(r, y, n * 2 if d else n, w(d, u) if d else None) for r, y, d, u in prof], 110); big = lambda y: np.interp(y, [q[1] for q in prof[1:]], [q[0] for q in prof[1:]])
    leaf(m, me, lambda v: (.66 + .34 * step(.7, 3.4, v[:, 1])) * np.where(np.hypot(v[:, 0], v[:, 2]) < big(v[:, 1]) * .93, .80, 1.0))
    f = lambda p: np.hypot(p[:, 0], p[:, 2]) - big(p[:, 1]) * .97; c = np.array([0, 2.12, 1.28]); add(m, spot(f, c, .43, 11, .05), "wood", "4B3358"); add(m, spot(f, c, .35, 10, .08), "wood", "221840")
    (p,), (z,) = pull(f, [c], .10); s = np.cross((0, 1, 0), z); add(m, merged([facing(rev_disc(.062, .085), p + s * q * .13 + (0, .02, 0), z) for q in (-1, 1)]), "glow", "FFC94F")
    st = []
    for k in range(n):
        a = k * TAU / n; o = np.array([np.sin(a), .25, np.cos(a)]); s = np.array([np.cos(a), 0, -np.sin(a)])
        if abs(np.sin(a / 2)) < .25: continue
        for y in (1.75, 2.75): p = np.array([np.sin(a), 0, np.cos(a)]) * big(y) * .90 + (0, y, 0) + o * .05; st.append(ribbon([p - s * .13, p + s * .13], o, .055))
    add(m, merged(st), "wood", THREAD)
@piece("scene_haunted_tree_d", 500)
def hat_tree(m):                                                      # three witch hats, one on the other
    add(m, tube([(0, -.1, 0), (.08, .6, 0), (0, 1.3, 0)], [.40, .25, .24], 7, crease=100), "wood", BARK, grade(-.1, 1.2, .66)); f = lambda v, y, h: (.62 + .38 * step(y - .1, y + h * .8, v[:, 1])); st = []
    for k, (y, R, h, fx, n) in enumerate(((.78, 1.36, 1.35, .10, 10), (1.80, 1.08, 1.30, -.12, 9), (2.80, .78, 1.55, .62, 8))):
        wob = lambda a, k=k, R=R: (1 + .05 * np.sin(a * 3 + k), R * .09 * np.sin(a * 2 + k * 1.7)); at = lambda t: (fx * t * t, y + h * t, .05 * t); rows = [(R * .5, (0, y + .12, 0), n, None, (0, 0), 0), (R, (0, y, 0), n, wob, (0, 0), 0), (R * .97, (0, y + .10, 0), n, wob, (0, 0), 0), (R * .56, at(.24), n, None, (0, 0), 0), (R * .33, at(.66), n if k == 2 else 6, None, (0, 0), 0)]
        rows += [(R * .15, at(.93), 6, None, (0, 0), 0), (0, at(1.02), 1, None, (0, 0), 0)] if k == 2 else []
        leaf(m, rows_at(rows, 100), lambda v, y=y, h=h: f(v, y, h)); add(m, rows_at([(R * .60, at(.22), n, None, (0, 0), 0), (R * .50, at(.40), n, None, (0, 0), 0)], 100), "wood", ("5A3C86", "F0A23A", "5A3C86")[k])
        for j in range(n): a = (j + .5) * TAU / n; o = np.array([np.sin(a), 1.2, np.cos(a)]); o /= np.linalg.norm(o); s = np.array([np.cos(a), 0, -np.sin(a)]); q, u = wob(np.array([a])); p = np.array([np.sin(a), 0, np.cos(a)]) * R * .86 * q[0] + (0, y + .10 + R * .06 + u[0] * .8, 0) + o * .05; st.append(ribbon([p - s * R * .12, p + s * R * .12], o, .055))
    add(m, merged(st), "wood", THREAD); add(m, placed(rev([(0, -.12), (.13, 0), (0, .13)], 6, 100), (.64, 4.32, .05)), "brass", GOLD)

# --- Small plants --------------------------------------------------------------------------------------------------------
@piece("scene_haunted_bush", 200)
def bush(m):                                                          # somebody shy inside
    B = [((0, .34, 0), .50, 1.0, "big"), ((.43, .21, -.02), .35, .90, "small"), ((-.38, .21, .06), .33, .97, "small")]
    for c, r, t, n in B: me, d = pom(c, r, n, .12, .88, (15, 70 * r, 0), .66, [q[:2] for q in B if q[0] != c], .0); leaf(m, me, d * t, "plush")
    c = np.array([0, .47, .47]); z = np.array([0, .30, .95]); add(m, facing(fan(np.c_[np.cos(np.arange(9) * TAU / 9) * .23, np.sin(np.arange(9) * TAU / 9) * .13, np.zeros(9)], (0, 0, .015), (0, 0, 1)), c, z), "wood", "221840")
    add(m, merged([facing(rev_disc(.042, .058, 6), c + z * .03 + (s * .085, 0, 0), z) for s in (-1, 1)]), "glow", "FFC94F")
@piece("scene_haunted_bush_pumpkins", 220)
def pumpkins(m):                                                      # two pumpkins, one of them awake
    gourd(m, .45, (0, .33, 0), 7, rows=4, light=True); carved(m, .45, (0, .33, 0), 7, n=9, eyes=4, k=2); gourd(m, .25, (.60, .18, .10), 5, "FF9A3E", 3, yaw=20, stem=False)
@piece("scene_haunted_flower_a", 60)
def night_bell(m):
    v = np.array([(-.03, 0, 0), (.03, 0, 0), (0, .3, 0), (0, 0, -.03), (0, 0, .03)], float); m.add((v, np.tile((0, 1.0, 0), (5, 1)), np.array([(0, 1, 2), (3, 4, 2)])), "wood", "4F9C8C"); v, t = [], []
    for k in range(5):
        a = TAU * k / 5; w = np.array([np.sin(a), 0, np.cos(a)]); s = np.array([w[2], 0, -w[0]]); b = len(v); v += [(0, .28, 0), *(w * .13 - s * .10 + (0, .35, 0), w * .25 + (0, .44, 0), w * .13 + s * .10 + (0, .35, 0))]; t += [(b, b + 1, b + 2), (b, b + 2, b + 3)]
    v = np.array(v, float); leaf(m, (v, np.tile((0, 1.0, 0), (len(v), 1)), np.array(t)), lambda v: .72 + .28 * step(.02, .2, np.hypot(v[:, 0], v[:, 2]))); add(m, rev([(.06, .32), (.05, .37), (0, .40)], 6, 90), "glow", "FFC94F")
@piece("scene_haunted_flower_b", 60)
def star_flower(m):
    v = np.array([(-.03, 0, 0), (.03, 0, 0), (0, .28, 0), (0, 0, -.03), (0, 0, .03)], float); m.add((v, np.tile((0, 1.0, 0), (5, 1)), np.array([(0, 1, 2), (3, 4, 2)])), "wood", "4F9C8C"); w = lambda a: (np.where(np.round(a * 12 / TAU).astype(int) % 2 == 0, .55, 1.0), np.where(np.round(a * 12 / TAU).astype(int) % 2 == 0, .0, .05))
    leaf(m, skin([loop(.0, .27, 1), loop(.23, .33, 12, w)], 100), lambda v: .72 + .28 * step(.02, .15, np.hypot(v[:, 0], v[:, 2]))); add(m, rev([(.055, .30), (.05, .34), (0, .36)], 6, 90), "glow", "FFC94F")
@piece("scene_haunted_tuft", 20)
def tuft(m):                                                          # five broad blades that lean out; hundreds stand about, so 7 triangles
    v, t, c = [], [], []
    for i in range(5):
        a = i * 1.9 + .3; w = np.array([np.cos(a), 0, np.sin(a)]); s = np.array([-w[2], 0, w[0]]); h = .27 + .05 * i; b = len(v); v += [w * .04 - s * .065, w * .04 + s * .065, w * .24 + (0, h, 0)]; c += [.72, .72, 1.0]; t += [(b, b + 1, b + 2)]
        if i > 2: v += [w * .36 + (0, h * .86, 0)]; c += [1.0]; t += [(b + 1, b + 3, b + 2)]
    v = np.array(v, float); add(m, (v, np.tile((0, 1.0, 0), (len(v), 1)), np.array(t)), "felt", LEAF, lambda _: np.array(c))
def cap(m, h, w, color, under, spots, at=(0, 0, 0), lean=(0, 0, 0), sides=10, glow=True):
    """A bell-shaped night mushroom: its underside is lit."""
    g = lambda q: placed(q, at, lean); y = h * .55; add(m, g(tube([(0, -.02, 0), (w * .05, y * .5, 0), (0, y + h * .1, 0)], [w * .17, w * .10, w * .10], 6, crease=100)), "felt", "E9DCF2", grade(at[1], at[1] + h * .5, .7))
    add(m, g(rev([(w * .10, y + h * .12), (w * .46, y)], sides, 60)), "glow" if glow else "felt", under); f = turned([(0, y), (w * .50, y), (w * .46, y + h * .17), (w * .26, y + h * .36), (0, y + h * .47)])
    add(m, g(rev([(w * .46, y - .005), (w * .52, y + h * .03), (w * .45, y + h * .18), (w * .25, y + h * .36), (0, y + h * .47)], sides, 100)), "felt", color, lambda v: .70 + .30 * step(at[1] + y, at[1] + h, v[:, 1]))
    add(m, g(merged([spot(f, (np.sin(a) * w * r, y + h * e, np.cos(a) * w * r), w * s, 6, .012) for a, r, e, s in ((.5, .37, .27, .085), (-.9, .30, .34, .07), (2.2, .36, .28, .08), (3.9, .30, .33, .07), (.1, .10, .46, .07))])), "felt", spots)
@piece("scene_haunted_mushroom_teal", 200)
def shroom_teal(m): cap(m, .5, .42, "2FA79C", "7DF0D0", "C9FFF0")
@piece("scene_haunted_mushroom_violet", 200)
def shroom_violet(m): cap(m, .5, .42, "9A62E0", "D9A8FF", "F3DCFF")

# --- Little graves: cushions with patches, tucked in with a blanket. Shown at about 1.14 times this size ------------------------------
def tucked(m, color, stitch, w=.62, z=.30):
    prof = [(1.0, 0), (.86, .13), (.45, .22), (0, .24)]; me = placed(rev(prof, 9, 100, squash=(w, .44)), (0, 0, z)); add(m, me, "knit", color, lambda v: .66 + .34 * step(0, .2, v[:, 1])); f = lambda p: p[:, 1] - np.interp(np.hypot(p[:, 0] / w, (p[:, 2] - z) / .44), [0, .45, .86, 1], [.24, .22, .13, 0]); q = np.linspace(-.8, .8, 7) * w
    add(m, merged([ribbon([(x - .06, y + .02, zz), (x + .06, y + .02, zz)], (0, 1, 0), .04) for x in (-.36, -.12, .12, .36) for zz, y in ((z + .20, .165),)]), "wood", stitch)
@piece("scene_haunted_grave_a", 200)
def grave_a(m): slate(m, .76, .72, .24, (0, 0, -.06), (-5, 0, 3), SLATE, piping="C9C0E8"); tucked(m, "7A55A8", THREAD); add(m, facing(merged([ribbon([(-.11, .07, 0), (.11, .07, 0), (-.11, -.09, 0), (.11, -.09, 0)], (0, 0, 1), .045)]), (.02, .68, .11), (0, .09, 1)), "wood", NIGHT)
@piece("scene_haunted_grave_b", 200)
def grave_b(m):
    add(m, brick((.26, 1.14, .22), (0, .56, -.06), .05, (-5, 0, -6)), "felt", "B3A9D6", grade(0, 1.0, .68)); add(m, brick((.78, .25, .23), (.08, .78, -.07), .05, (-5, 0, -6)), "felt", "B3A9D6", grade(0, 1.0, .68)); tucked(m, "B5527F", THREAD); add(m, placed(rev([(.10, 0), (.10, .035), (0, .05)], 9, 60), (.08, .79, .055), (85, 0, 0)), "wood", GOLD)
@piece("scene_haunted_grave_c", 200)
def grave_c(m): slate(m, .72, .66, .24, (0, 0, -.06), (-5, 0, 11), "938AC2", piping="C9C0E8"); tucked(m, "2F8F88", THREAD); add(m, placed(merged([ribbon([(-.10, -.10, 0), (.10, .10, 0)], (0, 0, 1), .05), ribbon([(-.10, .10, .004), (.10, -.10, .004)], (0, 0, 1), .05)]), (-.10, .62, .085), (-5, 0, 11)), "wood", NIGHT)
@piece("scene_haunted_grave_d", 200)
def grave_d(m): slate(m, .74, .62, .24, (0, 0, -.06), (-5, 0, -3), "ABA2D0", False); tucked(m, "C9772F", THREAD); candle(m, (.52, 0, .12), .22, .075, light=True)

# --- Things people made --------------------------------------------------------------------------------------------------------------------
def cookie(m, color, mark, f):
    add(m, rev([(.45, -.04), (.44, .03), (0, .045)], 13, 60), "clay", color, lambda v: np.where(np.hypot(v[:, 0], v[:, 2]) > .42, .84, 1.0)); add(m, f, "clay", mark)
@piece("scene_haunted_stone_a", 100)
def stone_a(m):
    o, i = crescent(.27, 7, .5); n = len(o); v = np.r_[np.c_[o[:, 0], np.full(n, .060), -o[:, 1]], np.c_[i[:, 0], np.full(n, .060), -i[:, 1]]]; k = np.arange(n - 1); cookie(m, "9C90C8", "D8CFF2", (v, np.tile((0, 1.0, 0), (2 * n, 1)), np.r_[np.c_[k, k + 1, k + n + 1], np.c_[k, k + n + 1, k + n]]))
@piece("scene_haunted_stone_b", 100)
def stone_b(m): o = outline("star", .27, 5, .5); cookie(m, "B09AC4", "E8D8EC", fan(np.c_[o[:, 0], np.full(10, .060), -o[:, 1]], (0, .062, 0), (0, 1, 0)))
@piece("scene_haunted_fence_post", 100)
def fence_post(m):                                                     # a cotton reel's core with a bobble on top
    add(m, rev([(.17, 0), (.12, .10), (.10, .18), (.10, 1.0), (.18, 1.05), (.18, 1.13), (.07, 1.17)], 6, 40), "wood", IRON, grade(0, 1, .72)); add(m, placed(rev([(0, -.14), (.12, -.07), (.13, .05), (0, .15)], 6, 100), (0, 1.27, 0)), "wood", LILAC)
@piece("scene_haunted_fence_rail", 100)
def fence_rail(m):                                                     # crochet needles, points up
    for y in (.74, .26): add(m, brick((.07, .085, 1.0), (0, y, 0), 0), "wood", IRON)
    for k in range(4): z = -.375 + .25 * k; top = .92 + .09 * (k % 2); add(m, placed(rev([(.045, .06), (.04, top)], 4, 100), (0, 0, z)), "wood", "6C60A0"); add(m, placed(rev([(.085, top - .02), (0, top + .22)], 4, 100), (0, 0, z)), "wood", LILAC)
SPOT = np.array([.42, 1.72, 0])
@piece("scene_haunted_lamp", 350)
def lamp(m):                                                           # a crook with a pumpkin lantern; its front looks to +z
    add(m, rev([(.31, 0), (.30, .10), (.13, .22)], 8, 50), "wood", IRON, grade(-.1, .3, .7)); P = [(0, .1, 0), (-.07, .8, 0), (.03, 1.5, 0), (-.03, 2.2, 0), (.09, 2.52, 0), (.28, 2.62, 0), (.43, 2.48, 0), (.42, 2.2, 0)]
    add(m, tube(P, [.095, .085, .08, .07, .065, .055, .045, .03], 5, crease=100), "wood", IRON, grade(0, 2, .8)); add(m, placed(rev([(.10, -.10), (.13, 0), (.10, .10)], 6, 100), (.02, 1.35, 0)), "wood", LILAC)
    gourd(m, .38, SPOT, 7, "FF8F30", 4, light=True); carved(m, .38, SPOT, 7, n=9, eyes=4, glow="FFC04A", k=2)
@piece("scene_haunted_bridge_plank_a", 60)
def plank_a(m): add(m, placed(popsicle(3.25, .53, .08, 4), turn=(-90, 0, 0)), "wood", "9A7298")
@piece("scene_haunted_bridge_plank_b", 60)
def plank_b(m): add(m, placed(popsicle(3.15, .53, .08, 4), turn=(-90, 0, 0)), "wood", "85618C")
@piece("scene_haunted_bridge_plank_key", 100)
def plank_key(m):                                                      # an old piano key among the boards
    add(m, brick((3.3, .17, .50), cut=0), "wood", "E9DCCB"); add(m, brick((2.0, .10, .26), (-.62, .12, 0), 0), "wood", NIGHT)
@piece("scene_haunted_bridge_post", 120)
def bridge_post(m): add(m, rev([(.13, -.5), (.10, .3), (.10, .98), (.20, 1.03), (.20, 1.12), (0, 1.12)], 7, 40), "wood", IRON, grade(-.4, 1, .72)); add(m, placed(rev([(0, -.16), (.14, -.07), (.15, .06), (0, .17)], 7, 100), (0, 1.27, 0)), "wood", LILAC)
@piece("scene_haunted_bridge_candle", 120)
def bridge_candle(m): add(m, rev([(.13, -.5), (.10, .3), (.10, .98), (.21, 1.03), (.21, 1.12), (0, 1.10)], 7, 40), "wood", IRON, grade(-.4, 1, .72)); candle(m, (0, 1.10, 0), .28, .115, light=True)
@piece("scene_haunted_bridge_rope", 60)
def bridge_rope(m):
    t = np.linspace(-1, 1, 6); add(m, tube(np.c_[0 * t, -.20 * (1 - t * t), t * 1.2], [.05], 4, crease=100), "knit", "B8AEDC")
@piece("scene_haunted_vane_pole", 90)
def vane_pole(m):
    add(m, rev([(.22, 0), (.06, .16), (.045, 1.38), (0, 1.42)], 6, 60), "wood", IRON, grade(0, 1, .75))
    for a in (0, 90): add(m, brick((.62, .06, .06), (0, .95, 0), 0, (0, a, 0)), "wood", "6C60A0")
    for a in range(4): add(m, placed(rev([(0, -.08), (.075, 0), (0, .08)], 4, 100), (np.sin(a * TAU / 4) * .33, .95, np.cos(a * TAU / 4) * .33)), "wood", LILAC)
@piece("scene_haunted_vane", 120)
def vane(m):
    q = moon_plate(.46, .07, 9, .48); add(m, placed(q, (0, .46, 0)), "wood", "FFC94F", grade(0, .6, .84)); o = outline("star", .16, 5, .48); f = np.c_[o, np.zeros(10)]; add(m, placed(merged([fan(f, (0, 0, .06)), placed(fan(f, (0, 0, .06)), turn=(0, 180, 0))]), (.27, .52, 0)), "glow", GHOST)
@piece("scene_haunted_candles", 220)
def candles(m):
    for x, z, h, r in ((0, 0, .50, .12), (.25, .08, .31, .11), (-.18, .18, .19, .10)): candle(m, (x, 0, z), h, r, 6, light=h < .4)
@piece("scene_haunted_corn", 90)
def corn(m):
    for a, b, c in (([(.17, 0), (.25, .05), (.25, .19)], 0, "FFC23C"), ([(.25, .19), (.19, .38)], 0, "F5812C"), ([(.19, .38), (.07, .56), (0, .60)], 0, "FFF0DC")): add(m, rev(a, 7, 100, squash=(1, .72)), "clay", c)
@piece("scene_haunted_pop", 120)
def pop(m):
    add(m, rev([(.04, 0), (.04, .72)], 5), "wood", BONE); n = 14; c = np.array([0, .97, 0]); a = lambda t, s: np.array([np.cos(t + s), np.sin(t + s), 0]); v = []; t = []; col = []
    for z in (1, -1):
        for k in range(n):
            q = [c + (0, 0, .09 * z), c + .22 * a(TAU * k / n, .25) + (0, 0, .085 * z), c + .22 * a(TAU * (k + 1) / n, .25) + (0, 0, .085 * z), c + .34 * a(TAU * k / n, .0) + (0, 0, .03 * z), c + .34 * a(TAU * (k + 1) / n, 0) + (0, 0, .03 * z)]; b = len(v); v += q; T = [(b, b + 1, b + 2), (b + 1, b + 3, b + 4), (b + 1, b + 4, b + 2)]; t += T if z > 0 else [x[::-1] for x in T]; col += [rgb("F06CA4" if k % 2 else "FFF0E4")] * 5
    v = np.array(v); s = np.sign(v[:, 2:3]) * (0, 0, 1); nn = (v - c) * .8 + s * .25; nn /= _len(nn)[:, None]; m.add((v, nn, np.array(t)), "clay", "FFFFFF", tint=lambda _: np.array(col))
@piece("scene_haunted_bunting", 420)
def bunting(m):                                                        # bats, little pumpkins and flags on one string of 8.2 m along z
    z = np.linspace(-.5, .5, 9); at = lambda t: np.array([0, -.7 * 4 * t * (1 - t), (t - .5) * 8.2]); add(m, tube([at(q + .5) for q in z], [.035], 3, crease=100), "knit", BONE); bats, flags = [], {}
    for j in range(1, 8):
        p = at(j / 8.0) + (0, -.04, 0)
        if j % 3 == 1:
            for s in (1, -1): q = np.array([(0, .02, 0), (0, .16, .30 * s), (0, -.10, .56 * s), (0, -.20, .38 * s), (0, -.15, .22 * s), (0, -.28, .08 * s)]) + p; t = np.array([(0, 1, 4), (1, 2, 3), (1, 3, 4), (0, 4, 5)]); bats.append(both_sides((q, np.tile((1.0, 0, 0), (6, 1)), t if s < 0 else t[:, ::-1])))
            bats.append(placed(rev([(0, -.20), (.10, -.06), (.08, .10), (0, .16)], 6, 100), p + (0, -.06, 0)))
        elif j % 3 == 2: gourd(m, .21, p + (0, -.22, 0), 5, rows=4, stem=False)
        else: q = np.array([(0, .02, -.27), (0, .02, .27), (0, -.55, 0)]) + p; flags.setdefault(("7DE0AE", "F58FBC", "FFC94F")[j // 3 % 3], []).append(both_sides((q, np.tile((1.0, 0, 0), (3, 1)), np.array([(0, 1, 2)]))))
    add(m, merged(bats), "felt", "7E5CC8")
    for c, q in flags.items(): add(m, merged(q), "felt", c)
    web = []
    for s in (-1, 1):
        a = at(0 if s < 0 else 1); d = [np.array([0, -np.sin(t), -s * np.cos(t)]) for t in (.12, .65, 1.15)]
        web += [ribbon([a, a + e * .95], (1, 0, 0), .035) for e in d] + [ribbon([a + d[0] * r, a + d[1] * r * .92, a + d[2] * r], (1, 0, 0), .03) for r in (.45, .85)]
    add(m, both_sides(merged(web)), "paper", "E4DEFA")
@piece("scene_haunted_cloud_big", 200)
def cloud_big(m): cloudy(m, [((-.3, .7, 0), (3.1, 2.6, 2.9)), ((-4.0, -.6, .2), (2.6, 2.0, 2.4)), ((3.7, -.3, -.2), (2.8, 2.3, 2.5))], 1.95)
@piece("scene_haunted_cloud_small", 200)
def cloud_small(m): cloudy(m, [((-.7, .4, 0), (2.7, 2.4, 2.6)), ((2.4, -.6, .2), (2.1, 1.8, 2.0))], 1.6)
def cloudy(m, balls, h):
    f = join(*[ball(c, r) for c, r in balls], k=1.1); lo = np.min([np.array(c) - r for c, r in balls], 0); hi = np.max([np.array(c) + r for c, r in balls], 0); me = mesh(f, lo, hi, h); add(m, me, "plush", "655FA2", lambda v: .74 + .26 * step(lo[1], hi[1] * .6, v[:, 1]))
from scene_haunted_marks import *
from scene_haunted_view import *
