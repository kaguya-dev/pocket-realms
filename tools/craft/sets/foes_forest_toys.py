"""Forest: Runaway Piggy Bank, Snapper Chest, Snatchet, and the helpers Pop and Patch. Moving parts are pieces of their own, already in place."""
from foes_forest_paint import *
from foes_forest import add, metal, hand, boot, NIGHT, IVORY
from shapes import _len
CREAM = "E9CFA0"
def solid(prof): return turned([(-.4, prof[0][1])] + list(prof[1:-1]) + [(-.4, prof[-1][1])])
def wash(p, n, ao, B, deep=.52, high=.24, patchy=.40, much=1.7, dirt="4A2038"):
    """Base coat of every painted picture here: shade below, light above, uneven, dark in the hollows."""
    D, L = B * deep + [.02, 0, .03], B * (1 - high) + rgb("FFF0CC") * high
    c = mix(mix(D, B, step(-.85, .15, n[:, 1])), L, step(.15, .95, n[:, 1])); c = mix(c, B * .66, patchy * step(.1, .8, noise(p, much))); return mix(c, rgb(dirt), .75 * (1 - ao))
def chipped(c, p, spots, r=.045, under="7A4A3A", rim="F3E6CC"):
    d = np.min([_len(p - s) for s in spots], 0) + .020 * noise(p, 7); c = mix(c, rgb(rim), step(r * 1.45, r * 1.25, d)); return mix(c, rgb(under), step(r, r * .8, d))
def flat_on(q, nn):
    """Two directions in the surface at q: sideways and up."""
    a = np.cross((0, 1, 0), nn); a /= np.linalg.norm(a); return a, np.cross(nn, a)
def bead(m, f, x, y, r, tall, mat="clay", bone_="", brow=None, lift=.012, tilt=0, brow_c="5B2420", high=.10, wide=1.9):
    """Small dark eyes far apart with a glint, as the players have them; brow = how high its outer end stands."""
    for s in (-1, 1):
        decal(m, f, oval(x * s, y, r, r * tall), lift, NIGHT, mat, bone_, n=64, h=.017); decal(m, f, oval(x * s + r * .32, y + r * .42, r * .30, r * .34), lift + .008, "FFF6E6", mat, bone_, n=26, h=.010)
        if brow is not None: o, nn = lay(f, (x * s * 1.05, y + r * tall + high, 1.5)); add(m, facing(pad(r * wide, r * .42, .035, .012), o + nn * .008, nn, brow * s), mat, brow_c, bone_)

