"""The eight rides of the world map (0.7.0). One big ride carries the whole party: six seats on three rising decks, driving toward +z, standing on y = 0.
RIDES below is what goes into game/data/rides.json. The heads and prows are the designs the user approved on 25 December."""
from rides_new_kit import *
from shapes import _len
DYES = {"ride_": {0: "fixed", "wood": "fixed", "felt": "fixed", "tin": "fixed", "brass": "fixed", "clay": "fixed", "paper": "fixed", "ceramic": "fixed"}}
WINE, WINE2, BRASS, SOOT, SOOT2, FIRE = "9E2433", "7A1A2B", "F0B440", "35303F", "4A4456", "FF9A1E"
SHELL, SHELL2, BUG, AMBER, LAMP = "12805A", "0B5A48", "2C2436", "FFB52E", "FF8A10"
NIGHT, NIGHT2, VIOLET, GHOST = "2B2142", "3E2F60", "9A62F0", "2FD23C"
HULL, HULL2, HULL3, PINK2, NEON = "2A2A72", "4541A0", "1B1A46", "FF2F86", "00C4F0"
PELT, PELT2, SNOW, ICE, ICE2, EYE = "35548C", "1F3260", "EAF4FF", "6FD8FF", "B8F0FF", "00C8FF"
PLANK, PLANK2, CLAW, CLOTH, TEAL2 = "4B2C33", "633A3A", "FF5A36", "F6E4BE", "1FA79C"
EBONY, EBONY2, GOLD2, BONE, REDW, RUBY = "2C2632", "453C50", "F2B33A", "F7EAD0", "A32338", "FF2A1E"
INKB, INKB2, PAGE, PAGE2, RIBBON, PRINT = "1F3F66", "2C5C8C", "F6EACB", "E2CFA2", "E0303E", "6B5A60"

# --- the approved heads, in the space of the first one-seat designs; put() sets them into the big ones ---
def dome(c, r, a0, a1, nu, nv, up=1.0):
    """A quarter shell from the middle line down to the side; nu along z, nv from top to edge."""
    out = []
    for i in range(nu + 1):
        t = a0 + (a1 - a0) * i / nu; z, w = -np.cos(t), max(np.sin(t), .02) ** .75
        for j in range(nv + 1): q = np.radians(104) * j / nv; out.append((c[0] + r[0] * w * np.sin(q) ** .8, c[1] + r[1] * w * np.sign(np.cos(q)) * abs(np.cos(q)) ** up, c[2] + r[2] * z))
    tri, tag = [], []
    for i in range(nu):
        for j in range(nv): a = i * (nv + 1) + j; b = a + nv + 1; tri += [(a, b, b + 1), (a, b + 1, a + 1)]; tag += [(i, j)] * 2
    v, tri = np.array(out), np.array(tri); p = v[tri]; w = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]); 
    if (w * (p.mean(1) - np.array(c))).sum() < 0: tri = tri[:, ::-1]
    return soften(v, tri, 60), tag
def bat_face(m):
    # a bat's face as the front, everything on its own flat z
    face = np.array([(0, -.42), (.16, -.38), (.36, -.20), (.42, .02), (.46, .30), (.56, .66), (.30, .42), (.12, .30), (0, .33)]); face = np.r_[face, (face * (-1, 1))[-2:0:-1]]; on = lambda me: placed(me, (0, .70, .78), (6, 0, 0))
    add(m, on(slab(face, .07, .05, .06)), "felt", "3E2C6C")
    add(m, twins(on(decal([(.29, .31), (.43, .27), (.52, .55)], (0, 0, .085)))), "felt", "C77BF0")
    add(m, twins(on(slab_at([(-.15, .05), (-.11, -.07), (.06, -.055), (.15, .09)], (.20, .07, .105), 24))), "glow", GHOST)
    add(m, twins(on(tube([(.03, .10, .11), (.20, .19, .11), (.40, .30, .07)], [.02, .035, .015], 4))), "felt", NIGHT)
    add(m, on(decal([(-.20, -.12), (0, -.09), (.20, -.12), (.10, -.24), (0, -.21), (-.10, -.24)], (0, 0, .115))), "felt", "120C20"); add(m, twins(on(spike((.12, -.12, .12), (.10, -.30, .15), .04, 4))), "tin", "F2ECFF")
    add(m, on(placed(BALL, (0, -.02, .13), (0, 0, 0), (.06, .045, .045))), "felt", NIGHT)
def wolf_head(m):
    # neck and thrown-back head, carved like ice; white only under the jaw, so that the outline stays dark
    limb(m, [(0, .40, .58), (0, .62, .76), (0, .88, .76), (0, 1.08, .70)], [.24, .30, .26, .20], [.20, .24, .23, .14], lambda r, k: ("felt", SNOW if k in (5, 6) else (PELT2, PELT)[k in (1, 2)]), 8, 30, turn=TAU / 16, fine=2)
    T = dict(by=(0, 1.06, .70), turn=(-40, 0, 0), scale=1.28); q = Piece("x", 0)
    limb(q, [(0, .0, -.20), (0, .02, -.08), (0, .02, .06), (0, .01, .13), (0, .0, .27), (0, .005, .33)], [.12, .20, .19, .11, .075, .045], [.11, .165, .155, .085, .062, .035], lambda r, k: ("felt", PELT2 if k in (1, 2) else PELT if r < 4 else SNOW), 8, 30, turn=TAU / 16, fine=2)
    limb(q, [(0, -.09, .02), (0, -.19, .12), (0, -.26, .21)], [.12, .07, .035], [.05, .035, .02], ("felt", SNOW), 6, 40); limb(q, [(0, -.065, .06), (0, -.13, .15)], [.075, .04], [.02, .015], ("felt", "E0506A"), 5)
    add(q, placed(BALL, (0, .035, .335), (0, 0, 0), .045), "felt", "10142A")
    add(q, twins(spike((.12, .10, -.06), (.22, .40, -.14), .105, 4, .55)), "felt", PELT2); add(q, twins(spike((.125, .125, -.03), (.205, .34, -.105), .06, 3, .4)), "ceramic", ICE)
    add(q, twins(spike((.17, -.03, -.02), (.36, -.06, -.16), .10, 4, .6)), "felt", PELT); add(q, twins(spike((.16, -.10, -.02), (.29, -.20, -.12), .08, 4, .6)), "felt", SNOW)
    add(q, twins(placed(slab([(-.065, -.012), (.03, -.034), (.065, .028), (-.02, .022)], .016), (.125, .105, .105), (-28, 40, 20))), "glow", EYE)
    for z, x, h in ((.17, .055, .075), (.275, .035, .06)): add(q, twins(spike((x, -.04, z), (x, -.04 - h, z), .02, 3)), "ceramic", "FFFFFF")
    for p in q.parts: v, n, _ = placed((p["v"], p["n"], p["i"]), **T); p["v"], p["n"] = v, n; m.parts.append(p)
def wolf_mane(m):
    # a mane of ice, blown back
    for a, b, r in (((.26, .56, .70), (.64, .82, .42), .11), ((.22, .82, .66), (.50, 1.14, .42), .10), ((.24, .38, .70), (.60, .46, .56), .09)): add(m, twins(spike(a, b, r, 4, .7)), "ceramic", ICE, tint=lambda v, b=V3(*b), a=V3(*a): rgb(ICE) + (rgb("FFFFFF") - rgb(ICE)) * step(.2, 1.0, ((np.abs(v) - a) @ (b - a)) / ((b - a) @ (b - a)))[:, None])
