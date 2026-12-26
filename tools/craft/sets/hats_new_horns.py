from hats_new_kit import *
from shapes import _len
flat_ = lambda p: np.hypot(p[:, 0], p[:, 2])

def pair(m, piece, *look, **more):
    bare(m, piece, *look, **more); bare(m, flipped(piece), *look, **more)
def turns(color, other, wide, along):
    """Two colours in turn, by a number per point."""
    return lambda v: np.where((np.floor(along(v) / wide) % 2 == 0)[:, None], rgb(color), rgb(other))

@piece("horns_ram", 700)
def ram(m):
    """Stuffed and wound with thread."""
    q = np.linspace(0, 1, 16); a, r = np.radians(-128 - 440 * q), .240 * (1 - .70 * q); p = np.c_[.455 + .245 * np.minimum(q * 5, 1) + .06 * q, 1.52 - .02 * q - r * np.sin(a), -.15 + r * np.cos(a)]
    v, n, i = tube(p, [.112, .112, .100, .070, .024], 8, 17, crease=100); step_ = np.argmin(((v[:, None] - curve(p, 17)[None]) ** 2).sum(-1), 1)
    pair(m, (v, n, i), "felt", "EBD3A4", lambda _: rgb("EBD3A4") * np.where(step_ % 2, 1.03, .74)[:, None] * (1.04 - .012 * step_)[:, None])

@piece("horns_antlers", 700)
def antlers(m):
    """Two good twigs. One still has leaves."""
    C = "9A6238"; tone = lambda v: rgb(C) * np.interp(v[:, 1], [2.1, 2.75], [.82, 1.35])[:, None]
    pair(m, tube([(.21, 2.08, -.02), (.36, 2.36, -.06), (.58, 2.50, -.06), (.67, 2.78, -.02)], [.068, .062, .054, .034], 7, 8), "wood", C, tone)
    pair(m, tube([(.355, 2.35, -.06), (.34, 2.49, -.02), (.31, 2.64, .03)], [.050, .042, .028], 6, 4), "wood", C, tone); pair(m, tube([(.56, 2.49, -.06), (.68, 2.52, -.02), (.80, 2.57, .02)], [.046, .040, .026], 6, 4), "wood", C, tone)
    for by, turn, s in (((.40, 2.42, -.03), (0, 60, 24), 1), ((.45, 2.45, -.03), (0, -30, 40), .85)): bare(m, placed(leaf(.20, .068, .3, .4, 4), by, turn, s), "felt", "6FB544")
    for d in ((0, 0, 0), (.055, -.02, .015)): bare(m, egg(np.array([.415, 2.385, .02]) + d, .036, 7, 4), "felt", RED)

@piece("horns_bunny", 700)
def bunny(m):
    """One ear listens, the other one has given up."""
    for s, path in ((1, [(.17, 2.08, -.02), (.20, 2.34, -.03), (.235, 2.60, -.05), (.26, 2.82, -.05)]), (-1, [(-.17, 2.08, -.02), (-.21, 2.36, -.03), (-.27, 2.60, .0), (-.41, 2.66, .06), (-.52, 2.54, .11)])):
        p = curve(path, 9); r = [.080, .110, .135, .145, .145, .135, .115, .080, .028]; bare(m, tube(p, r, 10, None, .50, (0, 0, 1), 100), "plush", "F6EAD6", shade("F6EAD6", .90, 1.03))
        t = np.gradient(p, axis=0); t /= _len(t)[:, None]; side = np.cross((0, 0, 1), t); front = np.cross(t, side); front /= _len(front)[:, None]; q = p + front * (np.array(r) * .34)[:, None] * 1.0
        bare(m, tube(q[2:8], [.050, .088, .092, .080, .040], 8, None, .42, (0, 0, 1), 100), "felt", "FF9DB2")
    c = np.array([.235, 2.40, .058]); bare(m, facing(slab([(-.05, -.045), (.045, -.05), (.05, .045), (-.045, .05)], .010, .004), c + [.02, .0, .022], (.1, .05, 1), 8), "felt", "5AA9C8")

