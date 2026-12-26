"""The six landmarks of Neon Skyworks and the homes far away, in metres, front to +z. Moving parts are pieces of their own."""
from scene_future_kit import *
from shapes import _len
def knob(c, r, n=8, rows=5): a = np.linspace(-np.pi / 2, np.pi / 2, rows + 1); return placed(rev([(np.cos(q) if abs(q) < 1.5 else 0, np.sin(q)) for q in a], n, 95), c, (0, 0, 0), r)
def panel(c, w, h, color, m, by=(0, 0, 0), turn=(0, 0, 0), mat="paper"): add(m, placed(tile_flat(c, w, h), by, turn), mat, color)
def eyes(m, c, r, x, color="2B1830"): add(m, merged([placed(fan([(np.cos(q) * r, np.sin(q) * r * 1.3, 0) for q in np.arange(7) * TAU / 7], (0, 0, r * .4)), np.array(c) + (s * x, 0, 0)) for s in (1, -1)]), "clay", color)

# --- Rocket: three tins, a party hat and cardboard fins ----------------------------------------------------
@piece("scene_future_rocket_pad", 1500)
def rocket_pad(m):
    a = P(m); n = 24; add(m, rev([(2.36, 0), (2.42, .05), (2.42, .24), (2.32, .32)], n, 60), "tin", TIN); me, c = stripes(rev([(2.32, .31), (1.72, .335)], n), n, SUN, INKY); add(m, me, "paper", c); add(m, rev([(1.74, .33), (0, .34)], n), "paper", CARD)
    for x in (-1.88, -1.22): me, c = card((.15, 4.9, .10), (x, 2.75, -.5)); add(m, me, "paper", c)
    for k in range(5): add(m, placed(popsicle(1.0, .17, .05, 4), (-1.55, 1.0 + k * .95, -.42), (0, 0, (-3, 2, -2, 3, -1)[k])), "wood", ("E9B45A", "E2604F", "E9B45A", "45A9D4", "E9B45A")[k])
    add(m, placed(popsicle(1.2, .20, .06, 4), (-.98, 3.3, -.36)), "wood", CORAL); bulb(a, (-1.55, 5.18, -.5), LIGHTS[2], .16, up=True, n=6)
    for k in range(4): t = TAU * (k + .5) / 4; bulb(a, (np.sin(t) * 2.05, .33, np.cos(t) * 2.05), LIGHTS[k], .12, up=True)
@piece("scene_future_rocket", 1500)
def rocket(m):
    a = P(m); n = 16; add(m, rev([(.52, -.02), (.40, .16), (.62, .34)], 12, 60), "tin", INKY); a(rev([(0, -.62), (.22, -.40), (.36, -.12), (.30, .04)], 7, 80), "glow", "FFC25A")
    tin(a, .93, 1.22, n, y=.30, label=CORAL, span=(.14, .86), rib=.07, top=False); tin(a, .93, 1.32, n, y=1.52, label=PAPER, span=(.12, .88), rib=.07, top=False)
    me, c = stripes(rev([(.96, 1.66), (.96, 1.86)], n), n, SKY, PAPER); a(placed(me, (0, .0, 0), (0, 0, 0), (1.004, 1, 1.004)), "paper", c)
    prof = [(1.02, 2.80), (.84, 3.20), (.56, 3.74), (.28, 4.22), (0, 4.62)]; me = rev(prof, 14, 95); me, c = dyed(me, lambda q: np.where((np.floor(q[:, 1] * 2.2 + (np.arctan2(q[:, 0], q[:, 2]) % TAU) / TAU) % 2 == 0)[:, None], rgb(SUN), rgb("F6CD6B"))); add(m, me, "paper", c); a(rev([(1.02, 2.80), (.9, 2.83)][::-1], 14), "paper", CARDD); a(knob((0, 4.66, 0), .17, 8, 4), "plush", CORAL)
    f = lambda q: placed(q, (0, 2.22, .90), (90, 0, 0)); a(f(rev([(.46, 0), (.46, .10), (.37, .14), (.35, .06), (0, .06)], 14, 40)), "brass", SUN); a(f(rev([(.35, .055), (0, .075)], 12)), "wood", "2F6E9C"); a(placed(knob((0, 0, 0), .24, 9, 4), (0, 2.14, .98), (0, 0, 0), (1, .95, .45)), "felt", "F2D3A6"); eyes(m, (0, 2.18, 1.092), .030, .085)
    for s in (1, -1): a(placed(knob((0, 0, 0), .085, 6, 3), (s * .17, 2.36, .97), scale=(1, 1, .6)), "felt", "E0A46E")
    for k in range(3):
        t = np.degrees(TAU * k / 3 + 1.05); me = plate([(.84, 1.30), (.84, .42), (1.62, -.32), (1.70, .42)][::-1], .075); me, c = dyed(me, lambda q: np.where((np.abs(q[:, 2]) > .07)[:, None], rgb(SKY), rgb(CARDD))); add(m, placed(me, turn=(0, t - 90, 0)), "paper", c); g = lambda q: placed(q, turn=(0, t - 90, 0)); 
        for z in (1, -1): a(g(placed(fan(np.c_[outline("star", .20, 5, .5), np.zeros(10)], (0, 0, .02)), (1.27, .46, .078 * z), (0, 0 if z > 0 else 180, 0))), "paper", PAPER)
    a(merged([placed(brick((.10, .50, .03), cut=0), (np.sin(t) * .965, 1.52, np.cos(t) * .965), (0, np.degrees(t), 8)) for t in (.62, 2.7, 4.6)]), "paper", "E9CB8E")