def knight_head(m):
    # the carved knight: foot, neck, head
    add(m, placed(rev([(.26, .24), (.29, .28), (.29, .36), (.24, .40), (.24, .44), (.20, .50)], 18, 40), (0, 0, .76)), "wood", EBONY); add(m, placed(rev([(.295, .30), (.31, .32), (.295, .345)], 18), (0, 0, .76)), "brass", GOLD2)
    limb(m, [(0, .44, .74), (0, .68, .73), (0, .94, .74), (0, 1.18, .79), (0, 1.31, .87), (0, 1.27, .97), (0, 1.13, 1.02), (0, 1.03, 1.035)], [.21, .18, .155, .14, .135, .125, .085, .07], [.20, .20, .19, .18, .15, .15, .10, .055], lambda r, k: ("brass", GOLD2) if r == 5 and k != 9 else ("wood", EBONY2 if k in (1, 2, 3, 4) else EBONY), 8, 28, turn=TAU / 16, fine=2)
    crest = [(.58, .60), (.50, .72), (.575, .80), (.50, .93), (.58, 1.0), (.53, 1.14), (.63, 1.18), (.62, 1.34), (.72, 1.33), (.76, 1.47), (.83, 1.42), (.86, 1.36), (.74, 1.20), (.67, .95), (.66, .62)]
    c = np.array(crest); mid = V3(0, 0, 0)
    for k in range(6): a, b, d = c[2 * k], c[2 * k + 1], c[2 * k + 2]; i = c[13] if k < 3 else c[12]; add(m, solid([a, b, d, i], .055, (.9, .25, .9, 1)), "brass", GOLD2)
    add(m, twins(spike((.085, 1.36, .84), (.12, 1.56, .82), .055, 4, .7)), "wood", EBONY)
    add(m, twins(placed(slab([(-.06, -.02), (.03, -.035), (.06, .02), (-.03, .03)], .014), (.128, 1.27, .945), (0, 78, 25))), "glow", RUBY)
    add(m, twins(tube([(.10, 1.08, 1.02), (.20, .98, .80), (.34, 1.12, .60)], [.018], 3)), "brass", GOLD2)
    add(m, placed(slab(outline("star", .11, inner=.45, n=4), .02), (0, .66, .945), (6, 0, 0)), "brass", GOLD2)
def dragon_head(m):
    # neck and head, all folds
    neck = lambda r, k: ("paper", PAGE if k in (5, 6, 4) and False else [INKB2, INKB, INKB, INKB2, PAGE, PAGE2][k])
    limb(m, [(0, .42, .54), (0, .56, .76), (0, .80, .84), (0, 1.02, .76), (0, 1.16, .72)], [.26, .19, .14, .12, .12], [.17, .16, .13, .11, .09], neck, 6, 12)
    q = Piece("x", 0)
    limb(q, [(0, 1.15, .62), (0, 1.18, .74), (0, 1.15, .86), (0, 1.09, .97), (0, 1.07, 1.06)], [.08, .17, .12, .085, .055], [.06, .10, .085, .06, .04], lambda r, k: ("paper", [INKB, INKB2, INKB2, INKB, PAGE, PAGE2][k]), 6, 12)
    limb(q, [(0, 1.06, .76), (0, .97, .90), (0, .94, 1.01)], [.10, .065, .03], [.035, .03, .015], ("paper", PAGE), 6, 12); add(q, placed(BALL, (0, 1.05, .88), (0, 0, 0), (.06, .035, .09)), "glow", "FF6A10")
    add(q, twins(spike((.09, 1.22, .70), (.19, 1.46, .52), .06, 4, .6)), "paper", RIBBON); add(q, twins(spike((.14, 1.15, .72), (.34, 1.20, .56), .06, 3, .5)), "paper", PAGE)
    add(q, twins(placed(slab([(-.045, -.012), (.03, -.022), (.05, .022), (-.02, .016)], .012), (.135, 1.205, .82), (-10, 58, -8))), "glow", "FF9A1E")
    add(q, twins(spike((.04, 1.11, 1.0), (.045, 1.19, 1.0), .025, 3)), "paper", PAGE)
    for p in q.parts: v, n, _ = placed((p["v"] - (0, 1.12, .72), p["n"], p["i"]), (0, 1.15, .66), (0, 0, 0), 1.22); p["v"], p["n"] = v, n; m.parts.append(p)
    for y, z, d in ((1.10, .63, .13), (.94, .70, .13), (.78, .71, .12), (.64, .66, .11)): add(m, solid([(z, y + .09), (z - d, y + .05), (z + .03, y - .06), (z + .06, y + .02)], .03, (.6, .1, 1, 1)), "paper", RIBBON)
def beetle_head(m):
    limb(m, [(0, .40, .62), (0, .42, .76), (0, .42, .90), (0, .38, .98)], [.30, .32, .22, .10], [.17, .18, .14, .07], ("tin", BUG), 8, fine=2)
    limb(m, [(0, .46, .80), (0, .60, .96), (0, .80, 1.02), (0, 1.02, .97), (0, 1.18, .84)], [.13, .11, .085, .075, .08], [.12, .10, .08, .07, .06], lambda r, k: ("tin", BUG if r < 2 else AMBER), 6, fine=2)     # the horn
    add(m, twins(tube([(0, 1.14, .88), (.10, 1.26, .82), (.22, 1.34, .84)], [.075, .06, .012], 5)), "tin", AMBER)
    add(m, twins(tube([(.46, .44, .48), (.66, .56, .62), (.62, .72, .84)], [.12, .085, .012], 5)), "tin", AMBER)
    add(m, twins(tube([(.12, .32, .90), (.24, .28, 1.0), (.10, .25, 1.06)], [.05, .04, .01], 4)), "tin", BUG)
    add(m, twins(placed(BALL, (.25, .50, .84), (0, 0, 0), .075)), "glow", LAMP)
def claw(m):
    # the claw under the bowsprit
    limb(m, [(0, .52, .84), (0, .64, .95), (0, .74, .99)], [.07, .10, .14], [.07, .09, .09], ("wood", CLAW), 5)
    limb(m, [(.05, .72, .96), (.20, .84, .98), (.20, 1.02, 1.00), (.05, 1.14, 1.02)], [.10, .12, .09, .015], [.09, .10, .075, .015], ("wood", CLAW), 6, fine=2)
    limb(m, [(-.06, .72, .96), (-.18, .82, .98), (-.17, .95, 1.00), (-.06, 1.06, 1.02)], [.08, .085, .06, .012], [.07, .075, .055, .012], ("wood", "FF7A48"), 6, fine=2)
    for x, y in ((.115, .87), (.105, .97)): add(m, spike((x + .02, y, .99), (x - .06, y + .02, 1.0), .035, 4), "wood", "FFF0D8")

# --- shared by the bodies ---
P = lambda name, at, spin=0, **more: {"piece": name, "at": [round(float(q), 3) for q in at], "spin": spin, **more}
LR = (("l", 1), ("r", -1))
def ride(s0, parts, hover=0, **more): return {"seats": seats(s0), "alone": [0, s0, ROWS[0]], "hover": hover, **more, "parts": parts}
def along(**lines):
    """Lines of a hull over its length: name=[(z, value), ...]."""
    f = {k: (np.array(sorted(v))[:, 0], np.array(sorted(v))[:, 1]) for k, v in lines.items()}; return lambda k, z: float(np.interp(z, *f[k]))
def outline_(at, style, t=.10, band=.14, lip=.05, crown=0.0):
    """style: (part of the width, part of the height) from the keel up; then a rim, the inside and the deck."""
    def cut(z, deck):
        low, w, top = at("low", z), at("w", z), at("top", z); h = top - band - low; d = top - .006 if deck is None else deck
        return [(a * w, low + b * h) for a, b in style] + [(w, top - band), (w + lip, top - band + .02), (w + lip, top), (max(w - t, 0), top), (max(w - t - .02, 0), d), (0, d + (crown if deck is None else 0))]
    return cut
