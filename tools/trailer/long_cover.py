"""Five covers for the long film, 1280x720: build/long/capa_1.jpg to capa_5.jpg. A picture, what the bot does with it, and what came out: neon on black.
The toys come from dev/cover_peek.gd (build/long/stage/)."""
import sys, math, random, subprocess; from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent)); sys.argv = ["long08.py"]
import long08 as L
from PIL import Image, ImageDraw, ImageFilter, ImageChops
W, H = 2560, 1440; WHITE, GREY = (255, 255, 255), (150, 154, 164); GREEN, YELLOW, ORANGE, RED = (48, 255, 88), (190, 255, 40), (255, 176, 20), (255, 74, 78)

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
        for r, k in ((90, 1.15), (34, .55), (10, .28)): out = ImageChops.screen(out, self.lit.filter(ImageFilter.GaussianBlur(r)).point(lambda v: min(255, int(v * k))))
        r, g, b = self.lit.split(); m = ImageChops.invert(ImageChops.lighter(ImageChops.lighter(r, g), b)); out = ImageChops.add(ImageChops.multiply(out, Image.merge("RGB", (m, m, m))), self.lit)      # the letters keep their full colour inside the glow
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
def path(s, places, colors, width=15):
    for a, b, c, e in zip(places, places[1:], colors, colors[1:]): s.line(a, b, c, width, e)
    for p, c in zip(places, colors): s.dot(p, c, 34)
WARM, BLUE, PINK, RUBY, VIOLET = ((255, 214, 96), (232, 120, 40)), ((130, 200, 255), (44, 84, 190)), ((255, 170, 150), (196, 62, 96)), ((222, 84, 84), (76, 16, 42)), ((176, 140, 255), (72, 40, 160))
DIM_GREEN, DIM_RED = (28, 116, 52), (204, 46, 56); TOP, LOW, WORD = 470, 990, 1640
def picture(s, name, box, back, **more): s.frame(toy(name, box, back, (860, 1120), **more), 76, 146, 860, 1120)
def spaced(s, word, x, y, color, lit, most=836, size=290, air=.045):
    """A word with room between its letters, or the glow fills them on a phone."""
    long = lambda z: L.font(L.TITLE, z).getlength(word) + z * air * (len(word) - 1); size = min(size, int(size * most / long(size)))
    fo = L.font(L.TITLE, size)
    for i, c in enumerate(word): s.words(c, x + fo.getlength(word[:i + 1]) - fo.getlength(c) + size * air * i, y, size, color, lit, "ls")
def ends(s, up, low, win):
    """The two words: the one that came out shines."""
    for word, y, i in ((up, TOP, 0), (low, LOW, 1)): spaced(s, word[0], WORD, y + 66, word[1], win == i)
def tree(s, win, colors):
    """One question opens into three, those into six, and all of it ends in one of two words."""
    a = (1050, 730); b = [(1215, 730 + d) for d in (-330, 0, 330)]; c = [(1390, 730 + d) for d in (-500, -300, -100, 100, 300, 500)]; e = [(1566, TOP), (1566, LOW)]
    for p in b: s.line(a, p, width=8)
    for n, p in enumerate(c): s.line(b[n // 2], p, width=8); s.line(p, e[0], width=8); s.line(p, e[1], width=8)
    for p in [a] + b + c + e: s.dot(p, r=24)
    path(s, [a, b[0], c[1], e[0]] if win == 0 else [a, b[2], c[4], e[1]], colors, 20)
UPHILL, DOWNHILL = [RED, ORANGE, YELLOW, GREEN], [GREEN, YELLOW, ORANGE, RED]; BUST = (570, 24, 1350, 1040)

# 1. What it told, and what was so
s = Sheet(); picture(s, "liar", BUST, WARM); tree(s, 0, DOWNHILL); ends(s, ("mentira", RED), ("verdade", DIM_GREEN), 0); s.save(1)
# 2. The futures it sees before every step: nearly all of them hurt
s = Sheet(); im = toy("army", (640, 150, 1280, 984), BLUE, (860, 1120)); im = Image.blend(im, Image.new("RGBA", im.size, (24, 30, 92, 255)), .34); h = Image.open(L.OUT / "stage/scared.png").convert("RGBA").crop((450, 40, 1330, 1080)); h = h.resize((782, 924), Image.LANCZOS)
lay = Image.new("RGBA", im.size); lay.paste(h, (-12, 330)); im.alpha_composite(lay); s.frame(im, 76, 146, 860, 1120); x0, y0 = 1050, 730
for i in range(17):
    a = math.radians(-62 + 124 * i / 16); good = i == 5; q = (x0 + math.cos(a) * 520, y0 + math.sin(a) * 640)
    if good: g = q
    else: s.line((x0, y0), q, width=8); s.dot(q, r=20)
path(s, [(x0, y0), g], [GREEN, GREEN], 22); ends(s, ("vive", GREEN), ("morre", DIM_RED), 0); s.save(2)
# 3. The score that was too good, and the one that was so
s = Sheet(); picture(s, "pile", (520, 0, 1350, 1080), PINK); tree(s, 0, DOWNHILL); ends(s, ("16 x 0", RED), ("8 x 2", DIM_GREEN), 0); s.save(3)
# 4. How it won
s = Sheet(); picture(s, "mean", BUST, VIOLET); tree(s, 1, DOWNHILL); ends(s, ("talento", DIM_GREEN), ("trapaça", RED), 1); s.save(4)
# 5. The hardest there is
s = Sheet(); picture(s, "giant", (655, 130, 1265, 924), RUBY); tree(s, 1, UPHILL); ends(s, ("perdeu", DIM_RED), ("venceu?", GREEN), 1); s.save(5)
sheet = Image.new("RGB", (2580, 2200), (70, 70, 74))
for n in range(5): im = Image.open(L.OUT / f"capa_{n + 1}.jpg"); sheet.paste(im, (n % 2 * 1300, n // 2 * 740)); sheet.paste(im.resize((320, 180), Image.LANCZOS), (1320 + n % 3 * 340, 1500 + n // 3 * 200))
sheet.save(L.OUT / "capas.jpg", quality=90)
