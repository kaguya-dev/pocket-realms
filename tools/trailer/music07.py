#!/usr/bin/env python3
"""The 0.7.0 trailer's music: 48 s, 120 beats a minute, in G. Needs numpy.
    tools/trailer/music07.py out.wav
One tune twice over: a worn music box plays it for "before", the whole band answers for "now".
Soft on top and never harsh."""
import os
os.environ["LEN"] = "48"
from band import *

B = .5
CH = {"G": ("G1", ["G2", "D3", "B3", "D4"]), "Em": ("E2", ["E3", "B3", "E4", "G4"]), "C": ("C2", ["C3", "G3", "C4", "E4"]), "D": ("D2", ["D3", "A3", "D4", "F#4"]),
      "Am": ("A1", ["A2", "E3", "A3", "C4"]), "Bm": ("B1", ["B2", "F#3", "B3", "D4"]), "F": ("F1", ["F2", "C3", "A3", "C4"])}
TUNE = [(0, .75, "D5"), (.75, .25, "E5"), (1, .5, "G5"), (1.5, .5, "B5"), (2, 1, "A5"), (3, .5, "G5"), (3.5, .5, "E5"),
        (4, .75, "D5"), (4.75, .25, "E5"), (5, .5, "G5"), (5.5, .5, "A5"), (6, 2, "B5")]
REPLY = [(0, .75, "C6"), (.75, .25, "B5"), (1, .5, "A5"), (1.5, .5, "G5"), (2, 1, "A5"), (3, .5, "B5"), (3.5, .5, "A5"),
         (4, .75, "G5"), (4.75, .25, "E5"), (5, .5, "D5"), (5.5, .5, "E5"), (6, 2, "G5")]


def up(n, by): return 69 + 12 * np.log2(hz(n) / 440) + by


def pluck(n, d=.6, soft=.55):
    f = hz(n); k = int(SR / f); m = int(d * SR)
    out = np.zeros(m + k + 2)
    burst = spectrum(rng.standard_normal(k + 1), low(2200 * (1 - soft) + 900, 1)); out[:k + 1] = burst - burst.mean()
    for i in range(k + 1, m, k):
        a = np.arange(i, min(i + k, m)); out[a] = .994 * (.5 * out[a - k] + .5 * out[a - k - 1])
    out = out[:m]; out /= np.abs(out).max() + 1e-9; t = t_(d)[:m]
    return out * np.exp(-t / (d * .4)) * np.clip((d - t) / .03, 0, 1)


def piano(n, d=.9):
    f, t = hz(n), t_(d)
    return sum(a * np.sin(2 * np.pi * f * m * t) * np.exp(-t / k) for m, a, k in [(1, 1, .28), (2.76, .3, .10), (5.4, .08, .04)]) * np.clip(t / .0015, 0, 1)


def worn(n, d=1.6):
    """An old music box: a little flat, and it wavers."""
    t = t_(d); f = hz(n) * .991 * (1 + .006 * np.sin(2 * np.pi * 3.1 * t + rng.random() * 6))
    ph = 2 * np.pi * np.cumsum(f) / SR
    return spectrum(sum(a * np.sin(ph * m) * np.exp(-t / k) for m, a, k in [(1, 1, .5), (2, .3, .25), (3.01, .12, .12)]), low(2300)) * np.clip(t / .002, 0, 1)


def line(at, notes, play, vol, by=0, pan=0.0, hall=.35, first=0, last=99, long=1.0):
    for b, d, n in notes:
        if first <= b < last: put("music", at + (b - first) * B, play(up(n, by), d * B * long + .05), vol, pan, hall)


def bed(at, name, beats, vol=1.0, voices=False):
    root, notes = CH[name]; d = beats * B
    for i, n in enumerate(notes):
        put("music", at, strings(n, d + .1), .085 * vol, [-.6, .5, -.25, .35][i], .35)
        if voices and i: put("music", at, choir(up(n, 12), d + .12), .07 * vol, [0, .5, -.5, .1][i], .6)
    t = t_(d); put("music", at, spectrum(saws(hz(root), d, 3, .004, 8), low(420)) * env(d, .01, .08), .12 * vol)
    put("music", at, np.sin(2 * np.pi * hz(root) * t) * env(d, .01, .08), .07 * vol)