def side(m, cut, z, y, poly, s, mat, color, lift=.012, dome=0.0):
    """A flat patch lying on the outside of the hull at height y."""
    h = np.array([q[:2] for q in cut(z, None)]); top = int(np.argmax(h[:, 0] > h[:, 0].max() - .051)); h = h[:top + 1]; x = float(np.interp(y, h[:, 1], h[:, 0])); k = min(max(int(np.searchsorted(h[:, 1], y)), 1), len(h) - 1); a = np.degrees(np.arctan2(h[k, 0] - h[k - 1, 0], h[k, 1] - h[k - 1, 1]))
    add(m, decal(poly, (s * (x + lift), y, z), (0, 90 * s, -a * s), dome), mat, color); return x, a
MIDS = (1.58, 1.3, .95, .6, -.1, -.45, -.8, -1.55, -1.95, -2.35, -2.6)
ARCH = lambda w, h: [(-w, -h), (w, -h), (w, h * .25), (w * .55, h * .75), (0, h), (-w * .55, h * .75), (-w, h * .25)]
ROUND = lambda r, n=8: outline("round", r, steps=n)

RIDES = {
    "wagon": ride(.95, [P(f"ride_wagon_wheel_{s}", (1.60 * k, .62, z), .62) for z in (-.50, -1.95) for s, k in LR] + [P(f"ride_wagon_small_{s}", (x * k, .40, z), .40) for x, z in ((1.58, .85), (1.10, 2.38)) for s, k in LR] + [P("ride_wagon_puff", (0, 2.46, 2.42), puff=1)]),
    "beetle": ride(1.35, [P(f"ride_beetle_leg_{n}_{s}", (1.15 * k, .62, z), paddle=14 * k * q) for n, z, q in (("front", 1.25, 1), ("mid", -.45, -1), ("back", -1.95, 1)) for s, k in LR] + [P(f"ride_beetle_wing_{s}", (.30 * k, 1.16, -2.80), flap=8 * k) for s, k in LR]),
    "batcoach": ride(.95, [P(f"ride_batcoach_wing_{s}", (1.28 * k, .88, .55), flap=-16 * k) for s, k in LR] + [P(f"ride_batcoach_fin_{s}", (.95 * k, .72, 1.75), flap=-12 * k) for s, k in LR] + [P("ride_batcoach_flame", (x * k, y, z), flicker=.25) for x, y, z in ((1.38, 1.55, 2.12), (1.30, 2.44, -2.88)) for k in (1, -1)], .50),
    "starship": ride(.90, [P("ride_starship_flame", (.95 * k, .84, -3.02), flicker=.35) for k in (1, -1)], .70, bank=12),
    "wolfsled": ride(.92, [P("ride_wolfsled_runner", (1.22 * k, 0, 0)) for k in (1, -1)]),
    "sandship": ride(1.0, [P(f"ride_sandship_wheel_{s}", (1.60 * k, .60, z), .60) for z in (1.10, -1.75) for s, k in LR]),
    "warhorse": ride(1.25, [P(f"ride_warhorse_die_{s}", (1.36 * k, .41, z), .41) for z in (1.10, -1.85) for s, k in LR]),
    "paperdragon": ride(.95, [P(f"ride_paperdragon_wing_{s}", (1.20 * k, .98, .50), flap=-18 * k) for s, k in LR] + [P("ride_paperdragon_tail", (0, 1.42, -2.98), wag=10)], .60),
}
S0 = {k: r["seats"][0][1] for k, r in RIDES.items()}
FRONT, TOP = 1.82, lambda s, front, up=.12, stern=None: [(3.4, front), (1.82, front), (1.55, s + .32), (1.25, s + up), (1.05, s + up), (-.45, s + up + RISE), (-1.95, s + up + 2 * RISE), (-2.35, s + up + 2 * RISE + .05), (-2.80, stern or s + up + 2 * RISE + .12), (-3.4, stern or s + up + 2 * RISE + .12)]

# --- wagon: a steam train of dark red wood ---------------------------------------------------
def boiler(m):
    b = lambda prof, n=18: placed(rev(prof, n, 40), (0, .60, 0), (90, 0, 0)); n = 36
    split(m, b([(.32, .55), (.32, .69), (.355, .70), (.345, .77), (.32, .78), (.32, .86), (.36, .87), (.36, .93), (.20, .965)]), [("wood", SOOT2)] * n + [("brass", BRASS)] * n * 3 + [("wood", SOOT2)] * n + [("brass", BRASS)] * n * 2 + [("wood", SOOT)] * n)
    add(m, b([(.20, .96), (.19, 1.0), (.15, 1.005)], 14), "brass", BRASS); add(m, b([(.15, 1.0), (.09, 1.035), (0, 1.045)], 14), "glow", FIRE)
    split(m, placed(rev([(.11, .88), (.095, .98), (.12, 1.05), (.18, 1.10), (.18, 1.16), (.13, 1.16), (0, 1.09)], 14, 40), (0, 0, .80)), [("wood", SOOT)] * 56 + [("brass", BRASS)] * 84 + [("wood", "1C1822")] * 42)
    for x in (-.44, -.30, -.15, 0, .15, .30, .44): add(m, tube([(x * .72, .33, .72), (x, .07, 1.06 - abs(x) * .42)], [.036, .026], 4), "brass", BRASS)
    add(m, tube([(-.50, .06, .85), (0, .06, 1.07), (.50, .06, .85)], [.036], 5), "wood", WINE)
@piece("ride_wagon_body", 3300)
def wagon(m):
    s = S0["wagon"]; at = along(low=[(-3, .44), (3, .44)], w=[(-3, 1.38), (-2.8, 1.42), (1.8, 1.42), (2.1, 1.34)], top=TOP(s, s + .62)); cut = outline_(at, [(0, 0), (.86, 0), (.97, .20)])
    def look(z, k, kind, r):
        if kind == "cap": return "wood", WINE2
        if kind == "step" and k == 7: return "wood", BRASS if False else WINE2
        return [("wood", SOOT), ("wood", WINE2), ("wood", (WINE, "B23040")[r % 2]), ("brass", BRASS), ("brass", BRASS), ("brass", BRASS), ("wood", WINE2), ("wood", ("C98A50", "BC7C44")[r % 2] if kind != "lid" else WINE)][k]
    vessel(m, s, cut, look, [2.10], [-2.92], MIDS); cushions(m, s, "2F7F78")
    put(m, boiler, (0, .60, .60), (0, 1.14, 2.02), 2.0); add(m, brick((1.9, .26, 1.0), (0, .46, 2.35), .05), "wood", SOOT); add(m, placed(rev([(.22, 0), (.22, .10), (.14, .22), (0, .27)], 12, 50), (0, 1.74, 2.14), (0, 0, 0), .8), "brass", BRASS)
    rail(m, [(1.44, 1.42, .95), (1.44, 1.63, -.45), (1.44, 1.85, -1.95), (1.42, 1.97, -2.78)], lambda z: at("top", z) - .02, .035, "brass", BRASS); add(m, tube([(-1.42, 1.97, -2.80), (0, 1.97, -2.86), (1.42, 1.97, -2.80)], [.035], 5), "brass", BRASS)
    for q in (1, -1):
        side(m, cut, .10, .84, outline("star", .22), q, "brass", BRASS, .02, .04)
        add(m, stick((q * 1.76, .62, -.50), (q * 1.76, .62, -1.95), .045, 6), "brass", BRASS)
        lantern(m, (q * 1.30, 1.56, 2.02), 1.0, "brass", BRASS, FIRE); add(m, placed(rev([(.20, 0), (.20, .05), (.13, .07)], 12, 40), (q * .95, .86, -2.92), (-90, 0, 0)), "brass", BRASS); add(m, placed(rev([(.14, .06), (0, .12)], 12), (q * .95, .86, -2.92), (-90, 0, 0)), "glow", "FF3A22")
    add(m, placed(slab(outline("star", .34), .04, .02), (0, 1.12, -2.95), (0, 180, 0)), "brass", BRASS)
