#!/usr/bin/env python3
"""Cuts the 0.5.0 trailer, with the tools of edit.py.
    SCENE=trailer05_peek tools/trailer/film stall forest haunted future frozen desert; SCENE=trailer05_peek ONLY=end tools/trailer/film shop
    tools/trailer/music05.py build/trailer/music05.wav
    tools/trailer/edit05.py [sheet]"""
import edit as E
from edit import CREAM, GOLD, H, INK, LOGO, TITLE, W, back_out, font, logo, paste, plain, words
from PIL import Image, ImageDraw

E.VERSION, E.LENGTH, E.MUSIC = "0.5.0", 45.6, "music05.wav"
ICE, SAND = (170, 226, 255), (255, 205, 110)

E.CUT = [(at, "", shot, into, speed, how) for at, shot, into, speed, how in [
    (0.0, "n_closed", 0.1, 1.0, "fade"), (2.4, "n_bell", 0.0, 1.0, "cut"),
    (6.0, "n_stall", 0.2, 1.0, "flash"), (7.2, "n_buy", 0.0, 1.0, "cut"), (8.4, "n_crate", 0.70, 1.0, "cut"), (10.8, "n_mirror", 0.08, 1.0, "punch"),
    (13.2, "n_drum", 0.5, 1.0, "flash"), (13.8, "n_moth", 0.5, 1.0, "punch"), (14.4, "n_claw", 0.6, 1.0, "punch"), (15.0, "n_chef", 0.5, 1.0, "punch"), (15.6, "n_straw", 0.5, 1.0, "punch"), (16.2, "n_juke", 0.6, 1.0, "punch"),
    (16.8, "n_ult_a", 0.35, 1.0, "punch"), (18.0, "n_frozen_fly", 0.4, 1.6, "flash"), (19.2, "n_frozen_foes", 0.4, 1.0, "punch"), (19.8, "n_yeti", 0.5, 1.0, "punch"),
    (20.4, "n_desert_fly", 0.4, 1.6, "whip"), (21.6, "n_desert_foes", 0.4, 1.0, "punch"), (22.2, "n_genie", 0.6, 1.0, "punch"),
    (22.8, "n_hold", 1.0, 1.0, "flash"), (26.4, "n_hold", 4.62, 1.0, "flash"), (27.0, "n_ult_b", 0.3, 1.0, "punch"), (28.2, "n_ult_c", 0.3, 1.0, "punch"), (29.4, "n_ult_c", 1.75, 1.0, "punch"),
    (30.0, "n_rain", 0.2, 1.0, "whip"), (31.2, "party", 1.0, 1.0, "flash"), (32.4, "n_dance", 0.6, 1.0, "whip"), (33.6, "n_desert_fight", 0.3, 1.0, "punch"), (34.2, "n_moth", 1.0, 1.0, "punch"), (34.8, "n_charge", 0.4, 1.0, "punch"),
    (36.0, "end", 0.15, 1.0, "flash"), (40.8, "n_dark", 0.0, 1.0, "fade"), (45.6, "", 0, 1, "")]]
E.HITS = {6.0: .5, 9.6: .7, 13.2: 1.0, 18.0: .8, 22.8: 1.25, 26.4: 1.2, 28.8: .6, 31.2: .9, 33.6: .7, 36.0: 1.1}


def tic(frame, text, t, last):
    plain(frame, text, t, last, W / 2, 972, 58, CREAM, 500, 8, .3)


def titles(frame, t):
    tic(frame, "“Oh. You're back.”", t - 4.5, 1.45)
    tic(frame, "“Fine. The shop is open.”", t - 6.25, 2.0)
    tic(frame, "“No refunds for what's inside.”", t - 8.5, 2.2)
    words(frame, "25 new looks", t - 10.9, 2.25, W / 2, 925, 138, LOGO)
    words(frame, "15 new bosses", t - 13.3, 3.4, W / 2, 925, 138, (GOLD,))
    words(frame, "15 ultimates", t - 16.85, 1.1, W / 2, 925, 138, (CREAM,), step=.010, pop=.16)
    words(frame, "Frozen Music Box", t - 18.1, 2.25, W / 2, 925, 124, (ICE,), step=.012)
    words(frame, "Sandbox Desert", t - 20.5, 2.25, W / 2, 925, 124, (SAND,), step=.012)
    words(frame, "Team combos", t - 28.25, 1.7, W / 2, 925, 138, ((127, 232, 245),), step=.010)
    words(frame, "Surprises", t - 30.05, 1.1, W / 2, 925, 138, (GOLD,), step=.010)
    words(frame, "Up to 6 friends", t - 31.25, 1.1, W / 2, 800, 138, (CREAM,), step=.010)
    words(frame, "Nine emotes", t - 32.45, 1.1, W / 2, 925, 138, LOGO, step=.010)
    out = 4.75
    logo(frame, t - 36.0, out, W / 2, 205, 190)
    e = t - 36.5
    if 0 < e < out - .5:                          # a sign for the version
        k = back_out(e / .25); f = font(TITLE, 60); s = "Update 0.5.0"; w = int(f.getlength(s))
        im = Image.new("RGBA", (w + 110, 122), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
        d.rounded_rectangle((4, 10, w + 105, 120), 34, fill=INK + (255,)); d.rounded_rectangle((4, 2, w + 105, 110), 34, fill=INK + (255,))
        d.rounded_rectangle((12, 10, w + 97, 102), 27, fill=(34, 181, 173, 255)); d.text((55, 21), s, font=f, fill=CREAM + (255,))
        paste(frame, im, W / 2, 470, k)
    plain(frame, "github.com/kaguya-dev/pocket-realms", t - 36.85, out - .85, W / 2, 590, 60, GOLD, 700)
    plain(frame, "Windows  ·  Linux  ·  Android     Everyone on the same network", t - 37.05, out - 1.05, W / 2, 672, 40)
    plain(frame, "Shot entirely in the real game, with its real-time graphics.", t - 37.25, out - 1.25, W / 2, 1032, 42, CREAM, 600)
    tic(frame, "“…don't let him wind it…”", t - 42.0, 2.2)


def dark(t):
    """How far the picture is dimmed, 0..1, and the bars of the cinema format."""
    if t < 5.9: return min(t / .8, 1), 1.0
    if t < 6.2: return 1, max(0, 1 - (t - 5.9) / .3)
    if t >= 40.8: return min((t - 40.8) / .5, 1), 1.0
    return 1, 0


def last(frame, t):
    if 40.4 < t < 40.8: return Image.blend(frame, Image.new("RGB", (W, H)), (t - 40.4) / .4)
    return Image.new("RGB", (W, H)) if t >= 44.4 else frame       # one last tick, and out


E.titles, E.dark, E.last = titles, dark, last
if __name__ == "__main__": E.main()
