#!/usr/bin/env python3
"""Cuts the second upright film, 30 seconds: which of the six toys would you be? With the tools of short08.py.
    tools/trailer/quiz08.py [music | sheet [a b]]   -> build/short/PocketRealms-quiz.mp4"""
import pathlib
import sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))

import short08 as S
from short08 import CREAM, GOLD, INK, LOGO, X, add_pop as pop, back_out, load, logo, sign, words

HEROES = [("who_1", "u_guard_magnet", 0.0, "Guarda", "protege todo mundo", (110, 200, 255), "ult_guard_magnet"), ("who_2", "u_brawler_punch", 0.0, "Brigão", "bate primeiro, pensa depois", (255, 138, 92), "ult_brawler_punch"),
          ("who_3", "u_tinker_coil", 0.0, "Inventor", "resolve tudo com raio", GOLD, "ult_tinker_coil"), ("who_4", "u_puppet", .2, "Sombra", "luta com a própria sombra", (200, 165, 255), "ult_puppet"),
          ("who_5", "u_engineer_crane", .35, "Engenheiro", "traz um guindaste pra briga", (255, 190, 90), "ult_engineer_crane"), ("who_6", "u_archer_target", .9, "Arqueiro", "acerta de longe", (150, 230, 120), "ult_archer_target")]
EACH, FIRST = 3.0, 3.0
S.NAME, S.LENGTH = "PocketRealms-quiz.mp4", 30.0
S.SHOTS = [(0.0, "choose", 0.0, 1, "flash")]
for i, h in enumerate(HEROES): S.SHOTS += [(FIRST + EACH * i, h[0], .15, 1, "flash"), (FIRST + EACH * i + 1.125, h[1], h[2], 1, "punch")]
END = FIRST + EACH * 6
S.SHOTS += [(END, "choose", .6, .7, "flash"), (END + 4.5, "run_up", .3, 1, "flash"), (30.0, "", 0, 1, "")]
S.HITS = {0.0: .8, END: 1.2, END + 4.5: 1.2, **{FIRST + EACH * i: .8 for i in range(6)}, **{FIRST + EACH * i + 1.125: .7 for i in range(6)}}


def titles(frame, t):
    words(frame, "Qual brinquedo", t + .30, 3.2, X, 235, 126, (CREAM,), step=.010)
    words(frame, "você seria?", t + .10, 3.0, X, 385, 156, LOGO, step=.010)
    for i, (_, _, _, name, line, color, _) in enumerate(HEROES):
        since = t - FIRST - EACH * i
        if -.0 <= since < EACH:
            pop(frame, str(i + 1), since, 175, 300, 210, color)
            words(frame, name, since - .05, EACH - .1, 610, 300, 150 if len(name) < 9 else 122, (color,), step=.010, pop=.16, leave=.06)
            if since > .25: sign(frame, line, color, X, 1330, back_out((since - .25) / .18), 64, ink=INK)
    if t >= END:
        words(frame, "Comente o seu", t - END - .03, 4.45, X, 235, 126, (CREAM,), step=.010)
        words(frame, "número!", t - END - .2, 4.3, X, 385, 170, LOGO, step=.010)
        for i in range(6):                     # each number where its toy stands
            col, row = i % 3, i // 3
            if t < END + 4.5: pop(frame, str(i + 1), t - END - .45 - i * .1, X + (col - 1) * [300, 262][row], [1330, 590][row], 116, HEROES[i][5])
        logo(frame, t - END - 4.5, 9, X, 360, 236)
        if t > END + 5: sign(frame, "um jogo de um dev indie", GOLD, X, 1330, back_out((t - END - 5) / .2), 66, ink=INK)


S.titles = titles
S.mood = lambda t: (0.0, t < END + 4.5, FIRST <= t < END, False, 0)


def music():
    mix, add, bars, boom, breath = S.tools()
    calm, fury = load("music_boss"), load("music_boss_fury")
    bars(fury, 6, 2, 0.0, 1.7)
    bars(fury, 16, 8, 3.0, 1.8)
    bars(fury, 48, 4, 15.0, 1.8)
    bars(fury, 58, 6, 21.0, 1.8)
    for at, g in [(0.0, .2), (END, .22), (END + 4.5, .22)] + [(FIRST + EACH * i, .12) for i in range(6)]: add(boom, at, g)
    for i, h in enumerate(HEROES):
        add(load("class_pick"), FIRST + EACH * i, .45); add(load(h[6]), FIRST + EACH * i + 1.125, .42)
        add(load("ui_click"), END + .45 + i * .1, .35)
    add(load("ui_start"), 0.05, .4); add(load("victory"), END + 4.5, .35)
    S.master(mix)


S.music = music
if __name__ == "__main__": S.main()