@piece("horns_cat", 700)
def cat(m):
    """A bell on one ear, so that nobody is surprised."""
    C = "5A4A6E"
    for s in (-1, 1):
        at = dict(by=(s * .285, 2.12, -.01), turn=(-4, s * 14, -s * 18))
        def ear(w, h, d, dent):
            t = np.linspace(0, 1, 6); v = []; k = 12
            for q in t:
                for j in range(k): a = 2 * np.pi * j / k; x, z = np.sin(a), np.cos(a); ww = w * (1 - q) ** .82 + .016; v.append((x * ww, h * q - .06, z * (d * (1 - q) ** .7 + .014) - dent * np.clip(z, 0, 1) * (1 - x * x) * np.sin(np.pi * min(q + .25, 1))))
            i = [t_ for r in range(5) for j in range(k) for a, b in [(r * k + j, r * k + (j + 1) % k)] for t_ in ((a, b, a + k), (b, b + k, a + k))] + [(5 * k, 5 * k + j, 5 * k + j + 1) for j in range(1, k - 1)]
            return soften(np.array(v), np.array(i), 100)
        bare(m, placed(ear(.200, .46, .085, .055), **at), "plush", C, shade(C, .92, 1.12)); t = placed(ear(.128, .33, .030, 0), (0, .035, .022)); bare(m, placed(t, **at), "felt", "FF9DB2")
    a = np.linspace(0, 2 * np.pi, 9); bare(m, tube(np.c_[.405 + np.cos(a) * .035, 2.325 + np.sin(a) * .035, .04 + 0 * a], [.010], 4), "brass", GOLD); bare(m, egg((.415, 2.245, .045), .050, 8, 5), "brass", GOLD)

@piece("horns_antenna", 700)
def antenna(m):
    """Springs from an old pen."""
    for s in (-1, 1):
        t = np.linspace(0, 1, 23); a = t * 2 * np.pi * 3.7; bare(m, tube(np.c_[s * (.14 + .20 * t) + .042 * np.cos(a), 2.10 + .46 * t, .03 + .042 * np.sin(a)], [.018], 4, crease=100), "tin", "D5DEE8")
        bare(m, egg((s * .355, 2.655, .03), .108, 10, 6), "felt", RED, shade(RED, .85, 1.08)); bare(m, facing(slab(star(.050, .55), .010, .004), (s * .355 - .02, 2.675, .135), (-.15, .2, 1)), "felt", "FFD65A")

@piece("horns_party", 700)
def party(m):
    """Rolled out of wrapping paper. The elastic is long gone."""
    at = dict(by=(0, 2.178, 0), turn=(-5, 0, -8)); C = "3F97E8"
    bare(m, placed(lathe([(.0, .0), (.27, .0), (.285, .03), (.155, .31), (.022, .60)], 20, 60), **at), "paper", C, shade(C, .92, 1.08))
    for k in range(3):
        t = np.linspace(.05, .93, 9); w = 2 * np.pi * (k / 3 + t * .8); r = .285 * (1 - t) + .022 * t + .004; bare(m, placed(tube(np.c_[np.sin(w) * r, .03 + t * .57, np.cos(w) * r], [.036, .016], 4, crease=100), **at), "paper", ["FFD04F", "FF7EB0", "FFF6E2"][k])
    frill = lathe([(.262, .035), (.335, -.005), (.325, -.020), (.255, .0)], 24, 100); bare(m, placed(frill, **at), "paper", "FFF6E2", lambda v: rgb("FFF6E2") * np.where(np.round(np.arctan2(v[:, 0], v[:, 2]) / 2 / np.pi * 24) % 2, 1, .80)[:, None])
    bare(m, placed(fluff((0, .64, 0), .095, .066), **at), "plush", "FFD04F")

