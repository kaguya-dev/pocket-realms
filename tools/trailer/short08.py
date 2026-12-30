#!/usr/bin/env python3
"""Cuts the upright 45 second trailer in Portuguese (9:16), for short videos. Letters and signs come from edit.py.
    tools/trailer/short08.py music          -> build/short/music.wav (the boss theme and the game's own sounds)
    tools/trailer/short08.py sheet [a b]    one picture every 0.375 s between two moments
    tools/trailer/short08.py                the whole film -> build/short/PocketRealms-short.mp4
Shots: dev/short08_peek and dev/short08_play_peek. The music has 160 beats a minute: a bar is 1.5 seconds."""
import math
import pathlib
import subprocess
import sys
import wave
from concurrent.futures import ProcessPoolExecutor

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

import edit as E
from edit import CREAM, CURVE, GOLD, INK, LOGO, TEXT, TITLE, back_out, font, logo, paste, plain, words

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "build/short"
RAW, SOUNDS = OUT / "raw", ROOT / "game/assets/audio"
W, H, FPS, LENGTH, NAME = 1080, 1920, 60, 45.0, "PocketRealms-short.mp4"
BAR = 1.5                       # seconds of a bar of the music
X = W / 2
RED, BLUE = (255, 92, 84), (127, 214, 232)
WORLDS = [("forest", "Floresta Flutuante", (185, 227, 90)), ("haunted", "Vale Assombrado", (255, 160, 80)), ("future", "Cidade Neon", (127, 232, 245)), ("frozen", "Caixinha Congelada", (190, 232, 255)),
          ("desert", "Deserto de Areia", (255, 214, 110)), ("table", "Colinas do Azar", (255, 138, 101)), ("library", "Estantes Sussurrantes", (214, 180, 255)), ("circus", "Circo de Corda", (255, 126, 176))]
CLASSES = [("u_guard_magnet", 0.0, "Guarda", (110, 200, 255), "ult_guard_magnet"), ("u_brawler_punch", 0.0, "Brigão", (255, 138, 92), "ult_brawler_punch"), ("u_tinker_coil", 0.0, "Inventor", GOLD, "ult_tinker_coil"),
           ("u_puppet", 0.2, "Sombra", (200, 165, 255), "ult_puppet"), ("u_engineer_crane", 0.35, "Engenheiro", (255, 190, 90), "ult_engineer_crane"), ("u_archer_target", 0.9, "Arqueiro", (150, 230, 120), "ult_archer_target")]
DEEDS = [("do_boss_slam", .9), ("do_f_boss_punch", .22), ("do_c_twins_leap", .85), ("do_h_moth_lamps", .5), ("do_c_cartola_hats", .4)]
FAST = ["t_baron", "d_genie", "l_foldington", "f_juke", "i_mouse", "h_moth", "c_twins", "c_cartola"]
BEHIND = [("do_b_chef_pancakes", 1.1), ("do_i_mouse_squeak", 1.4), ("library_scrap", .3), ("do_f_claw_claw", .5), ("frozen_scrap", .3)]
LAST = [("do_c_twins_leap", .95), ("u_tinker", 1.15), ("u_engineer_crane", 1.3), ("do_t_dragon_breath", 1.4), ("u_guard_parade", .4), ("do_i_yeti_snowball", 1.35), ("circus_scrap", .4), ("do_t_baron_roll", .25)]
# start, shot, seconds into it, speed, how it comes in
SHOTS = [(0.0, "hook_a", 0.3, 1, "cut"), (1.125, "do_i_yeti_thump", 0.9, 1, "flash"), (3.0, "clash", 0.95, .8, "cut"), (4.5, "run_up", .1, 1, "flash")]
for i, (w, _, _) in enumerate(WORLDS): SHOTS += [(6 + .75 * i, w + "_up", .1, 2.6, "flash" if i == 0 else "whip"), (6.375 + .75 * i, w + "_scrap", .35, 1, "punch")]
for i, c in enumerate(CLASSES): SHOTS.append((12 + 1.125 * i, c[0], c[1], 1, "flash"))
for i, b in enumerate(DEEDS): SHOTS.append((18.75 + .75 * i, b[0], b[1], 1, "flash" if i == 0 else "punch"))
for i, b in enumerate(FAST): SHOTS.append((22.5 + .1875 * i, "up_" + b, .5, 1, "punch"))
SHOTS += [(24.0, "six", .3, 1, "flash"), (26.25, "three", .5, 1, "punch"), (28.5, "dance", .3, 1, "fade")]
for i, b in enumerate(BEHIND): SHOTS.append((30 + 1.5 * i, b[0], b[1], 1, "flash" if i == 0 else "punch"))
for i, b in enumerate(LAST): SHOTS.append((37.5 + .75 * i, b[0], b[1], 1, "flash" if i == 0 else "punch"))
SHOTS += [(43.5, "clash", .6, 1, "flash"), (45.0, "", 0, 1, "")]
HITS = {1.125: .9, 1.95: 1.4, 4.5: 1.5, 6.0: .8, 24.0: 1.2, 26.25: .6, 30.0: 1.1, 37.5: 1.5, 39.0: 1.0, 43.5: 1.3, **{12 + 1.125 * i: .8 for i in range(6)}, **{18.75 + .75 * i: .8 for i in range(5)}, **{38.25 + .75 * i: .6 for i in range(7)}}
PHONE = [(30.0, "phone_f_3", 1.2), (32.625, "phone_f_4", 0.9), (35.25, "phone_c_1", 0.4), (45.0, "", 0)]
ASK = "Pocket Realms"
TYPED = 31.2                    # when the first letter is typed