def skip(at, name, beats, vol=1.0, octave=12):
    """Plucked strings that hop: low on the beat, chord behind it."""
    notes = CH[name][1]
    for i in range(int(beats * 2)):
        x = at + i * B / 2
        if i % 2 == 0: put("music", x, pluck(notes[(i // 2) % 2], .5), .30 * vol, -.2, .2)
        else:
            for k, n in enumerate(notes[1:]): put("music", x + k * .006, pluck(up(n, octave), .3, .35), .15 * vol, .25 + .2 * k, .25)


def run(at, name, beats, vol=1.0):
    notes = CH[name][1]
    for i in range(int(beats * 4)):
        put("music", at + i * B / 4, stac(up(notes[[0, 2, 1, 3, 2, 3, 1, 2][i % 8]], 0)), .21 * vol * (1 if i % 4 == 0 else .62), .45 if i % 2 else -.45, .2)


def drums(at, beats, level=2):
    for i in range(int(beats * 4)):
        x, s = at + i * B / 4, i % 8
        if s in (0, 6) or level > 2 and s == 3: put("drums", x, taiko(58, 1.0), .5 if s == 0 else .3, 0, .15)
        if s == 4: put("drums", x, taiko(94, .6), .32, .25, .2); put("drums", x, snare(), .2, -.1, .22)
        if level > 1 and s in (3, 7): put("drums", x, taiko(124, .4), .15, -.4, .15)
        put("drums", x, shaker(), .026 if i % 4 == 2 else .013, .4, .05)


def hit(at, vol=1.0):
    put("fx", at, boom(), .34 * vol, 0, .25); put("drums", at, taiko(50, 1.4), .5 * vol, 0, .3); put("drums", at, cymbal(), .045 * vol, .2, .3)


# --- 0-4 s: before. A worn music box and a key; the last note does not come
put("music", 0, strings("G2", 4.0, 420, 1.2, .5) + .5 * strings("D3", 4.0, 520, 1.5, .5), .15, 0, .5)
line(.25, TUNE, worn, .20, pan=-.1, hall=.6, last=6)
ratchet(.7, 18, .10, .05, .07)
put("fx", 2.7, riser(1.2), .16, 0, .3)

# --- 4-8 s: the same tune, made again
hit(4.0, 1.1)
for i, c in enumerate(["G", "D", "C", "D"]): bed(4 + i, c, 2, 1, True); skip(4 + i, c, 2, .8)
line(4, TUNE, brass, .42, by=-12, pan=-.15, hall=.45); line(4, TUNE, piano, .15, pan=.4, long=3); line(4, TUNE, strings, .13, pan=.2)
drums(4, 8, 1); hit(6.0, .9)

# --- 8-12 s: four heroes, a second each: worn, then new
for i, c in enumerate(["Em", "C", "G", "D"]):
    x = 8 + i; skip(x, c, 2, 1.0)
    line(x, REPLY, worn, .16, first=i * 2, last=i * 2 + 1); line(x + .5, REPLY, piano, .22, first=i * 2 + 1, last=i * 2 + 2, long=3, pan=.3)
    bed(x + .45, c, 1, .9); put("fx", x + .1, whoosh(.45), .15, 0, .15); drums(x, 2, 1)
put("fx", 11.0, riser(.95), .18, 0, .2)

# --- 12-26 s: seven worlds, two seconds each. Half thin, half full, and it grows
WALK = ["G", "Em", "C", "D", "Em", "Am", "D"]
for i, c in enumerate(WALK):
    x = 12 + 2 * i; song = TUNE if i % 2 == 0 else REPLY; part = 4 * ((i // 2) % 2)
    hit(x, .55 if i else 1.0)
    skip(x, c, 4, .95); put("fx", x + .15, whoosh(.5), .16, 0, .15)
    line(x, song, worn, .13, first=part, last=part + 1)
    bed(x + .4, c, 3.2, 1.0, i > 2); run(x + .5, c, 3, .8 + .05 * i); drums(x, 4, 1 if i < 2 else 2)
    line(x + .5, song, brass, .40 + .01 * i, by=-12, pan=-.15, hall=.45, first=part + 1, last=part + 4)
    line(x + .5, song, piano, .13, first=part + 1, last=part + 4, long=3, pan=.45)
put("fx", 24.6, riser(1.35), .24, 0, .2)
# A breath of each place
for x, n, play in [(14.6, "E5", choir), (16.6, "B6", piano), (18.6, "G6", musicbox), (18.85, "D7", musicbox), (20.6, "D#5", pluck), (22.6, "C5", pluck), (24.6, "A5", choir)]: put("music", x, play(n, 1.0), .12, .5, .8)

# --- 26-32 s: the bosses. Lower and heavier
for i, c in enumerate(["Em", "C", "Am", "D"]):
    x = 26 + i; hit(x, .75); bed(x, c, 2, 1.1, True); run(x, c, 2, 1.1); drums(x, 2, 3)
    line(x, [(0, .5, ["E4", "G4", "A4", "F#4"][i]), (.5, .5, ["G4", "E4", "C5", "A4"][i]), (1, 1, ["B4", "C5", "E5", "D5"][i])], brass, .5, by=-12, hall=.4)
bed(30, "Em", 2, 1.1, True); bed(31, "D", 2, 1.1, True); run(30, "Em", 2, 1.2); run(31, "D", 2, 1.2); drums(30, 4, 3)
for i, n in enumerate(["E4", "G4", "A4", "B4", "D5", "E5", "F#5", "A5"]): put("music", 30 + i * .25, brass(up(n, -12), .24), .42, 0, .35); put("drums", 30 + i * .25, taiko(64 + 6 * i, .5), .3, 0, .15)
put("fx", 30.6, riser(1.35), .22, 0, .2)

# --- 32-38 s: the map, the rides, the screen. Lighter: a walk
for i, c in enumerate(["G", "C", "Em", "D", "C", "D"]):
    x = 32 + i; skip(x, c, 2, 1.15); drums(x, 2, 1); bed(x, c, 2, .55)
hit(32, .8); line(32, TUNE, piano, .23, long=3, pan=.2); line(32, TUNE, pluck, .22, pan=-.3, long=2)
line(36, REPLY, piano, .23, first=4, last=8, long=3, pan=.2); line(36, REPLY, strings, .12, first=4, last=8)
for i in range(4): put("fx", 34 + i * .5, spectrum(noise(.12), low(1500)) * np.exp(-t_(.12) / .03), .10, .2, .3)

# --- 38-43 s: everybody
hit(38, 1.0)
for i, c in enumerate(["G", "D", "Em", "C", "D"]): x = 38 + i; bed(x, c, 2, 1.15, True); run(x, c, 2, 1.1); drums(x, 2, 3); skip(x, c, 2, .7)
line(38, TUNE, brass, .50, by=-12, pan=-.15, hall=.45); line(38, TUNE, brass, .24, by=-24, pan=.2, hall=.4); line(38, TUNE, strings, .15, pan=.3); line(38, TUNE, piano, .12, by=12, long=3, pan=.5)
line(42, [(0, .5, "A5"), (.5, .5, "B5"), (1, 1, "D6")], brass, .5, by=-12, hall=.45)
put("fx", 41.6, riser(1.3), .28, 0, .2)

# --- 43-48 s: the name; and the worn box plays the note it owed
hit(43, 1.25)
for n, v, p in [("G2", .8, 0), ("G3", .9, 0), ("D4", .9, -.5), ("G4", 1, .4), ("B4", 1, -.3), ("D5", .8, .5)]:
    put("music", 43, strings(n, 4.8, 2300, .03, 3.4), .10 * v, p, .6); put("music", 43, brass(n, 2.6, .8), .10 * v, -p, .6); put("music", 43, choir(n, 4.0), .07 * v, p, .8)
put("music", 43, np.sin(2 * np.pi * hz("G1") * t_(4)) * env(4, .01, 3.2), .26)
line(43.6, TUNE, musicbox, .14, last=6, hall=.8); put("music", 46.75, worn("B5", 1.2), .20, 0, .8)

finish([(3.88, 4.0), (25.9, 26.0), (42.88, 43.0)], 47.2, 48.0, .55)