# --- Runaway Piggy Bank (no bones): cracked, plastered, stuffed with money, and off ------------------------------------------------------------------
PIG, DEEP = "DE6F9A", "B23A6C"
@piece("foe_piggy", 2650)
def piggy(m):
    B = join(ball((0, .86, -.04), (.71, .64, .80)), ball((0, .92, .40), (.55, .53, .47)), k=.12); snout = move(can((0, 0, 0), .245, .13, .05, (0, 0, 1)), (0, .86, .86), (6, 0, 0)); jowl = twin(ball((.33, .76, .60), (.20, .18, .20)))
    ear = twin(move(both(ball((0, .12, 0), (.21, .29, .11)), lambda p: -(p[:, 2] + .06), k=.03), (.36, 1.33, .32), (30, 20, -34))); slot = box((0, 1.52, -.05), (.05, .16, .28), .02)
    f = join(carve(B, slot, k=.025), jowl, k=.08); f = join(f, ear, snout, k=.045); sk = Skin(f, (0, .92, .05)); at = lambda p0, d: lay(B, p0, d)[0]
    crack = [at((x, 1.9, z), (0, -1, 0)) for x, z in ((.10, .02), (.17, .14), (.12, .22))] + [at((x, y, 1.6), (0, 0, -1)) for x, y in ((.20, 1.33), (.13, 1.27), (.18, 1.21))]; side_crack = [at((-1.4, y, z), (1, 0, 0)) for y, z in ((1.30, -.30), (1.16, -.22), (1.18, -.10), (1.02, -.04), (1.04, .08))]
    flowers = [lay(B, (1.4 * s, y, z), (-s, 0, 0)) + (r,) for s, y, z, r in ((1, 1.02, -.20, .19), (1, .70, .12, .13), (-1, .82, -.42, .17), (-1, .66, .04, .11), (1, .72, -.52, .11))]; chips = [at((0, .5, -1.5), (0, 0, 1)), at((1.4, 1.25, .12), (-1, 0, 0)), at((-1.4, .55, -.25), (1, 0, 0)), at((.35, .8, -1.5), (0, 0, 1))]
    def paint(p, n, ao):
        c = wash(p, n, ao, rgb(PIG), .55, .26, .30, dirt="6B1F45"); c = mix(c, rgb(DEEP), .55 * step(.55, .30, p[:, 1])); c = mix(c, rgb("D2436F"), .6 * np.max([step(.17, .03, _len(p - [.44 * s, .86, .66])) for s in (-1, 1)], 0))
        inner = np.min([_len((p - [.40 * s, 1.47, .47]) * [1, .75, .9]) for s in (-1, 1)], 0); c = mix(c, rgb(DEEP), step(.115, .085, inner) * step(-.2, .2, n[:, 2]))
        for q, nn, r in flowers:
            a, b = flat_on(q, nn); d = p - q; u, w = d @ a, d @ b; e = np.hypot(u, w); lim = r * (.78 + .22 * np.cos(5 * np.arctan2(w, u))); near = np.abs(d @ nn) < .15; c = mix(c, rgb("F4E3C4"), step(lim + .006, lim - .006, e) * near); c = mix(c, rgb("C98E9A"), .7 * step(.2, 1, np.cos(5 * np.arctan2(w, u) + np.pi)) * step(lim, lim * .8, e) * near); c = mix(c, rgb("E0A02C"), step(r * .36, r * .31, e) * near)
        c = chipped(c, p, chips); k = np.minimum(line(p, crack), line(p, side_crack)); c = mix(c, rgb("F6C6CF"), .8 * step(.032, .020, k)); c = mix(c, rgb("4A1830"), step(.016, .010, k)); c = mix(c, rgb("2E1024"), step(.012, -.004, slot(p)))
        s = _len(p - np.array([0, .88, 1.0])); c = mix(c, rgb(DEEP), .75 * step(.27, .24, np.hypot(p[:, 0], p[:, 1] - .87)) * step(.90, .95, p[:, 2])); hole = np.min([np.hypot((p[:, 0] - .095 * x) / .045, (p[:, 1] - .885) / .070) for x in (-1, 1)], 0); return mix(c, rgb("4A1230"), step(1.1, .85, hole) * (p[:, 2] > .9))
    sk.put(m, cut(f, 1400, .050), "clay", "", sk.bake(paint)); face = join(B, jowl, k=.08); bead(m, face, .285, 1.135, .068, 1.25, brow=-22, brow_c="7A2048", high=.075, wide=2.3)
    pts = np.array([(-.23, .575, 0), (-.15, .625, 0), (-.07, .585, 0), (.0, .60, 0), (.07, .585, 0), (.15, .625, 0), (.23, .575, 0)]); decal(m, face, lambda p: line(p * [1, 1, 0], pts) - .014, .010, "5A1838", "clay", "", n=70, h=.016)
    for roll in (38, -46):       # two plasters across the crack
        o, nn = lay(B, (-1.4, 1.10, -.10), (1, 0, 0)); add(m, facing(pad(.36, .12, .035, .014), o + nn * (.012 if roll > 0 else .026), nn, roll), "felt", "D9A06A")
    o, nn = lay(B, (-1.4, 1.10, -.10), (1, 0, 0)); add(m, facing(pad(.10, .10, .02, .006), o + nn * .046, nn, -46), "felt", "F0DDB8")
    for z, a, t, h in ((-.24, -20, 24, .40), (.15, 22, -20, .34), (-.27, -4, 6, .30)):       # notes that did not fit
        N = placed(slab([(.13, -.1), (.14, h * .6), (.10, h), (-.10, h * .94), (-.14, h * .5), (-.13, -.1)], .016, .006), (0, 1.47, z), (t, 90, a)); add(m, N, "felt", "6FAE55", extra=lambda v: .5 * step(.35, .8, noise(v, 4)))
    metal(m, placed(disc((0, 0, 0), (0, 0, 1), .215, .038, 18), (0, 1.61, -.03), (0, 82, 0)), "", "E0A02C"); metal(m, placed(disc((0, 0, 0), (0, 0, 1), .135, .048, 12), (0, 1.61, -.03), (0, 82, 0)), "", "C27E1C")
for k_, (x_, z_) in enumerate([(-.34, -.42), (-.34, .42), (.34, -.42), (.34, .42)]):
    @piece(f"foe_piggy_leg_{k_ + 1}", 170)
    def leg_(m, x=x_, z=z_):
        L = placed(lathe([(0, 0), (.19, 0), (.215, .035), (.205, .13), (.185, .155), (.20, .28), (.185, .42), (0, .47)], 12, 60), (x, 0, z)); c = np.where((L[0][:, 1] < .15)[:, None], tone(L, "8E2C56")(0), tone(L, PIG, low=(.12, .34))(0)); m.add(L, "clay", PIG, "", lambda _: c)
@piece("foe_piggy_tail", 200)
def tail_(m):
    a = np.linspace(0, 9.5, 17); r = np.linspace(.03, .125, 17); add(m, tube(np.c_[np.cos(a) * r, 1.08 + np.sin(a) * r, -.70 - np.linspace(0, .30, 17)], [.062, .056, .034], 5, crease=80), "clay", DEEP)
@piece("foe_piggy_key", 360)
def pk(m): key(m, "D99A26", .773, -.98, 1.25)

