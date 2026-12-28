"""The Pioneer set, for everybody who played before 1.0: a trail hat with goggles, and a cape with a compass star."""
import hats_new_kit as H
import clothes_new_capes as K
from hats_new_kit import *
from hats_new import on_brim, tail_, flat_, around_
DYES = {"hat_pioneer": {0: "hat", 1: "hat"}, "cape_pioneer": {0: "cape", 1: "fixed"}}
TEAL, COPPER, HONEY, HIDE, GLASS = "1F7F86", "E0894A", "FFC94D", "7A4530", "A6ECF7"
cog = lambda r, n=8, inner=.76: outline("gear", r, n, inner)

@piece("hat_pioneer", 1600)
def hat_pioneer(m):
    """One brim is pinned up with a cog; the goggles are pushed onto the forehead, and a feather says which way the wind blows."""
    lift = lambda a, t: t ** 1.3 * (.34 * np.clip(np.sin(a), 0, 1) ** 2.4 + .06 * np.clip(-np.sin(a), 0, 1) ** 2 + .10 * np.clip(np.cos(a), 0, 1) ** 2 - .03) + t * tail_(a, .07)
    edge = lambda a: -.16 * np.clip(np.sin(a), 0, 1) ** 2.4
    H.put(m, brim(.50, .89, lift, .032, 32, edge=edge), "felt", TEAL, H.shade(TEAL, .80, 1.06))
    def pinch(v):
        t = np.clip((v[:, 1] - .22) / .34, 0, 1); v[:, 1] -= .13 * t * np.exp(-(v[:, 0] / .15) ** 2) * (1 - .3 * np.clip(-v[:, 2] * 2, 0, 1)); v[:, 0] *= 1 - .10 * t * np.clip(v[:, 2] * 2, 0, 1); return v
    prof = [(.562, 0), (.552, .12), (.535, .27), (.505, .41), (.445, .52), (.33, .58), (.17, .59), (0, .59)]
    H.put(m, bent(lathe(prof, 24, 180), pinch, 65), "felt", TEAL, H.shade(TEAL, .84, 1.16))
    H.put(m, on_brim(lathe([(.566, .015), (.606, .04), (.588, .150), (.545, .165)], 30, 60), lift, .39), "leather", HIDE)
    for deg in (-17, 17):      # goggles
        at, way = pt(deg, .605, .215), pt(deg, 1, .20)
        H.put(m, facing(placed(lathe([(.150, -.03), (.158, .035), (.140, .068), (.108, .060), (.104, .02)], 16, 45), turn=(90, 0, 0)), at, way), "brass", COPPER)
        H.put(m, facing(placed(lathe([(.112, .020), (.080, .052), (0, .066)], 14, 80), turn=(90, 0, 0)), at, way), "plastic", GLASS, lambda v: np.outer(np.interp(v[:, 0] + v[:, 1], [np.min(v[:, 0] + v[:, 1]), np.max(v[:, 0] + v[:, 1])], [.72, 1.12]), rgb(GLASS)))
    at, way = pt(68, .640, .215), pt(68, 1, .12)      # the cog that holds the brim, with a star in it
    H.put(m, facing(slab(cog(.150), .026, .012), at, way, 10), "brass", HONEY)
    H.put(m, facing(slab(star(.088, .5), .014, .008, .006), at + way / np.linalg.norm(way) * .034, way), "felt", "FFF3D6")
    H.put(m, placed(leaf(.62, .105, .22, .30, 6, .016), pt(84, .555, .17), (0, 68, 66)), "felt", "FF7A4D")
    ledge(m, "felt", TEAL, (0, 2.30), (.22, 2.33), (-.22, 2.33))

@piece("cape_pioneer", 1500)
def cape_pioneer(m):
    """Teal outside, honey inside; a compass star, and the trail that was walked, stitch by stitch, to a small flag."""
    c = K.Cape(lambda u: .17 + .07 * np.abs(np.asarray(u)) ** 1.6, wave=.016); K.main(m, c, "felt", TEAL, HONEY, 18, 6)
    U = np.linspace(-1, 1, 17); K.put(m, K.grid([c.q(U, t, o) for t, o in ((1.004, .006), (1.0, .032), (.930, .030), (.925, .012))], closed=False), "felt", HONEY, K.hangs)
    K.put(m, c.patch(cog(1.0, 10, .82), 0, .60, .205, .012, 0, (.80,)), "felt", COPPER, K.hangs)
    K.put(m, c.patch(outline("star", 1.0, 4, .34), 0, .60, .128, .012, 45, (), .028), "felt", "BFEFEA", K.hangs)
    K.put(m, c.patch(outline("star", 1.0, 4, .30), 0, .60, .190, .018, 0, (.35,), .030), "felt", "FFF3D6", K.hangs)
    trail = [(-.80, .84), (-.62, .76), (-.68, .60), (-.60, .44), (-.42, .34)]; q = curve([(*p, 0) for p in trail], 17)[:, :2]
    K.put(m, c.stitch([(*q[k], *q[k + 1]) for k in range(0, 16, 2)], .012, .030), "felt", "FFF3D6", K.hangs)
    K.put(m, c.line([(.60, .72), (.60, .40)], [.012], 4, n=4), "felt", "FFF3D6", K.hangs); K.put(m, c.patch([(0, .065), (-.13, .0), (0, -.065)], .60, .46, 1.0, .012, 0, ()), "felt", "FF7A4D", K.hangs)
    K.finish(m, c, TEAL, HONEY); K.roll(m, "leather", HIDE, "fixed", .058)
    K.put(m, facing(K.flat(cog(1, 8, .78), .080, .022), K.FRONT + [0, .012, .044], (0, .1, 1)), "brass", HONEY, "chest"); K.put(m, facing(K.flat(outline("star", 1, 5, .5), .044, .016), K.FRONT + [0, .014, .066], (0, .1, 1)), "felt", "FFF3D6", "chest")