for _s, _k in LR:
    piece(f"ride_wagon_wheel_{_s}", 330)(lambda m, k=_k: wheel(m, k, .62, .20, ("brass", BRASS), ("wood", "C4303C"), ("wood", SOOT), ("brass", BRASS), 20, .05))
    piece(f"ride_wagon_small_{_s}", 260)(lambda m, k=_k: wheel(m, k, .40, .17, ("brass", BRASS), ("wood", "C4303C"), ("wood", SOOT), ("brass", BRASS), 16, .04))
@piece("ride_wagon_puff", 190)
def puff(m): q, c = pom((0, 0, 0), .20, "big"); add(m, q, "wood", "F4EEF2", tint=lambda v: rgb("F4EEF2") * c[:, None])

# --- beetle ---------------------------------------------------
@piece("ride_beetle_body", 3900)
def beetle(m):
    s = S0["beetle"]; limb(m, [(0, .66, -3.25), (0, .54, -2.4), (0, .50, 0), (0, .55, 1.4), (0, .72, 2.0)], [.3, 1.2, 1.35, 1.1, .6], [.15, .30, .32, .30, .20], ("tin", BUG), 8, fine=2)
    q, tag = dome((0, .58, 0), (1.68, .90, 2.30), .04, np.pi - .16, 14, 9, .75); q = placed(q, (.02, 0, -1.28), (0, -4, 0))                 # wing cases, a little open at the back
    for k in (1, -1): split(m, q if k > 0 else flipped(q), [("tin", ("1FA36C", SHELL, SHELL2)[(0, 1, 2, 0, 1, 2, 0, 1)[j]] if j < 8 else AMBER) for i, j in tag])
    q, tag = dome((0, .58, 0), (1.52, .60, .72), .08, np.pi - .08, 7, 9, .8)                                                    # collar
    for k in (1, -1): split(m, placed(q if k > 0 else flipped(q), (0, 0, 1.45)), [("tin", AMBER if j == 8 else ("1FA36C", SHELL)[j % 2]) for i, j in tag])
    put(m, beetle_head, (0, .42, .62), (0, .84, 1.95), 2.0)
    # the saddle: three stitched terraces with a fringe of leaves
    d = s - .15; at = along(low=[(1.95, d - .16), (1.6, .92), (.28, 1.05), (-1.2, 1.12), (-2.5, 1.2), (-2.92, d + 2 * RISE - .18)], w=[(1.95, .95), (1.5, 1.18), (-2.4, 1.18), (-2.92, .92)], top=[(1.95, d + .05), (.5, d + .07), (.1, d + RISE + .04), (-1.0, d + RISE + .07), (-1.4, d + 2 * RISE + .04), (-2.9, d + 2 * RISE + .08)]); cut = outline_(at, [(0, 0), (.90, .1)], .12, .09, .05)
    vessel(m, s, cut, lambda z, k, kind, r: ("felt", "3F7A2C") if kind == "cap" else ("felt", ["3F7A2C", "4C8C34", "C9E86A", "C9E86A", "C9E86A", "3F7A2C", "4C8C34" if kind == "step" else ("6DBB3C", "62AD36")[r % 2]][k]), [1.95], [-2.92], MIDS[::2]); cushions(m, s, "F0A93A")
    for k in range(28):                                                       # leaves
        a = k * TAU / 28; e = V3(1.20 * np.sign(np.sin(a)) * abs(np.sin(a)) ** .35, 0, -.48 + 2.36 * np.sign(np.cos(a)) * abs(np.cos(a)) ** .75); e[1] = at("top", e[2]) - .07; n = V3(e[0] / 1.2 ** 2, 0, (e[2] + .48) / 2.4 ** 2 * 2); n /= np.linalg.norm(n); t = np.cross((0, 1, 0), n); L = (.60, .46)[k % 2]
        add(m, sheet([e - n * .05, e + n * L * .45 + t * .20 - (0, .10, 0), e + n * L * .45 - t * .20 - (0, .10, 0), e + n * L * .5 - (0, .03, 0), e + n * L - (0, .30, 0)], [(0, 1, 3), (0, 3, 2), (1, 4, 3), (3, 4, 2)], 30, .02), "felt", ("8FD14A", "6DBB3C")[k % 2])
for _n, _z in (("front", .34), ("mid", 0), ("back", -.34)):
    for _s, _k in LR: piece(f"ride_beetle_leg_{_n}_{_s}", 90)(lambda m, k=_k, z=_z: add(m, tube([(0, 0, 0), (.50 * k, .22, z * .6), (.68 * k, -.18, z), (.74 * k, -.60, z * 1.6)], [.15, .13, .10, .045], 7, 6), "tin", BUG, tint=lambda v: np.where((v[:, 1] < -.44)[:, None], rgb(AMBER), rgb(BUG))))
for _s, _k in LR:
    @piece(f"ride_beetle_wing_{_s}", 120)
    def bugwing(m, k=_k):
        
        e = [(-.20, 0, .15), (.30, .10, .10), (.85, .16, -.10), (1.22, .10, -.45), (1.20, .0, -.85), (.80, -.06, -1.12), (.35, -.06, -1.05), (.02, -.02, -.70)]; c = (.42, .10, -.42); q = sheet(e + [c], [(j, (j + 1) % 8, 8) for j in range(8)], 20, .02); go = lambda w: w if k > 0 else flipped(w)
        split(m, go(q), [("felt", ("FFC24A", "F29A2A")[j % 2]) for j in range(16)]); add(m, go(merged([tube([(0, .02, .0), (.42, .13, -.42), e[j]], [.045, .03, .012], 4) for j in (3, 4, 5, 6)])), "tin", BUG)

# --- batcoach ---------------------------------------------------
@piece("ride_batcoach_body", 3500)
def batcoach(m):
    s = S0["batcoach"]; at = along(low=[(2.5, .85), (1.8, .52), (0, .28), (-2, .36), (-2.95, .75)], w=[(2.5, .85), (2.1, 1.18), (1.7, 1.38), (1.2, 1.44), (-2.2, 1.44), (-2.8, 1.34), (-3.0, 1.18)], top=TOP(s, s + .66, .14, s + 1.12)); cut = outline_(at, [(0, 0), (.45, .04), (.84, .34)], .09, .15, .06)
    look = lambda z, k, kind, r: ("felt", NIGHT2) if kind == "cap" else [("felt", "1E1730"), ("felt", NIGHT), ("felt", NIGHT2), ("tin", VIOLET), ("tin", VIOLET), ("tin", VIOLET), ("felt", "4A2872"), ("felt", NIGHT2 if kind == "lid" else VIOLET if kind == "step" else "5A2F86")][k]
    vessel(m, s, cut, look, [2.45, 2.12], [-2.98], MIDS); cushions(m, s, "3FAE5C")
    put(m, bat_face, (0, .70, .78), (0, 1.30, 2.46), 2.1)
    for q in (1, -1):
        for z in (-2.35, -1.75, -1.15, -.55, .05, .65): side(m, cut, z, .83 + .05 * (z < 0) + .05 * (z < -1.5), ARCH(.15, .24), q, "glow", "28B436", .015, .02)
        for x, y, z, w in ((1.38, 1.30, 2.12, 1.35), (1.30, 2.08, -2.88, 1.9)): lantern(m, (q * x, y, z), w, "tin", VIOLET, None)
        add(m, tube([(q * 1.10, 1.30, 2.0), (q * 1.38, 1.18, 2.12), (q * 1.38, 1.32, 2.12)], [.05], 5), "tin", VIOLET); add(m, spike((q * .55, 2.02, -2.9), (q * .62, 2.42, -2.94), .11, 5), "tin", VIOLET)
        add(m, decal(ARCH(.20, .34), (q * .62, 1.42, -3.0), (0, 180, 0), .02), "glow", "28B436")
    # stern: a bat with spread wings over the windows
    w = [(0, .16), (.10, .30), (.14, .16), (.40, .30), (.95, .34), (.84, .10), (.62, .14), (.48, -.04), (.28, .06), (.12, -.10), (0, -.22)]; w = np.r_[w, (np.array(w) * (-1, 1))[-2:0:-1]]; add(m, placed(solid_xy(w, .035), (0, 1.95, -3.02), (0, 180, 0)), "tin", VIOLET)
    low = []                                                                                                     # torn cloth under the coach
    for q in (1, -1):
        zs = np.linspace(-2.7, 1.75, 12); x = [at("w", z) * .80 for z in zs]; y = [at("low", z) + .22 for z in zs]
        for k in range(11): low += [(q * x[k], y[k], zs[k]), (q * x[k + 1], y[k + 1], zs[k + 1]), (q * (x[k] + .05), (.02, .20)[k % 2], (zs[k] + zs[k + 1]) / 2 - .18)]
    add(m, sheet(low, np.arange(len(low)).reshape(-1, 3), 20, .02), "felt", VIOLET, tint=lambda v: rgb(GHOST) * .8 + (rgb(NIGHT2) - rgb(GHOST) * .8) * step(.02, .42, v[:, 1])[:, None])