# --- Snapper Chest (no bones): old wood, an old grudge. The lid turns on its hinge; eyes sit deep in two knot holes. ----------------------------------
OAK, GOLD = "A65C2A", "D0922A"
def grain(p, n, ao, B, cuts, axis=1, seed=0.0):
    """Planks along x: every plank its own shade, long grain, knots, dark gaps, pale worn edges."""
    s = p[:, axis] if axis == 1 else np.arctan2(p[:, 1] - .62, p[:, 2]); k = np.searchsorted(cuts, s); shade = np.array([.86, 1.08, .94, 1.12, .88, 1.04, .92])[k % 7]
    c = wash(p, n, ao, B, .55, .20, .25, dirt="2E1418") * shade[:, None]; w = s * (62 if axis == 1 else 30) + 1.4 * np.sin(p[:, 0] * 5 + k * 2.1 + seed) + .8 * np.sin(p[:, 0] * 11 + k); c = mix(c, B * .55, .34 * step(.35, .95, np.sin(w))); c = mix(c, B * .7 + rgb("FFD9A0") * .3, .30 * step(.5, 1, np.sin(w * .5 + 2)))
    gap = np.min(np.abs(s[:, None] - np.array(cuts)), 1) * (1 if axis == 1 else .42); c = mix(c, rgb("E0A468"), .55 * step(.034, .020, gap)); return mix(c, rgb("2A1216"), step(.016, .008, gap))
@piece("foe_mimic", 1900)
def mimic(m):
    f = lambda p: box((0, .335, 0), (.635, .285, .425), .06)(p * [1, 1, 1] / np.c_[1 + .06 * np.cos((p[:, 1] - .33) * 4), np.ones(len(p)), 1 + .05 * np.cos((p[:, 1] - .33) * 4)]); cuts = [.215, .415]
    f2 = lambda p: f(p) + .016 * np.max([np.exp(-((p[:, 1] - y) / .020) ** 2) for y in cuts], 0); sk = Skin(f2, (0, .33, 0)); nicks = [(.30, .13, .45), (-.12, .47, .45), (-.67, .30, .12), (.25, .30, -.46)]
    def paint(p, n, ao): c = grain(p, n, ao, rgb(OAK), cuts); d = np.min([line(p, [q, np.array(q) + [.10, .035, 0]]) for q in nicks], 0); return mix(c, rgb("3A1A18"), .8 * step(.011, .005, d))
    sk.put(m, cut(f2, 420, .055), "wood", "", sk.bake(paint)); add(m, pad(1.12, .72, .03, .008, (0, .622, 0), (-90, 0, 0)), "wood", "4A1026")
    for x in (-.47, .47):
        for z in (1, -1): metal(m, pad(.17, .60, .06, .018, (x, .33, .458 * z)), "", GOLD, extra=lambda v: .7 * step(.2, .8, noise(v, 3.5)), low=(.05, .3)); [metal(m, knob((x, y, .492 * z), (.038, .038, .026), 7, 3), "", "E8BE62") for y in (.15, .50)]
    for x in (-1, 1):
        for z in (-.31, .31): metal(m, knob((x * .545, .075, z), (.165, .105, .165), 9, 5), "", GOLD, low=(.0, .10))
        metal(m, placed(hoop(.115, .034, 12, 5), (x * .715, .36, 0), (90, 90, 0)), "", GOLD); metal(m, disc((x * .69, .47, 0), (x, 0, 0), .06, .04, 8), "", "8E5E1E")
    for x, L, r in ((-.50, .17, .055), (-.32, .13, .050), (-.13, .15, .052), (.30, .16, .055), (.49, .13, .050)): T = fang((x, .59, .345), (x + .008, .60 + L, .35), r); add(m, T, "wood", "D9B77E", low=(.62, .72))
    for x in (-1, 1): T = fang((x * .53, .59, .10), (x * .53, .75, .10), .05); add(m, T, "wood", "D9B77E", low=(.62, .72))
