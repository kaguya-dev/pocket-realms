"""The Sandbox Desert's scenery: a sandpit somebody left in the late afternoon. Leaves, grass and petals are nearly white felt and take the
palette's colour; the rest keeps its own. Trees are sculpted at 4.2 m, everything else at its real size, foot at 0,0,0, front +z."""
from scene_desert_kit import *
from shapes import _len

# --- Trees --------------------------------------------------------------------------------------------------------------
@piece("scene_desert_tree_a", 500)
def pincushion(m):                                                    # a stuffed cactus that somebody uses as a pincushion
    n = 7; w = flutes(n, .16); prof = [(.52, -.05), (.62, .7), (.64, 1.9), (.56, 2.9), (.30, 3.5), (0, 3.66)]; me = skin([loop(r, y, 2 * n if r > .4 else 7 if r else 1, w if r > .4 else None) for r, y in prof], 100)
    hollow = lambda v: np.where((np.round(np.arctan2(v[:, 0], v[:, 2]) * n * 2 / TAU).astype(int) % 2 != 0) & (v[:, 1] < 3.1), .74, 1.0); leaf(m, me, lambda v: (.66 + .34 * step(-.2, 3.0, v[:, 1])) * hollow(v))
    for s, y, out, up in ((1, 1.35, 1.12, 1.25), (-1, 1.0, 1.06, 1.55)): leaf(m, tube([(s * .45, y, 0), (s * out * .8, y - .02, .04), (s * out, y + .30, .06), (s * out, y + up * .8, .06), (s * (out - .02), y + up, .06)], [.27, .30, .33, .29, .08], 7, crease=100), lambda v, y=y: .74 + .26 * step(y - .2, y + 1.3, v[:, 1]))
    P = []
    for a, y, r in ((-.45, 2.45, .60), (.42, 1.75, .64), (-.50, 1.15, .62), (.40, .62, .60), (1.3, 2.6, .58)): d = np.array([np.sin(a), .25, np.cos(a)]); pin(P, d * (r, 0, r) + (0, y, 0), d, .26, .125)
    heads = merged(P); add(m, heads, "brass", BRASS); bloom(m, (0, 3.62, 0), .46, CORAL, (0, 1, .25)); bloom(m, (-1.05, 2.56, .06), .26, SUN, (-.2, 1, .2))
@piece("scene_desert_tree_b", 500)
def palm(m):                                                          # a trunk of clay cups, felt leaves, brass bells for coconuts
    at, lean = np.zeros(3), 3.0
    for k in range(6): r = .32 - .020 * k; add(m, placed(rev([(r * .72, -.04), (r * 1.10, .60), (r * .6, .64)], 7, 50), at, (0, k * 20, -lean)), "clay", (CLAY, "D9855A")[k % 2], lambda v, y=at[1]: .72 + .28 * step(y - .1, y + .5, v[:, 1])); at = at + np.array([np.sin(np.radians(lean)), np.cos(np.radians(lean)), 0]) * .56; lean += 4.0
    for k in range(8):
        a = TAU * k / 8 + .2; d = np.array([np.sin(a), 0, np.cos(a)]); s = np.array([d[2], 0, -d[0]]); v = []; long = 1.75 + .20 * (k % 2)
        for t, wide in ((0, .10), (.34, .42), (.70, .36), (1, 0)): p = at + d * long * t + (0, .10 + 1.35 * t * (1 - t) - .95 * t * t + .10 * (k % 2), 0); v += [p] if not wide else [p - s * wide - (0, .16 * (wide > .2), 0), p, p + s * wide - (0, .16 * (wide > .2), 0)]
        t = []
        for q in range(2):
            for j in range(2): b = q * 3 + j; t += [(b, b + 3, b + 4), (b, b + 4, b + 1)]
        t += [(6, 9, 7), (7, 9, 8)]; me = soften(np.array(v), np.array(t), 20); n = me[1]; me = me if n[:, 1].mean() > 0 else (me[0], -n, me[2][:, ::-1]); g = .84 + .16 * (k % 2); leaf(m, both_sides(me), lambda v, g=g, y=at[1]: g * (.72 + .28 * step(y - 1.0, y + .3, v[:, 1])))
    for a in (.3, 2.3, 4.3): add(m, placed(rev([(.20, -.32), (.17, -.14), (0, .0)], 6, 90), at + np.array([np.sin(a), 0, np.cos(a)]) * .27), "brass", BRASS)