# --- Globe: a beach ball of felt on a colander, with a tin satellite ------------------------------------------
@piece("scene_future_globe_stand", 900)
def globe_stand(m):
    a = P(m); n = 22; add(m, rev([(2.0, 0), (2.08, .06), (2.0, .14), (1.92, .20), (1.62, .52), (1.05, .74), (.62, .80), (0, .80)], n, 60), "tin", TIN); add(m, rev([(.40, .78), (.34, .92), (.22, 1.0), (0, 1.0)], 12, 60), "brass", COPPER); pencil(m, 1.6, .13, SUN, tip=False, by=(0, .35, 0))
    out = []
    for r, y, k in ((1.77, .36, 16), (1.34, .635, 11)):        # the holes, as dark dots
        for j in range(k): t = TAU * (j + .5) / k; nn = np.array([np.sin(t) * .55, .84, np.cos(t) * .55]); out.append(facing(fan([(np.cos(q) * .075, np.sin(q) * .075, .02) for q in np.arange(5) * TAU / 5], (0, 0, .02)), (np.sin(t) * r, y, np.cos(t) * r), nn))
    add(m, merged(out), "wood", INKY)
    for k in range(4): t = TAU * (k + .5) / 4; bulb(a, (np.sin(t) * 1.98, .10, np.cos(t) * 1.98), LIGHTS[k], .13, up=True)
def blob(k, r): return [(np.cos(t) * r * (1 + .22 * np.sin(t * 2 + k) + .14 * np.sin(t * 3 + k * 2)), np.sin(t) * r * (1 + .2 * np.cos(t * 2 + k * 3))) for t in np.arange(10) * TAU / 10]
@piece("scene_future_globe", 1300)
def globe(m):
    f = ball((0, 0, 0), 1.38); a = np.linspace(-np.pi / 2, np.pi / 2, 11); me, c = stripes(rev([(max(np.cos(q), 0) * 1.38 if abs(q) < 1.5 else 0, np.sin(q) * 1.38) for q in a], 20, 95), 5, "3C8BD0", "3480C4"); add(m, me, "felt", c)
    for k, (yaw, up, r) in enumerate(((.3, .42, .58), (2.2, -.2, .62), (3.9, .5, .52), (5.1, -.4, .50), (1.3, -.72, .36))):
        o = np.array([np.sin(yaw) * np.cos(up), np.sin(up), np.cos(yaw) * np.cos(up)]) * 1.38; n = 10; q = np.array(blob(k, 1.0)); add(m, spot(f, o, r, n, .05, .02, q), "felt", ("6DBF6A", "86C95E")[k % 2]); z = o / 1.38; x = np.cross((0, 1, 0), z); x /= np.linalg.norm(x); y = np.cross(z, x); path = np.array([o + (x * p + y * w) * r * .80 for p, w in np.r_[q, q[:1]]]); add(m, dashes(f, path, .11, 1.0, .035, .065), "felt", PAPER)
    for yaw, up, c in ((.35, .5, CORAL), (3.9, .55, SUN)):
        o = np.array([np.sin(yaw) * np.cos(up), np.sin(up), np.cos(yaw) * np.cos(up)]); add(m, stick(o * 1.36, o * 1.36 + (0, .55, 0), .025, 4), "wood", INKY); add(m, both_sides(fan([(0, 0, 0), (.36, .11, 0), (0, .24, 0)], (.12, .12, .01), (0, 0, 1))) if False else placed(brick((.34, .22, .03), cut=0), o * 1.36 + (.18, .44, 0)), "paper", c)
    add(m, placed(hoop_(1.52, .045, 24), turn=(90, 0, 0)), "wood", "E2B06C"); add(m, knob((0, 1.52, 0), .10, 6, 3), "brass", SUN); add(m, knob((0, -1.52, 0), .10, 6, 3), "brass", SUN)