@piece("horns_halo", 700)
def halo(m):
    """Two rings of light, floating over the little lamp that throws them."""
    def hoop(R, r, sides, cut): a = 2 * np.pi * np.arange(cut + 1) / cut; return lathe([(R + r * np.cos(q), r * np.sin(q)) for q in np.linspace(-np.pi, np.pi, sides + 1)], cut, 180)
    bare(m, placed(hoop(.42, .040, 6, 26), (0, 2.50, -.02), (10, 0, -6)), "glow", "4FE0FF"); bare(m, placed(hoop(.25, .027, 5, 20), (0, 2.66, -.02), (-8, 0, 9)), "glow", "FF7EE0")
    bare(m, placed(lathe([(0, 0), (.125, 0), (.12, .045), (.060, .075), (0, .08)], 12, 40), (0, 2.16, 0)), "tin", "D7DFEE"); bare(m, egg((0, 2.265, 0), .048, 8, 4), "glow", "4FE0FF")

@piece("horns_crab", 700)
def crab(m):
    """Sits on whatever is under it and holds on."""
    c, C = np.array([0, 2.28, .02]), "F0603F"; bare(m, egg(c, (.235, .135, .180), 12, 6), "plush", C, shade(C, .80, 1.10))
    for s in (-1, 1):
        bare(m, tube([c + [s * .085, .09, .09], c + [s * .095, .21, .11]], [.022], 5), "plush", C); bare(m, egg(c + [s * .095, .245, .115], .060, 8, 4), "ceramic", "FFFFFF"); bare(m, facing(disc(.028, 7), c + [s * .090, .25, .177], (0, .1, 1)), "ceramic", INK)
        bare(m, tube([c + [s * .18, .02, .08], c + [s * .33, .05, .14], c + [s * .36, .16, .15]], [.040, .036], 5, 4), "plush", C); k = c + [s * .365, .20, .15]
        bare(m, placed(egg((0, .085, 0), (.062, .115, .060), 7, 4), k, (0, 0, s * 30)), "felt", "FF7A4F"); bare(m, placed(egg((0, .085, 0), (.052, .105, .055), 7, 4), k, (0, 0, -s * 34)), "felt", "FF7A4F")
        for j in range(3): z = .06 - j * .09; bare(m, tube([c + [s * .18, -.03, z], c + [s * .31, .0, z * 1.4], c + [s * .345, -.10, z * 1.5]], [.028, .014], 4), "felt", "D94E33")
    bare(m, tube([c + [x, -.045 + 5 * x * x, .182 - 3 * x * x] for x in np.linspace(-.06, .06, 5)], [.011], 4), "felt", INK)

@piece("horns_sprout", 700)
def sprout(m):
    """Somebody planted a button."""
    b, h = button(.115, .040, 14); at = dict(by=(0, 2.175, 0), turn=(-90, 0, 0)); bare(m, placed(b, **at), "plastic", "F08A3C"); bare(m, placed(h, **at), "plastic", INK)
    G = "6FB544"; bare(m, tube([(0, 2.17, 0), (.02, 2.30, .01), (-.01, 2.42, 0), (0, 2.52, 0)], [.040, .032, .030], 6, 7), "felt", G, shade(G, .75, 1.0)); vein = lambda c: lambda v: rgb(c) * np.interp(np.abs(v[:, 2] - v[:, 2].mean()), [0, .05], [.82, 1.06])[:, None]
    bare(m, placed(leaf(.46, .165, .38, .50, 6, .02), (0, 2.51, 0), (0, 8, 30)), "felt", G, vein(G)); bare(m, placed(leaf(.36, .130, .38, .45, 6, .02), (0, 2.50, 0), (0, 188, -40)), "felt", "8CCB55", vein("8CCB55"))

