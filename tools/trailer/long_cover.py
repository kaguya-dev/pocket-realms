"""Five covers for the long film, 1280x720: build/long/capa_1.jpg to capa_5.jpg, from the toys that dev/cover_peek.gd photographs into build/long/toys/."""
import sys, math; from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent)); sys.argv = ["long08.py"]
import long08 as L
from PIL import Image, ImageDraw, ImageFilter, ImageChops
W, H = 2560, 1440; CREAM, INK = (255, 246, 226), (36, 20, 44); GREEN, RED, GOLD = (120, 224, 92), (255, 92, 92), (255, 205, 74)

def ground(a, b, at=(.5, .5), reach=.8):
    """One colour, lighter where the eye should go."""
    m = Image.radial_gradient("L").resize((int(W * reach * 2), int(W * reach * 2))); g = Image.new("L", (W, H), 255); g.paste(m, (int(W * at[0] - W * reach), int(H * at[1] - W * reach)))
    return Image.composite(Image.new("RGB", (W, H), b), Image.new("RGB", (W, H), a), g).convert("RGBA")
def toy(name, tall, flip=False):
    im = Image.open(L.OUT / f"toys/{name}.png").convert("RGBA"); im = im.crop(im.getchannel("A").point(lambda v: 255 * (v > 20)).getbbox())
    if flip: im = im.transpose(Image.FLIP_LEFT_RIGHT)
    return im.resize((round(im.width * tall / im.height), round(tall)), Image.LANCZOS)
def put(f, im, x, y, rim=16, shade=70):
    """A sticker: the toy with a cream rim and a soft shadow; x is its middle, y its top."""
    p = 90; big = Image.new("RGBA", (im.width + 2 * p, im.height + 2 * p)); big.paste(im, (p, p)); a = big.getchannel("A"); x, y = round(x - big.width / 2), round(y - p)
    out = a.filter(ImageFilter.GaussianBlur(rim * .55)).point(lambda v: min(255, max(0, (v - 14) * 9))) if rim else a
    dark = Image.new("RGBA", big.size, INK + (0,)); dark.putalpha(out.filter(ImageFilter.GaussianBlur(28)).point(lambda v: v * shade // 255)); paste(f, dark, x + 18, y + 30)
    if rim: edge = Image.new("RGBA", big.size, CREAM + (0,)); edge.putalpha(out); paste(f, edge, x, y)
    paste(f, big, x, y)
def paste(f, im, x, y): lay = Image.new("RGBA", f.size); lay.paste(im, (x, y)); f.alpha_composite(lay)
def text(f, s, x, y, size, color=CREAM, edge=INK, anchor="lm", wide=None):
    fo = L.font(L.TITLE, size); w = size // 13 if wide is None else wide; d = ImageDraw.Draw(f)
    if w: d.text((x, y + size * .05), s, font=fo, fill=edge, anchor=anchor, stroke_width=w, stroke_fill=edge)
    d.text((x, y), s, font=fo, fill=color, anchor=anchor, stroke_width=w, stroke_fill=edge)
def save(f, n): f.convert("RGB").resize((1280, 720), Image.LANCZOS).save(L.OUT / f"capa_{n}.jpg", quality=93)

# 1. It won everything, and puts its tongue out
f = ground((255, 214, 84), (246, 160, 40), (.72, .45)); put(f, toy("cheeky", 2050), 1900, 70); text(f, "16 x 0", 120, 580, 430, CREAM); text(f, "suspeito…", 130, 950, 240, INK, wide=0); save(f, 1)
# 2. In the test, and for real
f = ground((86, 196, 120), (48, 150, 96), (.25, .5), .5); right = ground((112, 72, 168), (58, 34, 98), (.75, .5), .5); m = Image.new("L", (W, H)); ImageDraw.Draw(m).polygon([(1370, 0), (W, 0), (W, H), (1190, H)], fill=255); f.paste(right, (0, 0), m); ImageDraw.Draw(f).line([(1372, -20), (1188, H + 20)], fill=CREAM, width=22)
put(f, toy("joy", 1130), 640, 430); put(f, toy("sit", 1050), 1900, 470); text(f, "no teste", 640, 210, 250, anchor="mm"); text(f, "valendo", 1920, 210, 250, GOLD, anchor="mm"); save(f, 2)
# 3. Little against enormous
f = ground((196, 74, 84), (84, 26, 58), (.35, .4), .75); put(f, toy("brute", 1700), 700, -60, 0, 150); put(f, toy("worried", 860), 2030, 550); text(f, "1 vida", 2050, 290, 330, anchor="mm"); save(f, 3)
# 4. It lost, and that was the truth
f = ground((74, 104, 196), (28, 34, 92), (.72, .5), 1.0); put(f, toy("sit", 1340), 1850, 90); text(f, "era", 150, 480, 330); text(f, "mentira", 150, 850, 390, GOLD); save(f, 4)
# 5. What it thinks before every step
f = ground((38, 128, 132), (12, 48, 66), (.5, .55), .65); lay = Image.new("RGBA", (W, H)); d = ImageDraw.Draw(lay); cx, cy = 1280, 1010
for i in range(24):
    a = i * math.tau / 24 + .13; good = i in (1, 2, 11); c = GREEN if good else RED; r = 1500 if good else 760 + 260 * ((i * 7) % 5) / 4; x, y = cx + math.cos(a) * r, max(cy + math.sin(a) * r * .8, 420 + 40 * (i % 3)) if not good else cy + math.sin(a) * r * .8; d.line([(cx, cy), (x, y)], fill=c + (255 if good else 200,), width=30 if good else 14); d.ellipse((x - 30, y - 30, x + 30, y + 30), fill=c + (255,))
f.alpha_composite(lay); put(f, toy("curious", 1130), cx, 390); text(f, "49 futuros", 1280, 190, 300, anchor="mm"); save(f, 5)
sheet = Image.new("RGB", (1280 * 2 + 20, 720 * 3 + 40), (24, 24, 24))
for n in range(5): sheet.paste(Image.open(L.OUT / f"capa_{n + 1}.jpg"), (n % 2 * 1300, n // 2 * 740))
for n in range(5): sheet.paste(Image.open(L.OUT / f"capa_{n + 1}.jpg").resize((168, 94), Image.LANCZOS), (1320 + n * 190, 1500))      # as small as on a phone
for n in range(5): sheet.paste(Image.open(L.OUT / f"capa_{n + 1}.jpg").convert("L").convert("RGB").resize((240, 135), Image.LANCZOS), (1320 + n * 248, 1640))
sheet.save(L.OUT / "capas.jpg", quality=90)
