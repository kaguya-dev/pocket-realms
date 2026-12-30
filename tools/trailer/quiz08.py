#!/usr/bin/env python3
"""Cuts the second upright film, 27 seconds: which of the six toys would you be? With the tools of short08.py.
    tools/trailer/quiz08.py [music | sheet [a b]]   -> build/short/PocketRealms-quiz.mp4"""
import math
import pathlib
import subprocess
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import short08 as S
from PIL import Image, ImageDraw
from short08 import CREAM, GOLD, INK, LOGO, X, add_pop as pop, back_out, load, paste, plate, sign, words

# portrait, power, where the power starts, when it hits, name, what it does
HEROES = [("who_1", "u_guard_magnet", 0.0, .5, "Guarda", ("puxa a briga", "toda pra si"), (110, 200, 255), "ult_guard_magnet"), ("who_2", "u_brawler_punch", 0.0, .35, "Brigão", ("bate primeiro,", "pensa depois"), (255, 138, 92), "ult_brawler_punch"),
          ("who_3", "u_tinker_coil", 0.0, 1.2, "Inventor", ("resolve tudo", "com raio"), GOLD, "ult_tinker_coil"), ("who_4", "u_puppet", 0.0, .3, "Sombra", ("tem um time", "de sombras"), (200, 165, 255), "ult_puppet"),
          ("who_5", "u_engineer_crane", .2, 1.4, "Engenheiro", ("traz um guindaste", "pra briga"), (255, 190, 90), "ult_engineer_crane"), ("who_6", "u_archer_target", .3, 1.0, "Arqueiro", ("mira sempre", "no mais forte"), (150, 230, 120), "ult_archer_target")]
EACH, FIRST, FACE = 3.0, 3.0, .75
END = FIRST + EACH * 6
S.NAME, S.LENGTH = "PocketRealms-quiz.mp4", 27.0
S.SHOTS = [(n * .5, HEROES[i][1], HEROES[i][3], 1, "punch") for n, i in enumerate((0, 1, 5))] + [(1.5, "choose", .1, 1, "flash")]
for i, h in enumerate(HEROES): S.SHOTS += [(FIRST + EACH * i, h[0], .3, 1, "flash"), (FIRST + EACH * i + FACE, h[1], h[2], .6 if i == 3 else 1, "punch")]
S.SHOTS += [(END, "choose", .3, .75, "flash"), (S.LENGTH, "", 0, 1, "")]
S.HITS = {**{i * .5: .6 for i in range(1, 3)}, 1.5: 1.0, END: 1.2, **{FIRST + EACH * i: .8 for i in range(6)}, **{FIRST + EACH * i + FACE: .8 for i in range(6)}}


