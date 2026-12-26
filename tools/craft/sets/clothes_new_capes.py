"""The seven capes. All hang from a stuffed roll around the shoulders, clear of the legs, with a bound eyelet for the wind-up key."""
from clothes_new_outfits import *
from piece import _len
TOP = 1.115
def zz(y): return np.interp(y, [.05, .20, .45, .70, .93, 1.03, TOP], [-.565, -.540, -.487, -.438, -.402, -.350, -.255])          # stands off far enough for the arms' swing
class Cape:
    """u: -1..1 across the back, t: 0..1 from the neck down."""
    def __init__(self, hem, wide=(.235, .345, .44, .52), wave=.020, curl=.115): self.hem, self.wide, self.wave, self.curl = hem, wide, wave, curl
    def p(self, u, t):
        u, t = np.broadcast_arrays(np.asarray(u, float), np.asarray(t, float)); y = TOP + (self.hem(u) - TOP) * t; x = u * np.interp(t, [0, .17, .5, 1], self.wide)
        return np.stack([x, y - .05 * u * u * np.clip(1 - t * 3, 0, 1) * (t > 0), zz(y) - .085 * np.interp(y, [.50, .85, 1.05, TOP], [0, 1, 1, .3]) * step(.0, .25, np.abs(u)) + self.curl * u * u * np.interp(t, [0, .2, .42, 1], [.35, .45, 1.0, .75]) + self.wave * np.sin(u * 10 + .5) * step(.1, .8, t)], -1)
    def n(self, u, t):
        e = .02; a = self.p(np.asarray(u) + e, t) - self.p(np.asarray(u) - e, t); b = self.p(u, np.asarray(t) + e) - self.p(u, np.asarray(t) - e); n = np.cross(b, a); n /= np.maximum(_len(n), 1e-9)[..., None]; return n * np.where(n[..., 2:] > 0, -1, 1)
    def q(self, u, t, off): return self.p(u, t) + self.n(u, t) * np.asarray(off, float)[..., None]
    def cloth(self, cols=20, rows=8, thick=.013, fat=.024):
        """The outside with its thick hem, and the lining."""
        u = np.linspace(-1, 1, cols + 1); T = np.linspace(0, 1, rows + 1) ** .9; T = np.r_[T[:-1], .955, 1.0]; f = lambda t: thick if t < .9 else fat
        side_ = lambda o, t: np.r_[0, np.full(cols + 1, o), 0]; U = np.r_[u[0], u, u[-1]]
        a = grid([self.q(U, t, side_(f(t), t)) for t in T] + [self.q(U, 1.0, 0) - [0, .010, 0]], closed=False)
        b = grid([self.q(U, t, side_(-f(t), t)) for t in np.r_[T[:-2:2], T[-2:]]] + [self.q(U, 1.0, 0) - [0, .010, 0]], closed=False, flip=True)
        return a, b
    def spot(self, u, t, dx, dy, off):
        """A point beside (u, t), measured in metres, so jagged hems don't pull at what is sewn on."""
        y = TOP + (float(self.hem(np.array(u))) - TOP) * t + dy; v = u - dx / np.interp(t, [0, .17, .5, 1], self.wide); return self.p(v, (TOP - y) / (TOP - self.hem(v))) + self.n(np.array(u), np.array(t)) * off
    def patch(self, poly, u, t, size=1.0, off=.012, roll=0.0, rings=(.86,), base=.014):
        """A shape sewn on the outside, seen from behind."""
        q = np.asarray(poly, float) * size; r = np.radians(roll); q = q @ np.array([[np.cos(r), np.sin(r)], [-np.sin(r), np.cos(r)]]);
        if (q[:, 0] * np.roll(q[:, 1], -1) - np.roll(q[:, 0], -1) * q[:, 1]).sum() < 0: q = q[::-1]
        return grid([self.spot(u, t, q[:, 0] * k, q[:, 1] * k, base + o) for k, o in [(1.0, 0), (1.0, off * .7)] + [(k, off) for k in rings] + [(0, off * 1.15)]])
    def moon(self, u, t, r, off=.014):
        return crescent(lambda a, b, o: self.spot(u, t, a, b, .014 + o), r, -20, off)
    def stitch(self, spots, w=.0085, off=.032):
        v, n, i = [], [], []
        for u0, t0, u1, t1 in spots:
            p, q = self.q(u0, t0, off), self.q(u1, t1, off); k = self.n((u0 + u1) / 2, (t0 + t1) / 2); s = np.cross(k, q - p); s = s / max(_len(s), 1e-9) * w; b = len(v); v += [p - s, q - s * .8, q + s * .8, p + s]; n += [k] * 4; i += [(b, b + 1, b + 2), (b, b + 2, b + 3)]
        return np.array(v), np.array(n), np.array(i)
    def line(self, pts, r, steps=9, off=.016, n=5): return tube([self.q(u, t, off) for u, t in curve([(*p, 0) for p in pts], steps)[:, :2]], r, n)