for _s, _k in LR:
    piece(f"ride_batcoach_wing_{_s}", 260)(lambda m, k=_k: bigwing(m, k, (1.28, .88, .55), (1.64, 1.15, .75), (1.84, 2.25, .90), [(2.24, 2.55, -.45), (2.30, 2.00, -1.45), (2.18, 1.35, -2.25), (1.72, .92, -2.20), (1.50, .80, -1.30)], (1.30, .84, -.45), "felt", ["7A45C8", "6A39B4"], NIGHT, VIOLET))
    piece(f"ride_batcoach_fin_{_s}", 140)(lambda m, k=_k: bigwing(m, k, (.95, .72, 1.75), (1.20, .78, 1.95), (1.50, .95, 2.15), [(1.86, .78, 1.85), (1.84, .62, 1.35), (1.55, .52, .95)], (1.05, .62, 1.25), "felt", ["7A45C8", "6A39B4"], NIGHT, VIOLET, r=.055))
@piece("ride_batcoach_flame", 70)
def flame(m): add(m, placed(rev([(0, -.09), (.06, -.04), (.055, .03), (.02, .11), (0, .17)], 8, 80, wave=lambda a: (1 + .12 * np.sin(a * 2), 0)), scale=1.6), "glow", GHOST)
def solid_xy(poly, half):
    """Like slab, for outlines that don't see their own middle (cut into triangles by ears)."""
    p = np.array(poly, float); a = (p[:, 0] * np.roll(p[:, 1], -1) - np.roll(p[:, 0], -1) * p[:, 1]).sum(); p = p if a > 0 else p[::-1]; n = len(p); left, tri = list(range(n)), []; X = lambda a, b, c: (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
    while len(left) > 3:
        for q in range(len(left)):
            i, j, k = left[q - 1], left[q], left[(q + 1) % len(left)]
            if X(p[i], p[j], p[k]) > 1e-9 and not any(X(p[i], p[j], p[o]) >= 0 and X(p[j], p[k], p[o]) >= 0 and X(p[k], p[i], p[o]) >= 0 for o in left if o not in (i, j, k)): tri.append((i, j, k)); left.pop(q); break
        else: break
    tri.append(tuple(left[:3])); f = np.array(tri); k = np.arange(n); j = np.roll(k, -1); v = np.r_[np.c_[p, np.full(n, half)], np.c_[p, np.full(n, -half)]]
    return soften(v, np.r_[f, f[:, ::-1] + n, np.c_[k, k + n, j + n], np.c_[k, j + n, j]], 30)

# --- starship ---------------------------------------------------
@piece("ride_starship_body", 4300)
def starship(m):
    s = S0["starship"]; at = along(low=[(3.5, .74), (3.0, .56), (2.4, .42), (1.8, .32), (0, .24), (-2.2, .28), (-3.1, .52)], cx=[(3.5, .02), (3.1, .34), (2.6, .78), (2.1, 1.18), (1.7, 1.42), (.4, 1.56), (-2.2, 1.54), (-2.8, 1.40), (-3.15, 1.15)], cy=[(3.5, .76), (0, .74), (-3.2, .82)],
              sx=[(3.5, .005), (3.1, .20), (2.6, .58), (2.1, .96), (1.82, 1.20), (1.3, 1.34), (-2.3, 1.36), (-2.8, 1.24), (-3.15, .95)], top=[(3.5, .80), (3.0, .98), (2.4, 1.22), (1.9, 1.46), (1.6, 1.30), (1.25, s + .10), (1.05, s + .10), (-.45, s + .10 + RISE), (-1.95, s + .10 + 2 * RISE), (-2.8, s + .10 + 2 * RISE + .06), (-3.15, 1.26)])
    def cut(z, deck): low, cx, cy, sx, top = (at(k, z) for k in ("low", "cx", "cy", "sx", "top")); d = top - .01 if deck is None else deck; g = min(.12, sx * .5); return [(0, low), (cx * .55, low + .05), (cx, cy - .05), (cx, cy + .05), (sx + g * .8, top - g), (sx, top), (max(sx - .08, 0), top), (max(sx - .10, 0), d), (0, d + (.05 if deck is None else 0))]
    def look(z, k, kind, r):
        if kind == "cap": return "clay", HULL3
        if k == 2: return "glow", NEON
        if k == 5: return "clay", PINK2
        if k == 7: return "clay", PINK2 if z > 2.75 else HULL2 if kind == "lid" else NEON if kind == "step" and False else ("6A68C8" if kind == "step" else ("5C58B8", "524EAA")[r % 2])
        return "clay", [HULL3, HULL3 if r % 2 else "232258", 0, HULL2 if z > 2.0 or r % 4 < 2 else "3A3790", HULL, 0, HULL3][k]
    vessel(m, s, cut, look, [3.5, 3.1, 2.75, 2.4, 2.08], [-3.15], MIDS, crease=28); cushions(m, s, "FF7AB0", "clay")
    for y, z in ((s - .15 + RISE + .012, .29), (s - .15 + 2 * RISE + .012, -1.21)): add(m, line([(-1.2, y, z), (1.2, y, z)], .018, 4), "glow", NEON)            # lit steps
    for q in (1, -1):
        rows = [[(1.40, .76, 1.75), (1.40, .90, .3), (1.40, .88, -2.75), (1.40, .64, -.5)], [(1.80, .74, .30), (1.80, .84, -.9), (1.80, .82, -3.0), (1.80, .64, -1.2)], [(2.18, .74, -1.10), (2.18, .80, -1.9), (2.18, .78, -3.2), (2.18, .68, -2.1)]]
        me, tag = rings([np.array(w) * (q, 1, 1) for w in rows], 25, (False, True)); split(m, me, [("clay", {0: HULL2, 1: "5450B4", 2: HULL3, 3: HULL3}[k] if r == 0 else (PINK2 if k < 2 else HULL3)) for r, k in tag])
        add(m, placed(solid([(-.95, .62), (-1.55, 1.10), (-2.65, 2.10), (-3.20, 2.20), (-2.95, 1.15), (-3.25, .42), (-2.4, .26)], .075, (.2, .7, .35, .3, .8, .6, .6)), (q * 2.18, 0, 0)), "clay", HULL); add(m, placed(solid([(-2.42, 1.86), (-2.68, 2.14), (-3.23, 2.24), (-3.10, 1.72)], .085), (q * 2.18, 0, 0)), "clay", PINK2)
        add(m, line([(q * 1.44, .84, 1.72), (q * 1.80, .80, .30), (q * 2.19, .79, -1.10)], .035, 5), "glow", NEON); add(m, line([(q * 2.262, .72, -1.12), (q * 2.262, 1.12, -1.66), (q * 2.24, 1.86, -2.52)], .030, 4), "glow", NEON)
        add(m, decal(outline("star", .26), (q * 1.72, .862, -1.75), (-90 , 0, 0), .015), "clay", "FFFFFF"); 
        for z in (-.55, -.85, -1.15): add(m, placed(decal([(-.16, 0), (0, .10), (.16, 0), (.16, .07), (0, .17), (-.16, .07)], (0, 0, 0)), (q * 1.62, .885, z + .45), (-90, 0, 0)), "clay", PINK2)
        T = (q * .95, .84, -2.86); f = lambda me: placed(me, T, (-90, 0, 0), (2.25, 2.1, 2.25))                                               # thrusters: tin cans with a bright mouth
        split(m, f(rev([(.05, -.40), (.13, -.34), (.17, -.20), (.17, .0), (.20, .01), (.20, .07), (.165, .13), (.13, .13), (.115, .03)], 18, 35)), [("clay", HULL2)] * 108 + [("tin", "C9CCE6")] * 144 + [("tin", "6A6A92")] * 36); add(m, f(rev([(.12, .05), (0, .07)], 18)), "glow", "8CEBFF")
        me, tag = rings([np.array(w) * (q, 1, 1) for w in ([(.80, .80, 2.55), (1.10, .84, 1.95), (.95, .72, 2.2)], [(1.40, .92, 2.62), (1.46, .92, 2.25), (1.42, .86, 2.4)], [(1.72, 1.0, 2.98), (1.73, 1.0, 2.95), (1.72, .98, 2.95)])], 20, (False, True)); split(m, me, [("clay", HULL2 if r == 0 else PINK2) for r, k in tag])      # forward-swept blades
        add(m, placed(plate([(-.24, -.05), (.24, -.05), (.17, .05), (-.17, .05)], .03), (q * .56, 1.12, 2.55), (-50, 24 * q, 0)), "glow", NEON)
        for y, w in ((1.12, .30), (.98, .26), (.84, .22)): add(m, decal([(-w, -.035), (w, -.035), (w * .9, .035), (-w * .9, .035)], (q * .0 + q * .33, y, -3.165), (0, 180, 0)), "glow" if y > 1 else "clay", PINK2)
        for z in (.9, -.3, -1.5): side(m, cut_plain(cut), z, .98 + .1 * (z < 0) + .08 * (z < -1), [(-.26, -.03), (.26, -.03), (.20, .03), (-.20, .03)], q, "clay", HULL3, .015)
    add(m, sheet([(-1.12, 1.44, 1.86), (0, 1.46, 2.16), (1.12, 1.44, 1.86), (.92, 1.86, 1.80), (0, 1.94, 2.00), (-.92, 1.86, 1.80)], [(0, 1, 4), (0, 4, 5), (1, 2, 3), (1, 3, 4)], 20, .03), "clay", "3F8FC8"); add(m, line([(-1.14, 1.45, 1.85), (-.93, 1.88, 1.79), (0, 1.96, 1.99), (.93, 1.88, 1.79), (1.14, 1.45, 1.85)], .030, 5), "glow", NEON); add(m, line([(0, 1.44, 2.16), (0, 1.94, 2.0)], .022, 4), "glow", NEON)
    add(m, placed(fan([(np.sin(a) * .7, 0, -np.cos(a) * 1.3) for a in np.arange(12) * TAU / 12][::-1], (0, -.02, 0)), (0, .215, -.2)), "glow", NEON)
def cut_plain(cut): return lambda z, d: [cut(z, d)[k] for k in (0, 1, 2, 3, 4)]
@piece("ride_starship_flame", 90)
def jet(m): add(m, placed(rev([(0, -.02), (.125, 0), (.125, .05), (.065, .14), (0, .27)], 12, 80), turn=(-90, 0, 0), scale=(2.0, 2.0, 2.3)), "glow", NEON, tint=lambda v: rgb("9CF2FF") + (rgb("0A6CFF") - rgb("9CF2FF")) * step(-.05, -.36, v[:, 2])[:, None])

# --- wolfsled ---------------------------------------------------
@piece("ride_wolfsled_body", 3300)
def wolfsled(m):
    s = S0["wolfsled"]; at = along(low=[(2.3, .62), (1.8, .44), (-2.2, .44), (-3, .70)], w=[(2.3, .60), (2.05, 1.05), (1.80, 1.38), (1.2, 1.42), (-2.3, 1.42), (-2.8, 1.30), (-3.05, 1.10)], top=TOP(s, s + .60, .14, s + .86)); cut = outline_(at, [(0, 0), (.78, 0), (.94, .30)], .16, .20, .08)
    look = lambda z, k, kind, r: ("felt", PELT2) if kind == "cap" else [("felt", "18264A"), ("felt", PELT2), ("felt", (PELT, "2B4370")[r % 2]), ("felt", SNOW), ("felt", SNOW), ("felt", SNOW), ("felt", "9DBDE6"), ("felt", SNOW if kind in ("step", "lid") else "B9D3F2")][k]
    vessel(m, s, cut, look, [2.30, 2.05], [-3.0], MIDS, crease=45); cushions(m, s, "4C78C0")
    put(m, wolf_head, (0, .40, .58), (0, .66, 2.22), 1.80); put(m, wolf_mane, (0, .40, .58), (0, .66, 2.16), 1.80)
    limb(m, [(0, 1.25, -2.85), (.02, 1.48, -3.18), (.12, 1.85, -3.40), (.10, 2.25, -3.42), (-.12, 2.55, -3.28), (-.38, 2.66, -3.18)], [.12, .22, .29, .28, .19, .02], [.11, .20, .26, .25, .16, .02], lambda r, k: ("felt", SNOW if r > 2 else PELT if k in (1, 2) else PELT2), 8, 40, fine=2)
    for a, b, r in (((.30, 1.72, -3.42), (.62, 1.98, -3.50), .15), ((.28, 2.10, -3.46), (.55, 2.42, -3.50), .14), ((-.12, 1.80, -3.45), (-.42, 2.02, -3.55), .14), ((0, 1.95, -3.60), (.04, 2.32, -3.80), .15)): add(m, spike(a, b, r, 5, .7), "felt", PELT if b[1] < 2.3 else SNOW)
    ice = lambda a, b, r, mat="ceramic", c=ICE2: add(m, twins(spike(a, b, r, 6, crease=25)), mat, c, tint=None if mat == "glow" else lambda v, y0=a[1], y1=b[1]: rgb(ICE) + (rgb("FFFFFF") - rgb(ICE)) * step(y0 + .1, y1, v[:, 1])[:, None])
    for a, b, r in (((1.18, 1.45, -2.80), (1.48, 2.45, -3.05), .22), ((.80, 1.50, -2.95), (.92, 2.15, -3.15), .17), ((1.42, 1.15, -2.45), (1.78, 1.85, -2.75), .17), ((1.45, .85, -1.75), (1.74, 1.30, -2.05), .13), ((1.45, .80, -.25), (1.72, 1.18, -.55), .12), ((1.40, .75, 1.10), (1.68, 1.12, .80), .12)): ice(a, b, r)
    for a, b, r in (((1.02, 1.40, -2.98), (1.12, 1.95, -3.18), .12), ((1.46, .95, -2.15), (1.70, 1.35, -2.42), .09)): ice(a, b, r, "glow", EYE)
    for z in (1.45, -.45, -2.25): add(m, twins(tube([(.85, .55, z), (1.22, .24, z)], [.09, .11], 6)), "felt", PELT2)
    for z in (.65, -.95): add(m, twins(tube([(1.22, .14, z), (1.10, .52, z - .16)], [.07, .06], 5)), "ceramic", ICE)
@piece("ride_wolfsled_runner", 260)
def runner(m):
    limb(m, [(0, .20, -3.05), (0, .14, -2.5), (0, .14, .4), (0, .15, 1.6), (0, .28, 2.25), (0, .62, 2.60), (0, 1.02, 2.52), (0, 1.12, 2.28)], [.03, .10, .11, .11, .11, .10, .07, .015], [.05, .14, .14, .14, .13, .10, .07, .015], lambda r, k: ("ceramic", (ICE2, ICE, "4FB8E8")[(r + k) % 3]), 5, 15, fine=1)
    for z, h in ((-2.6, .22), (2.42, .30)): add(m, spike((0, .22, z), (.02, .22 + h, z - .16), .07, 5), "ceramic", ICE2)

# --- sandship ---------------------------------------------------
@piece("ride_sandship_body", 3700)
def sandship(m):
    s = S0["sandship"]; at = along(low=[(3.05, 1.35), (2.6, .90), (2.1, .58), (1.6, .44), (0, .36), (-2, .42), (-2.95, .85)], w=[(3.05, .03), (2.7, .36), (2.3, .78), (1.95, 1.08), (1.6, 1.30), (1.1, 1.44), (-2.2, 1.44), (-2.8, 1.32), (-3.05, 1.18)], top=TOP(s, 0, .12, s + 1.10)[2:] + [(3.05, 2.12), (2.5, 1.84), (1.82, 1.60)])
    cut = outline_(at, [(0, 0), (.42, .05), (.80, .34), (.93, .60), (.97, .78)], .10, .14, .06)
    look = lambda z, k, kind, r: ("wood", PLANK) if kind == "cap" else [("wood", "35202A"), ("wood", PLANK), ("wood", PLANK2), ("wood", TEAL2), ("wood", PLANK), ("wood", "E2A24A"), ("wood", "E2A24A"), ("wood", "E2A24A"), ("wood", PLANK), ("wood", PLANK2 if kind == "step" else ("B87A4A", "AA6C3E")[r % 2])][k]
    vessel(m, s, cut, look, [3.05, 2.75, 2.4, 2.08], [-3.0], MIDS, crease=40); cushions(m, s, "D9483A"); put(m, claw, (0, .52, .84), (0, 1.02, 2.74), 2.1)
    # mast, yards and the patched sail behind everybody
    add(m, tube([(0, .9, -3.02), (0, 4.45, -3.12)], [.10, .06], 8), "wood", PLANK2); Y = lambda y, w: tube([(-w, y, -2.86), (-w * .5, y, -3.0), (0, y, -3.04), (w * .5, y, -3.0), (w, y, -2.86)], [.045, .07, .075, .07, .045], 6); add(m, Y(4.12, 1.72), "wood", "E2A24A"); add(m, Y(2.62, 1.50), "wood", "E2A24A")
    g, tri, cols, nx, ny = [], [], [], 10, 6
    for j in range(ny + 1):
        for i in range(nx + 1): u, w = i / nx * 2 - 1, j / ny; b = np.sin(np.pi * w); g.append((u * (1.46 + .20 * w) * (1 - .07 * b), 2.66 + 1.42 * w, -3.08 + .20 * abs(u) ** 1.6 - .26 * b * (1 - .6 * u * u)))
    for j in range(ny):
        for i in range(nx): a = j * (nx + 1) + i; b = a + nx + 1; tri += [(a, a + 1, b + 1), (a, b + 1, b)]; cols += [TEAL2 if (i in (1, 2) and j in (1, 2)) or (i in (7, 8) and j == 4) else CLAW if (i in (7, 8) and j in (0, 1)) or (i == 3 and j in (4, 5)) else CLOTH] * 2
    q = sheet(g, tri, 70, .03); split(m, q, [("felt", c) for c in cols * 2]); add(m, sheet([(0, 4.45, -3.12), (0, 4.78, -3.12), (.75, 4.56, -3.0), (.36, 4.62, -3.12)], [(0, 3, 1), (0, 2, 3), (3, 2, 1)], 40, .03), "felt", CLAW)
    for q in (1, -1):
        for z in (-2.35, -1.15, -.35, .45): y = .92 + .06 * (z < 0) + .1 * (z < -1) + .06 * (z < -2); x = 1.36; add(m, placed(rev([(.13, -.22), (.17, .10), (.17, .16), (.10, .16), (0, .06)], 9, 35), (q * x, y, z), (0, 0, -90 * q)), "wood", "E2A24A", tint=lambda v, c=V3(q * x, y, z): np.where((np.hypot(v[:, 1] - c[1], v[:, 2] - c[2]) < .11)[:, None], rgb("1C1218"), rgb("E2A24A")))
        lantern(m, (q * 1.28, 2.08, -2.90), 1.7, "wood", PLANK, "FF9A1E"); add(m, tube([(q * 1.44, at("top", 1.2) + .30, 1.2), (q * 1.44, at("top", .2) + .30, .2), (q * 1.44, at("top", -1.0) + .30, -1.0), (q * 1.44, at("top", -2.2) + .30, -2.2), (q * 1.36, 2.1, -2.8)], [.035], 5), "wood", "E2A24A")
        for z in (1.2, .2, -1.0, -2.2): add(m, tube([(q * 1.44, at("top", z) - .02, z), (q * 1.44, at("top", z) + .30, z)], [.045, .03], 5), "wood", "E2A24A")
        for x in (.36, .92): add(m, decal([(-.19, -.17), (.19, -.17), (.19, .12), (0, .22), (-.19, .12)], (q * x, 1.62, -3.018), (0, 180, 0), .02), "glow", "FF9A1E")
    add(m, tube([(-1.28, 1.34, -3.03), (0, 1.32, -3.06), (1.28, 1.34, -3.03)], [.05], 5), "wood", "E2A24A"); add(m, solid([(-2.95, .95), (-3.25, .80), (-3.28, .30), (-2.85, .34)], .06), "wood", TEAL2); add(m, tube([(0, 1.95, 2.75), (0, 2.38, 3.35)], [.08, .04], 6), "wood", "E2A24A")
for _s, _k in LR: piece(f"ride_sandship_wheel_{_s}", 260)(lambda m, k=_k: wheel(m, k, .60, .20, ("wood", PLANK2), ("wood", "E2A24A"), ("wood", "35202A"), ("wood", CLAW), 16, .05))

# --- warhorse ---------------------------------------------------
@piece("ride_warhorse_body", 3700)
def warhorse(m):
    s = S0["warhorse"]; at = along(low=[(-3, .50), (3, .50)], w=[(2.05, 1.28), (1.8, 1.40), (1.4, 1.46), (-2.4, 1.46), (-3, 1.38)], top=TOP(s, s + .78, .22, s + .98)); cut = outline_(at, [(0, 0), (.62, 0), (.66, .56), (1.0, .62), (1.0, .81)], .08, .13, .06)
    look = lambda z, k, kind, r: ("wood", REDW) if kind == "cap" else ("wood", BONE if (r + k) % 2 else EBONY) if k in (3, 4) and kind != "lid" else [("wood", EBONY), ("wood", EBONY), ("wood", EBONY2), ("wood", REDW), ("wood", REDW), ("brass", GOLD2), ("brass", GOLD2), ("brass", GOLD2), ("wood", REDW), ("wood", GOLD2 if False else ("8A1D30" if kind == "step" else (REDW, "96202F")[r % 2]))][k]
    vessel(m, s, cut, look, [2.05], [-2.98], (1.62, 1.42, 1.18, .88, .58, -.02, -.32, -.62, -.92, -1.52, -1.82, -2.12, -2.42), crease=30); cushions(m, s, "2F7F5C")
    put(m, knight_head, (0, .24, .76), (0, .46, 2.56), 1.85); add(m, brick((1.25, .22, 1.5), (0, .40, 2.45), .05), "wood", REDW); add(m, brick((1.05, .06, 1.3), (0, .53, 2.45), 0), "brass", GOLD2)
    for q in (1, -1):
        for x, y in ((.95, 1.62), (.95, 1.12)): add(m, decal([(0, -.22), (.15, 0), (0, .22), (-.15, 0)], (q * x, y, 2.058), (0, 0, 0), .03), "wood", BONE)
        add(m, tube([(q * .26, 1.10, 2.85), (q * .75, 1.02, 2.45), (q * 1.22, 1.55, 2.05)], [.04], 5), "brass", GOLD2)
        # rook towers at the stern, with a pennant each
        X, Z = q * 1.36, -3.10; split(m, placed(rev([(.30, .55), (.32, .62), (.24, .74), (.22, 1.95), (.31, 2.08), (.31, 2.24), (.20, 2.24), (0, 2.20)], 12, 35), (X, 0, Z)), [("brass", GOLD2)] * 24 + [("wood", BONE)] * 48 + [("brass", GOLD2)] * 24 + [("wood", BONE)] * 100)
        for a in range(5): b = a * TAU / 5; add(m, brick((.17, .17, .11), (X + .25 * np.sin(b), 2.31, Z + .25 * np.cos(b)), .02, (0, np.degrees(b), 0)), "wood", BONE)
        add(m, tube([(X, 2.2, Z), (X, 3.05, Z)], [.035, .025], 5), "brass", GOLD2); add(m, sheet([(X, 2.62, Z), (X, 3.02, Z), (X - q * .30, 2.90, Z - .10), (X - q * .62, 2.80, Z)], [(0, 2, 1), (0, 3, 2), (2, 3, 1)], 40, .025), "felt", "D8323F")
    for x in (-.80, -.40, 0, .40, .80): add(m, brick((.24, .20, .14), (x, s + 1.05, -2.92), .03), "wood", BONE)
    add(m, sheet([(-.62, 1.92, -3.03), (.62, 1.92, -3.03), (.62, .95, -3.06), (.31, .70, -3.06), (0, .95, -3.06), (-.31, .70, -3.06), (-.62, .95, -3.06)], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (0, 4, 6), (4, 5, 6)], 40, .03), "felt", "D8323F"); add(m, placed(slab(outline("star", .30, inner=.42, n=4), .03), (0, 1.42, -3.09), (0, 180, 0)), "brass", GOLD2); add(m, tube([(-.72, 1.93, -3.05), (.72, 1.93, -3.05)], [.04], 5), "brass", GOLD2)