@piece("foe_mimic_lid", 1800)
def lid(m):
    barrel = lambda p: np.maximum(np.maximum(np.hypot((p[:, 2]) / .490, (p[:, 1] - .62) / .425) - 1, 0 * p[:, 0] - 9) * .44, np.maximum(np.abs(p[:, 0]) - .672, .632 - p[:, 1])) - .018
    socks = [ball((x, .875, .470), (.150, .122, .165)) for x in (-.255, .255)]; cuts = [.42, .98, 1.57, 2.16, 2.72]; f = carve(barrel, *socks, k=.03); f = join(f, *[pill((.10 * s, .955, .435), (.42 * s, 1.055, .320), .062, .050) for s in (-1, 1)], k=.035); sk = Skin(f, (0, .76, -.02))
    def paint(p, n, ao): c = grain(p, n, ao, rgb("B0642E"), cuts, 2, 1.0); i = np.minimum(socks[0](p), socks[1](p)); r = np.sin(i * 150); c = mix(c, rgb("6A3318"), .40 * step(.060, .03, i) * step(-.2, .6, r)); return mix(c, rgb(NIGHT), step(.014, -.010, i))
    sk.put(m, cut(f, 900, .042), "wood", "", sk.bake(paint)); add(m, pad(1.20, .86, .03, .008, (0, .622, 0), (-90, 0, 0)), "wood", "4A1026")
    a = np.linspace(0, np.pi, 9); arc = np.c_[np.cos(a) * .530, np.sin(a) * .465]
    for x in (-.50, .50): metal(m, placed(placed(slab(arc, .078, .022), (0, 0, -x)), (0, .625, 0), (0, -90, 0)), "", GOLD, extra=lambda v: .7 * step(.2, .8, noise(v, 3.5)))
    metal(m, pad(.25, .20, .07, .025, (0, .725, .515)), "", GOLD); add(m, knob((0, .745, .55), (.036, .042, .018), 8, 4), "wood", NIGHT); add(m, pad(.034, .08, .02, .006, (0, .70, .552)), "wood", NIGHT)
    for x, L, r in ((-.385, .29, .076), (-.225, .18, .058), (-.085, .12, .046), (.265, .17, .056), (.395, .26, .074)): T = fang((x, .665, .478), (x * .985, .665 - L, .488), r); add(m, T, "wood", "D9B77E", up=(0, -.6, .8), extra=lambda v: .75 * step(.60, .64, v[:, 1]))
    for x, r in ((-.255, .078), (.255, .066)): m.add(knob((x, .872, .352), (r, r * 1.08, r), 10, 6), "glow", "9A4A00"); add(m, knob((x, .872, .352 + r * .9), (r * .22, r * .72, r * .22), 6, 3), "wood", NIGHT)
@piece("foe_mimic_tongue", 420)
def tongue(m):
    f = lock([(.08, .62, .10), (.08, .665, .42), (.08, .60, .68), (.08, .37, .84)], [.14, .155, .180, .135], flat=((0, 1, .35), .32), steps=9); T = cut(f, 300, .045); add(m, T, "felt", "C23A6E", extra=lambda v: .9 * step(.032, .008, np.abs(v[:, 0] - .08)))
    o, nn = lay(f, (.11, .55, 1.3), (0, 0, -1)); metal(m, disc(o + nn * .016, nn, .085, .022, 12), "", "E0A02C")        # bait
@piece("foe_mimic_key", 360)
def mk(m): key(m, "D99A26", .523, -.68, 1.25)

# --- Snatchet: a felt magpie coat, a cardboard mask, scissors as tall as himself. No key, only the hole. ----------------
COAT, SHEEN, BELLY, CARD, BEAK, WOOL, STRIPE = "35469E", "1E8C86", "E6CFA2", "C8985A", "DB7420", "E0A02A", "B8382A"
def plumes(c, p, u, y, much=.6, tip=None):
    """Rows of felt feathers: a shadow under each scallop and a pale edge on it."""
    row = y * 9.0; k = np.floor(row); g = row - k; q = u + .5 * (k % 2); t = np.abs(q - np.floor(q) - .5) * 2; edge = g - (.18 + .55 * t ** 2.2); c = mix(c, c * .45, much * step(.0, -.16, edge) * step(-.6, -.1, edge)); return mix(c, c * .6 + (rgb(tip) if tip else rgb("FFF0CC")) * .4, much * step(.0, .05, edge) * step(.20, .08, edge))
