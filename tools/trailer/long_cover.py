"""Five covers for the long film, 1280x720: build/long/capa_1.jpg to capa_5.jpg. A picture, what the bot does with it, and what came out: neon on black.
The toys come from dev/cover_peek.gd (build/long/stage/)."""
import sys, math, random, subprocess; from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent)); sys.argv = ["long08.py"]
import long08 as L
from PIL import Image, ImageDraw, ImageFilter, ImageChops
W, H = 2560, 1440; WHITE, GREY = (255, 255, 255), (120, 124, 134); GREEN, YELLOW, ORANGE, RED = (48, 255, 88), (190, 255, 40), (255, 176, 20), (255, 40, 44)

class Sheet:
    def __init__(self): self.dim = Image.new("RGB", (W, H), (8, 8, 11)); self.lit = Image.new("RGB", (W, H)); self.d = ImageDraw.Draw(self.dim); self.g = ImageDraw.Draw(self.lit); self.after = []
    def line(self, a, b, color=None, width=5, to=None):
        if color is None: self.d.line([a, b], fill=GREY, width=width); return
        n = 40; to = to or color
        for i in range(n): p, q = i / n, (i + 1) / n; self.g.line([(a[0] + (b[0] - a[0]) * p, a[1] + (b[1] - a[1]) * p), (a[0] + (b[0] - a[0]) * q, a[1] + (b[1] - a[1]) * q)], fill=tuple(int(u + (v - u) * p) for u, v in zip(color, to)), width=width)
    def dot(self, p, color=None, r=26):
        self.after.append((p, color, r))
    def words(self, s, x, y, size, color, lit=True, anchor="lm"): (self.g if lit else self.d).text((x, y), s, font=L.font(L.TITLE, size), fill=color, anchor=anchor)
    def frame(self, im, x, y, w, h, tilt=0):
        im = im.convert("RGB").resize((w, h), Image.LANCZOS); c = Image.new("RGB", (w + 28, h + 28), WHITE); c.paste(im, (14, 14)); self.pic = getattr(self, "pic", []) + [(c, x, y)]
    def save(self, n):
        for p, c, r in self.after: (self.g if c else self.d).ellipse((p[0] - r, p[1] - r, p[0] + r, p[1] + r), fill=c or WHITE)
        out = self.dim
        for r, k in ((70, 1.0), (26, .9), (8, .7)): out = ImageChops.screen(out, self.lit.filter(ImageFilter.GaussianBlur(r)).point(lambda v: min(255, int(v * k))))
        m = self.lit.convert("L").point(lambda v: min(255, v * 4)); out.paste(self.lit, (0, 0), m)
        for c, x, y in getattr(self, "pic", []): out.paste(c, (x, y))
        d = ImageDraw.Draw(out)
        for x, y in getattr(self, "cross", []): d.line([(x + 50, y + 60), (x + 228, y + 238)], fill=RED, width=26); d.line([(x + 228, y + 60), (x + 50, y + 238)], fill=RED, width=26)
        out.resize((1280, 720), Image.LANCZOS).save(L.OUT / f"capa_{n}.jpg", quality=94)

