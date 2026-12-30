#!/usr/bin/env python3
"""Cuts the third upright film, 32 seconds: a bot plays the hardest mode ten times. With the tools of short08.py; the music
has 120 beats a minute, a bar is two seconds. Footage: dev/short08_master_peek, whole missions, with a line for every picture.
    tools/trailer/bot08.py [music | sheet [a b]]   -> build/short/PocketRealms-bot.mp4"""
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import short08 as S
from PIL import Image, ImageDraw
from short08 import BLUE, CREAM, GOLD, INK, LOGO, RED, X, back_out, load, logo, paste, plain, sign, words

GREEN = (126, 211, 90)
S.NAME, S.LENGTH, S.BAR = "PocketRealms-bot.mp4", 32.0, 2.0
# where in which film (seconds): the opening, the modes, nine short ones, the last fight and how it ends
OPEN, MODES, LIFE, NINE, TENTH, END = [], [], [], [], [], []
exec((pathlib.Path(__file__).resolve().parents[2] / "build/short/bot_moments.py").read_text())


def titles(frame, t):
    words(frame, "Fiz um bot", t + .3, 2.25, X, 235, 158, LOGO, step=.010)
    words(frame, "pra jogar meu jogo", t + .1, 2.05, X, 385, 112, (CREAM,), step=.008)
    if 2 <= t < 6:
        words(frame, "No modo mais difícil:", t - 2.03, 3.9, X, 190, 100, (CREAM,), step=.006)
        for i, (name, color) in enumerate([("Pauleira", (255, 138, 60)), ("Turbo", (34, 160, 190)), ("Hardcore", (214, 58, 70))]):
            if t >= 2.5 + i * .5: sign(frame, name, color, X, 350 + i * 165, back_out((t - 2.5 - i * .5) / .18), 96, [-2, 2, -1.5][i])
    words(frame, "Uma vida só.", t - 6.03, 1.9, X, 300, 158, (RED,), step=.012)
    if 8 <= t < 26: score(frame, t)
    for i in range(9): words(frame, f"Partida {i + 1}", t - 8 - i, .98, X, 235, 140, (CREAM,), step=.004, pop=.10, leave=.04)
    words(frame, "Partida 10...", t - 17.02, 3.9, X, 235, 140, (GOLD,), step=.014)
    words(frame, "Caiu.", t - 21.6, 2.3, X, 260, 220, (RED,), step=.02)
    words(frame, "9 vitórias", t - 24.03, 1.9, X, 220, 146, (GREEN,), step=.010)
    words(frame, "1 derrota", t - 24.5, 1.45, X, 370, 146, (RED,), step=.010)
    words(frame, "E você, aguenta?", t - 26.03, 9, X, 230, 118, (CREAM,), step=.010)
    words(frame, "Comente", t - 26.7, 9, X, 375, 110, (GOLD,), step=.010)
    if t >= 27: sign(frame, "SIM", (60, 160, 80), X - 175, 545, back_out((t - 27.0) / .2), 120, -3)
    if t >= 27.4: sign(frame, "NÃO", (214, 58, 70), X + 175, 545, back_out((t - 27.4) / .2), 120, 3)
    logo(frame, t - 28.5, 9, X, 1190, 150)
    plain(frame, "o jogo de um dev indie", t - 29.0, 9, X, 1385, 60, CREAM, 700)


def score(frame, t):
    """Ten round lamps: green for a win, red for a loss."""
    r, gap = 34, 84
    for i in range(10):
        done = t >= 8.75 + i if i < 9 else t >= 21.6
        im = Image.new("RGBA", (r * 2 + 10, r * 2 + 16), (0, 0, 0, 0)); d = ImageDraw.Draw(im); m = r * 2 + 9
        d.ellipse((0, 6, m, m + 6), fill=INK + (255,)); d.ellipse((0, 0, m, m), fill=INK + (255,))
        d.ellipse((7, 7, m - 7, m - 7), fill=((GREEN if i < 9 else RED) if done else (98, 80, 110)) + (255,))
        if done and i < 9: d.line([(23, 40), (35, 52), (56, 27)], fill=CREAM + (255,), width=9, joint="curve")
        if done and i == 9: d.line([(26, 26), (52, 52)], fill=CREAM + (255,), width=9); d.line([(52, 26), (26, 52)], fill=CREAM + (255,), width=9)
        since = t - (8.75 + i if i < 9 else 21.6)
        paste(frame, im, X + (i - 4.5) * gap, 385, 1 + (.5 * max(0, 1 - since / .18) if done and since >= 0 else 0))


S.titles, S.push = titles, lambda t: 0
S.mood = lambda t: (.30 if 21.6 <= t < 24 else 0.0, True, t >= 28.4, False, 0)


def music():
    mix, add, bars, boom, breath = S.tools()
    tune, calm = load("music_table_boss_fury"), load("music_table_boss")
    bars(tune, 8, 10, 0.0, 1.9); bars(tune, 18, 1, 20.0, 1.9, .4)
    bars(calm, 0, 1, 22.0, 1.5); bars(tune, 28, 4, 24.0, 1.9)
    for at, g in [(0.0, .2), (6.0, .22), (17.0, .2), (21.6, .28), (26.0, .2)]: add(boom, at, g)
    for i in range(3): add(load("ui_equip"), 2.5 + i * .5, .5)
    for i in range(9): add(load("coin"), 8.75 + i, .5)
    add(load("boss_roar"), 17.0, .6); add(load("defeat"), 21.6, .6); add(load("ui_ready"), 27.0, .4); add(load("ui_ready"), 27.4, .4); add(load("ui_start"), .05, .4)
    S.master(mix)


S.music = music
if __name__ == "__main__": S.main()