@piece("scene_desert_tree_c", 500)
def parasol(m):                                                       # the umbrella from a cocktail, planted
    tilt = lambda me: placed(me, turn=(4, 0, 8)); n = 12; add(m, tilt(stick((0, -.1, 0), (0, 3.7, 0), .085, 6)), "wood", PINE); add(m, tilt(rev([(.16, 2.35), (.20, 2.5), (.10, 2.62)], 6, 60)), "brass", BRASS)
    top = skin([loop(r, y, n, turn=TAU / 24) for r, y in ((1.72, 2.62), (1.34, 3.10), (.72, 3.50), (0, 3.70))], 62); odd = lambda c: (np.floor((np.arctan2(c[:, 0], c[:, 2]) + TAU / 24 * 23) / (TAU / 12)).astype(int) % 4) < 2; f = lambda v: .80 + .20 * step(2.5, 3.5, v[:, 1])
    A, B = split(top, odd); leaf(m, tilt(A), f); add(m, tilt(B), "wood", SHELL, f); under = skin([loop(0, 3.42, 1), loop(1.72, 2.62, n, turn=TAU / 24)], 60); add(m, tilt(under), "wood", OAK, lambda v: np.full(len(v), .72)); L, C = [], []
    for k in range(n):
        a = np.array([k, k + .5, k + 1]) * TAU / n + TAU / 24; p = np.c_[np.sin(a), 0 * a, np.cos(a)] * 1.72; v = np.array([p[0] + (0, 2.62, 0), p[2] + (0, 2.62, 0), p[1] * 1.0 + (0, 2.34, 0)]); o = p[1] / 1.72; me = both_sides((v, np.tile(o, (3, 1)), np.array([(0, 2, 1)]))); (L if odd(np.array([p[1]]))[0] else C).append(me)
    leaf(m, tilt(merged(L)), .92); add(m, tilt(merged(C)), "wood", SHELL, lambda v: np.full(len(v), .90)); add(m, tilt(bead((0, 3.80, 0), .16, 6)), "brass", BRASS)
@piece("scene_desert_tree_d", 500)
def pear(m):                                                          # stuffed pads in a clay pot, two buttons in bloom
    pad = rev([(0, -1), (.74, -.70), (1.0, .05), (.70, .76), (0, 1)], 8, 110, squash=(1, .36)); st = []
    add(m, rev([(.46, -.05), (.66, .62), (.78, .64), (.78, .86), (0, .80)], 8, 45), "clay", CLAY, grade(-.1, .8, .70)); add(m, rev([(.615, .30), (.665, .48)], 8, 45), "clay", SHELL)
    for x, y, r, t, z in ((0, 1.50, .78, 0, 0), (-.66, 2.45, .60, 28, .10), (.68, 2.40, .62, -26, -.10), (.02, 2.82, .52, 4, .04), (-1.10, 3.32, .44, 36, .14), (1.12, 3.28, .46, -32, -.12)):
        leaf(m, placed(pad, (x, y, z), (0, 10 * np.sign(x), t), (r * .92, r * 1.12, r)), lambda v, y=y, r=r: (.70 + .30 * step(.7, 3.2, v[:, 1])) * (.86 + .14 * step(y - r, y + r * .5, v[:, 1])))
        if r > .5: q = euler((0, 10 * np.sign(x), t)); st += [ribbon([(q @ np.array([a - .07, b, r * .375])) + (x, y, z) for a in (0, .14)], q @ np.array([0, 0, 1.0]), .05) for a, b in ((-.24 * r, .30 * r), (.24 * r, -.05 * r), (-.20 * r, -.42 * r))]
    add(m, merged(st), "wood", THREAD); bloom(m, (-1.36, 3.74, .16), .30, CORAL, (-.5, 1, .3)); bloom(m, (1.40, 3.72, -.10), .32, CORAL, (.5, 1, .3)); bloom(m, (.04, 3.40, .06), .26, SUN, (0, 1, .4))

