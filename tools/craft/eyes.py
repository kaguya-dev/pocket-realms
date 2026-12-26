"""The six kinds of eyes, drawn after the face the user likes (build/look07/user_this_is_good.webp): small, simple, far apart.
The game paints the same shapes in look_face.gdshaderinc; this is what they must look like."""
import numpy as np
from faces import Face
INK, WHITE = "2B1830", "FFF8EC"
AT = (.190, 1.545)                  # the middle of an eye
KINDS = ["dots", "round", "sleepy", "sharp", "sparkle", "button"]
def ell(x, y, rx, ry, n=70): t = np.linspace(0, 2 * np.pi, n); return np.c_[x + rx * np.cos(t), y + ry * np.sin(t)]
def wedge(f, a, b, w, color):       # a stroke that ends in a point
    a, b = np.array(a), np.array(b); d = b - a; n = np.array([-d[1], d[0]]) / np.linalg.norm(d) * w; f.poly([a + n, b, a - n], color)
def eye(f, kind, s, iris="3D8FC4"):
    x, Y = AT[0] * s, AT[1]
    if kind == "dots": f.egg(x, Y, .054, .076, INK); f.egg(x + .017, Y + .031, .017, .021, "FFFFFF"); f.egg(x - .019, Y - .036, .008, .010, "C9A7B0"); return
    if kind == "button":
        f.egg(x, Y, .064, .064, INK); f.egg(x, Y + .002, .055, .055, "7A4A33"); f.egg(x, Y, .039, .039, "5E3626"); d = .0175
        for q in (1, -1): f.line([(x - d, Y - d * q), (x, Y), (x + d, Y + d * q)], .0065, "F6E2B8", .9)
        f.egg(x + .025, Y + .042, .012, .006, "E8C9A8", tilt=-.5); return
    #                      half size     lid   slant  pupil
    (rx, ry), lid, slant, (px, py) = {"round": ((.059, .069), .80, 0, (.043, .054)), "sleepy": ((.062, .064), .16, -.04, (.040, .050)), "sharp": ((.066, .057), .52, .34, (.037, .049)), "sparkle": ((.061, .079), .86, .05, (.048, .066))}[kind]
    top = lambda q: Y + ry * (lid + slant * ((q - x) * s / rx)) + ry * .16 * (1 - ((q - x) / rx) ** 2)
    def part(cx, cy, a, b, color): P = ell(cx, cy, a, b); P[:, 1] = np.minimum(P[:, 1], top(P[:, 0])); f.poly(P, color)
    part(x, Y, rx, ry, WHITE); cx, cy = x - s * .005, Y - (.010 if kind == "sleepy" else .003); part(cx, cy, px, py, INK)
    if kind == "sparkle": part(cx, cy - .012, px * .80, py * .72, iris); part(cx, cy, px * .44, py * .46, INK); f.egg(cx - .017, cy - .032, .008, .009, "FFFFFF")
    f.egg(cx + .014, min(cy + .024, top(cx + .014) - .019), .0148, .0168, "FFFFFF")
    u = np.linspace(-1, 1, 9); f.line([(x + q * rx, top(x + q * rx)) for q in u], .0085, INK, .45)
    if kind in ("sharp", "sparkle"): e = x + s * rx; wedge(f, (e - s * .006, top(e)), (e + s * .024, top(e) + .018), .0065, INK)
def face(kind, skin="EDB48F", hair="8A4326", mood="smile", tilt=0.0):
    f = Face(skin)
    for s in (1, -1):
        f.egg(.285 * s, 1.415, .070, .045, "E98B72", 40, .50); eye(f, kind, s); y = 1.700 - .022 * (kind == "sleepy")
        f.line([(.135 * s, y - tilt * .028), (.195 * s, y + .020), (.25 * s, y + .004)], .0110, hair)
    f.egg(0, 1.468, .024, .017, "D27F62", 2, .8)
    if mood == "smile": f.line([(-.060, 1.390), (-.024, 1.371), (.024, 1.371), (.060, 1.390)], .0070, "7A3A34", .7)
    else:
        t = np.linspace(np.pi, 2 * np.pi, 30); f.poly(np.c_[np.cos(t) * .054, 1.392 + np.sin(t) * .046], "6B2230"); f.egg(0, 1.361, .026, .011, "EE7F86"); f.poly([(-.040, 1.392), (.040, 1.392), (.036, 1.383), (-.036, 1.383)], WHITE)
    return f.im.resize((1024, 1024))