for _s, _k in LR:
    @piece(f"ride_warhorse_die_{_s}", 230)
    def die(m, k=_k):
        H = .36; add(m, brick((2 * H,) * 3, cut=.13), "wood", BONE); dots = {(k, 0, 0): [(-1, -1), (1, 1), (0, 0), (-1, 1), (1, -1)], (0, 1, 0): [(-1, -1), (1, 1)], (0, -1, 0): [(0, 0)], (0, 0, 1): [(-1, 1), (0, 0), (1, -1)], (0, 0, -1): [(-1, -1), (1, 1), (-1, 1), (1, -1)], (-k, 0, 0): [(-1, -1), (1, 1)]}
        for n, ps in dots.items():
            n = V3(*n); x = V3(0, 0, 1) if abs(n[2]) < .5 else V3(1, 0, 0); y = np.cross(n, x); r = .11 if len(ps) == 1 else .068
            for a, b in ps: c = n * (H + .006) + (x * a + y * b) * .145; add(m, facing_fan(c, n, x, y, r), "wood", "C8283A" if len(ps) == 1 else EBONY)
def facing_fan(c, n, x, y, r, k=7): q = np.array([c + (x * np.cos(t) + y * np.sin(t)) * r for t in np.arange(k) * TAU / k]); q = q if np.cross(q[1] - q[0], q[2] - q[0]) @ n > 0 else q[::-1]; return fan(q, c, n)