# --- Small plants --------------------------------------------------------------------------------------------------------
@piece("scene_desert_bush_barrel", 240)
def barrels(m):                                                       # two fat cactus cushions with flowers for hats
    for c, r, n in (((0, 0, 0), .44, 6), ((.56, 0, .14), .28, 5)):
        w = flutes(n, .17); me = skin([loop(r * q, r * y, 2 * n if q else 1, w if q else None) for q, y in ((.76, 0), (1.05, .55), (.86, 1.22), (0, 1.52))], 100); a = np.arctan2(me[0][:, 0], me[0][:, 2]); s = np.where((np.round(a * n * 2 / TAU).astype(int) % 2 != 0) & (me[0][:, 1] < r * 1.4), .72, 1.0) * (.74 + .26 * step(0, r * 1.3, me[0][:, 1])); add(m, placed(me, c), "felt", "4FA37C", lambda _, s=s: s)
        bloom(m, np.array(c) + (0, r * 1.47, .02), r * .66, CORAL, (0, 1, .25))
    P = []; [pin(P, np.array([np.sin(a), 0, np.cos(a)]) * .44 + (0, y, 0), (np.sin(a), .3, np.cos(a)), .09, .042) for a, y in ((-.5, .42), (.45, .30))]; add(m, merged(P), "brass", BRASS)
@piece("scene_desert_bush", 200)
def agave(m):                                                         # a rosette of stuffed leaves, stitched along the middle
    out = []
    for n, long, lift, turn, r in ((7, .66, 20, .3, .13), (6, .56, 46, .75, .12), (3, .44, 74, 1.1, .11)):
        for k in range(n):
            q = placed(rev([(r * .6, 0), (r, long * .45), (0, long)], 4, 70, squash=(1.25, .5)), (0, .06, 0), (90 - lift, 0, 0)); out.append(placed(q, turn=(0, np.degrees(TAU * k / n + turn), 0)))
    me = merged(out); leaf(m, me, lambda v: .60 + .40 * step(.05, .62, np.linalg.norm(v, axis=1)))
@piece("scene_desert_tuft", 20)
def tuft(m):                                                          # beach grass, five blades bent by the same wind
    v, t, c = [], [], []
    for k in range(5): a = k * 1.9 + .3; w = np.array([np.cos(a), 0, np.sin(a)]); s = np.array([-w[2], 0, w[0]]); h = .30 + .06 * (k % 3); b = len(v); v += [w * .03 - s * .045, w * .03 + s * .045, w * .20 + (.10, h, 0)]; c += [.68, .68, 1.0]; t += [(b, b + 1, b + 2)]
    v = np.array(v, float); add(m, (v, np.tile((0, 1.0, 0), (len(v), 1)), np.array(t)), "felt", "FFFFFF", lambda _: np.array(c))
def stem(m, h): v = np.array([(-.03, 0, 0), (.03, 0, 0), (0, h, 0), (0, 0, -.03), (0, 0, .03)], float); m.add((v, np.tile((0, 1.0, 0), (5, 1)), np.array([(0, 1, 2), (3, 4, 2)])), "wood", "4FA37C")
@piece("scene_desert_flower_a", 60)
def daisy(m):                                                         # a button daisy
    stem(m, .26); n = 6; w = lambda a: (np.where(np.round(a * n * 2 / TAU).astype(int) % 2 == 0, 1.0, .50), np.where(np.round(a * n * 2 / TAU).astype(int) % 2 == 0, .05, 0)); L = loop(.21, .27, 2 * n, w); leaf(m, (np.r_[L, [(0, .26, 0)]], np.tile((0, 1.0, 0), (2 * n + 1, 1)), np.c_[np.full(2 * n, 2 * n), np.arange(2 * n), np.roll(np.arange(2 * n), -1)]), lambda v: .78 + .22 * step(.05, .18, np.hypot(v[:, 0], v[:, 2]))); add(m, rev([(.075, .27), (.06, .325), (0, .335)], 6, 60), "brass", BRASS)
@piece("scene_desert_flower_b", 60)
def puffs(m):                                                         # three woollen balls on wires
    for x, z, h, r in ((-.10, .02, .22, .075), (.09, .06, .30, .085), (.01, -.10, .38, .095)): v = np.array([(x * .3 - .018, 0, z * .3), (x * .3 + .018, 0, z * .3), (x, h, z)]); m.add((v, np.tile((0, 1.0, 0), (3, 1)), np.array([(0, 1, 2)])), "wood", "4FA37C"); leaf(m, bead((x, h, z), r, 6, .9), lambda v, h=h: .80 + .20 * step(h - .06, h + .06, v[:, 1]))