@piece("foe_snatchet", 4150)
def snatchet(m):
    body = join(ball((0, .88, 0), (.285, .32, .30)), ball((0, .66, .0), (.415, .26, .385)), k=.10); sk = Skin(body, (0, .76, 0)); shirt = ball((0, .70, .40), (.255, .34, .32))
    def paint(p, n, ao):
        a = np.arctan2(p[:, 0], p[:, 2]); c = plumes(wash(p, n, ao, rgb(COAT)), p, a / (2 * np.pi) * 13, p[:, 1], .55, SHEEN); e = shirt(p); w = plumes(wash(p, n, ao, rgb(BELLY), .62, .2), p, a / (2 * np.pi) * 17 + .3, p[:, 1] + .04, .35); c = mix(c, rgb("1C2458"), step(.035, .02, e)); c = mix(c, w, step(.012, .0, e)); return c
    sk.put(m, cut(body, 420, .055), "felt", trunk, sk.bake(paint))
    for y in (.98, .87): q, nn = lay(body, (0, y, 1)); metal(m, disc(q + nn * .01, nn, .055, .026, 9), "chest", GOLD)
    add(m, hoop(.415, .042, 22, 5, (0, .615, 0), sz=.95, tall=1.5), "leather", "6A3A24", trunk); metal(m, facing(pad(.15, .13, .05, .015), (0, .615, .415), (0, 0, 1)), "spine", GOLD)
    P2 = cut(join(ball((.355, .555, .20), (.115, .125, .10)), ball((.35, .66, .20), (.055, .05, .05)), k=.03), 120, .04); add(m, P2, "leather", "8E5A2C", "hips"); metal(m, disc((.375, .56, .315), (.35, 0, 1), .055, .016, 10), "hips", GOLD)
    metal(m, disc((0, .913, -.330), (0, 0, -1), .20, .04, 16), "chest", GOLD, extra=lambda v: .6 * step(.2, .8, noise(v, 4))); add(m, disc((0, .95, -.374), (0, 0, -1), .062, .012, 9), "leather", NIGHT, "chest"); add(m, pad(.07, .15, .02, .004, (0, .87, -.374)), "leather", NIGHT, "chest")
    U = hoop(.255, .104, 24, 6, (0, 1.165, .0), (6, 0, 0), wob=lambda a, b: .10 * np.sin(a * 5)); w = np.where((np.floor(np.arctan2(U[0][:, 0], U[0][:, 2]) / (2 * np.pi) * 12 + 50) % 2 == 0)[:, None], tone(U, WOOL)(0), tone(U, STRIPE)(0)); m.add(U, "felt", WOOL, "chest", lambda _: w)
    hood = join(ball((0, 1.665, -.05), (.545, .52, .50)), *[lock([(x * .1, 2.10, -.13), (x * .75, 2.34, -.20), (x * 1.55, 2.50, -.40)], [.145, .135, .070], flat=((1, 0, 0), .8), steps=6) for x in (-.24, 0, .24)], k=.045); hood = both(hood, lambda p: (1.235 + .20 * np.maximum(-p[:, 2], 0) - p[:, 1]) * .95, k=.03); hs = Skin(hood, (0, 1.68, -.05))
    def feathers(p, n, ao): c = mix(np.tile(rgb(COAT), (len(p), 1)), rgb(SHEEN), step(2.08, 2.20, p[:, 1])); B = plumes(wash(p, n, ao, c), p, np.arctan2(p[:, 0], p[:, 2] + .05) / (2 * np.pi) * 16, p[:, 1], .55 * step(2.15, 2.05, p[:, 1]), SHEEN); return mix(B, B * .5, .7 * step(.4, .9, np.cos(p[:, 0] * 60)) * step(2.2, 2.3, p[:, 1]))
    hs.put(m, cut(hood, 820, .050), "felt", "head", hs.bake(feathers))
    for s, t in ((1, "l"), (-1, "r")):
        A = along([(0, 0), (.112, .02), (.120, .25), (.100, .47), (.118, .72), (.150, .97), (.10, .95), (0, .9)], (.17 * s, 1.09, 0), (.71 * s, 1.107, 0), 11); add(m, A, "felt", COAT, arm(s), up=(-.3 * s, .5, .8), extra=lambda v: .5 * np.exp(-((np.abs(v[:, 0]) - .455) / .035) ** 2)); add(m, placed(hoop(.140, .034, 12, 5), (.695 * s, 1.107, 0), (0, 0, 90)), "felt", SHEEN, f"lowerarm.{t}")
        hand(m, s, t, "leather", "D8A64A", .168, 290); add(m, along([(0, 0), (.095, .0), (.078, .5), (.090, 1), (0, 1)], (.171 * s, .50, 0), (.171 * s, .10, 0), 8), "leather", BEAK, leg(s), low=(.15, .45), extra=lambda v: .5 * step(.3, .9, np.sin(v[:, 1] * 95)))
        foot = both(join(ball((.180 * s, .085, .0), (.135, .095, .13)), *[pill((.18 * s, .085, .04), (.18 * s + x, .060, .285 - abs(x) * .4), .085, .066) for x in (-.135, 0, .135)], k=.025), lambda p: .008 - p[:, 1], k=.02); add(m, cut(foot, 260, .036), "leather", BEAK, f"foot.{t}", low=(.0, .12), extra=lambda v: .7 * step(.27, .31, v[:, 2]))
@piece("foe_snatchet_coat", 420)
def coat_tails(m):
    for k in range(5):
        s = k - 2; L = 1.04 - abs(s) * .15; o = [(-.07, 0), (.07, 0), (.128, -.45 * L), (.108, -.74 * L), (0, -.90 * L), (-.108, -.74 * L), (-.128, -.45 * L)]; X = placed(slab(np.array(o)[::-1], .026, .012, .014), (s * .105, .69, -.31 - .03 * (2 - abs(s)) * (1 if s % 2 == 0 else .4)), (42, 0, s * 13)); add(m, X, "felt", SHEEN if s % 2 == 0 else COAT, "chest", low=(.12, .55))
@piece("foe_snatchet_tail", 300)
def scarf_tail(m):
    for k in range(3): add(m, pad(.235 + k * .012, .165, .085, .024, (-.27, 1.095 - k * .150, -.32 - .025 * k)), "felt", WOOL if k % 2 else STRIPE, "chest")
    for x in (-.07, 0, .07): add(m, pad(.055, .10, .055, .015, (-.27 + x, .690, -.375)), "felt", WOOL, "chest")