KEY_T = lambda c: (TOP - .93) / (TOP - float(c.hem(np.array(0.0))))
def finish(m, c, color, ring="F4E6C8", mat="felt"):
    """The eyelet around the key."""
    p, n = c.q(0.0, KEY_T(c), .016), c.n(0.0, KEY_T(c)); put(m, facing(placed(hoop(loop(.062, 0, .062, 12), .015, 4), turn=(90, 0, 0)), p, n), mat, ring, hangs)
    put(m, facing(flat(outline("circle", 1, steps=10), .055, .004), p, n), mat, "3A2430", hangs)
def roll(m, mat, color, slot="cape", r=.056, n=20, k=5, bump=None, *by): put(m, chin(hoop(loop(.310, 1.062, .300, n, .0, -.012), r, k, 1, bump)), mat, color, "chest", slot, high(1.0, 1.12, .82, 1.06))
FRONT = np.array([0, 1.026, .342])
def main(m, c, mat, color, lining=None, cols=20, rows=7, *by):
    a, b = c.cloth(cols, rows); fold = lambda v: np.clip(1 - 5.0 * c.wave * np.sin(v[:, 0] / .48 * 10 + .5) * step(1.0, .4, v[:, 1]), .82, 1.14)
    put(m, a, mat, color, hangs, "cape", fold, high(.1, 1.1, .90, 1.04), *by); put(m, b, mat, lining or color, hangs, "fixed" if lining else "cape", .72 if not lining else .9)

@piece("cape_knight", 1500)
def cape_knight(m):
    """Red felt with blanket stitches, a big cream heart and tin clasps."""
    c = Cape(lambda u: .20 + .02 * np.asarray(u) ** 2); main(m, c, "felt", "CF3B40")
    put(m, c.stitch([(u, .915, u, .985) for u in np.linspace(-.93, .93, 17)] + [(s * .90, t, s * .985, t) for s in (-1, 1) for t in np.linspace(.28, .82, 6)]), "felt", CREAM, hangs)
    put(m, c.patch(outline("heart", 1, steps=18), 0, .60, .165, .018, 0, (.75,)), "felt", CREAM, hangs); finish(m, c, "CF3B40"); roll(m, "felt", "CF3B40")
    for s in (-1, 1): b, h = button(FRONT + [s * .085, .022, .012], (s * .28, .15, 1), .050, 10, 0); put(m, b, "tin", "DDE4E8", "chest")
    put(m, strip([FRONT + [-.085, .022, .030], FRONT + [0, -.012, .045], FRONT + [.085, .022, .030]], [.012, .012], (0, 1, 0), .010, 6), "tin", "DDE4E8", "chest")
@piece("cape_barbarian", 1500)
def cape_barbarian(m):
    """A shaggy pelt: ragged hem, a lighter stripe down the back, two paws, a leather patch."""
    ragged = lambda u: .19 + .10 * np.abs(np.asarray(u)) ** 3 * 0 + .055 * (np.round((np.asarray(u) + 1) * 12) % 2) * (.6 + .8 * rand(np.round((np.asarray(u) + 1) * 12))) - .045 * step(.62, .85, np.abs(u))
    c = Cape(ragged, wave=.014); main(m, c, "plush", "80624E", None, 24, 7)
    put(m, c.patch([(-.045, .40), (-.075, .20), (-.050, .0), (-.085, -.20), (-.035, -.36), (0, -.42), (.035, -.36), (.085, -.20), (.050, .0), (.075, .20), (.045, .40)], 0, .56, .92, .010, 0, (.6,)), "plush", "B08C6B", hangs)
    put(m, c.patch([(-.075, -.06), (.07, -.07), (.075, .06), (-.065, .07)], .56, .60, 1.05, .010, 8), "leather", "A4623C", hangs)
    put(m, c.stitch([(.56 + x, .60 + y, .56 + x * 1.5, .60 + y * 1.5) for x, y in ((-.13, 0), (.13, 0), (0, .058), (0, -.058))], .009, .032), "felt", CREAM, hangs)
    finish(m, c, "80624E", "A4623C", "leather"); put(m, chin(tufts(.310, 1.062, 32, [(-.05, -.03, 0), (.050, -.090, 1.5), (.092, -.040, 1.0), (.080, .020, .7), (.030, .058, .4), (-.05, .05, 0)], .95, .032, 0, 5)), "plush", "B08C6B", "chest", "fixed", high(.94, 1.12, .78, 1.05))
    put(m, placed(knob((0, 0, 0), (.024, .060, .022), 7, 5), FRONT + [0, .02, .080], (0, 0, 78)), "wood", "EBDDBE", "chest")