# --- paperdragon ---------------------------------------------------
@piece("ride_paperdragon_body", 3300)
def paperdragon(m):
    s = S0["paperdragon"]; at = along(low=[(2.45, .80), (1.9, .52), (0, .30), (-2, .38), (-3.05, .95)], w=[(2.45, .55), (2.1, 1.02), (1.75, 1.26), (1.3, 1.38), (-2.2, 1.38), (-2.8, 1.22), (-3.1, .80)], top=TOP(s, s + .52, .12, s + .78)); cut = outline_(at, [(0, 0), (.34, .06), (.80, .40), (.94, .54)], .10, .12, .06)
    look = lambda z, k, kind, r: ("paper", INKB) if kind == "cap" else ("paper", [PAGE, PAGE2, (INKB2, INKB)[r % 2], (PAGE, PAGE2)[r % 2] if kind != "lid" else INKB2, RIBBON, RIBBON, INKB, INKB, INKB, INKB2 if kind == "lid" else INKB if kind == "step" else (PAGE, "EDDDB4")[r % 2]][k])
    vessel(m, s, cut, look, [2.45, 2.12], [-3.05], MIDS, crease=15); cushions(m, s, RIBBON)
    for q in (1, -1):                                                              # the edges of its pages, and lines of print on the decks
        for z0, z1 in ((1.45, .1), (.0, -1.35), (-1.45, -2.7)):
            for f in (.35, .68):
                pts = []
                for z in (z0, (z0 + z1) / 2, z1): low, w, top = at("low", z), at("w", z), at("top", z) - .12; y0 = low + .54 * (top - low); pts.append((q * (w * (.94 + .06 * f) + .006), y0 + (top - y0) * f, z))
                add(m, line(pts, .013, 3), "paper", PRINT)
    put(m, dragon_head, (0, .42, .54), (0, .74, 2.34), 1.8)
    for z in (1.15, -1.75): add(m, twins(merged([spike((.75, .62, z), (1.22, .30, z - .30), .24, 5, .7), spike((1.12, .42, z - .24), (1.32, .16, z + .24), .11, 4), spike((1.05, .42, z - .24), (1.02, .14, z + .22), .11, 4)])), "paper", INKB2)
    for x, y, h, c in ((0, 1.60, .75, RIBBON), (.42, 1.58, .62, PAGE), (.80, 1.52, .50, RIBBON)): q = sheet([(x - .20, y, -2.90), (x + .20, y, -2.90), (x * 1.18, y + h, -3.22), (x, y + .1, -3.02)], [(0, 3, 2), (3, 1, 2), (0, 1, 3)], 10, .03); add(m, q if x == 0 else twins(q), "paper", c)               # a frill at the stern
    for q in (1, -1): add(m, sheet([(q * 1.02, 1.12, -3.0), (q * .55, 1.42, -3.09), (q * .10, 1.10, -3.09), (q * .55, .98, -3.06)], [(0, 1, 3), (1, 2, 3)], 10, .02), "paper", PAGE)