def hoop_(R, r, n=20, sides=5):
    a, b = np.arange(n) * TAU / n, np.arange(sides) * TAU / sides; A, B = np.meshgrid(a, b, indexing="ij"); v = np.stack([np.sin(A) * (R + np.cos(B) * r), np.sin(B) * r, np.cos(A) * (R + np.cos(B) * r)], -1).reshape(-1, 3); nn = np.stack([np.sin(A) * np.cos(B), np.sin(B), np.cos(A) * np.cos(B)], -1).reshape(-1, 3)
    t = []
    for i in range(n):
        for j in range(sides): p, q, s, w = i * sides + j, i * sides + (j + 1) % sides, (i + 1) % n * sides + j, (i + 1) % n * sides + (j + 1) % sides; t += [(p, s, q), (s, w, q)]
    t = np.array(t); f = np.cross(v[t[:, 1]] - v[t[:, 0]], v[t[:, 2]] - v[t[:, 0]]); return v, nn, t if (f * nn[t[:, 0]]).sum() > 0 else t[:, ::-1]
@piece("scene_future_globe_belt", 600)
def globe_belt(m):
    add(m, hoop_(2.0, .035, 26, 4), "wood", INKY); a = P(m, (2.0, -.2, 0)); tin(a, .19, .42, 9, label=CORAL, rib=.03)
    for s in (1, -1): me, c = card((.05, .34, .46), front="3B66B8"); a(placed(me, (0, .21, s * .46)), "paper", c); a(merged([placed(brick((.065, .30, .03), cut=0), (0, .21, s * (.46 + z))) for z in (-.09, .09)]), "paper", "8FB4E8"); a(stick((0, .21, s * .15), (0, .21, s * .25), .03, 4), "wood", INKY)
    a(stick((0, .4, 0), (0, .66, 0), .02, 4), "wood", INKY); a(knob((0, .68, 0), .06, 5, 3), "wood", SUN); add(m, knob((-2.0, 0, 0), .20, 8, 5), "plush", "F2E3BE")