# --- What lies in the sand ---------------------------------------------------------------------------------------------------
for k_, (n_, c_) in enumerate((("a", BLUSH), ("b", SHELL))):
    piece("scene_desert_shell_" + n_, 60)(lambda m, c=c_, k=k_: shell(m, (0, .03, 0), .24 if k == 0 else .21, c, (0, 1, .18), 5))
@piece("scene_desert_shell_c", 60)
def starfish(m): add(m, placed(star(.25, .07, 1.0, .46), (0, .05, 0), (-90, 0, 0)), "felt", CORAL, lambda v: .84 + .16 * step(.0, .10, v[:, 1]))
@piece("scene_desert_shell_d", 60)
def lost(m):                                                          # two buttons that somebody still looks for
    for c, r, col in (((-.08, 0, 0), .15, TEAL), ((.15, 0, .10), .10, SUN)): add(m, placed(rev([(r, 0), (r * .9, .045), (0, .035)], 7, 40), c, (4, 0, 5)), "wood", col); add(m, merged([placed(disc_(r * .13, r * .13, 3), np.array(c) + (x * r * .28, .052, z * r * .28), (-90, 0, 0)) for x, z in ((-1, 0), (1, 0))]), "wood", INK)
@piece("scene_desert_shell_e", 60)
def snail(m): add(m, placed(rev([(0, -.03), (.11, .02), (.10, .10), (.055, .20), (0, .30)], 6, 60), (0, .08, -.06), (68, 20, 0)), "clay", "7CC9BC", lambda v: .78 + .22 * (np.sin(v[:, 2] * 45) > 0))
STICKS = dict(a=STICKC, b="D9A668", c="EFC894", teal="8CCDBE", coral="EE9A80")
for n_, c_ in STICKS.items(): piece("scene_desert_stick_" + n_, 60)(lambda m, c=c_: add(m, placed(popsicle(1.5, .32, .032, 4), (0, .018, 0), (-90, 0, 0)), "wood", c))
@piece("scene_desert_castle_a", 260)
def small_a(m): dune(m, (0, 0, 0), .98, .90, .16, 5, 3, 20); tower(m, (0, 0, 0), .54, .40, .86, teeth=5, ribs=5); flag(m, (0, .85, 0), .72, CORAL)
@piece("scene_desert_castle_b", 260)
def small_b(m): dune(m, (0, 0, .05), .98, .85, .14, 4, 3, -15); tower(m, (-.36, 0, 0), .44, .33, .74, teeth=4, ribs=4, plain=True); tower(m, (.40, 0, .14), .36, .27, .50, "E2A568", 4, 3, plain=True); shell(m, (-.36, .30, .44), .14, BLUSH, (0, .25, 1), 3)
@piece("scene_desert_castle_c", 260)
def small_c(m):
    dune(m, (0, 0, 0), .98, .80, .12, 3, 2)
    for x in (-.52, .52): tower(m, (x, 0, 0), .31, .23, .80, teeth=4, ribs=3, plain=True)
    add(m, brick((.84, .46, .26), (0, .23, 0), 0), "clay", "E2A568", grade(0, .5, .75)); add(m, placed(plate([(-.13, 0), (.13, 0), (.13, .20), (0, .32), (-.13, .20)], .02), (0, 0, .15)), "wood", DARK); flag(m, (.52, .78, 0), .58, TEAL)
@piece("scene_desert_castle_d", 260)
def small_d(m):                                                       # a corduroy dune with a bucket that came to rest on it
    dune(m, (0, 0, 0), 1.0, .92, .46, 6, 4, 25, ridge=.055); g = dict(c=(.10, .30, .12), turn=(28, 0, -34)); r, t = .36, .60; P = lambda *q: placed(rev([(a * r, b * t) for a, b in q], 9, 45), g["c"], g["turn"])
    add(m, P((0, 0), (.70, 0), (.80, .32)), "plastic", TEAL, lambda v: np.full(len(v), .84)); add(m, P((.80, .32), (.90, .60)), "plastic", SHELL); add(m, P((.90, .60), (.98, .92), (1.14, .95), (1.10, 1.05), (0, .90)), "plastic", TEAL)