@piece("foe_snatchet_mask", 1620)
def mask(m):
    q = np.radians([90, 70, 50, 30, 10]); arc = [(np.cos(x), np.sin(x)) for x in q]        # a dish of cardboard with a thick cut edge
    D = placed(lathe([(.88, .10), (1.03, .12)] + [(1.03 * r if r > .9 else r, .16 + .84 * h) for r, h in arc[::-1]][0:4] + [(0, 1.0)], 22, 60), (0, 1.665, .13), (90, 0, 0), (.49, .41, .47)); add(m, D, "leather", CARD, "head", up=(0, .75, .65), extra=lambda v: np.maximum(.55 * step(.40, .47, np.hypot(v[:, 0], v[:, 1] - 1.665)), .4 * step(.3, .8, noise(v, 3))))
    for x in (-1, 1):        # stolen goggles: brass rims, dark glass, one small light far inside
        n_ = np.array([.36 * x, .16, 1]); n_ /= np.linalg.norm(n_); c = np.array([.205 * x, 1.735, .515]); metal(m, facing(placed(hoop(.150, .040, 14, 6), turn=(90, 0, 0)), c + n_ * .045, n_), "head", GOLD); add(m, disc(c + n_ * .02, n_, .150, .035, 14), "leather", "171B3A", "head")
        shape = slab(outline("disc", .060, steps=10), .014, .005) if x < 0 else slab(outline("star", .095, inner=.48), .014, .005); m.add(facing(shape, c + n_ * .060, n_, 8), "glow", "0E8C86", "head")
        o = c + n_ * .07 + [0, .165, 0]; add(m, facing(pad(.27, .070, .06, .018), o, n_, 16 * x), "leather", "4A2618", "head")
    metal(m, pad(.10, .045, .04, .012, (0, 1.745, .60)), "head", GOLD); B1 = placed(lathe([(0, -.03), (.170, 0), (.150, .22), (.095, .48), (.045, .64), (0, .68)], 10, 60), (0, 1.560, .48), (101, 0, 0), (1.05, 1, .95)); add(m, B1, "leather", BEAK, "head", extra=lambda v: np.maximum(.8 * step(.96, 1.10, v[:, 2]), .5 * step(.2, .8, noise(v, 3))))
    B2 = placed(lathe([(0, -.03), (.125, 0), (.100, .24), (.04, .42), (0, .45)], 9, 60), (0, 1.445, .49), (103, 0, 0), (1.05, 1, .7)); add(m, B2, "leather", "A84E16", "head"); add(m, placed(hoop(.142, .030, 12, 4), (0, 1.525, .70), (101, 0, 0), (1.06, 1, .96)), "felt", "E6CFA2", "head")
    for k in range(9):        # big careful stitches along the edge
        a = np.pi * (-.05 + k * .1375); add(m, pad(.085, .030, .030, .008, np.array([np.cos(a) * .49, 1.65 + np.sin(a) * .465, .27]), (0, 0, np.degrees(a))), "felt", STRIPE, "head")
    add(m, facing(pad(.17, .13, .025, .008), (-.305, 1.435, .475), (-.55, -.35, 1), 10), "felt", "4E9C92", "head")
def scissor(m, s):
    P = lambda q: held(placed(q, (0, .52, s * .03))); blade = [(-.03, -.05), (.055, .05), (.170, .30), (.175, .55), (.10, .90), (.0, 1.10), (-.035, .85), (-.045, .30)]; h = "handslot.r"
    metal(m, P(slab([(x * s, y) for x, y in blade][::s], .026, .016)), h, "B4BFCA", extra=lambda v: np.maximum(.6 * step(.75, .45, v[:, 2]), .5 * step(.3, .8, noise(v, 4)))); add(m, P(along([(0, 0), (.066, 0), (.060, .6), (.080, 1), (0, 1)], (0, .03, 0), (-s * .12, -.28, 0), 8)), "leather", SHEEN, h)
    add(m, P(placed(hoop(.158, .062, 14, 6, sz=1.25), (-s * .17, -.46, 0), (90, 0, 0))), "leather", SHEEN if s > 0 else "16706C", h, extra=lambda v: .5 * step(.2, .8, noise(v, 3)))
    if s > 0: metal(m, P(disc((0, 0, .03), (0, 0, 1), .085, .034, 10)), h, GOLD)
@piece("foe_snatchet_blade_a", 420)
def sa(m): scissor(m, 1)
@piece("foe_snatchet_blade_b", 420)
def sb(m): scissor(m, -1)

