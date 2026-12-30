#!/usr/bin/env python3
"""Cuts the third upright film, 32 seconds: a bot plays the hardest mode ten times. With the tools of short08.py; the music
has 120 beats a minute, a bar is two seconds. Footage: dev/short08_master_peek, ten whole missions, with a line for every picture; tools/trailer/bot_clips.sh cuts the
moments out. What the film says about them is what was filmed: seeds 1 to 10 in this order, the seventh and eighth lost.
    tools/trailer/bot08.py [music | sheet [a b]]   -> build/short/PocketRealms-bot.mp4"""
import json
import math
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import numpy as np
import short08 as S
from PIL import Image, ImageDraw
from short08 import CREAM, GOLD, INK, LOGO, RED, X, back_out, load, paste, sign, words

GREEN = (126, 211, 90)
S.NAME, S.LENGTH, S.BAR = "PocketRealms-bot.mp4", 32.0, 2.0
S.SHOTS = [(0.0, "b_open", 0, 1, "punch"), (2.0, "b_mode1", 0, 1, "flash"), (4.0, "b_mode2", 0, 1, "punch"), (6.0, "b_life", 0, 1, "flash")]
S.SHOTS += [(8.0 + i, f"b_p{i + 1}", .05, 1, "flash" if i == 0 else "punch") for i in range(6)]
S.SHOTS += [(14.0, "b_p7", 0, 1, "flash"), (17.5, "b_p8", 0, 1, "flash"), (20.0, "b_p9", .05, 1, "flash"), (21.0, "b_p10", .05, 1, "punch"), (22.0, "b_score", 0, 1, "flash"),
            (25.0, "b_bot", 0, 1, "punch"), (27.0, "b_end1", 0, 1, "flash"), (28.7, "b_end2", 0, 1, "punch"), (30.4, "b_end3", 0, 1, "punch"), (32.0, "", 0, 1, "")]
FELL = {7: 16.5, 8: 19.1}                  # when it went down, as filmed
BEGAN = [8.0 + i for i in range(6)] + [14.0, 17.5, 20.0, 21.0, 22.0]
S.HITS = {2.0: .7, 6.0: 1.0, 8.0: .8, 16.5: 1.4, 19.1: 1.4, 22.0: 1.0, 25.0: .8, 27.0: 1.0}
HEALTH = json.loads((S.OUT / "bot_health.json").read_text()) if (S.OUT / "bot_health.json").exists() else {}


def titles(frame, t):
    words(frame, "Fiz um bot", t + .4, 2.35, X, 235, 158, LOGO, step=.010)
    words(frame, "pra jogar meu jogo", t + .3, 2.25, X, 385, 112, (CREAM,), step=.006)
    if 2 <= t < 6:
        words(frame, "No modo mais difícil:", t - 2.03, 3.9, X, 200, 100, (CREAM,), step=.004)
        for i, (name, color) in enumerate([("Pauleira", (255, 138, 60)), ("Turbo", (34, 160, 190)), ("Hardcore", (214, 58, 70))]):
            if t >= 2.4 + i * .5: sign(frame, name, color, X, 355 + i * 165, back_out((t - 2.4 - i * .5) / .18), 96, [-2, 2, -1.5][i])
    words(frame, "Uma vida só.", t - 6.03, 1.9, X, 300, 158, (RED,), step=.012)
    if t < 2 or 14 <= t < 20: marker(frame, t)
    if 8 <= t < 22: health(frame, t)
    if 8 <= t < 25: score(frame, t)
    for i in range(10):
        a, b = BEGAN[i], FELL.get(i + 1, BEGAN[i + 1])
        words(frame, f"Partida {i + 1}", t - a, b - a - .02, X, 235, 146, (CREAM,), step=.003, pop=.10, leave=.04)
    words(frame, "Caiu!", t - 16.5, .98, X, 235, 190, (RED,), step=.012, pop=.12)
    words(frame, "Caiu de novo!", t - 19.1, .88, X, 235, 146, (RED,), step=.006, pop=.10)
    words(frame, "8 vitórias", t - 22.03, 2.9, X, 225, 146, (GREEN,), step=.008)
    words(frame, "2 derrotas", t - 22.9, 2.0, X, 515, 130, (RED,), step=.008)
    words(frame, "E olha que ele", t - 25.03, 1.9, X, 235, 116, (CREAM,), step=.006)
    words(frame, "joga BEM.", t - 25.4, 1.55, X, 385, 156, (GOLD,), step=.010)
    words(frame, "E você, aguenta?", t - 27.03, 9, X, 200, 118, (CREAM,), step=.008)
    words(frame, "Comente:", t - 27.4, 9, X, 335, 104, (GOLD,), step=.008)
    if t >= 27.7: sign(frame, "SIM", (60, 160, 80), X - 225, 505, back_out((t - 27.7) / .2) * beat(t, 0), 116, -3)
    if t >= 27.95: sign(frame, "NÃO", (214, 58, 70), X + 225, 505, back_out((t - 27.95) / .2) * beat(t, 1), 116, 3)
    words(frame, "Pocket Realms", t - 28.7, 9, X - 30, 1250, 124, LOGO, step=.008)
    if t > 29.1: sign(frame, "sou um dev indie", GOLD, X - 30, 1385, back_out((t - 29.1) / .2), 80, ink=INK)


def beat(t, which): return 1 + (.09 * math.exp(-(t % .5) * 6) if t > 28.5 and int(t * 2) % 2 == which else 0)