# --- Claw machine: a removal box with a window cut in it -------------------------------------------------------
@piece("scene_future_claw", 2300)
def claw(m):
    a = P(m); me, c = card((3.4, 1.55, 3.1), (0, .775, 0), front=CORAL, edge=CORAL); add(m, me, "paper", CORAL, grade(-.4, 1.4, .80)); me, c = card((3.56, .16, 3.26), (0, 1.58, 0), front=CARDL); add(m, me, "paper", c); add(m, brick((3.52, .22, 3.22), (0, .11, 0), 0), "wood", INKY)
    for x in (-1.55, 1.55):
        for z in (-1.4, 1.4): add(m, brick((.22, 2.7, .12), (x, 2.95, z), 0), "wood", SUN); add(m, merged([ribbon([(x - .10, y, z + .067), (x - .10 + (.13 if k % 3 == 0 else .07), y, z + .067)], (0, 0, 1), .03) for k, y in enumerate(np.linspace(1.75, 4.15, 13))]), "wood", "7A4A34")
    add(m, brick((3.0, 2.6, .08), (0, 2.95, -1.42), 0), "paper", "6F62B8"); 
    for x, y in ((-1.0, 3.6), (.2, 3.2), (1.05, 3.8)): add(m, placed(fan(np.c_[outline("star", .20, 5, .5), np.zeros(10)], (0, 0, .03)), (x, y, -1.375)), "paper", "F6D98A")
    add(m, brick((3.56, .80, 3.26), (0, 4.65, 0), .05), "paper", CORAL); k = 8; w = 3.56 / k
    for i in range(k):                                         # the awning, scalloped
        x = -1.78 + w * (i + .5); v = np.array([(x - w / 2, 4.62, 1.64), (x + w / 2, 4.62, 1.64), (x + w / 2, 4.22, 2.02), (x, 4.08, 2.08), (x - w / 2, 4.22, 2.02)]); add(m, both_sides(soften(v, np.array([(0, 4, 3), (0, 3, 1), (1, 3, 2)]), 40)), "felt", PAPER if i % 2 else SKY)
    for i in range(3): add(m, placed(fan(np.c_[outline("star", .20, 5, .5), np.zeros(10)], (0, 0, .04)), ((i - 1) * .9, 4.84, 1.64)), "paper", "F6D98A")
    for i in range(5): bulb(a, (-1.4 + i * .7, 5.04, 1.35), LIGHTS[i % 4], .12, up=True)
    add(m, brick((1.0, .80, .10), (-.85, .72, 1.56), 0), "wood", INKY); add(m, brick((1.16, .12, .22), (-.85, 1.16, 1.60), 0), "paper", CARDL); add(m, brick((.34, .46, .08), (.35, .85, 1.57), 0), "brass", SUN); add(m, brick((.05, .24, .10), (.35, .87, 1.58), 0), "wood", INKY)
    me, c = card((1.4, .16, .66), (.85, 1.62, 1.84), front=CARDL); add(m, me, "paper", c); add(m, stick((.55, 1.68, 1.86), (.46, 2.08, 1.86), .045, 5), "wood", PAPER); add(m, knob((.45, 2.18, 1.86), .19, 8, 5), "wood", ROSE); a(placed(rev([(.17, 0), (.17, .07), (.12, .12), (0, .13)], 9, 60), (1.16, 1.70, 1.88)), "wood", LIME)
    for i, (x, y, z, r) in enumerate(((-1.05, 1.95, -.7, .40), (-.25, 1.98, -.85, .38), (.62, 1.95, -.7, .40), (1.18, 1.94, -.1, .34), (-1.12, 1.92, .25, .36), (-.4, 1.95, .1, .40), (.42, 1.93, .25, .38), (-.72, 1.90, .85, .34), (.05, 1.90, .88, .33), (.85, 1.88, .82, .34))):
        col = (SKY, SUN, LIME, ROSE, "A78BE0")[(i * 3) % 5]; add(m, knob((x, y, z), r, 8, 5), "plush", col, grade(1.5, 2.2, .78))
        if i % 2 == 0: [add(m, knob((x + s * r * .66, y + r * .80, z), r * .36, 5, 3), "plush", col) for s in (1, -1)]
        eyes(m, (x, y + r * .22, z + r * .93), .04, r * .36)
@piece("scene_future_claw_hook", 400)
def claw_hook(m):
    a = P(m); add(m, stick((0, .1, 0), (0, 1.0, 0), .05, 5), "wood", INKY); tin(a, .27, .30, 9, y=-.10, label=SUN, rib=.03)
    for k in range(3): g = lambda q: placed(q, turn=(0, 120 * k, 0)); a(g(tube([(0, -.06, .18), (0, -.24, .46), (0, -.46, .46), (0, -.66, .22)], [.06, .065, .06, .03], 5, crease=80)), "tin", TIN); a(g(knob((0, -.24, .47), .09, 6, 3)), "wood", CORAL)

