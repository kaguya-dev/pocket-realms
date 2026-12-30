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
from short08 import CREAM, GOLD, INK, LOGO, RED, TEXT, X, back_out, font, load, paste, sign, words

GREEN = (126, 211, 90)
S.NAME, S.LENGTH, S.BAR = "PocketRealms-bot.mp4", 32.0, 2.0
S.SHOTS = [(0.0, "b_open", 0, 1, "punch"), (2.0, "b_mode1", 0, 1, "flash"), (4.0, "b_mode2", 0, 1, "flash")]
S.SHOTS += [(6.0 + i, f"b_p{i + 1}", .05, 1, "flash" if i == 0 else "punch") for i in range(6)]
S.SHOTS += [(12.0, "b_p7a", 0, 1, "flash"), (13.2, "b_p7b", 0, 1, "punch"), (14.4, "b_p7c", 0, 1, "punch"), (16.0, "b_p8a", 0, 1, "flash"), (17.0, "b_p8b", 0, 1, "punch"), (20.0, "b_p9", .05, 1, "flash"), (21.0, "b_p10", .05, 1, "punch"), (22.0, "b_score", 0, 1, "flash"),
            (25.0, "b_bot", 0, 1, "punch"), (27.0, "b_end1", 0, 1, "flash"), (28.7, "b_end2", 0, 1, "punch"), (30.4, "b_end3", 0, 1, "punch"), (32.0, "", 0, 1, "")]
FELL = {7: 15.0, 8: 18.9}                  # when it went down, as filmed
BEGAN = [6.0 + i for i in range(6)] + [12.0, 16.0, 20.0, 21.0, 22.0]
S.HITS = {2.0: .7, 4.0: .9, 6.0: .8, 15.0: 1.4, 18.9: 1.4, 22.0: 1.0, 25.0: .8, 27.0: 1.0}
HEALTH = json.loads((S.OUT / "bot_health.json").read_text()) if (S.OUT / "bot_health.json").exists() else {}


def titles(frame, t):
    words(frame, "Fiz um bot", t + .4, 2.35, X, 235, 158, LOGO, step=.010)
    words(frame, "pra jogar meu jogo", t + .3, 2.25, X, 385, 112, (CREAM,), step=.006)
    if 2 <= t < 6:
        words(frame, "No modo mais difícil:", t - 2.03, 3.9, X, 200, 100, (CREAM,), step=.004)
        for i, (name, color) in enumerate([("Pauleira", (255, 138, 60)), ("Turbo", (34, 160, 190)), ("Hardcore", (214, 58, 70))]):
            if t >= 2.4 + i * .5: sign(frame, name, color, X, 355 + i * 165, back_out((t - 2.4 - i * .5) / .18), 96, [-2, 2, -1.5][i])
    if 4 <= t < 6: sign(frame, "e uma vida só.", INK, X, 870, back_out((t - 4.05) / .18), 104, 1.5, RED)
    marker(frame, t)
    if 6 <= t < 22: health(frame, t)
    if 6 <= t < 25: score(frame, t)
    for i in range(10):
        a, b = BEGAN[i], FELL.get(i + 1, BEGAN[i + 1])
        words(frame, f"Partida {i + 1}", t - a, b - a - .02, X, 235, 146, (CREAM,), step=.003, pop=.10, leave=.04)
    words(frame, "Caiu!", t - 15.0, .98, X, 235, 190, (RED,), step=.012, pop=.12)
    words(frame, "Caiu de novo!", t - 18.9, 1.07, X, 235, 146, (RED,), step=.006, pop=.10)
    words(frame, "8 vitórias", t - 22.03, 2.9, X, 225, 146, (GREEN,), step=.008)
    words(frame, "2 derrotas", t - 22.9, 2.0, X, 515, 130, (RED,), step=.008)
    words(frame, "E olha que ele", t - 25.03, 1.9, X, 235, 116, (CREAM,), step=.006)
    words(frame, "joga BEM.", t - 25.4, 1.55, X, 385, 156, (GOLD,), step=.010)
    words(frame, "Você aguentaria", t - 27.03, 9, X, 160, 118, (CREAM,), step=.006)
    words(frame, "esse modo?", t - 27.2, 9, X, 285, 122, LOGO, step=.006)
    words(frame, "Comente:", t - 27.45, 9, X, 405, 104, (GOLD,), step=.006)
    if t >= 27.7: sign(frame, "SIM", (60, 160, 80), X - 225, 555, back_out((t - 27.7) / .2) * beat(t, 0), 116, -3)
    if t >= 27.95: sign(frame, "NÃO", (214, 58, 70), X + 225, 555, back_out((t - 27.95) / .2) * beat(t, 1), 116, 3)
    words(frame, "Pocket Realms", t - 28.7, 9, X - 30, 1250, 124, LOGO, step=.008)
    if t > 29.1: sign(frame, "sou um dev indie", GOLD, X - 30, 1400, back_out((t - 29.1) / .2), 80, ink=INK)