for _s, _k in LR:
    piece(f"ride_paperdragon_wing_{_s}", 480)(lambda m, k=_k: bigwing(m, k, (1.20, .98, .50), (1.62, 1.22, .72), (1.86, 2.40, .85), [(2.28, 2.85, -.60), (2.34, 2.25, -1.70), (2.22, 1.50, -2.60), (1.80, 1.02, -2.45), (1.45, .88, -1.45)], (1.22, .92, -.55), "paper", [PAGE, PAGE2], INKB, RIBBON, -.10, .82, PRINT))
@piece("ride_paperdragon_tail", 150)
def tail(m):
    c = [(0, -.05, .15), (.10, .02, -.12), (.26, .06, -.38), (.10, .12, -.68), (-.20, .10, -.92), (-.16, .02, -1.20)]; add(m, tube(c, [.12, .18, .21, .21, .20, .19], 4, 16, .12, (0, 1, 0)), "paper", RIBBON)
    add(m, sheet([(-.35, .02, -1.16), (.03, .02, -1.16), (-.30, -.06, -1.62), (-.12, -.02, -1.38), (.14, -.06, -1.56)], [(0, 1, 3), (0, 3, 2), (1, 4, 3)], 60, .04), "paper", RIBBON)

import json
os.makedirs("build/craft", exist_ok=True); json.dump(RIDES, open("build/craft/rides.json", "w"), indent=1)