# --- Listening dish: the umbrella that turned inside out ----------------------------------------------------------
@piece("scene_future_dish_base", 1300)
def dish_base(m):
    a = P(m); n = 18; add(m, rev([(2.2, 0), (2.26, .06), (2.2, .24), (2.05, .30), (0, .32)], n, 50), "tin", TIN)
    for y, r0, r1, h, c in ((.30, 1.12, 1.30, .74, "D9784E"), (.98, .86, 1.02, .66, SKY), (1.58, .58, .74, .54, "E9B45A")):       # flower pots, upside down
        add(m, rev([(r1, y), (r1, y + h * .26), (r1 * .93, y + h * .28), (r0 * .90, y + h), (0, y + h)], n - 4, 45), "clay", c, grade(y - .3, y + h, .84))
    dx = 1.27; add(m, placed(plate(arch(.62, .62), .05), (0, .32, 1.24)), "wood", INKY); add(m, placed(rev([(.05, 0), (.04, .06), (0, .07)], 6, 60), (.18, .60, 1.29), (90, 0, 0)), "brass", SUN)
    b = P(m, (1.42, .30, 1.0), (0, 14, 0)); me, c = card((.92, .62, .5), (0, .31, 0), front=CORAL); b(me, "paper", c); b(tile_flat((0, .36), .62, .34, .256), "wood", INKY); b(merged([ribbon(np.c_[np.linspace(-.27, .27, 9), .36 + np.array([0, .02, -.03, .10, -.11, .07, -.02, .02, 0]), np.full(9, .262)], (0, 0, 1), .035)]), "glow", LIGHTS[3])
    for x in (-.24, .24): b(stick((x, .60, 0), (x * 1.9, 1.02, -.05), .02, 4), "tin", TIN); b(knob((x * 1.9, 1.04, -.05), .05, 5, 3), "wood", SUN)
    add(m, tube(curve([(1.0, .34, 1.1), (.9, .36, 1.7), (.2, .36, 1.8), (-.5, .36, 1.5)], 8), [.04], 4, crease=95), "wood", INKY)
@piece("scene_future_dish", 1100)
def dish(m):
    for s in (-.42, .42): add(m, placed(popsicle(1.35, .30, .06, 4), (s, .50, 0), (0, 90, 90)), "wood", CORAL)
    add(m, stick((-.6, .82, 0), (.6, .82, 0), .07, 6), "brass", SUN); g = lambda q: placed(q, (0, .9, .15), (43, 0, 0)); n = 8; w = lambda a: (np.where(np.round(a * n * 2 / TAU).astype(int) % 2 == 0, 1.0, .93), np.where(np.round(a * n * 2 / TAU).astype(int) % 2 == 0, 0, .06))
    rows = [loop(.12, .02, n), loop(.85, .16, n), loop(1.60, .55, n * 2, w), loop(2.14, 1.12, n * 2, w)]; me = skin(rows, 30); v, nn, i = me
    k = lambda q: np.floor((np.arctan2(q[:, 0], q[:, 2]) % TAU) / TAU * n + 1e-6).astype(int) % 2 == 0
    out, c = dyed(me, lambda q: np.where(k(q)[:, None], rgb(CORAL), rgb("CF5344"))); add(m, g(out), "felt", c); inn, c = dyed((v + (0, .03, 0), -nn, i[:, ::-1]), lambda q: np.where(k(q)[:, None], rgb("6CC0E0"), rgb(PAPER))); add(m, g(inn), "felt", c, lambda v: np.full(len(v), .97))
    for j in range(n): t = TAU * j / n; d = np.array([np.sin(t), 0, np.cos(t)]); add(m, g(tube([d * .2 + (0, .10, 0), d * .85 + (0, .23, 0), d * 1.60 + (0, .62, 0), d * 2.14 + (0, 1.19, 0)], [.028], 3, crease=100)), "tin", TIN); add(m, g(knob(d * 2.17 + (0, 1.20, 0), .07, 5, 3)), "wood", SUN)
    add(m, g(stick((0, 0, 0), (0, 1.62, 0), .055, 6)), "wood", CARDL); bulb(lambda q, *r: add(m, g(q), *r[:2]), (0, 1.66, 0), LIGHTS[1], .22, up=True, n=8)