@piece("cape_mage", 1500)
def cape_mage(m):
    """Raspberry felt ending in a point, gold hem, moon and stars."""
    c = Cape(lambda u: .16 + .11 * np.abs(np.asarray(u)) ** 1.4); main(m, c, "felt", "B8306F", None, 18, 6)
    U = np.linspace(-1, 1, 19); put(m, grid([c.q(U, t, o) for t, o in ((1.004, .006), (1.0, .032), (.935, .030), (.930, .012))], closed=False), "felt", GOLD, hangs)
    put(m, c.moon(.0, .57, .160), "felt", "FBE9A8", hangs)
    for u, t, r in ((-.55, .42, .062), (.58, .46, .070), (-.50, .74, .080), (.42, .77, .060)): put(m, c.patch(star(1, .5), u, t, r, .014, 10), "felt", "FBE9A8", hangs)
    finish(m, c, "B8306F", GOLD); roll(m, "felt", "B8306F"); put(m, facing(flat(star(1, .55), .078, .020), FRONT + [0, .018, .040], (0, .1, 1)), "brass", BRASS, "chest")
@piece("cape_rogue", 1500)
def cape_rogue(m):
    """One enormous leaf, with veins and a toothed edge."""
    c = Cape(lambda u: .15 + .26 * np.abs(np.asarray(u)) ** 1.3 + .035 * (np.round((np.asarray(u) + 1) * 11) % 2), (.235, .355, .48, .47), .012); main(m, c, "felt", "2E8F5B", None, 22, 6)
    put(m, c.line([(0, .33), (0, .62), (0, .97)], [.016, .020, .006], 6), "felt", "A9DB7C", hangs)
    for s in (-1, 1):
        for a, b, e in (((0, .42), (s * .34, .44), (s * .74, .52)), ((0, .58), (s * .30, .63), (s * .64, .74)), ((0, .74), (s * .20, .80), (s * .40, .90))): put(m, c.line([a, b, e], [.013, .011, .004], 4, n=4), "felt", "A9DB7C", hangs)
    finish(m, c, "2E8F5B", "A9DB7C"); roll(m, "felt", MOSS, "fixed", .046)
    p = FRONT + [0, .012, .040]; put(m, merged([facing(flat(leafy(), .078, .012), p + [s * .060, .012, 0], (s * .3, .1, 1), -s * 68) for s in (-1, 1)]), "felt", "A9DB7C", "chest"); put(m, knob(p + [0, 0, .016], (.030, .034, .024), 8, 5), "wood", "D9A05E", "chest")
@piece("cape_bat", 1500)
def cape_bat(m):
    """Five scallops between stuffed bones, red inside, and a collar that flares under the cheeks."""
    fold = lambda u: np.abs(np.sin((np.asarray(u) + 1) * np.pi * 2.5)); c = Cape(lambda u: .16 + .15 * fold(u) ** .8, wave=0.0); main(m, c, "felt", "55437F", "C93A52", 20, 6)
    for k in range(6): u = np.clip(-1 + 2 * k / 5, -.97, .97); put(m, c.line([(u, .06), (u, .5), (u, .985)], [.010, .021, .013], 5, .014, 4), "felt", "55437F", hangs, "cape", 1.32)
    finish(m, c, "55437F", "C93A52"); n = 24; a = np.radians(np.linspace(32, 328, n)); w = np.exp(-((np.abs(np.degrees(a) - 180) - 95) / 30) ** 2)
    f = lambda r, y, o=0: np.c_[np.sin(a) * (r + .10 * w * (r > .40)), np.zeros(n) + y + o - .11 * np.exp(-((np.abs(np.degrees(a)) - 180) / 70) ** 2) * (r > .30), np.cos(a) * (r * .95 + .02 * w)]
    top = lambda r: 1.085 + .38 * (r - .19) - .004; put(m, grid([f(.285, 1.02), f(.350, 1.06), f(.430, top(.40)), f(.415, top(.40) + .022)], closed=False), "felt", "55437F", "chest", "cape", 1.12); put(m, grid([f(.415, top(.40) + .022), f(.335, 1.085), f(.265, 1.055)], closed=False), "felt", "C93A52", "chest")
    for s in (-1, 1): put(m, facing(flat(outline("circle", 1, steps=9), .040, .016), FRONT + [s * .105, .012, -.004], (s * .3, 0, 1)), "brass", BRASS, "chest")
    put(m, strip([FRONT + [-.10, .012, .012], FRONT + [0, -.028, .040], FRONT + [.10, .012, .012]], [.012, .012], (0, 1, 0), .010, 5), "brass", BRASS, "chest")
