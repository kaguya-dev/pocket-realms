"""The whole rag doll of face 1 in the game's rest pose, light, with weights for the bones the game has."""
import sys, os
out = sys.argv[1]
from kit import *
from shapes import _len
import faces
from PIL import Image, ImageDraw, ImageFilter
D = {}; total = 0
def put(name, m, bone, mat):
    global total
    v, n, i = m; w = bone(v) if callable(bone) else {bone: np.ones(len(v))}
    D[name + "_v"], D[name + "_n"], D[name + "_i"] = v, n, i
    for b, x in w.items(): D[f"{name}_w_{b}"] = x
    D[name + "_mat"] = mat; total += len(i); print(f"{name} {len(i)}", end="  ")
_, head, hair, _k = next(faces.heads())
put("head", mesh(head, (-.7, 1.0, -.65), (.7, 2.35, .65), .055, .75), "head", "skin")
put("hair", mesh(hair[0][0], (-.8, .95, -.95), (.8, 2.6, .8), .030, .26), "head", "hair")
# Tunic: a stuffed pear, nipped in by the belt, with soft folds under it
prof = [(0, .37), (.33, .37), (.405, .41), (.40, .50), (.345, .66), (.325, .73), (.35, .84), (.335, .96), (.26, 1.08), (.14, 1.16), (0, 1.17)]
ang = lambda p: np.arctan2(p[:, 0], p[:, 2])
def folds(p):
    a, y = ang(p), p[:, 1]
    skirt = .020 * np.sin(a * 8 + .6) * step(.68, .42, y)
    pinch = .010 * np.sin(a * 17) * np.exp(-((y - .80) / .055) ** 2) + .009 * np.sin(a * 15 + 1) * np.exp(-((y - .645) / .05) ** 2)
    return skirt + pinch
tunic = bumpy(squash_ := (lambda p: turned(prof, round=.02)(p * [1, 1, 1.08]) * .95), folds)
put("tunic", mesh(tunic, (-.5, .3, -.45), (.5, 1.22, .45), .040, .62), trunk, "tunic")
belt = both(grow(lambda p: turned(prof, round=.02)(p * [1, 1, 1.08]) * .95, .030), lambda p: p[:, 1] - .775, lambda p: .680 - p[:, 1], k=.03)
put("belt", mesh(belt, (-.45, .64, -.42), (.45, .82, .42), .034, .5), trunk, "leather")
q = np.array([[0, .727, .6]])
for _ in range(20): q = q - belt(q)[:, None] * slope(belt, q)
button = carve(can(q[0], .085, .026, .018, (0, 0, 1)), can(q[0] + (0, 0, .034), .060, .014, .008, (0, 0, 1)), *[can(q[0] + (x, y, 0), .0135, .1, 0, (0, 0, 1)) for x in (-.022, .022) for y in (-.022, .022)], k=.006)
put("button", mesh(button, q[0] - .1, q[0] + .1, .011, .22), "spine", "button")
scarf = bumpy(join(move(ring((0, 0, 0), .205, .080), (0, 1.155, .015), (8, 0, 0)), ball((.13, 1.10, .20), (.075, .07, .06)), k=.03), lambda p: .009 * np.sin(ang(p) * 20 + p[:, 1] * 40))
put("scarf", mesh(scarf, (-.36, 1.0, -.33), (.36, 1.30, .36), .030, .6), "chest", "knit")
tail = lock([(.14, 1.08, .235), (.17, .97, .345), (.185, .86, .375)], [.045, .075, .080], flat=((0, .25, 1), .42), steps=8)
put("tail", mesh(tail, (.05, .74, .15), (.32, 1.16, .46), .028, .6), "chest", "knit")
for s, t in ((1, "l"), (-1, "r")):
    box_ = lambda x0, x1: ((min(x0 * s, x1 * s), 0), (max(x0 * s, x1 * s), 0))
    B = lambda x0, x1, y0, y1, z0, z1: ((min(x0 * s, x1 * s), y0, z0), (max(x0 * s, x1 * s), y1, z1))
    # Sleeve: puffy, gathered at the wrist, creased at the elbow
    sl = join(pill((.20 * s, 1.075, 0), (.44 * s, 1.10, -.01), .125, .118), pill((.46 * s, 1.10, -.01), (.61 * s, 1.105, 0), .120, .128), k=.03)
    crease = lambda p, s=s: -.016 * np.exp(-((p[:, 0] * s - .455) / .028) ** 2) + .009 * np.sin(np.arctan2(p[:, 1] - 1.105, p[:, 2]) * 9) * step(.54, .68, p[:, 0] * s)
    put("sleeve" + t, mesh(bumpy(sl, crease), *B(.06, .76, .93, 1.27, -.17, .17), .036, .6), arm(s), "sleeve")
    put("cuff" + t, mesh(ring((.690 * s, 1.105, 0), .078, .040, (1, 0, 0)), *B(.63, .75, .97, 1.24, -.13, .13), .030, .6), arm(s), "knit")
    hand = join(ball((.805 * s, 1.095, 0), (.125, .105, .118)), pill((.765 * s, 1.115, .075), (.835 * s, 1.115, .155), .052, .046), k=.04)
    put("hand" + t, mesh(hand, *B(.66, .95, .96, 1.22, -.14, .22), .034, .6), f"hand.{t}", "felt")
    lg = pill((.165 * s, .47, 0), (.170 * s, .23, -.005), .135, .128)
    put("leg" + t, mesh(lg, *B(.0, .32, .08, .62, -.16, .16), .040, .55), leg(s), "trousers")
    boot = join(pill((.172 * s, .235, -.02), (.175 * s, .12, -.01), .137, .140), ball((.182 * s, .100, .115), (.150, .112, .185)), k=.09)
    boot = both(bumpy(boot, lambda p: -.010 * np.exp(-((p[:, 1] - .185 + p[:, 2] * .35) / .020) ** 2) * step(.0, .1, p[:, 2])), lambda p: .012 - p[:, 1], k=.05)
    w = lambda v, t=t: {f"lowerleg.{t}": step(.14, .26, v[:, 1]), f"foot.{t}": 1 - step(.14, .26, v[:, 1])}
    put("boot" + t, mesh(boot, *B(.0, .36, -.01, .40, -.2, .34), .036, .6), w, "leather")
    put("bcuff" + t, mesh(ring((.171 * s, .305, -.02), .118, .044), *B(.0, .36, .24, .37, -.2, .17), .032, .6), f"lowerleg.{t}", "sleeve")