# --- Charging tower: one enormous battery in a biscuit tin ---------------------------------------------------------
@piece("scene_future_charger", 1700)
def charger(m):
    a = P(m); n = 18; add(m, rev([(1.88, 0), (1.94, .05), (1.88, .34), (1.78, .42), (0, .44)], n, 50), "tin", TIN); me, c = stripes(rev([(1.915, .10), (1.905, .30)], n), n, CORAL, PAPER); add(m, me, "paper", c)
    add(m, rev([(.98, .42), (1.04, .52), (1.04, 3.25)], n, 60), "wood", NAVY, grade(.2, 2.6, .80)); add(m, rev([(1.055, 3.25), (1.055, 4.30), (.96, 4.44), (0, 4.46)], n, 50), "brass", COPPER); add(m, rev([(.40, 4.44), (.40, 4.78), (.34, 4.84), (0, 4.85)], 12, 45), "tin", TIN); add(m, rev([(1.06, 3.12), (1.06, 3.30)], n), "wood", PAPER)
    f = lambda y, r=1.0: np.array([0, y, r]); bolt = np.array([(.26, .84), (-.46, -.10), (-.05, -.10), (-.26, -.84), (.46, .16), (.05, .16)]); arc_ = lambda p, lift: np.c_[np.sin(p[:, 0] / 1.04) * (1.04 + lift), p[:, 1] + 1.98, np.cos(p[:, 0] / 1.04) * (1.04 + lift)]
    for s, lift, col in ((1.22, .03, INKY), (1.0, .055, SUN)): v = arc_(bolt * s, lift); t = np.array([(0, 1, 2), (0, 2, 5), (2, 3, 4), (2, 4, 5)]); add(m, soften(v, t, 60), "paper", col)
    for k in range(5):                                         # how full it is
        q = np.array([(-.13, -.11), (.13, -.11), (.13, .11), (-.13, .11)]) + (1.02, -.72 + k * .36); add(m, soften(arc_(q, .03), np.array([(0, 1, 2), (0, 2, 3)]), 60), "glow" if k < 4 else "wood", LIGHTS[3] if k < 4 else "56609C")
    for w, h in ((.50, .13), (.13, .50)): q = np.array([(-w, -h), (w, -h), (w, h), (-w, h)]) / 2 + (0, 1.80); add(m, soften(arc_(q, .035 + h * .02), np.array([(0, 1, 2), (0, 2, 3)]), 60), "wood", PAPER)
    add(m, tube(curve([(1.0, .60, .5), (1.55, .75, 1.0), (1.72, .42, 1.6), (1.55, .20, 2.1), (1.0, .14, 2.35)], 9), [.07], 5, crease=95), "wood", INKY)
    b = P(m, (.72, .16, 2.40), (0, -76, 0)); b(brick((.42, .28, .50), cut=.05), "wood", CORAL); b(merged([brick((.06, .05, .34), (x, 0, .40), 0) for x in (-.11, .11)]), "tin", TIN)
@piece("scene_future_charger_halo", 460)
def charger_halo(m):
    add(m, hoop_(1.45, .075, 24, 5), "wood", "E2B06C")
    for k, c in enumerate((SKY, ROSE, SUN)): t = TAU * k / 3; add(m, knob((np.sin(t) * 1.45, 0, np.cos(t) * 1.45), .24, 8, 5), "plush", c)

