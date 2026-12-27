#!/usr/bin/env python3
"""Cuts the trailer: takes what tools/trailer/film recorded, the music, and adds titles on the beat.
    tools/trailer/edit.py                 the whole trailer -> build/trailer/PocketRealms-0.4.0-trailer.mp4
    tools/trailer/edit.py sheet           one picture every half second, to check it at a glance
Needs ffmpeg, numpy and Pillow."""
import math
import pathlib
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

ROOT = pathlib.Path(__file__).resolve().parents[2]
RAW, OUT = ROOT / "build/trailer/raw", ROOT / "build/trailer"
TITLE, TEXT = str(ROOT / "game/assets/fonts/LilitaOne-Regular.ttf"), str(ROOT / "game/assets/fonts/Fredoka.ttf")
W, H, FPS = 1920, 1080, 60
VERSION, LENGTH, MUSIC = "0.4.0", 40.0, "music.wav"
INK, GOLD, CREAM = (43, 22, 48), (255, 197, 61), (255, 246, 223)
LOGO = [(255, 197, 61), (255, 138, 101), (255, 126, 176), (127, 214, 232), (185, 227, 90)]

# --- The cut -------------------------------------------------------------------------------
# start, recording, shot, seconds into it, speed, how it comes in: cut | punch | flash | whip | fade
CUT = [
    (0.0, "shop", "key", 0.35, 1.0, "fade"), (2.0, "shop", "wake", 0.55, 1.0, "cut"),
    (4.0, "shop", "globe", 0.32, 1.05, "flash"), (5.6, "forest", "dive", 0.35, 1.25, "flash"),
    (8.0, "forest", "forest_fly", 0.5, 1.6, "flash"), (9.0, "forest", "forest_fight", 0.2, 1.0, "punch"), (10.0, "forest", "forest_foes", 0.6, 1.0, "punch"),
    (10.5, "haunted", "haunted_fly", 0.5, 1.6, "whip"), (11.5, "haunted", "haunted_foes", 0.4, 1.0, "punch"), (12.25, "haunted", "haunted_fight", 0.3, 1.0, "punch"),
    (13.0, "future", "future_fly", 0.5, 1.6, "whip"), (14.0, "future", "future_foes", 0.3, 1.0, "punch"), (14.75, "future", "future_fight", 0.3, 1.0, "punch"),
    (16.0, "shop", "class_0", 0.10, 1.0, "flash"), (16.5, "shop", "class_1", 0.10, 1.0, "whip"), (17.0, "shop", "class_2", 0.10, 1.0, "whip"),
    (17.5, "shop", "class_3", 0.10, 1.0, "whip"), (18.0, "shop", "class_4", 0.10, 1.0, "whip"), (18.5, "shop", "wardrobe", 0.0, 1.0, "punch"),
    (22.0, "forest", "party", 0.6, 1.0, "flash"), (24.0, "forest", "ults", 0.45, 1.0, "punch"), (25.5, "future", "dodge", 0.35, 1.0, "punch"), (26.25, "haunted", "revive", 0.95, 1.0, "whip"),
    (28.0, "haunted", "haunted_tease", 1.2, 1.0, "fade"), (30.0, "future", "future_tease", 1.1, 1.0, "fade"),
    (32.0, "forest", "forest_charge", 0.3, 1.0, "flash"), (32.5, "haunted", "haunted_charge", 0.8, 1.0, "punch"), (32.75, "future", "future_charge", 1.05, 1.0, "punch"), (33.0, "forest", "loot", 0.05, 1.0, "punch"),
    (34.0, "forest", "ults", 2.2, 1.0, "punch"), (34.5, "haunted", "haunted_fight", 1.1, 1.0, "punch"), (34.75, "future", "future_fight", 1.6, 1.0, "punch"),
    (35.0, "forest", "finish", 0.0, 1.0, "punch"), (36.0, "shop", "end", 0.2, 1.0, "flash"), (40.0, "", "", 0, 1, "")]
HITS = {4.0: 1.0, 6.0: 1.2, 8.0: .8, 10.5: .7, 13.0: .7, 16.0: .5, 22.0: 1.0, 24.0: .7, 25.0: .6, 32.0: 1.1, 34.0: .5, 36.0: 1.0}