# --- Pop and Patch: tin helpers with a painted face, friendly at first sight. -----------------------------------------------------------
TIN = "93A2AE"
FACE = [(0, 1.235), (.34, 1.245), (.485, 1.33), (.555, 1.48), (.565, 1.66), (.525, 1.84), (.41, 1.99), (.20, 2.075), (0, 2.08)]
def helper(m, main, light_, brow, brows, cheeky=0.0):
    prof = [(r * .98, y) for r, y in PEAR]; prof[0] = (0, PEAR[0][1]); body = solid(prof); sk = Skin(body, (0, .84, 0)); rng = np.random.default_rng(3); dots = rng.normal(size=(120, 3)); dots /= _len(dots)[:, None]; big = rng.uniform(.012, .028, 120); chips = [lay(body, a, b)[0] for a, b in (((.9, .62, .5), (-1, 0, -.5)), ((-.2, .60, -1), (0, 0, 1)), ((.9, .92, -.4), (-1, 0, .4)))]
    def paint(p, n, ao):
        c = wash(p, n, ao, rgb(main), .54, .24); c = mix(c, rgb(main) * .55, .7 * step(.72, .54, p[:, 1])); d = p - sk.c; d /= _len(d)[:, None]; near = d @ dots.T; k = near.argmax(1); c = mix(c, rgb("F0E2C6"), .75 * step(1.15, .85, np.arccos(np.clip(near[np.arange(len(k)), k], -1, 1)) / big[k])); return chipped(c, p, chips, .036)
    sk.put(m, lathe(prof, 20, 50), "clay", trunk, sk.bake(paint)); add(m, hoop(.408, .046, 22, 5, (0, .645, 0), tall=1.25), "leather", "6A3A24", trunk); metal(m, facing(pad(.155, .135, .05, .015), (0, .645, .435), (0, 0, 1)), "spine", GOLD)
    add(m, hoop(.235, .070, 18, 6, (0, 1.165, 0)), "leather", light_, "chest"); head = solid(FACE); T = lathe(FACE, 24, 60); metal(m, T, "head", TIN, extra=lambda v: .55 * step(.3, .85, noise(v, 1.8)))
    decal(m, head, lambda p: (((np.abs(p[:, 0]) / .435) ** 2.6 + (np.abs(p[:, 1] - 1.575) / .270) ** 2.6) ** (1 / 2.6) - 1) * .27, .014, CREAM, "clay", n=330, h=.030, tint=lambda v: mix(mix(rgb("C99A62"), rgb(CREAM), step(1.32, 1.52, v[:, 1])), rgb("F2DDB4"), .6 * step(1.6, 1.8, v[:, 1])))
    bead(m, head, .185, 1.625, .056, 1.28, bone_="head", lift=.024, brow_c="5B2A20", high=.060, wide=2.2)
    for x, a, up in ((-1, brow[0], brows[0]), (1, brow[1], brows[1])): o, nn = lay(head, (.195 * x, 1.755 + up, 1.5)); add(m, facing(pad(.125, .034, .035, .010), o + nn * .020, nn, a), "clay", "5B2A20", "head")
    t = np.linspace(-1, 1, 9); smile = np.c_[t * .115 + .02 * cheeky, 1.455 + .040 * t ** 2 + cheeky * .035 * t, 0 * t]; decal(m, head, lambda p: line(p * [1, 1, 0], smile) - .013, .024, "7A2E2A", "clay", n=90, h=.015)
    for x, s in ((1, "l"), (-1, "r")):
        decal(m, head, oval(.300 * x, 1.505, .058, .036), .022, "DB7A62", "clay", n=40, h=.018); metal(m, disc((.575 * x, 1.60, 0), (x, 0, 0), .145, .065, 12), "head", GOLD, up=(0, .6, .6)); add(m, disc((.645 * x, 1.60, 0), (x, 0, 0), .070, .035, 9), "leather", main, "head")
        A = along([(0, 0), (.100, .02), (.110, .2), (.092, .46), (.108, .72), (.112, .97), (0, 1)], (.17 * x, 1.09, 0), (.71 * x, 1.107, 0), 10); add(m, A, "clay", main, arm(x), up=(-.3 * x, .5, .8), extra=lambda v: .6 * np.exp(-((np.abs(v[:, 0]) - .455) / .035) ** 2)); add(m, placed(hoop(.118, .044, 12, 5), (.70 * x, 1.107, 0), (0, 0, 90)), "leather", light_, f"lowerarm.{s}")
        hand(m, x, s, "leather", CREAM, .172, 290); add(m, along([(0, 0), (.105, 0), (.095, 1), (0, 1)], (.165 * x, .56, 0), (.172 * x, .22, 0), 8), "clay", TIN, leg(x)); boot(m, x, s, "leather", main, "3A2430", 1.08, 260)
    a = np.radians([30, 90, 150, 210, 330]); [metal(m, knob((np.sin(q) * .525, 1.86, np.cos(q) * .525), (.030, .030, .030), 6, 3), "head", "C9D2DA") for q in a[1:4]]
@piece("foe_pop", 5500)
def pop(m):
    helper(m, "B8382A", "D9A441", (-10, -16), (.0, .035), 1.0); body = solid([(r * .98, y) for r, y in PEAR])
    for y in (.80, .91, 1.02): q, nn = lay(body, (0, y, 1)); metal(m, disc(q + nn * .008, nn, .050, .024, 9), "chest", GOLD)
    fn = dict(by=(.06, 1.955, -.02), turn=(-5, 0, -10)); F_ = placed(lathe([(0, .0), (.50, 0), (.525, .035), (.49, .075), (.20, .37), (.125, .44), (.095, .66), (.070, .67), (0, .60)], 20, 45), **fn); metal(m, F_, "head", "B8382A", extra=lambda v: .7 * step(.25, .8, noise(v, 2.6)) + 0 * v[:, 0]); metal(m, placed(hoop(.512, .036, 22, 5, (0, .025, 0)), **fn), "head", GOLD)