# --- Made of what was at hand --------------------------------------------------------------------------------------------------
@piece("scene_desert_lamp", 300)
def lamp(m):                                                          # a bucket for a shade, a warm bulb under it, three pencils' length of bamboo
    add(m, rev([(.36, -.03), (.26, .12), (.10, .20)], 8, 80), "felt", SAND, grade(0, .2, .8)); add(m, rev([(.075, 0), (.06, .72), (.085, .75), (.06, .78), (.06, 1.50), (.085, 1.53), (.06, 1.56), (.055, 2.4)], 5, 60), "wood", PINE, lambda v: .74 + .26 * step(.3, 1.6, v[:, 1]))
    add(m, rev([(.44, 2.18), (.44, 2.27), (.37, 2.29), (.33, 2.44)], 9, 45), "plastic", TEAL); add(m, rev([(.335, 2.44), (.31, 2.54)], 9, 45), "plastic", SUN); add(m, rev([(.31, 2.54), (.27, 2.72), (0, 2.76)], 9, 45), "plastic", TEAL); add(m, skin([loop(0, 2.40, 1), loop(.42, 2.19, 9)], 90), "wood", "FFD98A"); add(m, placed(rev([(0, -.18), (.17, -.02), (.08, .16)], 7, 120), (0, 2.16, 0)), "glow", "FFD070")
for n_, c_ in dict(coral=CORAL, teal=TEAL, sun=SUN, pink="E98AA0").items():
    piece("scene_desert_fence_" + n_, 100)(lambda m, c=c_: crayon(m, c, 1.0)); piece("scene_desert_bridge_" + n_, 100)(lambda m, c=c_: crayon(m, c, 1.2, sunk=.3))
def rope_(m, y, sag, long, r, color=THREAD): t = np.linspace(-1, 1, 5); add(m, tube(np.c_[0 * t, y - sag * (1 - t * t), t * long / 2], [r], 3, crease=100), "knit", color)
@piece("scene_desert_fence_string", 60)
def strings(m): rope_(m, .72, .10, 1.0, .035); rope_(m, .40, .07, 1.0, .035)
@piece("scene_desert_bridge_rope", 40)
def bridge_rope(m): rope_(m, 0, .18, 2.4, .05)
for n_, c_ in dict(a=STICKC, b="D4A064", teal="6FBFB0", coral="E98B70", sun="F0C468").items(): piece("scene_desert_bridge_plank_" + n_, 60)(lambda m, c=c_: add(m, placed(popsicle(3.4, .54, .08, 4), turn=(-90, 0, 0)), "wood", c))
@piece("scene_desert_bunting", 300)
def bunting(m):                                                       # flags and shells on 8.2 m of string along z
    z = np.linspace(0, 1, 9); at = lambda t: np.array([0, -.7 * 4 * t * (1 - t), (t - .5) * 8.2]); add(m, tube([at(q) for q in z], [.032], 3, crease=100), "knit", THREAD); F = {}
    for j in range(1, 14):
        p = at(j / 14.0)
        if j % 4 == 0: add(m, placed(rev([(.13, -.26), (.10, -.10), (0, -.02)], 6, 80), p), "brass", BRASS); continue
        v = np.array([p + (0, 0, -.21), p + (0, 0, .21), p + (.02, -.44, 0)]); F.setdefault((CORAL, TEAL, SUN, SHELL)[j % 5 % 4], []).append(both_sides((v, np.tile((1.0, 0, 0), (3, 1)), np.array([(0, 1, 2)]))))
    for c, q in F.items(): add(m, merged(q), "felt", c)
@piece("scene_desert_frame", 60)
def frame(m): add(m, brick((.26, .64, 1.0), (0, 0, 0), 0), "wood", PINE, lambda v: .70 + .30 * step(-.3, .3, v[:, 1])); add(m, brick((.52, .11, 1.0), (0, .35, 0), 0), "wood", "E9BC82")      # a board of the arena's rim, 1 m along z
@piece("scene_desert_frame_post", 100)
def frame_post(m): add(m, rev([(.21, -.3), (.21, .44)], 8, 40), "wood", TEAL); add(m, rev([(.26, .44), (.26, .54), (0, .66)], 8, 40), "brass", BRASS)