# --- Arcade corner: games out of removal boxes ----------------------------------------------------------------------
ART = [["..x...x..", "...x.x...", "..xxxxx..", ".xx.x.xx.", "xxxxxxxxx", "x.xxxxx.x", "x.x...x.x", "...x.x..."], [".xxxx.", "xxxxxx", "x.xx.x", "xxxxxx", "xxxxxx", "x.xx.x"]]
def cabinet(m, body, side, art, lamp):
    a = P(m); shape = [(-1.05, 0), (1.05, 0), (1.05, 1.65), (1.30, 1.85), (.42, 2.05), (.22, 3.95), (.80, 4.15), (.80, 4.82), (-1.05, 4.82)]        # z, y
    inner = np.array([(z * .97, .03 + y * .985) for z, y in shape]); quad = [(0, 1, 2), (0, 2, 4), (2, 3, 4), (0, 4, 5), (0, 5, 8), (5, 6, 7), (5, 7, 8)]
    def slab_(p, x0, x1, c0, c1):
        p = np.array(p); n = len(p); v = np.r_[np.c_[np.full(n, x0), p[:, 1], p[:, 0]], np.c_[np.full(n, x1), p[:, 1], p[:, 0]]]; t = [(i, j, k) for i, j, k in quad] + [(k + n, j + n, i + n) for i, j, k in quad] + [q for i in range(n) for q in ((i, i + n, (i + 1) % n + n), (i, (i + 1) % n + n, (i + 1) % n))]
        v, t = v, np.array(t); mid = v.mean(0); me = soften(v, t, 30); return dyed(me, lambda q: np.where((np.abs(np.abs(q[:, 0] - (x0 + x1) / 2) - (x1 - x0) / 2) < .004)[:, None], rgb(c0), rgb(c1)))
    me, c = slab_(inner, -1.2, 1.2, body, body); add(m, me, "paper", c, grade(-.5, 1.6, .82))
    for s in (-1, 1): x = s * 1.26; me, c = slab_(shape, x - .08, x + .08, side, CARDD); add(m, me, "paper", c)
    for s in (-1, 1):
        for k, (z, y, r, c) in enumerate(((-.35, 3.35, .42, SUN), (-.45, 1.2, .34, PAPER))): add(m, placed(fan(np.c_[outline("star", r, 5, .5), np.zeros(10)], (0, 0, .03)), (s * 1.345, y, z), (0, 90 * s, 0)), "paper", c)
    g = lambda q: placed(q, (0, 3.0, .325), (-6, 0, 0)); add(m, g(brick((2.26, 1.72, .08), cut=0)), "paper", CARDL); add(m, g(placed(brick((1.98, 1.46, .11), cut=0), (0, 0, 0))), "wood", "1E2148"); rows = ART[art]; d = .155
    add(m, g(merged([tile_flat(((x - (len(r) - 1) / 2) * d, ((len(rows) - 1) / 2 - y) * d), d * .92, d * .92, .062) for y, r in enumerate(rows) for x, q in enumerate(r) if q == "x"])), "glow", lamp)
    add(m, brick((2.2, .52, .06), (0, 4.49, .80), 0), "paper", PAPER); [add(m, placed(fan(np.c_[outline("star", .20, 5, .5), np.zeros(10)], (0, 0, .03)), (x, 4.49, .84)), "paper", (CORAL, SKY, SUN)[k]) for k, x in enumerate((-.7, 0, .7))]
    for k in range(3): bulb(a, (-.85 + k * .85, 4.80, .60), LIGHTS[k], .11, up=True)
    d_ = lambda q, x: placed(q, (x, 1.96, .90), (13, 0, 0)); add(m, d_(stick((0, 0, 0), (0, .36, 0), .05, 5), -.62), "wood", PAPER); add(m, d_(knob((0, .44, 0), .19, 8, 5), -.62), "wood", CORAL if body != CORAL else SKY)
    for k in range(3): w = lambda t: (np.where(np.round(t * 12 / TAU).astype(int) % 2 == 0, 1.12, 1), 0); add(m, d_(skin([loop(.16, .0, 12, w), loop(.13, .10, 6), loop(0, .11, 1)], 50), .02 + k * .40), "wood", (SUN, LIME, ROSE)[k])
    add(m, brick((.86, .70, .06), (0, .78, 1.06), 0), "paper", CARDL)
    for x in (-.2, .2): add(m, brick((.07, .28, .06), (x, .84, 1.09), 0), "wood", INKY)
@piece("scene_future_arcade_a", 1500)
def arcade_a(m): cabinet(m, "8069C8", NAVY, 0, LIGHTS[3])
@piece("scene_future_arcade_b", 1500)
def arcade_b(m): cabinet(m, CORAL, "2F7F8E", 1, LIGHTS[1])
@piece("scene_future_arcade_coin", 200)
def arcade_coin(m):                                            # chocolate money
    w = lambda a: (np.where(np.round(a * 20 / TAU).astype(int) % 2 == 0, 1.0, .95), 0); g = lambda q: placed(q, turn=(90, 0, 0)); add(m, g(skin([loop(0, -.10, 1), loop(.60, -.09, 10), loop(.70, 0, 20, w), loop(.60, .09, 10), loop(0, .10, 1)], 40)), "brass", "EDB43C")
    for s in (1, -1): add(m, placed(fan(np.c_[outline("star", .34, 5, .5), np.zeros(10)], (0, 0, .04)), (0, 0, .11 * s), (0, 0 if s > 0 else 180, 0)), "brass", "FFE08A")