@piece("foe_pop_weapon", 460)
def popgun(m):
    c = lambda prof, a, b, n=12: held(along(prof, (0, a, 0), (0, b, 0), n, 45)); h = "handslot.r"
    add(m, c([(0, 0), (.06, 0), (.090, .14), (.075, .5), (.125, 1), (0, 1)], -.20, .30), "leather", "8E4E24", h, extra=lambda v: .5 * step(.1, .8, np.sin(v[:, 0] * 70 + 2 * noise(v, 2)))); metal(m, c([(0, 0), (.142, 0), (.130, .06), (.130, .72), (.200, 1), (.16, 1.0), (.13, .85), (0, .85)], .28, .96, 14), h, GOLD, extra=lambda v: .6 * step(.3, .8, noise(v, 3)))
    add(m, c([(0, 0), (.120, 0), (.135, .8), (.115, 1), (0, 1)], .84, 1.06, 10), "leather", "C99A5E", h, extra=lambda v: .5 * step(.2, .7, noise(v, 6))); add(m, c([(.132, 0), (.142, .1), (.142, .9), (.132, 1)], .42, .52), "leather", "B8382A", h)
@piece("foe_patch", 5500)
def patch(m):
    helper(m, "2F9C8A", "E3C48C", (8, -8), (.012, .012), .15); plus = lambda a, w, d: slab([(w, -a), (w, -w), (a, -w), (a, w), (w, w), (w, a), (-w, a), (-w, w), (-a, w), (-a, -w), (-w, -w), (-w, -a)], d, .008); RED = "B8382A"
    body = solid([(r * .98, y) for r, y in PEAR]); q, nn = lay(body, (0, .90, 1)); add(m, facing(slab(outline("disc", .165, steps=16), .018, .007), q + nn * .012, nn), "leather", CREAM, "chest"); add(m, facing(plus(.115, .042, .02), q + nn * .036, nn), "leather", RED, "chest")
    cap = dict(by=(0, 1.945, -.03), turn=(-9, 0, 6)); C_ = placed(fluted([(0, 0), (.45, 0), (.475, .035), (.560, .20), (.530, .305), (.32, .385), (0, .395)], 24, lambda a, y, r: .016 * np.cos(a * 8) * step(.15, .28, y) * step(.2, .4, r)), **cap); add(m, C_, "leather", "E0CBA2", "head", deep=.60, extra=lambda v: .3 * step(.3, .8, noise(v, 2)))
    add(m, placed(hoop(.468, .048, 22, 5, (0, .035, 0), tall=1.3), **cap), "leather", "2F9C8A", "head"); add(m, placed(plus(.135, .050, .03), (0, 2.16, .515), (4, 0, 6)), "leather", RED, "head"); add(m, placed(placed(plus(.22, .080, .014), turn=(-90, 0, 0)), (-.035, 2.345, -.09), (-9, 0, 6)), "leather", RED, "head")
@piece("foe_patch_weapon", 480)
def oilcan(m):
    P = lambda q: held(placed(q, (0, -.05, .1))); h = "handslot.r"; X = P(lathe([(0, 0), (.200, 0), (.222, .03), (.222, .22), (.18, .29), (0, .34)], 16, 45)); add(m, X, "clay", "B8382A", h, up=(0, .5, .8), extra=lambda v: .5 * step(.2, .8, noise(v, 3))); metal(m, P(lathe([(.17, .28), (.06, .42), (.045, .46), (.028, .80), (0, .81)], 10, 45)), h, GOLD)
    metal(m, P(placed(hoop(.115, .034, 12, 5), (.0, .16, .28), (0, 0, 90))), h, GOLD); add(m, P(lathe([(.222, .08), (.234, .09), (.234, .16), (.222, .17)], 16, 50)), "clay", CREAM, h)
@piece("foe_pop_key", 360)
def ok1(m): key(m, "D99A26", .92, -.42)
@piece("foe_patch_key", 360)
def ok2(m): key(m, "C24A7A", .92, -.42)
for side_, x_ in (("l", 1), ("r", -1)):
    @piece(f"foe_helper_lid_{side_}", 180)
    def lid_(m, x=x_):       # the painted eye covered, and the curve of a sleeping one drawn on it
        head = solid(FACE); decal(m, head, oval(.185 * x + .004, 1.627, .078, .096), .036, CREAM, "clay", n=90, h=.020); t = np.linspace(-1, 1, 7); arc = np.c_[.185 * x + t * .055, 1.605 + .026 * t ** 2, 0 * t]; decal(m, head, lambda p: line(p * [1, 1, 0], arc) - .012, .045, NIGHT, "clay", n=60, h=.014)
