#!/usr/bin/env python3
"""Cuts the 0.7.0 trailer, with the tools of edit.py. Many shots exist twice, filmed with 0.6.1 and with 0.7.0 from the
same place, and a line sweeps from one to the other.
    RAW=/folder/with/old/and/new tools/trailer/edit07.py [sheet] [first second, last second]"""
    Shots: dev/trailer07_peek (both versions), trailer07_map_peek and trailer07_play_peek (0.7.0), all with --film=/folder/old or /new
import os
import pathlib
import subprocess
import sys
from concurrent.futures import ProcessPoolExecutor

import edit as E
import numpy as np
from edit import CREAM, FPS, GOLD, H, INK, LOGO, TEXT, TITLE, W, back_out, font, logo, paste, plain, words
from PIL import Image, ImageDraw

E.VERSION, E.LENGTH, E.MUSIC = "0.7.0", 48.0, "music07.wav"
E.RAW = pathlib.Path(os.environ.get("RAW", E.OUT / "raw07"))
OLD, NEW = (150, 138, 150), (34, 181, 173)
WORLDS = [("forest", "The Floating Forest", (185, 227, 90)), ("haunted", "Haunted Hollow", (255, 160, 80)), ("future", "Neon Skyworks", (127, 232, 245)), ("frozen", "Frozen Music Box", (170, 226, 255)),
          ("desert", "Sandbox Desert", (255, 205, 110)), ("table", "Dicey Heights", (255, 138, 101)), ("library", "The Whispering Stacks", (214, 180, 255))]

# start, shot, seconds into it, speed, how it comes in, and when the line sweeps (from, to) if it exists in both versions
SHOTS = [(0.0, "old/key", .35, 1, "fade", None), (2.0, "old/wake", .55, 1, "cut", None), (4.0, "new/reveal", .1, 1, "flash", None), (6.0, "new/run", .3, 1, "flash", None)]
SHOTS += [(8.0 + i, f"class_{c}", 0, 1, "flash" if i == 0 else "whip", (.24, .66)) for i, c in enumerate([0, 2, 3, 4])]
for i, (w, _, _) in enumerate(WORLDS):
    SHOTS += [(12.0 + 2 * i, w + "_fly", .5, 1.6, "flash", (.22, .64)), (13.0 + 2 * i, w + "_foes", .4, 1, "punch", (.22, .64))]
SHOTS += [(26.0 + i, "boss_" + b, .3, 1, "punch", (.22, .64)) for i, b in enumerate(["boss", "h_count", "f_boss", "l_keeper"])]
SHOTS += [(30.0 + i * .25, "new/boss_" + b, .5, 1, "punch", None) for i, b in enumerate(["b_drum", "h_moth", "i_yeti", "d_genie", "t_dragon", "l_foldington", "b_pirate", "t_baron"])]
SHOTS += [(32.0, "new/map_whole", .5, 1.5, "flash", None), (34.0, "new/map_rides", .1, 2, "punch", None), (36.0, "party", .5, 1, "punch", (.4, 1.0)),
          (38.0, "new/pf_1", .8, 1, "flash", None), (39.5, "new/pf_2", .8, 1, "punch", None), (41.0, "new/table_fight", .4, 1, "punch", None), (41.5, "new/ults", .5, 1, "punch", None),
          (42.0, "new/desert_fight", .5, 1, "punch", None), (42.5, "new/library_fight", .5, 1, "punch", None), (43.0, "new/end", 0, 1, "flash", None), (48.0, "", 0, 1, "", None)]
E.HITS = {4.0: 1.0, 6.0: .8, 8.0: .5, **{12.0 + 2 * i: .5 for i in range(7)}, 26.0: .9, 27.0: .6, 28.0: .6, 29.0: .6, 30.0: .8, 32.0: .6, 38.0: .9, 43.0: 1.1}


def sign(frame, text, color, cx, cy, k=1.0, size=44):
    f = font(TITLE, size); w = int(f.getlength(text)); pad = size * .75
    im = Image.new("RGBA", (int(w + pad * 2), int(size * 1.95)), (0, 0, 0, 0)); d = ImageDraw.Draw(im); b, r = im.width, im.height
    d.rounded_rectangle((0, 6, b - 1, r - 1), size * .55, fill=INK + (255,)); d.rounded_rectangle((0, 0, b - 1, r - 8), size * .55, fill=INK + (255,))
    d.rounded_rectangle((7, 7, b - 8, r - 15), size * .42, fill=color + (255,)); d.text((pad, size * .24), text, font=f, fill=CREAM + (255,))
    paste(frame, im, cx, cy, k)