# --- Far away ----------------------------------------------------------------------------------------------------------
@piece("scene_future_home_a", 520)
def home_a(m):                                                 # a tin with a bowl for a dome; made for a size of 1.2
    a = P(m); add(m, rev([(1.34, 0), (1.34, .14), (1.22, .20)], 14, 40), "paper", CARD); tin(a, 1.18, .92, 14, y=.18, label=PAPER, rib=.07, top=False); add(m, rev([(1.26, 1.06), (1.24, 1.18), (1.04, 1.62), (.62, 1.98), (.16, 2.12), (0, 2.12)], 14, 80), "ceramic", CORAL); add(m, stick((0, 2.05, 0), (0, 2.70, 0), .05, 4), "wood", PAPER); bulb(a, (0, 2.72, 0), LIGHTS[1], .15, up=True)
    add(m, placed(plate(arch(.52, .76), .05), (0, .18, 1.20)), "wood", NAVY)
    for t in (-1.0, 1.0, 2.4): add(m, placed(rev([(.19, 0), (.17, .05), (0, .05)], 7, 50), (np.sin(t) * 1.19, .70, np.cos(t) * 1.19), (90, 0, 0) if False else (90, 0, 0)) if False else facing(rev_face(.18), (np.sin(t) * 1.21, .68, np.cos(t) * 1.21), (np.sin(t), 0, np.cos(t))), "glow", "FFCF72")
def rev_face(r, n=7): return fan([(np.cos(q) * r, np.sin(q) * r, 0) for q in np.arange(n) * TAU / n], (0, 0, .03))
@piece("scene_future_home_b", 520)
def home_b(m):                                                 # a roll of tape round a felt pen; made for a size of 2.8
    a = P(m); add(m, rev([(.36, 0), (.36, 3.0)], 9), "wood", PAPER); add(m, rev([(.46, 2.95), (.46, 3.70), (.30, 4.0), (0, 4.05)], 9, 50), "wood", CORAL); n = 18; q = [(1.72, 2.10), (2.24, 2.10), (2.24, 2.68), (1.72, 2.68)]; add(m, rev([q[0], q[1]][::-1], n), "paper", CARDD); add(m, rev([q[1], q[2]], n), "paper", SUN); add(m, rev([q[2], q[3]], n), "paper", "F6CD6B"); add(m, rev([q[3], q[0]], n), "paper", CARD)
    for k in range(3): add(m, placed(brick((.16, .12, 1.5), cut=0), turn=(0, 120 * k, 0), by=(np.sin(np.radians(120 * k)) * 1.05, 2.38, np.cos(np.radians(120 * k)) * 1.05)), "wood", CARDL)
    for k in range(6): t = TAU * k / 6; add(m, facing(rev_face(.15, 6), (np.sin(t) * 2.23, 2.39, np.cos(t) * 2.23), (np.sin(t), 0, np.cos(t))), "glow", LIGHTS[0])
@piece("scene_future_home_c", 420)
def home_c(m):                                                 # the little rocket somebody parked
    a = P(m); add(m, rev([(.30, .10), (.42, .34)], 9), "tin", INKY); tin(a, .58, 1.3, 11, y=.34, label=SKY, rib=.05, top=False); add(m, rev([(.66, 1.62), (.40, 2.25), (0, 2.95)], 11, 90), "paper", ROSE); add(m, facing(rev_face(.22, 8), (0, 1.08, .61), (0, 0, 1)), "glow", "FFCF72")
    for k in range(3): add(m, placed(placed(plate([(.52, .95), (.52, .35), (1.05, .0), (1.05, .45)][::-1], .06)), turn=(0, 120 * k + 30, 0)), "paper", CORAL)