ZOOM = 1.28
def spot(t):
    """Which clip, and where in it the bot's head is, 0 to 1."""
    clip, a = ("b_open", 0.0) if t < 2 else ("b_p7", 14.0) if 14 <= t < 17.5 else ("b_p8", 17.5) if 17.5 <= t < 20 else ("", 0)
    now = HEALTH.get(clip + "_at", []); i = int((t - a) * 30)
    if not now: return clip, None
    near = now[max(0, i - 3):i + 4] or now[-1:]                # the arrow doesn't tremble
    return clip, (sum(p[0] for p in near) / len(near), sum(p[1] for p in near) / len(near))


def crop(t):
    """Closer to the bot in the two fights it loses: x, y of the corner and the size of the part that is shown."""
    clip, at = spot(t)
    if clip not in ("b_p7", "b_p8") or not at: return None
    w, h = S.W / ZOOM, S.H / ZOOM
    return min(max(at[0] * S.W - w / 2, 0), S.W - w), min(max(at[1] * S.H - h * .52, 0), S.H - h), w, h


def marker(frame, t):
    clip, at = spot(t)
    if not at: return
    x, y = at[0] * S.W, at[1] * S.H; part = crop(t)
    if part: x, y = (x - part[0]) * ZOOM, (y - part[1]) * ZOOM
    y = max(y - 30, 640 if t < 14 else 700); k = back_out((t - (.0 if t < 2 else 14.0 if t < 17.5 else 17.5) + .2) / .2)
    sign(frame, "BOT", (34, 160, 190), x, y - 118 + 8 * math.sin(t * 9), k, 62)
    im = Image.new("RGBA", (90, 60), (0, 0, 0, 0)); d = ImageDraw.Draw(im); d.polygon([(4, 4), (86, 4), (45, 56)], fill=INK + (255,)); d.polygon([(22, 8), (68, 8), (45, 38)], fill=(34, 160, 190, 255))
    paste(frame, im, x, y - 46 + 8 * math.sin(t * 9), k)


def health(frame, t):
    """The bot's own health at this very picture, from the notes of the film."""
    i = max(k for k in range(10) if BEGAN[k] <= t); now = HEALTH.get(f"b_p{i + 1}", [])
    if not now: return
    v = now[min(int((t - BEGAN[i]) * 30), len(now) - 1)]; w, h = 620, 58
    im = Image.new("RGBA", (w, h + 6), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rounded_rectangle((0, 6, w - 1, h + 5), 28, fill=INK + (255,)); d.rounded_rectangle((0, 0, w - 1, h - 1), 28, fill=INK + (255,)); d.rounded_rectangle((8, 8, w - 9, h - 9), 20, fill=(98, 80, 110, 255))
    if v > .01: d.rounded_rectangle((8, 8, 8 + max(42, (w - 17) * v), h - 9), 20, fill=(GREEN if v > .5 else GOLD if v > .25 else RED) + (255,))
    paste(frame, im, X, 492, 1 + (.05 * math.sin(t * 22) if v < .3 else 0))


def score(frame, t):
    """Ten round lamps: green for a win, red for a loss."""
    r, gap = 38, 92
    for i in range(10):
        lost = i + 1 in FELL; at = FELL.get(i + 1, BEGAN[i + 1] - .3); done = t >= at
        im = Image.new("RGBA", (r * 2 + 10, r * 2 + 16), (0, 0, 0, 0)); d = ImageDraw.Draw(im); m = r * 2 + 9; c = m / 2
        d.ellipse((0, 6, m, m + 6), fill=INK + (255,)); d.ellipse((0, 0, m, m), fill=INK + (255,))
        d.ellipse((7, 7, m - 7, m - 7), fill=((RED if lost else GREEN) if done else (98, 80, 110)) + (255,))
        if done and not lost: d.line([(c - 18, c + 1), (c - 5, c + 14), (c + 18, c - 13)], fill=CREAM + (255,), width=10, joint="curve")
        if done and lost: d.line([(c - 14, c - 14), (c + 14, c + 14)], fill=CREAM + (255,), width=10); d.line([(c + 14, c - 14), (c - 14, c + 14)], fill=CREAM + (255,), width=10)
        paste(frame, im, X + (i - 4.5) * gap, 385, 1 + (.6 * max(0, 1 - (t - at) / .2) if done else 0))


S.titles, S.push, S.crop = titles, lambda t: 0, crop
S.mood = lambda t: (.45 if 16.5 <= t < 17.5 or 19.1 <= t < 20 else 0.0, True, t >= 28.7, False, 0)


def music():
    mix, add, bars, boom, breath = S.tools()
    tune = load("music_table_boss_fury")
    bars(tune, 8, 11, 0.0, 1.9); bars(tune, 27, 5, 22.0, 1.9)
    quiet = np.ones((len(mix), 1), np.float32)      # it holds its breath when the bot goes down
    for a, b in ((16.5, 17.45), (19.1, 19.92)): quiet[int(a * S.RATE):int(b * S.RATE)] = .16
    mix *= quiet
    for at, g in [(0.0, .2), (6.0, .22), (16.5, .32), (19.1, .32), (22.0, .2), (27.0, .22)]: add(boom, at, g)
    for i in range(3): add(load("ui_equip"), 2.4 + i * .5, .5)
    for i in range(10):
        if i + 1 not in FELL: add(load("coin"), BEGAN[i + 1] - .3, .5)
    for at in FELL.values(): add(load("down"), at, .8); add(load("boss_slam"), at, .6)
    add(load("victory"), 22.0, .35); add(load("ui_ready"), 27.7, .4); add(load("ui_ready"), 27.95, .4); add(load("ui_start"), .05, .4)
    S.master(mix)


S.music = music
if __name__ == "__main__": S.main()
