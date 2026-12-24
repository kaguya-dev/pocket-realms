#!/usr/bin/env python3
"""Composes the trailer's music: 40 s, 120 beats a minute, E minor to E major. Needs numpy.
    tools/trailer/music.py out.wav
Warm and big rather than harsh:
the top end is rolled off and nothing is clipped."""
from band import *

BEAT = 0.5


def beat(b): return b * BEAT


# --- 0-4 s: a dark toy shop, a music box and a key --------------------------------------------
tune = [(0, "B5"), (1, "E5"), (1.5, "G5"), (2, "F#5"), (3, "D5"), (3.5, "E5"), (4, "G5"), (5, "B5"), (5.5, "E6"), (6, "D#6"), (7, "B5")]
for b, n in tune: put("music", .15 + beat(b) * .97, musicbox(n), .20, rng.uniform(-.25, .25), .8)
put("music", 0, strings("E2", 4.1, 500, 1.5, .4) + .6 * strings("B2", 4.1, 600, 1.8, .4), .22, 0, .5)
ratchet(.75, 26, .115, .035, .10)
put("fx", 2.0, riser(2.0), .20, 0, .3)

# --- 4-8 s: the drop, down into the globe ---------------------------------------------------------
CH = {"Em": ("E2", ["E3", "B3", "E4", "G4"]), "C": ("C2", ["C3", "G3", "E4", "G4"]), "G": ("G1", ["G2", "D3", "D4", "B4"]), "D": ("D2", ["D3", "A3", "D4", "F#4"]),
      "Am": ("A1", ["A2", "E3", "C4", "E4"]), "B": ("B1", ["B2", "F#3", "D#4", "F#4"]), "E": ("E2", ["E3", "B3", "E4", "G#4"]), "A": ("A1", ["A2", "E3", "C#4", "E4"])}


def bed(at, name, beats, vol=1.0, with_choir=True):
    root, notes = CH[name]
    d = beat(beats)
    for i, n in enumerate(notes):
        put("music", at, strings(n, d + .15), .105 * vol, [-.6, .5, -.25, .35][i], .35)
        if with_choir and i > 1: put("music", at, choir(n, d + .2), .14 * vol, [0, 0, -.5, .5][i], .6)
    s = saws(hz(root), d + .05, 3, .004, 8)
    put("music", at, spectrum(s, low(420)) * env(d + .05, .01, .08), .13 * vol)
    t = t_(d); put("music", at, np.sin(2 * np.pi * hz(root) * t) * env(d, .01, .08), .07 * vol)


def ostinato(at, name, beats, vol=1.0, octave=0):
    notes = CH[name][1]
    order = [0, 2, 1, 2, 3, 2, 1, 2]
    for i in range(int(beats * 4)):
        n = notes[order[i % 8]]
        f = 69 + 12 * np.log2(hz(n) / 440) + 12 * octave
        accent = 1.0 if i % 4 == 0 else .68
        put("music", at + i * BEAT / 4, stac(f), .29 * vol * accent, .45 if i % 2 else -.45, .22)


def drums(at, beats, level=2):
    for i in range(int(beats * 4)):
        x = at + i * BEAT / 4
        s = i % 16
        if s in (0, 6, 10) or (level > 2 and s in (3, 14)):
            put("drums", x, taiko(58, 1.1), .62 if s == 0 else .46, 0, .18)
        if s in (4, 12): put("drums", x, taiko(92, .7), .42, .3, .2); put("drums", x, snare(), .30, -.1, .25)
        if level > 1 and s in (7, 13, 15): put("drums", x, taiko(120, .45), .24, -.4, .2)
        if level > 1: put("drums", x, shaker(), .04 if i % 4 == 2 else .02, .5 if i % 2 else -.5, .05)


def hit(at, vol=1.0, cym=True):
    put("fx", at, boom(), .42 * vol, 0, .25)
    put("drums", at, taiko(50, 1.5), .6 * vol, 0, .3)
    if cym: put("drums", at, cymbal(), .075 * vol, .2, .3)


def horns(at, line, vol=1.0, low_too=True):
    for b, d, n in line:
        put("music", at + beat(b), brass(n, beat(d) + .05), .52 * vol, -.15, .45)
        if low_too:
            put("music", at + beat(b), brass(69 + 12 * np.log2(hz(n) / 440) - 12, beat(d) + .05), .32 * vol, .2, .4)


hit(4.0, 1.0); put("fx", 4.0, whoosh(1.9), .30, 0, .3)
bed(4, "Em", 4); ostinato(4, "Em", 4, .8); drums(4, 4, 1)
put("fx", 5.0, riser(1.0), .22, 0, .2)
hit(6.0, 1.1); bed(6, "C", 2); bed(7, "D", 2); ostinato(6, "C", 2); ostinato(7, "D", 2); drums(6, 4, 2)
horns(6, [(0, 1.5, "E4"), (1.5, .5, "G4"), (2, 1, "A4"), (3, 1, "F#4")])

# --- 8-16 s: three worlds. The theme ----------------------------------------------------------------
THEME = [(0, 1.5, "B4"), (1.5, .5, "A4"), (2, 1, "G4"), (3, 1, "F#4"), (4, 1.5, "G4"), (5.5, .5, "A4"), (6, 2, "B4")]
for i, c in enumerate(["Em", "C", "G", "D"]):
    bed(8 + i * 2, c, 4); ostinato(8 + i * 2, c, 4); drums(8 + i * 2, 4, 2 if i < 3 else 3)