def sign(frame, text, color, cx, cy, k=1.0, size=44, turn=0.0, ink=CREAM):
    f = font(TITLE, size); w = int(f.getlength(text)); pad = size * .7
    im = Image.new("RGBA", (int(w + pad * 2), int(size * 1.95)), (0, 0, 0, 0)); d = ImageDraw.Draw(im); b, r = im.width, im.height
    d.rounded_rectangle((0, 6, b - 1, r - 1), size * .55, fill=INK + (255,)); d.rounded_rectangle((0, 0, b - 1, r - 8), size * .55, fill=INK + (255,))
    d.rounded_rectangle((7, 7, b - 8, r - 15), size * .42, fill=color + (255,)); d.text((pad, size * .24), text, font=f, fill=ink + (255,))
    paste(frame, im, cx, cy, k, turn)


def plate(frame, lines, color, cx, cy, k=1.0, size=80, ink=INK):
    """Words on a coloured plate, in several rows."""
    f = font(TITLE, size); w = int(max(f.getlength(row) for row in lines)); pad = int(size * .5); step = int(size * 1.08)
    im = Image.new("RGBA", (w + pad * 2, step * len(lines) + pad + 8), (0, 0, 0, 0)); d = ImageDraw.Draw(im); b, r = im.width, im.height
    d.rounded_rectangle((0, 6, b - 1, r - 1), 46, fill=INK + (255,)); d.rounded_rectangle((0, 0, b - 1, r - 8), 46, fill=INK + (255,)); d.rounded_rectangle((8, 8, b - 9, r - 16), 39, fill=color + (255,))
    for i, row in enumerate(lines): d.text((b / 2, pad / 2 + step * (i + .5)), row, font=f, fill=ink + (255,), anchor="mm")
    paste(frame, im, cx, cy, k)


