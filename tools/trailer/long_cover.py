"""The cover of the long film: build/long/cover.jpg, 1280x720."""
import sys, subprocess; from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent)); sys.argv = ["long08.py"]
import long08 as L
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter
raw = subprocess.run(["ffmpeg", "-v", "error", "-ss", "18.2", "-i", L.OUT / "raw/wa7.mkv", "-frames:v", "1", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], capture_output=True).stdout
f = Image.frombytes("RGB", (1920, 1080), raw).crop((330, 40, 1770, 850)).resize((1920, 1080), Image.LANCZOS); f = ImageEnhance.Color(ImageEnhance.Contrast(f).enhance(1.08)).enhance(1.15).filter(ImageFilter.UnsharpMask(3, 60, 2)).convert("RGBA")
def line(text, y, size, color, x=70, tilt=0):
    fo = L.font(L.TITLE, size); w = int(fo.getlength(text)) + 120; im = Image.new("RGBA", (w, int(size * 1.6)), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.text((60, size * .8 + 10), text, font=fo, fill=L.INK + (150,), anchor="lm", stroke_width=size // 9, stroke_fill=L.INK + (150,)); d.text((60, size * .8), text, font=fo, fill=color + (255,), anchor="lm", stroke_width=size // 9, stroke_fill=L.INK + (255,))
    im = im.rotate(tilt, expand=True, resample=Image.BICUBIC); f.alpha_composite(im, (x - 60, y))
line("16 de 16", 30, 210, L.GREEN, 90, 2); line("ERA MENTIRA", 690, 236, L.RED, 90, 2)
f.convert("RGB").resize((1280, 720), Image.LANCZOS).save(L.OUT / "cover.jpg", quality=92)