horns(8, THEME)
horns(12, [(0, 1.5, "D5"), (1.5, .5, "B4"), (2, 1, "A4"), (3, 1, "G4"), (4, 2, "F#4"), (6, 1, "A4"), (7, 1, "D5")])
for x in (8.0, 10.5, 13.0): hit(x, .8); put("fx", x - .4, whoosh(.5), .30, 0, .2)
# A colour for each world: a flute-like bell, a spooky wail, an arcade arpeggio.
for i, n in enumerate(["B5", "D6", "E6", "G6"]): put("music", 8.5 + i * .25, musicbox(n, 1.0), .10, .5, .6)
t = t_(2.2); put("music", 10.6, np.sin(2 * np.pi * np.cumsum(hz("E5") * (1 + .5 * np.sin(np.pi * t / 2.2) * .5) * (1 + .012 * np.sin(2 * np.pi * 6 * t))) / SR) * env(2.2, .4, .8), .055, -.4, .9)
for i in range(22):
    n = ["D5", "F#5", "A5", "D6"][i % 4]; t = t_(.13)
    put("music", 13.0 + i * .125, spectrum(np.sign(np.sin(2 * np.pi * hz(n) * t)), low(2600)) * np.exp(-t / .05), .045, .6 if i % 2 else -.6, .3)

# --- 16-22 s: build your toy. Lighter, all in the strings, with clicks on every change ---------------
for i, (c, b) in enumerate([("Em", 5), ("C", 3), ("D", 4)]):
    at = 16 + [0, 5, 8][i] * BEAT
    bed(at, c, b, .62, False); ostinato(at, c, b, 1.0); ostinato(at, c, b, .35, 1)
for i in range(5):
    at = 16 + i * .5
    put("drums", at, taiko(70 + i * 6, .8), .55, 0, .2); put("drums", at, snare(), .22, 0, .2)
    put("music", at, musicbox(["E5", "G5", "B5", "D6", "E6"][i]), .16, 0, .5)
for i in range(12):
    at = 18.5 + i * .25
    put("drums", at, taiko(84 if i % 2 else 64, .5), .40, .25 if i % 2 else -.25, .15)
    put("fx", at, tick(), .13, 0, .1); put("fx", at + .02, tick(), .08, 0, .1)
put("fx", 20.0, riser(2.0), .30, 0, .2)
for i in range(8): put("drums", 21 + i * .125, snare(), .10 + i * .028, 0, .2)

# --- 22-28 s: together. Everything -------------------------------------------------------------------
hit(22, 1.1)
for i, c in enumerate(["Em", "C", "G"]):
    bed(22 + i * 2, c, 4, 1.05); ostinato(22 + i * 2, c, 4, 1.05); ostinato(22 + i * 2, c, 4, .4, 1); drums(22 + i * 2, 4, 3)
horns(22, THEME, 1.05)
horns(26, [(0, 1, "D5"), (1, 1, "B4"), (2, 1.5, "G4")], .9)
hit(24.0, .7); hit(25.0, .8)
put("fx", 27.3, whoosh(.7), .34, 0, .3)

# --- 28-32 s: something big is awake ---------------------------------------------------------------
put("fx", 28.0, boom(3.4), .42, 0, .6)
for i in range(4):
    put("fx", 28.55 + i * .9, heart(), .55, 0, .1); put("fx", 28.55 + i * .9 + .24, heart(), .36, 0, .1)
put("music", 28.2, spectrum(saws(hz("E1"), 3.6, 5, .012, 12), low(260)) * env(3.6, 1.2, .3), .34, 0, .4)
for i, n in enumerate(["B5", "E5", "G5", "F5"]): put("music", 28.6 + i * .75, musicbox(n, 2.4), .13, .3 * (-1) ** i, 1.0)
put("music", 29.5, choir("E3", 2.4) + choir("F3", 2.4) * .7, .10, 0, .9)
put("fx", 30.0, riser(1.94), .34, 0, .3)

# --- 32-36 s: the finale ---------------------------------------------------------------------------
hit(32, 1.2)
for i, c in enumerate(["C", "D", "Em"]):
    at, b = [(32, 2), (33, 2), (34, 3)][i]
    bed(at, c, b, 1.1); ostinato(at, c, b, 1.1); ostinato(at, c, b, .5, 1); drums(at, b, 3)
horns(32, [(0, .5, "E5"), (.5, .5, "D5"), (1, 1, "C5"), (2, .5, "F#5"), (2.5, .5, "E5"), (3, 1, "D5"), (4, 1.5, "E5"), (5.5, 1.5, "G5")], 1.0)
for i in range(12): put("drums", 34 + i * .125, taiko(74 + i * 3, .5), .26 + i * .02, 0, .15)
put("fx", 34.0, riser(1.5), .36, 0, .2)
put("fx", 35.5, whoosh(.45), .36, 0, .2)

# --- 36-40 s: the name, in the light ---------------------------------------------------------------
hit(36, 1.35)
for n, v, p in [("E3", .9, 0), ("B3", .9, -.5), ("E4", 1, .4), ("G#4", 1, -.3), ("B4", .8, .5), ("E5", .5, 0)]:
    put("music", 36, strings(n, 4.2, 2400, .03, 3.2), .11 * v, p, .6)
    put("music", 36, brass(n, 2.6, .8), .10 * v, -p, .6)
    put("music", 36, choir(n, 3.6), .08 * v, p, .8)
put("music", 36, np.sin(2 * np.pi * hz("E2") * t_(3.6)) * env(3.6, .01, 2.8), .30)
for i, n in enumerate(["E5", "G#5", "B5", "E6", "D#6", "B5", "G#5", "E5"]): put("music", 36.6 + i * .3, musicbox(n, 2.0), .15, .3 * (-1) ** i, .8)
put("drums", 38, taiko(52, 1.6), .34, 0, .5)

finish([(3.90, 4.0), (27.93, 28.0), (31.92, 32.0), (35.80, 36.0)], 38.9, 40.0)