def add_pop(frame, text, t, cx, cy, size, color):
    """A round badge with a number."""
    if t < 0: return
    im = Image.new("RGBA", (size + 8, size + 16), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.ellipse((0, 8, size + 7, size + 15), fill=INK + (255,)); d.ellipse((0, 0, size + 7, size + 7), fill=INK + (255,)); d.ellipse((9, 9, size - 2, size - 2), fill=color + (255,))
    f = font(TITLE, round(size * .66)); d.text((size / 2 + 4, size / 2 + 2), text, font=f, fill=CREAM + (255,), anchor="mm", stroke_width=max(4, size // 24), stroke_fill=INK + (255,))
    paste(frame, im, cx, cy, back_out(t / .2), 4 * math.sin(t * 3))


def arrow(frame, t, last, cx, cy, turn):
    if t < 0 or t > last: return
    im = Image.new("RGBA", (260, 260), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    shape = [(100, 20), (160, 20), (160, 130), (215, 130), (130, 235), (45, 130), (100, 130)]
    d.line(shape + shape[:2], fill=INK + (255,), width=34, joint="curve"); d.polygon(shape, fill=GOLD + (255,))
    paste(frame, im, cx, cy + 16 * math.sin(t * 13), back_out(t / .2) * .8, turn)


def titles(frame, t):
    words(frame, "Esse é você.", t + .30, 1.40, X, 300, 150, (CREAM,), step=.012)
    arrow(frame, t - .15, .95, 250, 520, 28)
    words(frame, "Esse é o chefe.", t - 1.2, 1.78, X, 290, 134, (RED,), step=.010)
    words(frame, "Mas você não", t - 3.03, 1.44, X, 270, 132, (CREAM,), step=.008)
    words(frame, "está sozinho.", t - 3.3, 1.17, X, 410, 132, (GOLD,), step=.008)
    logo(frame, t - 4.5, 1.47, X, 360, 236)
    words(frame, "8 mundos", t - 6.02, 5.93, X, 260, 176, LOGO)
    for i, (_, name, color) in enumerate(WORLDS): words(frame, name, t - 6.0 - .75 * i, .74, X, 1370, 122 if len(name) < 17 else 108 if len(name) < 19 else 98, (color,), step=.001, pop=.08, leave=.02)
    words(frame, "6 heróis", t - 12.02, 6.68, X, 250, 150, (CREAM,))
    for i, (_, _, name, color, _) in enumerate(CLASSES): words(frame, name, t - 12.03 - 1.125 * i, 1.08, X, 1370, 172, (color,), step=.008, pop=.14, leave=.05)
    words(frame, "32 chefes", t - 18.77, 5.18, X, 270, 190, (RED,))
    words(frame, "Até 6 jogadores", t - 24.02, 2.21, X, 250, 134, (GOLD,), step=.008)
    if 24.1 <= t < 26.25: sign(frame, "no mesmo Wi-Fi", (34, 140, 150), X, 400, back_out((t - 24.1) / .18), 78)
    words(frame, "Faltou gente?", t - 26.27, 2.21, X, 250, 134, (CREAM,), step=.008)
    words(frame, "Bots completam.", t - 26.5, 1.98, X, 395, 128, (BLUE,), step=.008)
    words(frame, "Sou um", t - 28.52, 1.46, X, 230, 120, (CREAM,), step=.008)
    words(frame, "dev indie.", t - 28.65, 1.33, X, 395, 196, LOGO, step=.010)
    if t >= 30:
        for at, last in ((30.05, 7.4), (39.0, 99)):        # away for two blows, and back with a third
            words(frame, "Quer no Android?", t - at, last, X, 180, 118, (CREAM,), step=.008)
            words(frame, "Comente:", t - at - (.45 if at < 31 else .1), last - .45, X, 322, 124, LOGO, step=.010)
        if t < 37.5:
            phone(frame, t)
            if t > 30.6: sign(frame, "Versão Android planejada", (34, 140, 150), X, 955, back_out((t - 30.6) / .2), 48)
        if not 37.5 <= t < 39.1: box(frame, t)


_screens = {}


def phone(frame, t):
    """The game in a phone: a dark case with round corners, a little tilted."""
    i = max(k for k in range(len(PHONE) - 1) if PHONE[k][0] <= t)
    at, shot, into = PHONE[i]
    want = round((into + t - at) * FPS)
    key = "now"
    if _screens.get("shot") != shot or want < _screens["n"]:
        if _screens.get("pipe"): _screens["pipe"].kill()
        _screens.update(shot=shot, n=want - 1, pipe=subprocess.Popen(["ffmpeg", "-v", "error", "-i", str(RAW / f"{shot}.mkv"), "-vf", f"trim=start_frame={want}", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], stdout=subprocess.PIPE))
    while _screens["n"] < want:
        b = _screens["pipe"].stdout.read(1600 * 720 * 3)
        if len(b) == 1600 * 720 * 3: _screens[key] = b
        _screens["n"] += 1
    w, h, e = 940, 423, 24
    screen = Image.frombytes("RGB", (1600, 720), _screens[key]).resize((w, h), Image.LANCZOS)
    im = Image.new("RGBA", (w + e * 2, h + e * 2 + 14), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rounded_rectangle((0, 14, im.width - 1, im.height - 1), 66, fill=(20, 10, 24, 255)); d.rounded_rectangle((0, 0, im.width - 1, im.height - 15), 66, fill=INK + (255,))
    d.rounded_rectangle((6, 6, im.width - 7, im.height - 21), 60, outline=(120, 92, 130, 255), width=4)
    mask = Image.new("L", (w, h), 0); ImageDraw.Draw(mask).rounded_rectangle((0, 0, w - 1, h - 1), 42, fill=255)
    im.paste(screen, (e, e), mask)
    k = back_out((t - 30.0) / .35)
    paste(frame, im, X, 640 + 6 * math.sin(t * 2.1), k, 2.2 * math.sin(t * 1.3))


def box(frame, t):
    """A comment being written, letter by letter, and sent."""
    if t < TYPED - .4: return
    n = min(max(int((t - TYPED) / .09) + 1, 0), len(ASK)) if t >= TYPED else 0
    sent = t >= TYPED + .09 * len(ASK) + .35
    w, h = 840, 150
    im = Image.new("RGBA", (w + 8, h + 14), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rounded_rectangle((0, 10, w + 7, h + 13), 75, fill=INK + (255,)); d.rounded_rectangle((0, 0, w + 7, h + 3), 75, fill=INK + (255,))
    d.rounded_rectangle((7, 7, w, h - 4), 68, fill=CREAM + (255,))
    d.ellipse((24, 22, 130, 128), fill=(255, 138, 101, 255), outline=INK + (255,), width=6)      # somebody
    d.ellipse((58, 40, 96, 78), fill=CREAM + (255,)); d.pieslice((42, 80, 112, 150), 180, 360, fill=CREAM + (255,))
    f = font(TEXT, 62, 700)
    d.text((160, 36), ASK[:n] if n else "Comente aqui...", font=f, fill=(INK if n else (165, 150, 160)) + (255,))
    if not sent and int(t * 3) % 2 == 0: d.rectangle((166 + f.getlength(ASK[:n]) if n else 158, 38, (166 + f.getlength(ASK[:n]) if n else 158) + 5, 112), fill=INK + (255,))
    d.ellipse((w - 124, 20, w - 14, 130), fill=((34, 181, 173) if n else (190, 180, 186)) + (255,), outline=INK + (255,), width=6)
    d.polygon([(w - 88, 48), (w - 88, 102), (w - 40, 75)], fill=CREAM + (255,))
    jump = 1 + (.10 * math.exp(-(t - TYPED - .09 * len(ASK) - .35) / .12) if sent else 0) + (.025 * math.sin((t - 33.5) * 6.3) if sent and t > 33.5 else 0)
    paste(frame, im, X - 20, 1290, back_out((t - (39.1 if t > 39 else TYPED - .4)) / .25) * jump)


yy, xx = np.mgrid[0:H, 0:W]
VIGNETTE = (1 - .24 * np.clip(np.hypot((xx - X) / X, (yy - H / 2) / (H / 2)) - .6, 0, 1) ** 1.5)[..., None].astype(np.float32)
TOP = np.clip((760 - yy) / 620, 0, 1)[..., None].astype(np.float32)
LOW = np.clip((yy - 1180) / 500, 0, 1)[..., None].astype(np.float32)


def read(shot, first, count):
    p = subprocess.Popen(["ffmpeg", "-v", "error", "-i", str(RAW / f"{shot}.mkv"), "-vf", f"trim=start_frame={first}:end_frame={first + count}", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], stdout=subprocess.PIPE)
    while True:
        b = p.stdout.read(W * H * 3)
        if len(b) < W * H * 3: break
        yield np.frombuffer(b, np.uint8).reshape(H, W, 3)
    p.wait()


def mood(t):
    """How dark the picture is, whether letters stand on top and at the bottom, whether it stands back behind the phone, and how white it gets."""
    night = 0.0
    if t < 1.125: night = min(max((t - .8) / .25, 0), 1) * .4          # the shadow falls
    elif t < 3.0: night = .28
    elif t < 4.5: night = .36 + .12 * (t - 3.0) / 1.5
    elif 30.0 <= t < 37.5: night = .35                                # the phone stands before it
    return night, not 4.5 <= t < 6, 6 <= t < 18.75, 30 <= t < 37.5, ((t - 4.25) / .25) ** 2 if 4.25 < t < 4.5 else 0


def lift(t): return 0
def crop(t): return None
def push(t): return .15 * min(t / 1.05, 1) ** 2 if t < 1.125 else 0      # towards the first face


def finish(picture, t, since, how, shot):
    night, top, low, moved, glare = mood(t)
    im = Image.fromarray(picture)
    shake = sum(v * math.exp(-(t - at) / .14) for at, v in HITS.items() if 0 <= t - at < .9)
    zoom = 1 + push(t) + .03 * min(shake, 1.3) + (.08 * math.exp(-since / .07) if how in ("punch", "flash") else 0)
    dx, dy = math.sin(t * 91) * 12 * shake, math.cos(t * 77) * 14 * shake
    if zoom > 1.002:
        zoom += .012 * min(shake, 1); w, h = W / zoom, H / zoom
        x = min(max((W - w) / 2 + dx, 0), W - w); y = min(max((H - h) / 2 + dy, 0), H - h)
        im = im.transform((W, H), Image.AFFINE, (w / W, 0, x, 0, h / H, y), Image.BICUBIC)
    part = crop(t)
    if part: im = im.transform((W, H), Image.AFFINE, (part[2] / W, 0, part[0], 0, part[3] / H, part[1]), Image.BICUBIC)
    up = lift(t)
    if up:                     # a little larger, and its lower part cut away: what matters moves up
        z = 1 + up / H; im = im.transform((W, H), Image.AFFINE, (1 / z, 0, W * (1 - 1 / z) / 2, 0, 1 / z, up / z), Image.BICUBIC)
    if moved: im = im.filter(ImageFilter.GaussianBlur(5))             # behind the phone
    a = np.asarray(im).astype(np.float32)
    if how == "whip" and since < .1:
        reach = int(420 * (1 - since / .1) ** 2)
        if reach > 6: a = sum(np.roll(a, -reach * j // 8, 1) for j in range(9)) / 9
    if shake > .3:
        s = int(6 * shake); a = np.stack([np.roll(a[..., 0], s, 1), a[..., 1], np.roll(a[..., 2], -s, 1)], -1)
    a = CURVE[np.clip(a, 0, 255).astype(np.uint8)] * VIGNETTE
    if night > 0:
        grey = a.mean(2, keepdims=True)
        a = a * (1 - night) + (grey * .45 + a * .55) * np.array([.50, .50, .86], np.float32) * night
    a *= 1 - TOP * top * np.array([.20, .20, .04], np.float32)                    # letters stand on something darker
    if low: a *= 1 - .30 * LOW
    white = {"flash": .8, "fade": .5}.get(how, 0) * math.exp(-since / (.09 if how == "flash" else .2))
    white = max(white, glare)
    if white > .01: a += (255 - a) * min(white, 1) * np.array([1, .97, .9], np.float32)
    frame = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    titles(frame, t)
    return frame


def segment(job):
    """Pictures n0 to n1 of the film out of shot i."""
    i, n0, n1, only = job
    start, shot, into, speed, how = SHOTS[i]
    if only is not None and not only & set(range(n0, n1)): return []
    last = int(float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", RAW / f"{shot}.mkv"], capture_output=True, text=True).stdout) * FPS) - 1
    source = [min(round((into + (n / FPS - start) * speed) * FPS), last) for n in range(n0, n1)]
    pipe = None if only is not None else subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-c:v", "libx264", "-threads", "1", "-preset", "ultrafast", "-qp", "10", "-pix_fmt", "yuv444p", str(OUT / f"part_{NAME[:-4]}_{n0:05d}.mkv")], stdin=subprocess.PIPE)
    frames, now, picture, out = read(shot, source[0], source[-1] - source[0] + 1), source[0] - 1, None, []
    for n, want in zip(range(n0, n1), source):
        while now < want: picture = next(frames, picture); now += 1
        if only is not None and n not in only: continue
        im = finish(picture, n / FPS, n / FPS - start, how, shot)
        if pipe: pipe.stdin.write(im.tobytes())
        else: out.append((n, im.resize((270, 480), Image.LANCZOS)))
    if pipe: pipe.stdin.close(); pipe.wait()
    return out


def jobs(only=None):
    out = []
    for i in range(len(SHOTS) - 1):
        a, b = round(SHOTS[i][0] * FPS), round(SHOTS[i + 1][0] * FPS)
        while a < b: out.append((i, a, min(a + 90, b), only)); a += 90
    return out


# --- Sound -------------------------------------------------------------------------------------------------------
RATE = 48000


def load(name):
    path = next(p for p in (SOUNDS / f"{name}.ogg", SOUNDS / f"{name}.wav") if p.exists())
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "2", "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).copy()


def tools():
    mix = np.zeros((int((LENGTH + 1) * RATE), 2), np.float32)
    def add(sound, at, gain):
        a = max(int(at * RATE), 0); n = min(len(sound), len(mix) - a); mix[a:a + n] += sound[:n] * gain
    def bars(source, first, count, at, gain, cut=0.0):
        """Whole bars of the tune, with a breath of overlap so that nothing clicks."""
        a = int(first * BAR * RATE); lead = int(.012 * RATE) if first else 0; tail = int(.05 * RATE)
        part = source[a - lead:a + int((count * BAR - cut) * RATE) + tail].copy()
        if lead: part[:lead] *= np.linspace(0, 1, lead)[:, None]
        part[-tail:] *= np.linspace(1, 0, tail)[:, None]
        add(part, at - lead / RATE, gain)
    t = np.arange(int(1.4 * RATE)) / RATE
    boom = (np.sin(2 * np.pi * (38 * t + 9 * (1 - np.exp(-t * 14)))) * np.exp(-t * 3.6) * np.minimum(t * 300, 1)).astype(np.float32)[:, None].repeat(2, 1)
    n = int(1.45 * RATE); noise = np.random.default_rng(3).normal(0, 1, (n, 2)); f = np.fft.rfft(noise, axis=0); hz = np.fft.rfftfreq(n, 1 / RATE)[:, None]
    air = np.fft.irfft(f * np.exp(-((np.log2(hz + 1) - 10.3) / 1.1) ** 2), n, axis=0); air /= np.abs(air).max()
    return mix, add, bars, boom, (air * (np.arange(n) / n)[:, None] ** 2.6).astype(np.float32)


def music():
    mix, add, bars, boom, breath = tools()
    calm, fury = load("music_boss"), load("music_boss_fury")
    bars(calm, 0, 3, 0.0, 1.9, .25)
    bars(fury, 8, 16, 4.5, 1.9)
    bars(calm, 40, 1, 28.5, 2.9)
    bars(fury, 54, 10, 30.0, 1.9)
    for at, g in [(1.125, .3), (1.93, .6), (4.5, .60), (6.0, .3), (12.0, .3), (18.75, .45), (24.0, .4), (30.0, .4), (37.5, .55), (43.5, .45)]: add(boom, at, g * .42)
    add(breath, 3.02, .16)                     # before it all begins
    for name, at, g in [("class_pick", .02, .5), ("boss_roar", 1.18, .9), ("boss_slam", 1.93, .9), ("explode_2", 1.95, .5), ("wave_start", 3.0, .5), ("explode_1", 4.5, .35), ("victory", 4.55, .3), ("boss_phase", 18.75, .4), ("ult_together", 24.0, .45),
                        ("ui_ready", 30.05, .4), ("item_rare", TYPED + .09 * len(ASK) + .35, .5), ("ult_tinker", 37.5, .45), ("ult_engineer_crane", 39.0, .35), ("ult_guard_parade", 40.5, .35), ("level_up", 43.5, .35)]: add(load(name), at, g)
    for i in range(8): add(load("map_open"), 6 + .75 * i, .22)
    for i, c in enumerate(CLASSES): add(load(c[4]), 12 + 1.125 * i, .42)
    for i in range(5): add(load("boss_slam"), 18.75 + .75 * i, .5)
    for i in (1, 3, 5, 7): add(load("boss_slam"), 37.5 + .75 * i, .45)
    for i in range(8): add(load("hit_heavy_%d" % (i % 2 + 1)), 22.5 + .1875 * i, .28)
    for i, ch in enumerate(ASK):
        if ch != " ": add(load("ui_click"), TYPED + .09 * i, .30)
    quiet = np.ones(len(mix), np.float32); a, b = int(36.72 * RATE), int(37.44 * RATE)      # a breath before the last act
    quiet[a:b] = .22; quiet[a - 2400:a] = np.linspace(1, .22, 2400); mix *= quiet[:, None]
    add(breath, 36.02, .20); add(load("boss_roar"), 37.52, .8); add(load("explode_1"), 37.5, .5); add(load("boss_slam"), 39.0, .8); add(load("ult_together"), 43.5, .5)
    master(mix)


def master(mix):
    mix = mix[:int(LENGTH * RATE)]
    end = int(.12 * RATE); mix[-end:] *= np.linspace(1, 0, end)[:, None]
    mix = np.tanh(mix * .9) / .95
    with wave.open(str(OUT / f"mix_{NAME[:-4]}.wav"), "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(RATE); w.writeframes((np.clip(mix, -1, 1) * 32000).astype("<i2").tobytes())
    said = subprocess.run(["ffmpeg", "-i", OUT / f"mix_{NAME[:-4]}.wav", "-af", "ebur128", "-f", "null", "-"], capture_output=True, text=True).stderr
    gain = -14.0 - float(said.rsplit("I:", 1)[1].split()[0])      # one gain for all of it: quiet stays quiet
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", OUT / f"mix_{NAME[:-4]}.wav", "-af", "volume=%.2fdB,alimiter=limit=.87:level=false" % gain, "-ar", str(RATE), OUT / f"music_{NAME[:-4]}.wav"], check=True)


def main():
    if "music" in sys.argv: return music()
    if "sheet" in sys.argv:
        a, b = (float(v) for v in (sys.argv[2:4] or (0, 45)))
        only = {n for n in range(12, int(LENGTH * FPS), 45 if b - a > 25 else 22) if a <= n / FPS < b}
        with ProcessPoolExecutor(6) as pool: found = sorted((f for r in pool.map(segment, jobs(only)) for f in r), key=lambda f: f[0])
        across = 10; sheet = Image.new("RGB", (270 * across, 480 * -(-len(found) // across)))
        for j, (n, im) in enumerate(found):
            ImageDraw.Draw(im).text((6, 460), "%.2f" % (n / FPS), fill=(255, 255, 255)); sheet.paste(im, (j % across * 270, j // across * 480))
        sheet.resize((2000, round(sheet.height * 2000 / sheet.width)), Image.LANCZOS).save(OUT / f"sheet_{NAME[:-4]}.jpg", quality=86); return
    if "join" not in sys.argv:
        for old in OUT.glob(f"part_{NAME[:-4]}_*.mkv"): old.unlink()
        with ProcessPoolExecutor(9) as pool: list(pool.map(segment, jobs()))
    if "pictures" in sys.argv: return
    parts = sorted(OUT.glob(f"part_{NAME[:-4]}_*.mkv")); (OUT / f"parts_{NAME[:-4]}.txt").write_text("".join(f"file '{p.name}'\n" for p in parts))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-i", OUT / f"parts_{NAME[:-4]}.txt", "-i", OUT / f"music_{NAME[:-4]}.wav", "-map", "0:v", "-map", "1:a", "-c:v", "libx264", "-preset", "medium", "-crf", "18", "-maxrate", "18M", "-bufsize", "36M", "-pix_fmt", "yuv420p",
                    "-vf", "scale=out_color_matrix=bt709", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-c:a", "aac", "-b:a", "256k", "-movflags", "+faststart", "-t", str(LENGTH), OUT / NAME], check=True)
    for p in parts: p.unlink()


if __name__ == "__main__": main()