def titles(frame, t):
    plain(frame, "These toys have been played with.", t - .5, 1.45, W / 2, 1006, 50, CREAM, 500, 10, .4)
    plain(frame, "A lot.", t - 2.3, 1.5, W / 2, 1006, 50, CREAM, 500, 10, .4)
    words(frame, "So we made them again", t - 4.15, 1.75, W / 2, 925, 116, (CREAM,), step=.012)
    logo(frame, t - 6.0, 1.95, W / 2, 290, 210)
    words(frame, "Every hero, remade", t - 8.1, 3.8, W / 2, 940, 124, LOGO)
    for i, (_, name, color) in enumerate(WORLDS): words(frame, name, t - 12.05 - 2 * i, 1.9, W / 2, 940, 116, (color,), step=.010)
    words(frame, "28 bosses, remade", t - 26.1, 5.8, W / 2, 940, 130, (GOLD,))
    words(frame, "A map to ride across", t - 32.1, 1.85, 700, 925, 116, (CREAM,), step=.010)
    words(frame, "One ride for the whole party", t - 34.05, 1.9, W / 2, 175, 104, LOGO, step=.008)
    words(frame, "A clearer screen", t - 36.1, 1.85, W / 2, 800, 116, (CREAM,), step=.010)
    words(frame, "Bots when friends can't come", t - 38.1, 2.85, W / 2, 800, 100, (LOGO[3],), step=.010)
    words(frame, "Tougher fights", t - 41.05, 1.9, W / 2, 925, 138, (LOGO[1],), step=.010)
    logo(frame, t - 43.0, 9, W / 2, 205, 190)
    if t > 43.5: sign(frame, "Update 0.7.0  ·  Coming soon", NEW, W / 2, 470, back_out((t - 43.5) / .25), 60)
    plain(frame, "github.com/kaguya-dev/pocket-realms", t - 43.85, 9, W / 2, 590, 60, GOLD, 700)
    plain(frame, "Windows  ·  Linux  ·  Android     Everyone on the same network", t - 44.05, 9, W / 2, 672, 40)
    plain(frame, "Before and after: both shot in the real game, 0.6.1 and 0.7.0.", t - 44.25, 9, W / 2, 1032, 42, CREAM, 600)


def dark(t):
    if t < 4: return min(t / .8, 1), 1.0
    return (1, 1 - (t - 4) / .3) if t < 4.3 else (1, 0)


E.titles, E.dark = titles, dark


def seen(shot, into, speed, count):
    """The pictures of a shot, one for each picture of the trailer."""
    end = E.length(shot) - 1
    source = [min(round((into + k / FPS * speed) * FPS), end) for k in range(count)]
    frames, now, picture = E.read(shot, source[0], source[-1] - source[0] + 1), source[0] - 1, None
    for want in source:
        while now < want: picture = next(frames, picture); now += 1
        yield picture


def segment(i, only=None):
    start, shot, into, speed, how, sweep = SHOTS[i]
    n0, n1 = round(start * FPS), round(SHOTS[i + 1][0] * FPS)
    if only is not None and not only & set(range(n0, n1)): return []
    pipe = None
    if only is None:
        pipe = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-c:v", "libx264", "-threads", "2", "-preset", "ultrafast", "-qp", "8", "-pix_fmt", "yuv444p", str(E.OUT / f"part_{i:02d}.mkv")], stdin=subprocess.PIPE)
    new = seen("new/" + shot if sweep else shot, into, speed, n1 - n0)
    old = seen("old/" + shot, into, speed, n1 - n0) if sweep else None
    out = []
    for k, picture in enumerate(new):
        before = next(old) if old else None
        if only is not None and n0 + k not in only: continue
        t, since = (n0 + k) / FPS, k / FPS
        x = 0
        if sweep:
            s = min(max((since - sweep[0]) / (sweep[1] - sweep[0]), 0), 1); s = s * s * (3 - 2 * s)
            x = round(W * 1.02 * (1 - s) - W * .01)
            cut = min(max(x, 0), W); picture = picture.copy(); picture[:, :cut] = before[:, :cut]
        im = E.finish(picture, t, since, (n1 - n0 - k) / FPS, how, "end" if shot == "new/end" else shot)
        if sweep:
            if 0 < x < W:
                d = ImageDraw.Draw(im); d.rectangle((x - 9, 0, x + 9, H), fill=INK); d.rectangle((x - 4, 0, x + 4, H), fill=CREAM)
            y = 560 if shot == "party" else 92          # not on what the screen itself shows
            sign(im, "0.6.1", OLD, x - 130, y, 1, 58); sign(im, "0.7.0", NEW, max(x + 130, 150), y, 1, 58)
        if pipe: pipe.stdin.write(im.tobytes())
        else: out.append((n0 + k, im.resize((480, 270))))
    if pipe: pipe.stdin.close(); pipe.wait()
    return out


E.CUT = [(a, "", b, c, d, e) for a, b, c, d, e, _ in SHOTS]
E.segment = segment
if __name__ == "__main__":
    for (at, shot, into, speed, _, sweep), after in zip(SHOTS, SHOTS[1:]):
        for name in (["old/" + shot, "new/" + shot] if sweep else [shot]):
            if not (E.RAW / f"{name}.mkv").exists(): print("missing", name); continue
            if into + (after[0] - at) * speed > E.length(name) / FPS + .02: print("too short:", name)
    if "sheet" in sys.argv:
        step = 15; a, b = (float(v) for v in (sys.argv[2:4] or (0, 48)))
        only = {n for n in range(8, 48 * FPS, step) if a <= n / FPS < b}
        with ProcessPoolExecutor(5) as pool: found = sorted((f for r in pool.map(segment, range(len(SHOTS) - 1), [only] * len(SHOTS)) for f in r), key=lambda f: f[0])
        rows = -(-len(found) // 5); sheet = Image.new("RGB", (480 * 5, 270 * rows))
        for j, (_, im) in enumerate(found): sheet.paste(im, (j % 5 * 480, j // 5 * 270))
        sheet.resize((1900, round(sheet.height * 1900 / 2400))).save(E.OUT / f"sheet07_{int(a)}.jpg", quality=85)
    else:
        with ProcessPoolExecutor(5) as pool: list(pool.map(segment, range(len(SHOTS) - 1)))
        E.join()
