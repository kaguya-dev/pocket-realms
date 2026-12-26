"""Neon Skyworks' scenery: the future as a child would build it from tins, circuit boards, fairy lights and cardboard.
Crowns, petals and tufts are nearly white and take the palette's colour; few things glow, and only as bulbs."""
from scene_future_kit import *
from shapes import _len
DYES = {"scene_future_pin_dish": {"paper": "extra"}, "scene_future_pin_gem": {"paper": "extra"}, "scene_future_tree_a": {"felt": "extra"}, "scene_future_tree_d": {"felt": "extra"}}
def leaf(m, me, shade, mat="felt"): return add(m, me, mat, "FFFFFF", shade if callable(shade) else (lambda v: np.full(len(v), shade)))
def pot(m, color, r=.38, h=.62, n=8): tin(P(m), r, h, n, label=color, rib=.05, span=(.2, .8))
def gores(me, n, turn=0.0, low=.80):
    """Every second panel a little darker, as on a parasol."""
    k = lambda q: (np.floor(((np.arctan2(q[:, 0], q[:, 2]) - turn) % TAU) / TAU * n + 1e-6).astype(int) % 2 == 0); return dyed(me, lambda q: np.where(k(q)[:, None], 1.0, low) * np.ones((len(q), 3)))
@piece("scene_future_tree_a", 500)
def parasols(m):                                               # three paper parasols on a straw: a mast
    pot(m, CORAL); straw(m, [(0, y, 0) for y in np.linspace(.4, 3.95, 9)], .085, SUN)
    for k, (y, R, h, n) in enumerate(((1.15, 1.34, .62, 10), (2.10, 1.04, .56, 8), (2.98, .72, .50, 8))):
        t = k * .5; w = lambda a, n=n: (np.where(np.round(a * n * 2 / TAU).astype(int) % 2 == 0, 1.0, .93), np.where(np.round(a * n * 2 / TAU).astype(int) % 2 == 0, -.10, .02))
        me, c = gores(skin([loop(R, y, n * 2, w, turn=t), loop(R * .55, y + h * .60, n, turn=t), loop(.07, y + h, n, turn=t)], 30), n, t); m.add(me, "felt", "FFFFFF", tint=lambda v, c=c: c * (.86 + .14 * step(y - .1, y + h, v[:, 1]))[:, None])
        add(m, rev([(.17, y + h - .06), (.10, y + h + .10), (0, y + h + .12)], 6, 60), "wood", PAPER)
    bulb(P(m), (0, 3.98, 0), LIGHTS[1], .15, up=True, n=6)