def beat(t, which): return 1 + (.09 * math.exp(-(t % .5) * 6) if t > 28.5 and int(t * 2) % 2 == which else 0)


def spot(t):
    """Where the bot's head is on the screen, 0 to 1."""
    start, clip, into = [x[:3] for x in S.SHOTS if x[0] <= t][-1]
    now = HEALTH.get(clip + "_at", []); i = int((t - start + into) * 30)
    near = now[max(0, i - 3):i + 4] or now[-1:]                # the arrow doesn't tremble
    return (sum(p[0] for p in near) / len(near), sum(p[1] for p in near) / len(near)) if near else None


def marker(frame, t):
    at = spot(t)
    if not at or not 0 < at[0] < 1 or not 0 < at[1] < 1: return
    x, y = min(max(at[0] * S.W, 110), S.W - 110), at[1] * S.H; top = 560 if t < 2 else 1090 if t < 6 else 690 if t < 22 else 760
    if y - 150 < top:                                           # there the big letters are
        if not 12 <= t < 20: return
        y = top + 150
    sign(frame, "BOT", (34, 160, 190), x, y - 120 + 8 * math.sin(t * 9), 1, 62 if 12 <= t < 20 or t < 2 else 46)
    im = Image.new("RGBA", (90, 60), (0, 0, 0, 0)); d = ImageDraw.Draw(im); d.polygon([(4, 4), (86, 4), (45, 56)], fill=INK + (255,)); d.polygon([(22, 8), (68, 8), (45, 38)], fill=(34, 160, 190, 255))
    paste(frame, im, x, y - 48 + 8 * math.sin(t * 9), 1)


def health(frame, t):
    """The bot's own health at this very picture, from the notes of the film."""
    start, clip, into = [x[:3] for x in S.SHOTS if x[0] <= t][-1]; now = HEALTH.get(clip, [])
    if not now: return
    v = now[min(int((t - start + into) * 30), len(now) - 1)]; w, h = 660, 74
    im = Image.new("RGBA", (w, h + 6), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rounded_rectangle((0, 6, w - 1, h + 5), 28, fill=INK + (255,)); d.rounded_rectangle((0, 0, w - 1, h - 1), 28, fill=INK + (255,)); d.rounded_rectangle((8, 8, w - 9, h - 9), 20, fill=(98, 80, 110, 255))
    if v > .01: d.rounded_rectangle((8, 8, 8 + max(42, (w - 17) * v), h - 9), 20, fill=(GREEN if v > .5 else GOLD if v > .25 else RED) + (255,))
    d.text((w / 2, h / 2), "vida do bot", font=font(TEXT, 46, 700), fill=CREAM + (255,), anchor="mm", stroke_width=5, stroke_fill=INK + (255,))
    paste(frame, im, X, 500, 1 + (.05 * math.sin(t * 22) if v < .3 else 0))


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


S.titles, S.push = titles, lambda t: 0
S.mood = lambda t: (.45 if 15 <= t < 16 or 18.9 <= t < 20 else 0.0, True, t >= 28.7, False, 0)


def music():
    mix, add, bars, boom, breath = S.tools()
    tune = load("music_table_boss_fury")
    bars(tune, 8, 11, 0.0, 1.9); bars(tune, 27, 5, 22.0, 1.9)
    quiet = np.ones((len(mix), 1), np.float32)      # it holds its breath when the bot goes down
    for a, b in ((15.0, 15.95), (18.9, 19.92)): quiet[int(a * S.RATE):int(b * S.RATE)] = .16
    mix *= quiet
    for at, g in [(0.0, .2), (4.0, .22), (15.0, .32), (18.9, .32), (22.0, .2), (27.0, .22)]: add(boom, at, g)
    for i in range(3): add(load("ui_equip"), 2.4 + i * .5, .5)
    for i in range(10):
        if i + 1 not in FELL: add(load("coin"), BEGAN[i + 1] - .3, .5)
    for at in FELL.values(): add(load("down"), at, .8); add(load("boss_slam"), at, .6)
    add(load("victory"), 22.0, .35); add(load("ui_ready"), 27.7, .4); add(load("ui_ready"), 27.95, .4); add(load("ui_start"), .05, .4)
    S.master(mix)


S.music = music
if __name__ == "__main__": S.main()