k = join(can((0, .93, -.40), .036, .11, .01, (0, 0, 1)), ring((-.125, .93, -.53), .088, .036, (0, 0, 1)), ring((.125, .93, -.53), .088, .036, (0, 0, 1)), ball((0, .93, -.53), .058), k=.03)
put("key", mesh(k, (-.28, .78, -.6), (.28, 1.08, -.27), .024, .45), "chest", "brass")
np.savez(f"{out}/plush.npz", **D); print("\nTOTAL", total)
# --- The tunic's cloth, unrolled: across = angle, up = height .3 to 1.2. Colour, and how high the threads lie. ----
W, H = 2048, 768
at = lambda a, y: ((a / 360 % 1) * W, (1.2 - y) / .9 * H)
col, hi = Image.new("RGB", (W, H), "#3C74B4"), Image.new("L", (W, H), 128); c, h = ImageDraw.Draw(col), ImageDraw.Draw(hi)
for a in (90, 270, 180):                                    # sewn seams with puckers
    x = at(a, 1)[0]; h.line((x, 0, x, H), fill=20, width=9); c.line((x, 0, x, H), fill="#2C5A91", width=4)
    for y in range(0, H, 22): h.line((x - 26, y, x + 26, y + 6), fill=88, width=6)
hi = hi.filter(ImageFilter.GaussianBlur(3)); h = ImageDraw.Draw(hi)
def thread(p, q, w=9): c.line((*p, *q), fill="#F4E6C8", width=w); h.line((*p, *q), fill=235, width=w); [d.ellipse((x - w / 2, y - w / 2, x + w / 2, y + w / 2), fill=f) for d, f in ((c, "#F4E6C8"), (h, 235)) for x, y in (p, q)]
for k in range(44): a = (k + .5) * 360 / 44; thread(at(a - .4, .425), at(a + .4, .485))
def patch(a, y, r):
    o = outline("heart", 1.0); X, Y = at(a, y); sx = r / (2 * np.pi * .345) * W; sy = r / .9 * H
    for g, f, dr in ((1.0, "#D9483F", c), (1.0, 175, h)): dr.polygon([(X + p[0] * sx * g, Y - p[1] * sy * g) for p in o], fill=f)
    for j in range(0, len(o), 2): p, q = o[j] * .80, o[(j + 1) % len(o)] * .80; thread((X + p[0] * sx, Y - p[1] * sy), (X + q[0] * sx, Y - q[1] * sy), 5)
patch(334, .945, .085)
col.save(f"{out}/tunic.png"); hi.filter(ImageFilter.GaussianBlur(1.5)).save(f"{out}/tunic_h.png"); faces.a.im.resize((1024, 1024), Image.LANCZOS).save(f"{out}/face.png")