def titles(frame, t):
    words(frame, "Qual brinquedo", t + .6, 3.55, X, 235, 126, (CREAM,), step=.010)
    words(frame, "você seria?", t + .6, 3.55, X, 385, 156, LOGO, step=.010)
    if 1.5 <= t < FIRST:
        for i in range(6): pop(frame, str(i + 1), t - 1.6 - i * .11, X + (i % 3 - 1) * [300, 262][i // 3], [1330, 590][i // 3], 120, HEROES[i][6])
    if 2.1 <= t < FIRST: sign(frame, "Comenta seu número!", GOLD, X, 1475, back_out((t - 2.1) / .18), 74, ink=INK)
    for i, (_, _, _, _, name, line, color, _) in enumerate(HEROES):
        since = t - FIRST - EACH * i
        if 0 <= since < EACH:
            pop(frame, str(i + 1), since + .05, 175, 300, 210, color)
            words(frame, name, since, EACH - .04, 610, 300, 150 if len(name) < 9 else 122, (color,), step=.006, pop=.14, leave=.05)
            plate(frame, line, color, X - 20, 1345, back_out((since - .2) / .18), 88)
    if t >= END:
        words(frame, "Qual é o seu?", t - END + .1, 9, X, 180, 124, (CREAM,), step=.006)
        words(frame, "Comenta seu número!", t - END - .15, 9, X, 318, 100, LOGO, step=.006)
        grid(frame, t - END)
        words(frame, "Pocket Realms", t - END - .9, 9, X - 45, 1300, 104, LOGO, step=.008)
        if t > END + 1.3: sign(frame, "um jogo de um dev indie", GOLD, X - 45, 1408, back_out((t - END - 1.3) / .2), 48, ink=INK)


CW, CH = 290, 376
_cells = {}


def grid(frame, t):
    """All six as moving pictures, with number and name."""
    for i, h in enumerate(HEROES):
        if i not in _cells:
            raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(S.RAW / f"{h[0]}.mkv"), "-vf", f"fps=30,crop=900:1118:90:430,scale={CW}:{CH}:flags=lanczos", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], capture_output=True).stdout
            size = CW * CH * 3; _cells[i] = [raw[k:k + size] for k in range(0, len(raw) - size + 1, size)]
        film = _cells[i]; n = int((t + i * .13) * 30) % (2 * len(film) - 2); n = min(n, 2 * len(film) - 2 - n)
        im = Image.new("RGBA", (CW + 20, CH + 26), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
        d.rounded_rectangle((0, 6, CW + 19, CH + 25), 44, fill=INK + (255,)); d.rounded_rectangle((0, 0, CW + 19, CH + 19), 44, fill=INK + (255,)); d.rounded_rectangle((5, 5, CW + 14, CH + 14), 40, fill=h[6] + (255,))
        mask = Image.new("L", (CW - 6, CH - 6), 0); ImageDraw.Draw(mask).rounded_rectangle((0, 0, CW - 7, CH - 7), 32, fill=255)
        im.paste(Image.frombytes("RGB", (CW, CH), film[n]).crop((3, 3, CW - 3, CH - 3)), (13, 13), mask)
        cx, cy = X - 45 + (i % 3 - 1) * 316, 615 + (i // 3) * 408
        k = back_out((t - .05 - i * .07) / .22)
        beat = (t - 1.5) / .375                  # they take turns, one a beat
        if beat > 0 and int(beat) % 6 == i: k *= 1 + .09 * math.exp(-(beat % 1) * 2.5)
        paste(frame, im, cx, cy, k)
        if k > .5:
            pop(frame, str(i + 1), t - .15 - i * .07, cx - 98, cy - 140, 100, h[6])
            words(frame, h[4], t - .2 - i * .07, 99, cx, cy + 148, 58 if len(h[4]) < 9 else 49, (CREAM,), step=.004)


def lift(t):
    i = int((t - FIRST) // EACH)
    if not 0 <= i < 6: return 0
    return 200 if t - FIRST - EACH * i < FACE else [90, 200, 200, 120, 90, 0][i]


S.titles, S.lift, S.push = titles, lift, lambda t: 0
S.mood = lambda t: (.30 if t >= END else 0.0, True, FIRST <= t < END, t >= END, 0)


def music():
    mix, add, bars, boom, breath = S.tools()
    fury = load("music_boss_fury")
    bars(fury, 6, 2, 0.0, 1.9); bars(fury, 16, 8, 3.0, 1.9); bars(fury, 48, 4, 15.0, 1.9); bars(fury, 60, 4, 21.0, 1.9)
    for at, g in [(0.0, .2), (1.5, .2), (END, .24)] + [(FIRST + EACH * i, .12) for i in range(6)]: add(boom, at, g)
    for i, h in enumerate(HEROES):
        add(load("hit_heavy_%d" % (i % 2 + 1)), i * .5, .4 if i < 3 else 0)
        add(load("class_pick"), FIRST + EACH * i, .45); add(load(h[7]), FIRST + EACH * i + FACE, .42); add(load("ui_click"), END + .1 + i * .07, .35)
    add(load("ui_start"), 1.5, .4); add(load("victory"), END + .9, .3)
    S.master(mix)


S.music = music
if __name__ == "__main__": S.main()