@piece("scene_future_tree_b", 500)
def bulb_tree(m):                                              # a sewn light bulb in its screw socket
    r = [(.30, 0), (.44, .05), (.44, .16), (.38, .22), (.47, .33), (.39, .43), (.48, .54), (.40, .64), (.50, .76), (.44, .90)]; add(m, rev(r, 9, 50), "tin", TIN); add(m, rev([(.34, -.02), (.30, .0)], 9), "wood", INKY)
    prof = [(.40, .86), (.52, 1.12), (1.02, 1.70), (1.34, 2.42), (1.26, 3.10), (.84, 3.68), (.30, 3.98), (0, 4.02)]; n = 14; me, c = gores(rev(prof, n, 95), n // 2, .0, .88); m.add(me, "felt", "FFFFFF", tint=lambda v: c * (.80 + .20 * step(1.0, 2.8, v[:, 1]))[:, None])
    R = lambda y: np.interp(y, [p[1] for p in prof], [p[0] for p in prof]); a = np.arange(23) * TAU / 22; y = 2.35 + .20 * np.where(np.arange(23) % 2 == 0, 1, -1); d = np.c_[np.sin(a), np.zeros(23), np.cos(a)]; add(m, ribbon(d * (R(y) + .035)[:, None] + np.c_[0 * a, y, 0 * a], d, .085), "wood", "FFF3DC")          # the wire inside, embroidered
    add(m, rev([(.16, 3.98), (.12, 4.10), (0, 4.14)], 6, 80), "wood", CORAL)
@piece("scene_future_tree_c", 500)
def atom_tree(m):                                              # pom-poms on pipe cleaners
    add(m, rev([(.40, 0), (.40, .10), (.30, .20), (.30, .44), (.40, .54), (.40, .64), (0, .64)], 7, 40), "wood", SKY); add(m, rev([(.10, .6), (.085, 2.2)], 6), "knit", INKY); c = np.array((0, 2.55, 0)); me, d = pom(c, .92, "small", .08, 1.0, (20, 30, 10), .82, under=-.8); leaf(m, me, d, "plush")
    for k in range(5):
        a = TAU * k / 5 + .3; o = np.array((np.sin(a), .55 if k % 2 else -.25, np.cos(a))); o /= np.linalg.norm(o); e = c + o * 1.45; add(m, stick(c + o * .75, e, .06, 4), "knit", INKY); add(m, knob6(e, .37 if k % 2 else .32), "wood" if k == 2 else "plush", SUN if k == 2 else "FFFFFF", lambda v, k=k, y=e[1]: (.90 if k % 2 else .80) + .10 * step(y - .3, y + .3, v[:, 1]))
    e = c + (0, 1.32, 0); add(m, stick(c + (0, .7, 0), e, .06, 4), "knit", INKY); add(m, knob6(e, .36), "plush", "FFFFFF", lambda v: .88 + .12 * step(e[1] - .3, e[1] + .3, v[:, 1]))
def knob6(c, r, n=7): a = np.linspace(-np.pi / 2, np.pi / 2, 5 if r > .2 else 4); return placed(rev([(max(np.cos(q), 0) if abs(q) < 1.5 else 0, np.sin(q)) for q in a], n, 95), c, (0, 0, 0), r)
@piece("scene_future_tree_d", 500)
def cup_tree(m):                                               # paper cups, one over the other
    pot(m, SUN, .34, .5); n = 11
    for k, (y, R, r, h) in enumerate(((.55, 1.22, .74, 1.35), (1.50, 1.00, .60, 1.22), (2.38, .80, .44, 1.12))):
        me, c = dyed(rev([(R * .985, y + .10), (R * .985 + (r - R) * .22, y + h * .28), (R * .985 + (r - R) * .5, y + h * .55), (r, y + h), (0, y + h + .02)], n, 40), lambda q, y=y, h=h: np.where((np.abs(q[:, 1] - y - h * .40) < h * .14)[:, None], .84, 1.0) * np.ones((len(q), 3))); m.add(me, "felt", "FFFFFF", tint=lambda v, c=c, y=y, h=h: c * (.82 + .18 * step(y, y + h * .8, v[:, 1]))[:, None])
        add(m, rev([(R * 1.04, y - .02), (R * 1.06, y + .08), (R * .96, y + .14)], n, 95), "paper", PAPER)
    add(m, rev([(.40, 3.50), (0, 4.10)], 8, 60), "paper", CORAL); add(m, knob6((0, 4.14, 0), .13, 6), "wood", SUN)
@piece("scene_future_bush", 200)
def caps(m):                                                   # push buttons: crown caps with a stuffed middle
    for r, (x, z), t in ((.43, (0, 0), 1.0), (.31, (.56, .18), .92), (.27, (-.47, .33), .97)):
        w = lambda a: (np.where(np.round(a * 20 / TAU).astype(int) % 2 == 0, 1.10, 1.0), 0); g = lambda q: placed(q, (x, 0, z)); add(m, g(skin([loop(r * 1.22, 0, 20, w), loop(r * 1.02, r * .46, 9)], 60)), "tin", "D5DCE8")
        leaf(m, g(rev([(r * 1.0, r * .44), (r * .88, r * 1.0), (0, r * 1.42)], 8, 95)), lambda v, t=t, r=r: t * (.76 + .24 * step(r * .5, r * 1.3, v[:, 1])))
@piece("scene_future_rock_a", 200)
def gear(m):
    a = P(m, (0, .24, 0), (-68, 0, 12)); n = 8; o = []
    for k in range(n): o += [(TAU * (k - .30) / n, .50), (TAU * (k - .17) / n, .68), (TAU * (k + .17) / n, .68), (TAU * (k + .30) / n, .50)]
    a(plate([(np.cos(t) * r, np.sin(t) * r) for t, r in o], .11), "wood", SUN); a(placed(rev([(.24, 0), (.22, .09), (0, .09)], 8, 40), (0, 0, .11), (90, 0, 0)), "wood", INKY); add(m, rev([(.30, 0), (.26, .22), (0, .22)], 7, 50), "wood", COPPER)
@piece("scene_future_rock_b", 200)
def cell(m):
    a = P(m, (-.62, .29, 0), (0, 0, -90)); battery(a, .29, 1.14, 11); a(rev([(.297, .16), (.297, .28)], 11), "wood", PAPER); add(m, brick((.2, .16, .34), (.1, .06, .28), 0), "paper", CARDD)
@piece("scene_future_rock_c", 200)
def block(m):
    a = P(m, (0, .24, 0), (0, 14, 0)); a(brick((1.12, .46, .66), cut=.05), "wood", CORAL)
    for x in (-.28, .28): a(placed(rev([(.17, 0), (.17, .13), (0, .14)], 8, 50), (x, .23, 0)), "wood", "EC7A66")
    b = P(m, (.52, .15, .42), (0, 50, 0)); b(brick((.5, .30, .32), cut=.04), "wood", SKY); b(placed(rev([(.10, 0), (.10, .09), (0, .1)], 6, 50), (0, .15, 0)), "wood", "6BC0E2")
@piece("scene_future_rock_d", 200)
def bolt(m):
    a = P(m, (0, 0, 0), (0, 0, 7)); a(rev([(.56, 0), (.60, .05), (.60, .30), (.52, .36), (.27, .36)], 6, 30), "tin", TIN); a(rev([(.27, .34), (.32, .42), (.26, .49), (.32, .57), (.26, .66), (.30, .78), (0, .84)], 9, 45), "tin", "AAB6C6"); b = P(m, (.62, .10, .38), (0, 20, 0)); b(rev([(.12, -.1), (.26, -.1), (.26, .10), (.12, .10)], 6, 30), "brass", COPPER)
@piece("scene_future_tuft", 30)
def wires(m):
    v, t, c = [], [], []
    for i in range(5):                                         # wire ends: a thin stalk and a bright tip
        a = i * 1.9; w = np.array([np.cos(a), 0, np.sin(a)]); s = np.array([-w[2], 0, w[0]]); h = .28 + .05 * i; b = len(v); p = w * .16 + (0, h, 0); v += [w * .03 - s * .035, w * .03 + s * .035, p, p - s * .06 + w * .01, p + s * .06 + w * .01, p + w * .06 + (0, .12, 0)]; c += [.66, .66, .78, 1, 1, 1]; t += [(b, b + 1, b + 2), (b + 3, b + 4, b + 5), (b + 3, b + 2, b + 4)]
    v = np.array(v, float); add(m, (v, np.tile((0, 1.0, 0), (len(v), 1)), np.array(t)), "felt", "FFFFFF", lambda _: np.array(c))
def stem(m, h=.3): v = np.array([(-.022, 0, 0), (.022, 0, 0), (0, h, 0), (0, 0, -.022), (0, 0, .022)], float); m.add((v, np.tile((0, 1.0, 0), (5, 1)), np.array([(0, 1, 2), (3, 4, 2)])), "wood", "8FB7C9")
@piece("scene_future_flower_a", 60)
def spoons(m):                                                 # five plastic spoons round a nut
    stem(m); v, t = [], []
    for k in range(5):
        a = TAU * k / 5; w = np.array([np.sin(a), 0, np.cos(a)]); s = np.array([w[2], 0, -w[0]]); b = len(v); v += [(0, .30, 0), *(w * .11 - s * .075 + (0, .32, 0), w * .20 - s * .085 + (0, .35, 0), w * .26 + (0, .37, 0), w * .20 + s * .085 + (0, .35, 0), w * .11 + s * .075 + (0, .32, 0))]; t += [(b, b + q, b + q + 1) for q in range(1, 5)]
    v = np.array(v, float); leaf(m, (v, np.tile((0, 1.0, 0), (len(v), 1)), np.array(t)), lambda v: .80 + .20 * step(.05, .18, np.hypot(v[:, 0], v[:, 2]))); add(m, rev([(.075, .31), (.075, .37), (0, .37)], 6, 40), "wood", SUN)
@piece("scene_future_flower_b", 60)
def cup_flower(m):
    stem(m, .26); w = lambda a: (np.where(np.round(a * 12 / TAU).astype(int) % 2 == 0, .80, 1.0), 0); leaf(m, skin([loop(.05, .22, 6), loop(.20, .38, 12, w)], 100), lambda v: .74 + .26 * step(.05, .18, np.hypot(v[:, 0], v[:, 2]))); add(m, rev([(.07, .27), (.05, .36), (0, .38)], 5, 80), "wood", CORAL)

# --- Things people made ------------------------------------------------------------------------------
def arrow(m, color):
    """Cardboard with a strip of light, tip to +z."""
    for s in (1, -1):
        q = np.array([(0, .43), (s * .51, -.05), (s * .51, -.37), (0, .05)]); v = np.r_[np.c_[q[:, 0], np.full(4, .035), q[:, 1]], np.c_[q[:, 0], np.full(4, -.03), q[:, 1]]]; t = [(0, 1, 2), (0, 2, 3)] + [x for k in range(3) for x in ((k, k + 4, k + 5), (k, k + 5, k + 1))]
        i = np.array(t); i = i if s > 0 else i[:, ::-1]; add(m, soften(v, i, 30), "paper", CARDL); q = np.array([(0, .32), (s * .42, -.09), (s * .42, -.27), (0, .13)]); v = np.c_[q[:, 0], np.full(4, .045), q[:, 1]]; i = np.array([(0, 1, 2), (0, 2, 3)]); add(m, (v, np.tile((0, 1.0, 0), (4, 1)), i if s > 0 else i[:, ::-1]), "glow", color)
@piece("scene_future_arrow_on", 60)
def arrow_on(m): arrow(m, "6FD9E6")
@piece("scene_future_arrow_aside", 60)
def arrow_aside(m): arrow(m, "FFC94D")
@piece("scene_future_lamp", 350)
def lamp(m):                                                   # a bendy straw in a tin, with a little cup for a shade
    tin(P(m), .30, .44, 9, label=CORAL, stripe=PAPER, rib=.04); p = [(0, y, 0) for y in np.linspace(.35, 2.35, 7)] + [(.05, 2.55, 0), (.20, 2.68, 0), (.42, 2.70, 0)]; straw(m, p, .065, SKY, PAPER, 4)
    a = P(m, (.42, 2.70, 0)); a(rev([(.40, -.46), (.30, -.20), (.16, -.02), (.07, .05), (0, .06)], 9, 60), "tin", SUN); a(rev([(0, -.62), (.15, -.52), (.19, -.38), (.13, -.24)], 6, 95), "glow", "FFDF95"); a(rev([(.0, -.21), (.29, -.215)][::-1], 9), "paper", PAPER)
@piece("scene_future_fence_post", 100)
def fence_post(m): battery(P(m), .15, .84, 7); add(m, rev([(.158, .10), (.158, .20)], 8), "wood", PAPER)
@piece("scene_future_fence_rail", 60)
def fence_rail(m):
    for y, c in ((.58, CORAL), (.32, SKY)): add(m, stick((0, y, -.5), (0, y, .5), .045, 5), "wood", c)
@piece("scene_future_bridge_board", 160)
def bridge_board(m):                                           # 1 m deep, stretched along z
    board(P(m), 3.0, 1.0, .18, traces=[[(-1.4, -.3), (-.9, -.3), (-.6, 0), (-.3, 0)], [(1.4, .3), (.95, .3), (.65, 0), (.35, 0)], [(-1.4, .32), (.2, .32), (.45, .32)], [(1.4, -.32), (-.1, -.32)]], chips=[(0, 0, .56, .34)], dots=[(-1.38, -.3), (1.38, .3), (.5, .32), (-.15, -.32)])
@piece("scene_future_bridge_card", 60)
def bridge_card(m):
    me, c = card((3.06, .20, 1.0), front=CARD); add(m, me, "paper", c); add(m, merged([ribbon([(-1.45, .108, z), (1.45, .108, z)], (0, 1, 0), .05) for z in (-.34, -.17, 0, .17, .34)]), "paper", "BC8850")
@piece("scene_future_bridge_beam", 40)
def bridge_beam(m): add(m, brick((2.2, .22, 1.0), cut=0), "wood", NAVY)
@piece("scene_future_bridge_post", 140)
def bridge_post(m):                                            # a felt pen
    add(m, rev([(.14, -.5), (.14, .62)], 8), "wood", PAPER); add(m, rev([(.17, .60), (.17, 1.10), (.12, 1.18), (0, 1.20)], 8, 50), "wood", CORAL); add(m, rev([(.150, .12), (.150, .30)], 8), "wood", CORAL)
def cable(m, long, sag, steps, count, colors, r=.035, size=.10, cap=True):
    z = np.linspace(-.5, .5, steps + 1); at = lambda t: np.array([0, -sag * 4 * t * (1 - t), (t - .5) * long]); add(m, tube(np.array([at(t) for t in z + .5]), [r], 3, crease=100), "wood", INKY)
    for k in range(count): bulb(P(m), at((k + 1) / (count + 1)) + (0, -.02, 0), colors[k % len(colors)], size, cap=cap)
@piece("scene_future_bridge_cable_on", 120)
def cable_on(m): cable(m, 3.0, .20, 4, 2, ["7FE9F2"], .05)
@piece("scene_future_bridge_cable_aside", 120)
def cable_aside(m): cable(m, 3.0, .20, 4, 2, ["FFD36B"], .05)
@piece("scene_future_bridge_wire", 40)
def bridge_wire(m): cable(m, 3.0, .12, 3, 0, [""], .04)
@piece("scene_future_garland", 300)
def garland(m): cable(m, 8.2, .7, 8, 8, LIGHTS, .035, .13)
@piece("scene_future_rim", 90)
def rim(m): cable(m, 3.6, .22, 4, 2, [LIGHTS[0], LIGHTS[1]], .045, .12, cap=False)
@piece("scene_future_pin_dish_stand", 160)
def dish_stand(m): tin(P(m), .24, .30, 8, label=SKY, rib=.03); straw(m, [(0, y, 0) for y in np.linspace(.2, 1.14, 5)], .05, CORAL, PAPER, 5)
@piece("scene_future_pin_dish", 120)
def pin_dish(m):                                               # a cake case that listens; turns round y
    g = lambda q: placed(q, (0, .12, .1), (57, 0, 0)); n = 16; w = lambda a: (np.where(np.round(a * n / TAU).astype(int) % 2 == 0, .93, 1.0), 0); add(m, g(both_sides(skin([loop(.10, .03, 8), loop(.43, .24, n, w)], 60))), "paper", "FFFFFF", lambda v: np.full(len(v), .95)); add(m, g(stick((0, 0, 0), (0, .36, 0), .025, 4)), "wood", INKY); add(m, g(knob6((0, .40, 0), .075, 5)), "wood", SUN)
@piece("scene_future_pin_gem_stand", 120)
def gem_stand(m): tin(P(m), .34, .20, 8, label=LILAC, rib=.03, span=(.25, .75)); add(m, rev([(.22, .19), (.18, .215), (0, .215)], 8, 60), "glow", LIGHTS[0])
@piece("scene_future_pin_gem", 40)
def gem(m):
    me, c = gores(rev([(0, -.34), (.27, .03), (0, .34)], 6, 20), 6, .0, .82); m.add(me, "paper", "FFFFFF", tint=lambda v: c)
@piece("scene_future_sign_board", 60)
def sign_board(m): me, c = card((1.0, 1.02, .16), (0, 1.37, 0)); add(m, me, "paper", c); add(m, brick((1.0, .74, .24), (0, 1.37, 0), 0), "wood", "2A3472")
@piece("scene_future_sign_end", 120)
def sign_end(m):
    me = placed(plate([(0, -.51), (.20, -.46), (.25, -.3), (.25, .3), (.20, .46), (0, .51)], .08), (0, 1.37, 0)); add(m, me, "paper", CARD); add(m, placed(plate([(0, -.37), (.06, -.37), (.10, -.30), (.10, .30), (.06, .37), (0, .37)], .12), (0, 1.37, 0)), "wood", "2A3472")
    add(m, merged([placed(rev([(.05, 0), (.04, .035), (0, .04)], 6, 60), (.165, 1.37 + y, .08), (90, 0, 0)) for y in (-.33, .33)]), "brass", SUN); bulb(P(m), (.12, 1.90, 0), LIGHTS[1], .075, up=True)
@piece("scene_future_sign_post", 80)
def sign_post(m): straw(m, [(0, y, 0) for y in np.linspace(0, 1.5, 6)], .085, CORAL, PAPER, 6)

# --- Crates, with the ink line -----------------------------------------------------------------------------
@piece("prop_future_crate_a", 350)
def crate_a(m):                                                # a parcel somebody sends to the moon
    a = P(m); a(brick((.96, .90, .96), (0, .45, 0), .035), "paper", CARD, grade(-.2, .8, .82)); a(brick((1.0, .925, .24), (0, .455, 0), 0), "paper", "E9CB8E")
    for k in range(4):
        g = lambda q: placed(q, (0, 0, 0), (0, 90 * k, 0)); 
        if k % 2: a(g(merged([tile_flat((.0, .45), .40, .40, .492)])), "paper", PAPER); a(g(placed(fan(np.c_[outline("star", .15, 5, .5), np.zeros(10)], (0, 0, .015)), (0, .45, .50))), "paper", CORAL)
        else: a(g(merged([tile_flat((x, .18), .05, .16, .485) for x in (-.36, -.28, -.20)] )), "paper", INKY)
    a(tube([(-.14, .92, 0), (-.10, 1.04, 0), (.10, 1.04, 0), (.14, .92, 0)], [.03], 4, crease=90), "knit", CORAL)
@piece("prop_future_crate_b", 350)
def crate_b(m):
    a = P(m); battery(a, .42, .98, 14); a(rev([(.432, .12), (.432, .22)], 14), "wood", PAPER)
    for k in range(3): g = lambda q: placed(q, (0, 0, 0), (0, 120 * k, 0)); a(g(merged([tile_flat((0, .42), .24, .07, .428), tile_flat((0, .42), .07, .24, .432)])), "wood", SUN)
@piece("prop_future_crate_c", 350)
def crate_c(m):                                                # a prize capsule with a duckling in it
    a = P(m); n = 14; a(rev([(.24, 0), (.40, .14), (.46, .38), (.46, .44)], n, 80), "wood", ROSE, grade(-.1, .4, .8)); a(rev([(.46, .42), (.50, .46), (.50, .52), (.45, .55)], n, 70), "wood", PAPER); a(rev([(.45, .54), (.40, .76), (.24, .92), (0, .97)], n, 90), "ceramic", "BFE4F0"); a(placed(rev([(.13, 0), (.11, .05), (0, .06)], 8, 60), (0, .95, 0)), "wood", SUN)
    for k in range(3): t = TAU * k / 3; a(placed(fan(np.c_[outline("heart", .10, steps=10), np.zeros(10)], (0, 0, .02)), (np.sin(t) * .455, .25, np.cos(t) * .455), (14, np.degrees(t), 0)), "wood", PAPER)
from scene_future_marks import *
from scene_future_view import *