# --- Toys nobody dug up again: half in the sand -------------------------------------------------------------------------------------
def heap(m): add(m, rev([(.46, -.03), (.34, .06), (.12, .10)], 8, 100), "felt", SAND, lambda v: .82 + .18 * step(0, .08, v[:, 1]))
@piece("scene_desert_toy_a", 200)
def t_ball(m):
    heap(m); n = 12; me = placed(rev([(0, -.28), (.20, -.20), (.28, 0), (.20, .20), (0, .28)], n, 170), (0, .20, 0), (20, 0, 24)); q = lambda c: np.floor((np.arctan2(((c - (0, .20, 0)) @ euler((20, 0, 24)))[:, 0], ((c - (0, .20, 0)) @ euler((20, 0, 24)))[:, 2]) + np.pi) / TAU * 6).astype(int) % 2 == 0
    A, B = split(me, q); add(m, A, "plastic", TEAL); add(m, B, "plastic", SHELL)
@piece("scene_desert_toy_b", 200)
def t_star(m): heap(m); add(m, placed(star(.40, .11, 1.2, .52), (0, .30, 0), (-8, 0, 12)), "felt", SUN)
@piece("scene_desert_toy_c", 200)
def t_ring(m): heap(m); a = np.arange(11) * TAU / 10; add(m, placed(tube(np.c_[np.cos(a) * .27, np.sin(a) * .27, 0 * a], [.115], 6, crease=120), (0, .22, 0), (-38, 0, 0)), "wood", "E98AA0", grade(0, .4, .76))
@piece("scene_desert_toy_d", 200)
def t_block(m):
    heap(m); g = lambda q: placed(q, (0, .18, 0), (6, 0, 10)); add(m, g(brick((.48, .48, .48), (0, 0, 0), .05)), "wood", STICKC, lambda v: .76 + .24 * step(0, .4, v[:, 1]))
    for t, k, c in (((0, 0, 0), "star", CORAL), ((0, 90, 0), "round", TEAL), ((-90, 0, 0), "tri", SUN), ((0, -90, 0), "tri", TEAL)): p = euler(t) @ np.array([0, 0, .243]); add(m, g(placed(fan(np.c_[(outline("star", .17, 5, .5) if k == "star" else np.c_[np.cos(np.arange(8) * TAU / 8), np.sin(np.arange(8) * TAU / 8)] * .14 if k == "round" else np.array([(-.15, -.12), (.15, -.12), (0, .16)])), np.zeros(10 if k == "star" else 8 if k == "round" else 3)], (0, 0, .001), (0, 0, 1)), p, t)), "wood", c)
@piece("scene_desert_toy_e", 200)
def t_skittle(m): heap(m); add(m, rev([(.16, -.1), (.21, .18), (.15, .42)], 8, 80), "wood", SHELL, grade(0, .3, .78)); add(m, rev([(.152, .42), (.09, .54)], 8, 80), "wood", CORAL); add(m, rev([(.09, .54), (.135, .68), (.10, .80), (0, .85)], 8, 110), "wood", SHELL)
@piece("scene_desert_toy_f", 200)
def t_spade(m): spade(m, (0, -.12, 0), .98, CORAL)
@piece("scene_desert_toy_g", 200)
def t_domino(m):
    heap(m); add(m, brick((.44, .80, .14), (0, .22, 0), .03), "wood", SHELL, lambda v: .78 + .22 * step(0, .5, v[:, 1])); add(m, merged([placed(disc_(.048, .048, 6), (x, y, .072)) for x, y in ((-.11, .49), (0, .37), (.11, .25 + .02), (0, .05))] + [ribbon([(-.17, .19, .075), (.17, .19, .075)], (0, 0, 1), .03)]), "wood", INK)

# --- The pond, radius 1, and a paper boat on it ---------------------------------------------------------------------------------------
@piece("scene_desert_pond", 400)
def pond(m):
    n = 20; q = (1.0, .93); L = lambda r, y: loop(r, y, n, None, q); add(m, skin([L(1.14, 0), L(1.02, .050), L(.95, .050)], 60), "felt", DAMP); add(m, skin([L(.95, .050), L(.84, .052)], 60), "ceramic", "A6DDD2"); add(m, skin([L(.84, .052), L(.52, .053)], 60), "ceramic", WATER); add(m, skin([L(.52, .053), L(0, .053)], 60), "ceramic", "35A9A8")
    for k in range(8): a = TAU * k / 8 + .2; r = .085 + .022 * (k % 3); add(m, placed(rev([(r, -.03), (r * .9, r * .45), (0, r * .62)], 6, 100), (np.sin(a) * 1.05, .03, np.cos(a) * .98)), "clay", (CLAY, SHELL, "D08B62")[k % 3])
    for k in range(3): a = k * 2.2 + .6; add(m, placed(fan(np.c_[np.sin(np.linspace(.3, 6.0, 8)) * .13, np.zeros(8), np.cos(np.linspace(.3, 6.0, 8)) * .13], (0, .006, 0), (0, 1, 0)), (np.sin(a) * .55, .066, np.cos(a) * .52)), "felt", "4FA37C")