# --- Titles ----------------------------------------------------------------------------------
_letters = {}


def font(path, size, weight=600):
    f = ImageFont.truetype(path, size)
    if path == TEXT:
        try: f.set_variation_by_axes([weight] + [100] * (len(f.get_variation_axes()) - 1))
        except OSError: pass
    return f


def letter(ch, size, color, path=TITLE):
    """A sign letter like the game's own: thick dark outline and a hard shadow below."""
    key = (ch, size, color, path)
    if key not in _letters:
        f = font(path, size); edge = max(3, size // 11); pad = edge * 3
        w = int(f.getlength(ch)) + pad * 2; h = int(size * 1.35) + pad * 2
        im = Image.new("RGBA", (w, h), INK + (0,)); d = ImageDraw.Draw(im)
        d.text((pad, pad + edge), ch, font=f, fill=INK + (255,), stroke_width=edge, stroke_fill=INK + (255,))
        d.text((pad, pad), ch, font=f, fill=INK + (255,), stroke_width=edge, stroke_fill=INK + (255,))
        d.text((pad, pad), ch, font=f, fill=color + (255,))
        light = Image.new("RGBA", im.size, (255, 255, 255, 0)); m = Image.new("L", im.size, 0)
        ImageDraw.Draw(m).text((pad, pad), ch, font=f, fill=90)
        fade = Image.linear_gradient("L").resize(im.size).point(lambda v: max(0, 255 - v * 2))
        light.putalpha(ImageChops.multiply(m, fade)); im.alpha_composite(light)
        _letters[key] = (im, pad)
    return _letters[key]


def back_out(x, s=2.2):
    x = min(max(x, 0), 1) - 1
    return x * x * ((s + 1) * x + s) + 1


def paste(frame, im, cx, cy, scale=1.0, turn=0.0, alpha=1.0):
    if scale <= .02 or alpha <= .01: return
    if abs(scale - 1) > .002 or abs(turn) > .1:
        im = im.resize((max(1, round(im.width * scale)), max(1, round(im.height * scale))), Image.BICUBIC)
        if abs(turn) > .1: im = im.rotate(turn, Image.BICUBIC, expand=True)
    if alpha < .995: im = im.copy(); im.putalpha(im.getchannel("A").point(lambda v: int(v * alpha)))
    frame.paste(im, (round(cx - im.width / 2), round(cy - im.height / 2)), im)


def words(frame, text, t, last, cx, cy, size, colors=(CREAM,), path=TITLE, step=.018, pop=.22, leave=.12, align=.5, big=1.0, wobble=True):
    """Letters pop in one after the other, `t` seconds after their cue, and leave together after `last`."""
    if t < 0 or t > last: return
    f = font(path, size); gap = size * .02
    wide = sum(f.getlength(c) + gap for c in text)
    x = cx - wide * align
    out = min(1, (last - t) / leave)
    n = 0
    for c in text:
        w = f.getlength(c)
        if c != " ":
            k = back_out((t - n * step) / pop)
            im, _ = letter(c, size, colors[n % len(colors)], path)
            sway = (3.5 if n % 2 else -3.5) * wobble + math.sin(t * 2.2 + n) * 1.2 * wobble
            paste(frame, im, cx + (x + w / 2 - cx) * big, cy, k * big * (.9 + .1 * out), sway, out)
            n += 1
        x += w + gap


def plain(frame, text, t, last, cx, cy, size, color=CREAM, weight=600, rise=14, fade=.35):
    if t < 0 or t > last: return
    a = min(1, t / fade, (last - t) / .2)
    f = font(TEXT, size, weight)
    w = int(f.getlength(text)) + 40
    im = Image.new("RGBA", (w, int(size * 1.7)), INK + (0,))
    d = ImageDraw.Draw(im)
    d.text((20, size * .25), text, font=f, fill=INK + (215,), stroke_width=max(3, size // 9), stroke_fill=INK + (215,))
    d.text((20, size * .25), text, font=f, fill=color + (255,))
    paste(frame, im, cx, cy + rise * (1 - a) ** 2, 1, 0, a)


def logo(frame, t, last, cx, cy, size, slam=True):
    if t < 0 or t > last: return
    big = 1.0 + (1.4 * max(0, 1 - t / .16) ** 2 if slam else 0) + .02 * t
    for row, word in enumerate(["Pocket", "Realms"]):
        words(frame, word, t + .22, last + .5, cx + (size * .16 if row else -size * .16) * big, cy + (row - .5) * size * .86 * big, size,
              [LOGO[(i + row * 6) % 5] for i in range(6)], step=0, pop=.2, big=big, leave=.12)


def titles(frame, t):
    plain(frame, "Some toys never stopped playing.", t - 1.0, 2.8, W / 2, 1006, 50, CREAM, 500, 10, .6)
    logo(frame, t - 6.0, 1.95, W / 2, 455, 250)
    for at, end, name, color in [(8.1, 10.45, "The Floating Forest", (185, 227, 90)), (10.6, 12.95, "Haunted Hollow", (255, 160, 80)), (13.1, 15.95, "Neon Skyworks", (127, 232, 245))]:
        words(frame, name, t - at, end - at, W / 2, 900, 118, (color,))
    for i, (name, color) in enumerate([("Tin Guard", (110, 200, 255)), ("Spring Brawler", (255, 138, 92)), ("Spark Tinker", (255, 197, 61)), ("Shadow Puppet", (190, 155, 255)), ("Music Maker", (255, 126, 176))]):
        words(frame, name, t - 16 - i * .5 + .03, .53, W / 2, 925, 124, (color,), step=.006, pop=.13, leave=.05)
    words(frame, "Build your toy", t - 18.55, 3.4, W / 2, 925, 138, LOGO)
    words(frame, "Up to 6 players", t - 22.1, 1.85, W / 2, 235, 138, (GOLD,))
    words(frame, "Nobody gets left behind", t - 26.4, 1.5, W / 2, 925, 104, (CREAM,), step=.010)
    plain(frame, "Something big is waking up…", t - 29.0, 2.7, W / 2, 1006, 50, CREAM, 500, 10, .6)
    for i, (word, color) in enumerate([("Fight", LOGO[1]), ("Loot", LOGO[0]), ("Level up", LOGO[4])]):
        words(frame, word, t - 32 - i, .97, W / 2, 890, 190, (color,), step=.008, pop=.14, leave=.06)
    logo(frame, t - 36.0, 9, W / 2, 205, 190)
    e = t - 36.5
    if e > 0:                                     # a sign for the version
        k = back_out(e / .25); f = font(TITLE, 60); s = "Play now  ·  Early version 0.4.0"; w = int(f.getlength(s))
        im = Image.new("RGBA", (w + 110, 122), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
        d.rounded_rectangle((4, 10, w + 105, 120), 34, fill=INK + (255,)); d.rounded_rectangle((4, 2, w + 105, 110), 34, fill=INK + (255,))
        d.rounded_rectangle((12, 10, w + 97, 102), 27, fill=(34, 181, 173, 255)); d.text((55, 21), s, font=f, fill=CREAM + (255,))
        paste(frame, im, W / 2, 470, k)
    plain(frame, "github.com/kaguya-dev/pocket-realms", t - 36.85, 9, W / 2, 590, 60, GOLD, 700)
    plain(frame, "Windows  ·  Linux  ·  Android     Everyone on the same network", t - 37.05, 9, W / 2, 672, 40)
    plain(frame, "Shot entirely in the real game, with its real-time graphics.", t - 37.25, 9, W / 2, 1032, 42, CREAM, 600)


# --- Pictures ----------------------------------------------------------------------------------
def length(shot):
    return int(subprocess.run(["ffprobe", "-v", "error", "-count_packets", "-select_streams", "v", "-show_entries", "stream=nb_read_packets", "-of", "csv=p=0", RAW / f"{shot}.mkv"], capture_output=True, text=True).stdout.strip().strip(","))


def read(shot, first, count):
    p = subprocess.Popen(["ffmpeg", "-v", "error", "-i", str(RAW / f"{shot}.mkv"), "-vf", f"trim=start_frame={first}:end_frame={first + count}", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], stdout=subprocess.PIPE)
    while True:
        b = p.stdout.read(W * H * 3)
        if len(b) < W * H * 3: break
        yield np.frombuffer(b, np.uint8).reshape(H, W, 3)
    p.wait()


yy, xx = np.mgrid[0:H, 0:W]
VIGNETTE = (1 - .42 * np.clip(np.hypot((xx - W / 2) / (W / 2), (yy - H / 2) / (H / 2)) - .55, 0, 1) ** 1.6)[..., None].astype(np.float32)
GLOW = (.30 + 1.25 * np.exp(-(((xx - W / 2) / 620) ** 2 + ((yy - 470) / 420) ** 2)))[..., None].astype(np.float32)      # a light behind whatever stands there
DIM = (.62 * np.clip((800 - yy) / 200, 0, 1) + .86 * np.clip((yy - 965) / 45, 0, 1))[..., None].astype(np.float32)
CURVE = np.array([np.clip(255 * ((v / 255) * 1.0 + .10 * math.sin((v / 255 - .5) * math.pi) * (1 - abs(v / 255 * 2 - 1)) * 2 * .5), 0, 255) for v in range(256)], np.float32)


def dark(t):
    """How far the picture is dimmed, 0..1, and the bars of the cinema format."""
    if t < 4: return min(t / .8, 1), 1.0
    if t < 4.3: return 1, 1 - (t - 4) / .3
    if 28 <= t < 32: return 1, min((t - 28) / .25, 1)
    if 32 <= t < 32.2: return 1, 1 - (t - 32) / .2
    return 1, 0


def last(frame, t):
    if t > LENGTH - .4: frame = Image.blend(frame, Image.new("RGB", (W, H)), min((t - LENGTH + .4) / .38, 1))
    return frame


def segment(i, only=None):
    start, name, shot, into, speed, how = CUT[i]
    end = CUT[i + 1][0]
    b = length(shot) - 1
    n0, n1 = round(start * FPS), round(end * FPS)
    source = [min(round((into + k / FPS * speed) * FPS), b) for k in range(n1 - n0)]
    frames = read(shot, source[0], source[-1] - source[0] + 1)
    now, picture = source[0] - 1, None
    path = OUT / f"part_{i:02d}.mkv"
    pipe = None
    if only is None:
        pipe = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-c:v", "libx264", "-threads", "2", "-preset", "ultrafast", "-qp", "8", "-pix_fmt", "yuv444p", str(path)], stdin=subprocess.PIPE)
    out = []
    for k, want in enumerate(source):
        while now < want:
            got = next(frames, None)
            if got is None: break
            picture = got; now += 1
        t = (n0 + k) / FPS
        if only is not None and n0 + k not in only: continue
        im = finish(picture, t, k / FPS, end - t, how, shot)
        if pipe: pipe.stdin.write(im.tobytes())
        else: out.append((n0 + k, im.resize((480, 270))))
    if pipe: pipe.stdin.close(); pipe.wait()
    return out


def finish(picture, t, since, left, how, shot):
    im = Image.fromarray(picture)
    # Every hit of the drums shakes the picture a little, and cuts arrive with a push.
    shake = sum(v * math.exp(-(t - at) / .13) for at, v in HITS.items() if 0 <= t - at < .8)
    zoom = 1 + .035 * min(shake, 1.2) + (.07 * math.exp(-since / .07) if how in ("punch", "flash") else 0)
    dx = math.sin(t * 91) * 15 * shake; dy = math.cos(t * 77) * 11 * shake
    if zoom > 1.002 or shake > .02:
        zoom += .012 * min(shake, 1)
        w, h = W / zoom, H / zoom
        x = min(max((W - w) / 2 + dx, 0), W - w); y = min(max((H - h) / 2 + dy, 0), H - h)
        im = im.transform((W, H), Image.AFFINE, (w / W, 0, x, 0, h / H, y), Image.BICUBIC)
    a = np.asarray(im).astype(np.float32)
    if how == "whip" and since < .1:              # still swinging in from the side
        reach = int(520 * (1 - since / .1) ** 2)
        if reach > 6: a = sum(np.roll(a, -reach * j // 10, 1) for j in range(11)) / 11
    if shake > .25:                               # colours split for a moment
        s = int(7 * shake); a = np.stack([np.roll(a[..., 0], s, 1), a[..., 1], np.roll(a[..., 2], -s, 1)], -1)
    a = CURVE[np.clip(a, 0, 255).astype(np.uint8)] * VIGNETTE
    if shot.endswith("tease"):                    # night: only shapes are left
        grey = a.mean(2, keepdims=True)
        tint = np.array([1.0, .50, .42] if shot[0] == "h" else [.42, .60, 1.0], np.float32)
        a = (grey * .75 + a * .25) * tint * .95 * GLOW * min(1, since / .5) * min(1, left / .12 + .0)
    if shot == "end":                             # the toys stay behind the words
        a = a * (1 - DIM * min(since / .5, 1))
    light, bars = dark(t)
    a *= light
    white = .85 * math.exp(-since / .09) if how == "flash" else 0
    if shot == "globe" and left < .16: white = max(white, 1 - left / .16)
    if shot == "finish" and left < .3: white = max(white, (1 - left / .3) ** 1.5)
    if white > .01: a += (255 - a) * min(white, 1) * np.array([1, .97, .9], np.float32)
    frame = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    if bars > .01:
        h = int(132 * bars); d = ImageDraw.Draw(frame)
        d.rectangle((0, 0, W, h), fill=(0, 0, 0)); d.rectangle((0, H - h, W, H), fill=(0, 0, 0))
    titles(frame, t)
    return last(frame, t)


def main():
    for c, after in zip(CUT, CUT[1:]):
        need, has = c[3] + (after[0] - c[0]) * c[4], length(c[2]) / FPS
        if need > has + .02: print("too short:", c[2], "needs %.2f, has %.2f" % (need, has))
    todo = range(len(CUT) - 1)
    if "sheet" in sys.argv:
        step = 20
        only = set(range(8, int(LENGTH * FPS), step))
        with ProcessPoolExecutor(5) as pool: found = sorted((f for r in pool.map(segment, todo, [only] * len(todo)) for f in r), key=lambda f: f[0])
        for page in range(0, len(found), 40):
            sheet = Image.new("RGB", (480 * 5, 270 * 8))
            for j, (_, im) in enumerate(found[page:page + 40]): sheet.paste(im, (j % 5 * 480, j // 5 * 270))
            sheet.save(OUT / f"sheet_{page // 40}.jpg", quality=88)
        return
    with ProcessPoolExecutor(6) as pool: list(pool.map(segment, todo))
    join()


def join():
    """All parts and the music into one film, and a small one."""
    todo = range(len(CUT) - 1)
    (OUT / "parts.txt").write_text("".join(f"file 'part_{i:02d}.mkv'\n" for i in todo))
    final = OUT / f"PocketRealms-{VERSION}-trailer.mp4"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-i", OUT / "parts.txt", "-i", OUT / MUSIC, "-map", "0:v", "-map", "1:a", "-c:v", "libx264", "-preset", "slow", "-crf", "19", "-maxrate", "16M", "-bufsize", "32M",
                    "-pix_fmt", "yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-vf", "scale=out_color_matrix=bt709", "-c:a", "aac", "-b:a", "256k", "-movflags", "+faststart", "-t", str(LENGTH), final], check=True)
    for i in todo: (OUT / f"part_{i:02d}.mkv").unlink()
    (OUT / "parts.txt").unlink()
    small = OUT / f"PocketRealms-{VERSION}-trailer-small.mp4"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", final, "-vf", "scale=1280:720:flags=lanczos", "-c:v", "libx264", "-preset", "slow", "-crf", "23", "-maxrate", "1700k", "-bufsize", "3400k", "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "128k", "-movflags", "+faststart", small], check=True)
    print(small, "%.1f MB" % (small.stat().st_size / 1e6))
    print(final, "%.1f MB" % (final.stat().st_size / 1e6))


if __name__ == "__main__": main()