@piece("horns_candles", 700)
def candles(m):
    """Birthday candles, still in their icing."""
    for s, tall, C in ((1, .36, "F06A8A"), (-1, .27, "4FA8E8")):
        at = dict(by=(s * .215, 2.135, -.01), turn=(0, 0, -s * 9)); v, n, i = lathe([(.066, .0)] + [(.066, tall * k / 7) for k in range(1, 8)] + [(.052, tall + .012), (0, tall + .012)], 12, 60)
        a = np.arctan2(v[:, 0], v[:, 2]) / (2 * np.pi); mix = np.clip(.5 + 1.3 * np.sin(2 * np.pi * (2 * a + v[:, 1] * 6.5)), 0, 1)[:, None]; bare(m, placed((v, n, i), **at), "clay", C, lambda _: rgb(C) * mix + rgb("FFF6E4") * (1 - mix))
        w = lathe([(.05, -.03), (.135, -.02), (.140, .02), (.100, .055), (.05, .062)], 10, 100); a = np.arctan2(w[0][:, 0], w[0][:, 2]); w[0][:, [0, 2]] *= (1 + .10 * np.sin(a * 5))[:, None]; bare(m, placed(w, **at), "clay", "FFF6E4")
        bare(m, placed(tube([(0, tall, 0), (.004, tall + .05, 0)], [.010], 4), **at), "clay", INK); f = lathe([(0, 0), (.036, .025), (.046, .065), (.024, .125), (0, .180)], 7, 100); bare(m, placed(placed(f, (0, tall + .035, 0)), **at), "glow", "FFB33D")

@piece("horns_cactus", 700)
def cactus(m):
    """Knitted, so it only looks prickly."""
    C = "58A84F"
    for s, size in ((1, 1.0), (-1, .80)):
        at = dict(by=(s * .225, 2.10, -.02), turn=(0, 0, -s * 14), scale=size); side = lambda q: q if s > 0 else flipped(q)
        rib = lambda v: rgb(C) * np.where(np.round(np.arctan2(v[:, 0], v[:, 2]) / 2 / np.pi * 14) % 2, .78, 1.10)[:, None]
        bare(m, placed(lathe([(.094, -.06), (.100, .12), (.094, .29), (.066, .375), (0, .405)], 14, 180), **at), "knit", C, rib); bare(m, placed(side(tube([(.05, .15, 0), (.150, .175, 0), (.172, .235, 0), (.172, .325, 0)], [.050, .054, .052, .036], 6, 5, crease=100)), **at), "knit", C)
        pins = [(np.array([np.sin(np.radians(d)) * .101, y, np.cos(np.radians(d)) * .101]), np.array([np.sin(np.radians(d)), 0, np.cos(np.radians(d))])) for d, y in ((0, .08), (0, .24), (51, .16), (-51, .16), (-51, .30), (180, .2), (129, .1), (-129, .28))]
        bare(m, placed(merged([sew([p, p + [0, .001, 0]], [n, n], .05, .009) for p, n in pins]), **at), "felt", CREAM)
    top = np.array([.225 + np.sin(np.radians(14)) * .40, 2.10 + .40 * np.cos(np.radians(14)), -.02])
    bare(m, placed(merged([placed(egg((.066, 0, 0), (.060, .020, .042), 6, 3), turn=(0, 60 * k, 26)) for k in range(6)]), top, (0, 0, -14)), "felt", "FF7FB0"); bare(m, egg(top + [.006, .026, 0], .036, 7, 4), "felt", "FFD24D")

@piece("horns_earmuffs", 700)
def earmuffs(m):
    for s in (-1, 1):
        c = np.array([s * .665, 1.53, 0]); v, n, i = fluff((0, 0, 0), .19, .080, .10, 3 + s); bare(m, placed((v, n, i), c, scale=(.70, 1, 1)), "plush", "FF8FB4", shade("FF8FB4", .84, 1.06))
        b, h = button(.088, .045, 12); bare(m, facing(b, c + [s * .108, 0, 0], (s, 0, 0)), "plastic", "FFF6E8"); bare(m, facing(h, c + [s * .108, 0, 0], (s, 0, 0)), "plastic", "4F8FC8")