@piece("scene_desert_boat", 60)
def boat(m):
    a = np.array([(-.44, .24, 0), (0, .16, .17), (.44, .24, 0), (0, .16, -.17), (-.22, 0, 0), (.22, 0, 0)]); t = np.array([(0, 4, 1), (4, 5, 1), (1, 5, 2), (0, 3, 4), (4, 3, 5), (3, 2, 5), (0, 1, 3), (1, 2, 3)]); add(m, soften(a, t, 20), "paper", SHELL); s = np.array([(-.17, .15, .03), (.17, .15, .03), (0, .60, 0), (-.17, .15, -.03), (.17, .15, -.03)]); add(m, soften(s, np.array([(0, 1, 2), (4, 3, 2)]), 20), "paper", CORAL)

# --- To smash: like all props these get the ink line ----------------------------------------------------------------------------------------
@piece("toy_d_crate0", 350)
def crate0(m):                                                        # a nursery block
    add(m, brick((.84, .84, .84), (0, .42, 0), .07), "wood", STICKC, grade(0, .8, .74))
    for t, c, k, f in (((0, 0, 0), CORAL, "star", SHELL), ((0, 90, 0), TEAL, "round", SHELL), ((0, 180, 0), SUN, "tri", CLAY), ((0, -90, 0), TEAL, "diamond", SHELL), ((-90, 0, 0), SUN, "star", CORAL)):
        n = euler(t) @ np.array([0, 0, 1.0]); add(m, placed(brick((.62, .62, .02), (0, 0, .425), 0), (0, .42, 0), t), "wood", c); letters(m, np.array([0, .42, 0]) + n * .438, t, .23, f, k)
@piece("toy_d_crate1", 350)
def crate1(m): pail(m, .44, .78, CORAL, SHELL, sides=12); handle(m, .48, .032, (0, .72, 0), 78, SHELL, n=7)
@piece("toy_d_crate2", 350)
def crate2(m):                                                        # a flowerpot, painted by hand, and not very straight
    n = 12; P = lambda *q: rev(q, n, 50); add(m, P((0, 0), (.26, 0), (.44, .22)), "clay", CLAY, grade(0, .3, .74)); add(m, P((.44, .22), (.475, .34), (.46, .46)), "clay", TEAL); add(m, P((.46, .46), (.40, .60), (.25, .74), (.34, .86), (.32, .91), (.22, .89)), "clay", CLAY); add(m, P((.225, .89), (.18, .74), (0, .70)), "clay", INK)
    z = [ribbon([(np.sin(a) * r, y, np.cos(a) * r) for a, y, r in ((TAU * k / 8, .27, .472), (TAU * (k + .5) / 8, .41, .492), (TAU * (k + 1) / 8, .27, .472))], np.array([(np.sin(a), 0, np.cos(a)) for a in (TAU * k / 8, TAU * (k + .5) / 8, TAU * (k + 1) / 8)]), .045) for k in range(8)]; add(m, merged(z), "clay", SHELL)

# --- Clouds, at 3.75 times their size: dust puffs lit from below --------------------------------------------------------------------------
def cloudy(m, balls, h):
    f = join(*[ball(c, r) for c, r in balls], k=1.0); lo = np.min([np.array(c) - r for c, r in balls], 0); hi = np.max([np.array(c) + r for c, r in balls], 0); add(m, mesh(f, lo, hi, h), "plush", "F3DDBE", lambda v: .80 + .20 * step(lo[1], hi[1] * .7, v[:, 1]))
@piece("scene_desert_cloud_big", 200)
def cloud_big(m): cloudy(m, [((-.3, .7, 0), (3.1, 2.6, 2.9)), ((-4.0, -.6, .2), (2.6, 2.0, 2.4)), ((3.7, -.3, -.2), (2.8, 2.3, 2.5))], 1.95)
@piece("scene_desert_cloud_small", 200)
def cloud_small(m): cloudy(m, [((-.7, .4, 0), (2.7, 2.4, 2.6)), ((2.4, -.6, .2), (2.1, 1.8, 2.0))], 1.6)
from scene_desert_marks import *