@piece("cape_frost", 1500)
def cape_frost(m):
    """Ice blue, paler toward a jagged hem with icicles, a snowflake and a snowy collar."""
    teeth = lambda u: np.abs(np.modf((np.asarray(u) + 1) * 3.5 + 1e-6)[0] * 2 - 1); c = Cape(lambda u: .19 + .12 * teeth(u), wave=.012); main(m, c, "felt", "72BDEB", None, 21, 6, high(.18, .60, 1.28, 1.0))
    ice = lathe([(0, -.105), (.030, -.015), (.026, .03), (0, .042)], 5, 30); put(m, merged([placed(ice, c.q(-1 + (k + .5) / 3.5, 1.0, .004) + [0, .020, 0]) for k in range(7)]), "ceramic", "EAF8FF", hangs)
    put(m, c.patch(flake(), 0, .58, .175, .012, 0, (), .020), "felt", "FFFFFF", hangs)
    finish(m, c, "72BDEB", "FFFFFF"); put(m, chin(tufts(.310, 1.065, 30, [(-.05, -.04, 0), (.055, -.075, 1.0), (.090, -.020, .8), (.070, .035, .6), (.0, .060, .3), (-.05, .045, 0)], .95, .024, 0, 2)), "plush", "FFFFFF", "chest", "fixed", high(.96, 1.12, .84, 1.0))
    put(m, facing(flat(star(1, .62, 6), .072, .020), FRONT + [0, .015, .090], (0, .05, 1)), "ceramic", "BFEAFF", "chest")
@piece("cape_pages", 1500)
def cape_pages(m):
    """Loose pages laid like roof tiles, all from different stories, bound at the top like a book."""
    c = Cape(lambda u: .22 + 0 * np.asarray(u), wave=.010); a, b = c.cloth(14, 6); put(m, b, "paper", "8A5A4A", hangs, "cape", .8); put(m, a, "paper", "8A5A4A", hangs, "cape", .75); tint_ = {2: "F6CFC4", 8: "CFE3EA", 15: "F3DFA0", 21: "F6CFC4"}; bag, ink = {}, []
    for r in range(4, -1, -1):
        for k in range(4 + r % 2):
            j = r * 5 + k; cnt = 4 + r % 2; u0, u1 = -1.02 + 2.04 * k / cnt - .025, -1.02 + 2.04 * (k + 1) / cnt + .025; t0 = .05 + r * .175; t1 = t0 + .235 + .035 * rand(j); lean = .07 * (rand(j, 2) - .5); w = np.linspace(0, 1, 3)
            at = lambda x, y, o=0: c.q(np.clip(u0 + (u1 - u0) * x, -1.05, 1.05), t0 + (t1 - t0) * y + lean * (x - .5), .017 + .030 * y ** 2 + .005 * (k % 2) + o)
            g = grid([at(np.r_[0, w, 1], np.full(5, y), np.r_[-.012, 0, 0, 0, -.012]) for y in (0, .55, 1)] + [at(np.r_[0, w, 1], np.full(5, 1.0), np.full(5, -.014))], closed=False); bag.setdefault(tint_.get(j, "F7EEDB"), []).append((g, .93 + .10 * rand(j, 4)))
            if rand(j, 7) > .25:
                for l, e in ((.52, .84), (.67, .84), (.82, .55)): v = np.array([at(.16, l, .004), at(e, l, .004), at(e, l + .055, .004), at(.16, l + .055, .004)]); ink.append((v, np.tile(c.n((u0 + u1) / 2, t0), (4, 1)), np.array([(0, 2, 1), (0, 3, 2)])))
    for col, ps in sorted(bag.items()): put(m, merged([g for g, _ in ps]), "paper", col, hangs, "cape", np.concatenate([np.full(len(g[0]), s) for g, s in ps]))
    i = merged(ink); f = np.cross(i[0][i[2][:, 1]] - i[0][i[2][:, 0]], i[0][i[2][:, 2]] - i[0][i[2][:, 0]]); fix = np.where(((f * i[1][i[2][:, 0]]).sum(1) < 0)[:, None], i[2][:, ::-1], i[2]); put(m, (i[0], i[1], fix), "paper", "A98468", hangs)
    finish(m, c, "8A5A4A", "8E2F48"); put(m, chin(hoop(loop(.310, 1.062, .300, 20, 0, -.012), .056, 5)), "leather", "8E2F48", "chest", "fixed", high(1.0, 1.12, .84, 1.1)); p = FRONT + [0, .012, .042]; put(m, facing(flat([(-.065, -.045), (.065, -.045), (.065, .045), (-.065, .045)], 1, .016), p, (0, .1, 1)), "brass", BRASS, "chest")