@piece("horns_earmuffs_band", 700)
def earmuffs_band(m):
    """Stays away under a hat."""
    a = np.radians(np.linspace(-84, 84, 23)); R = np.interp(np.abs(np.degrees(a)), [0, 15, 30, 45, 60, 75, 84], [.850, .850, .830, .790, .735, .695, .690]); p = np.c_[np.sin(a) * R, 1.55 + np.cos(a) * R, 0 * a]; bare(m, tube(p, [.052], 8, None, .55, (0, 0, 1), 100), "knit", "FFF6E8", lambda v: turns("FFF6E8", "7FBCE6", .1571, lambda q: np.arctan2(q[:, 0], q[:, 1] - 1.55) + 4 + .0785)(v))

@piece("horns_pencil", 700)
def pencil(m):
    """Behind the ear, for keeping score. Somebody chews on it."""
    at = dict(by=(-.622, 1.645, -.02), turn=(77, 0, 9)); r = .060; ad = lambda q, *look, **o: bare(m, placed(q, **at), *look, **o)
    ad(lathe([(0, -.32), (r * .9, -.32), (r, .24), (r, .245)], 6, 20), "wood", "FFC22F", shade("FFC22F", .98, 1.02)); ad(lathe([(r, .245), (.022, .375), (0, .376)], 6, 20), "wood", "F0D0A0"); ad(lathe([(.024, .370), (0, .435)], 6, 60), "clay", INK)
    ad(lathe([(.054, -.385), (.066, -.38), (.060, -.35), (.066, -.32), (.054, -.305)], 12, 50), "tin", "B9C4DC"); ad(lathe([(0, -.470), (.044, -.465), (.056, -.435), (.056, -.38), (0, -.38)], 12, 60), "felt", "F28FB0")

@piece("horns_lamp", 700)
def lamp(m):
    """For reading under the blanket. The shade is an egg cup."""
    foot, G = np.array([.13, 2.165, -.06]), "2F9A72"; q = lambda x, y, z: foot + np.array([x, y, z]) * 1.25
    bare(m, placed(lathe([(0, -.02), (.112, -.02), (.118, .018), (.098, .046), (.040, .058), (.034, .090), (0, .090)], 14, 45), foot, (-6, 0, -12), 1.1), "tin", G, shade(G, .84, 1.08))
    neck = [q(.025, .07, 0), q(.10, .20, -.055), q(.10, .38, -.045), q(.02, .485, .09), q(-.045, .465, .215)]; bare(m, tube(neck, [.028], 6, 12, crease=100), "brass", GOLD)
    h = dict(by=q(-.052, .462, .235), turn=(-38, -8, 0), scale=1.35); bare(m, placed(lathe([(.150, -.110), (.166, -.112), (.170, -.092), (.140, -.010), (.085, .052), (.046, .068), (.044, .098), (0, .104)], 16, 48), **h), "tin", G, shade(G, .84, 1.10))
    bare(m, placed(lathe([(.152, -.104), (0, -.088)][::-1], 16, 60), **h), "glow", "FFE9A8"); bare(m, placed(egg((0, -.098, 0), (.064, .058, .064), 8, 4), **h), "glow", "FFF0B8")
    t = q(.075, .385, .245); bare(m, tube([t + [0, .06, 0], t - [0, .09, 0]], [.008], 4), "brass", GOLD); bare(m, egg(t - [0, .11, 0], .032, 6, 4), "felt", RED)
DYES = {"horns_sprout": {"6FB544": "extra", "8CCB55": "extra"}, "horns_crab": {"F0603F": "extra", "FF7A4F": "extra", "D94E33": "extra"}, "horns_antenna": {"D9483F": "extra"}, "horns_candles": {"F06A8A": "extra", "4FA8E8": "extra"}, "horns_lamp": {"2F9A72": "extra"}, "horns_party": {"3F97E8": "extra"}, "horns_halo": {"4FE0FF": "extra", "FF7EE0": "extra"}}