def toy(name, box, back, size, scale=1.0, shift=(0, 0)):
    """A toy on a warm backdrop, as a photograph."""
    w, h = size; a, b = back; g = Image.composite(Image.new("RGB", size, b), Image.new("RGB", size, a), Image.radial_gradient("L").resize((int(w * 1.5), int(h * 1.5))).crop((w // 4, h // 4, w // 4 + w, h // 4 + h))).convert("RGBA")
    im = Image.open(L.OUT / f"stage/{name}.png").convert("RGBA").crop(box); k = max(w / im.width, h / im.height) * scale; im = im.resize((int(im.width * k), int(im.height * k)), Image.LANCZOS); lay = Image.new("RGBA", size); lay.paste(im, ((w - im.width) // 2 + shift[0], (h - im.height) // 2 + shift[1])); g.alpha_composite(lay); return g
def shot(clip, when, box):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-ss", str(when), "-i", L.OUT / f"raw/{clip}.mkv", "-frames:v", "1", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], capture_output=True).stdout; return Image.frombytes("RGB", (1920, 1080), raw).crop(box)
def tree(s, x0, y0, xs, many, spread):
    """Every step opens into more: columns of places, and who follows whom."""
    cols = [[(x0, y0)]]
    for x, n, h in zip(xs, many, spread): cols.append([(x, y0 + (i - (n - 1) / 2) * h) for i in range(n)])
    for a, b in zip(cols, cols[1:]):
        for i, q in enumerate(b): s.line(a[i * len(a) // len(b)], q)
    for c in cols: [s.dot(p, r=22) for p in c]
    return cols
def path(s, places, colors, width=15):
    for a, b, c, e in zip(places, places[1:], colors, colors[1:]): s.line(a, b, c, width, e)
    for p, c in zip(places, colors): s.dot(p, c, 34)
WARM, COOL = ((255, 214, 96), (232, 120, 40)), ((150, 120, 230), (52, 30, 104)); HERO = (440, 40, 1480, 1080)

# 1. What it told, and what was so
s = Sheet(); s.frame(toy("liar", (590, 40, 1330, 1000), WARM, (700, 1000)), 90, 206, 700, 1000); c = tree(s, 905, 720, (1120, 1360), (3, 9), (390, 142)); end = (1580, 500); low = (1580, 1020)
for p in c[2]: s.line(p, end); s.line(p, low)
path(s, [c[0][0], c[1][0], c[2][2], end], [GREEN, YELLOW, ORANGE, RED], 18); s.dot(low, r=26); s.words("mentira", 1650, 486, 238, RED); s.words("real", 1650, 1008, 230, (20, 104, 42), False); s.save(1)
# 2. Forty-nine futures: nearly all of them hurt
s = Sheet(); s.frame(shot("wa7", 18.2, (560, 100, 1420, 960)), 90, 270, 880, 880); x0, y0 = 1090, 724; r = random.Random(4)
for i in range(25):
    a = math.radians(-64 + 128 * i / 24); good = i == 7; q = (x0 + math.cos(a) * 760, y0 + math.sin(a) * 690)
    if good: s.line((x0, y0), q, GREEN, 18); s.dot(q, GREEN, 38); g = q
    else: s.line((x0, y0), q, (120, 14, 18), 6); s.dot(q, (170, 20, 24), 17)
s.dot((x0, y0), GREEN, 36); s.words("vive", g[0] + 80, g[1] - 12, 300, GREEN); s.words("morre", 1940, 980, 215, (140, 24, 28), False); s.save(2)
# 3. The score that was too good, and the one that was so
s = Sheet(); s.frame(toy("liar", (590, 40, 1330, 1000), WARM, (720, 1030)), 100, 190, 720, 1030)
for i in range(16): s.dot((1010 + i % 8 * 92, 250 + i // 8 * 92), RED, 30)
for i in range(10): s.dot((1010 + i % 5 * 92, 900 + i // 5 * 92), GREEN if not i in (6, 7) else (96, 14, 18), 30)
s.words("16 x 0", 1790, 292, 235, RED); s.words("fake", 1795, 490, 150, (170, 28, 32), False); s.words("8 x 2", 1540, 930, 360, GREEN); s.words("real", 1560, 1165, 150, (28, 146, 58), False); s.save(3)
# 4. Many of them, and the one that stayed
s = Sheet(); faces = [("liar", WARM), ("mean", ((240, 130, 120), (150, 40, 60))), ("scared", ((130, 190, 240), (40, 70, 150))), ("joy", ((150, 240, 150), (30, 130, 80)))]; best = (2, 1); crosses = []
for i in range(12):
    q, w = divmod(i, 3); x, y = 90 + w * 300, 78 + q * 326; name, back = faces[(i * 5 + q) % 4]; im = toy(name, (610, 60, 1310, 760) if name != "scared" else (640, 60, 1320, 740), back, (250, 270))
    if (w, q) == best: im = toy("joy", (610, 60, 1310, 760), faces[3][1], (250, 270)); s.g.rectangle((x - 16, y - 16, x + 294, y + 314), fill=GREEN); a = (x + 294, y + 149)
    else: im = Image.blend(im.convert("RGB").convert("L").convert("RGB"), Image.new("RGB", im.size, (8, 8, 11)), .55); crosses.append((x, y))
    s.frame(im, x, y, 250, 270)
s.cross = crosses; b = (1190, 720); s.line(a, b, GREEN, 20); s.dot(b, GREEN, 36); s.frame(toy("joy", (560, 40, 1360, 1000), faces[3][1], (820, 984)), 1230, 214, 820, 984); s.words("fica", 2120, 560, 240, GREEN); s.words("sai", 2125, 900, 215, (140, 24, 28), False); s.save(4)
# 5. The hardest there is
s = Sheet(); s.frame(toy("giant", (560, 60, 1360, 900), ((214, 80, 80), (70, 16, 40)), (860, 903), 1.05), 90, 254, 860, 903); c = tree(s, 1090, 720, (1330, 1580), (3, 9), (380, 140)); a, b = (1790, 470), (1790, 1000)
for p in c[2]: s.line(p, a); s.line(p, b)
path(s, [c[0][0], c[1][2], c[2][7], b], [RED, ORANGE, YELLOW, GREEN]); s.dot(a, r=26); s.words("perde", 1860, 456, 215, (140, 24, 28), False); s.words("vence?", 1855, 986, 215, GREEN); s.save(5)
sheet = Image.new("RGB", (2580, 2200), (70, 70, 74))
for n in range(5): im = Image.open(L.OUT / f"capa_{n + 1}.jpg"); sheet.paste(im, (n % 2 * 1300, n // 2 * 740)); sheet.paste(im.resize((320, 180), Image.LANCZOS), (1320 + n % 3 * 340, 1500 + n // 3 * 200))
sheet.save(L.OUT / "capas.jpg", quality=90)
