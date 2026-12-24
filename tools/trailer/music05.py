#!/usr/bin/env python3
"""The 0.5.0 trailer's music: 45.6 s, a limping toy waltz in 6/8 that grows up. Needs numpy.
    tools/trailer/music05.py out.wav
One small tune runs through all of it: Tic's. It always stops one note too early, like a clock nobody
wound, and only the title gives it that last note. Then she plays it again, and it stops again."""
from band import *

E8 = .2                 # an eighth; a bar has six
BAR = 1.2
# Bars: 0 asleep, 5 the shop, 11 the worlds, 19 frozen, 22 all together, 30 the title, 34 dark again
TUNE = [(0, 2, "D5"), (2, 1, "F5"), (3, 2, "E5"), (5, 1, "D5"), (6, 3, "A5"), (9, 2, "G#5"), (11, 1, "A5"),
        (12, 2, "F5"), (14, 1, "E5"), (15, 2, "D5"), (17, 1, "C#5"), (18, 4, "E5")]
ANSWER = [(0, 2, "D5"), (2, 1, "F5"), (3, 2, "G5"), (5, 1, "A5"), (6, 3, "A#5"), (9, 2, "A5"), (11, 1, "G5"),
          (12, 2, "F5"), (14, 1, "D5"), (15, 2, "G#5"), (17, 1, "F5"), (18, 5, "E5")]
CH = {"Dm": ("D2", ["D3", "A3", "D4", "F4"]), "Bb": ("A#1", ["A#2", "F3", "D4", "F4"]), "A": ("A1", ["A2", "E3", "C#4", "G4"]),
      "Gm": ("G1", ["G2", "D3", "A#3", "D4"]), "Bo": ("G#1", ["G#2", "D3", "B3", "F4"]), "D": ("D2", ["D3", "A3", "D4", "F#4"])}
WALK = ["Dm", "Dm", "Bb", "A", "Gm", "Dm", "Bo", "A"]


def up(n, by): return 69 + 12 * np.log2(hz(n) / 440) + by


# --- More instruments: a toy band ------------------------------------------------------------

def pluck(n, d=.7, soft=.5):
    """A plucked string: a burst of noise going round and round."""
    f = hz(n); p = SR / f; k = int(p)
    m = int(d * SR)
    out = np.zeros(m + k + 2)
    burst = spectrum(rng.standard_normal(k + 1), low(2200 * (1 - soft) + 900, 1)); out[:k + 1] = burst - burst.mean()
    for i in range(k + 1, m, k):
        j = min(i + k, m)
        a = np.arange(i, j)
        out[i:j] = .994 * (.5 * out[a - k] + .5 * out[a - k - 1])
    out = out[:m]; out /= np.abs(out).max() + 1e-9
    return out * np.exp(-t_(d)[:m] / (d * .4)) * np.clip((d - t_(d)[:m]) / .03, 0, 1)


def reed(n, d, dark=1500):
    """Clarinet and bassoon, half asleep: mostly odd tones."""
    f, t = hz(n), t_(d)
    vib = 1 + .004 * np.sin(2 * np.pi * 4.6 * t) * np.clip((t - .25) / .3, 0, 1)
    ph = 2 * np.pi * np.cumsum(f * vib) / SR
    s = sum(np.sin(ph * h) * a for h, a in [(1, 1), (2, .10), (3, .52), (4, .06), (5, .30), (7, .15), (9, .07)] if f * h < 9000)
    return spectrum(s, low(dark, 1)) * env(d, .035, min(.09, d / 3))


def toy_piano(n, d=.9):
    f, t = hz(n), t_(d)
    return sum(a * np.sin(2 * np.pi * f * m * t) * np.exp(-t / k) for m, a, k in [(1, 1, .28), (2.76, .35, .10), (5.4, .12, .04)]) * np.clip(t / .0015, 0, 1)


def block(p=820):
    t = t_(.12)
    return (np.sin(2 * np.pi * p * t) + .4 * np.sin(2 * np.pi * p * 2.4 * t)) * np.exp(-t / .016)


def clock(at, vol=.2, tock=False, hall=.5): put("fx", at, block(620 if tock else 860), vol, -.2 if tock else .2, hall)


def bell(d=2.6):
    f, t = 1568.0, t_(d)
    return sum(a * np.sin(2 * np.pi * f * m * t) * np.exp(-t / k) for m, a, k in [(1, 1, .8), (2.0, .4, .4), (2.98, .22, .22), (.5, .2, .9)]) * np.clip(t / .003, 0, 1)


def tune(at, notes, play, vol, by=0, stretch=1.0, long=1.0, pan=0.0, hall=.4, bus="music"):
    for b, d, n in notes:
        x = play(up(n, by), d * E8 * stretch * long + .04)
        put(bus, at + b * E8 * stretch, x, vol * (1.0 if b % 3 == 0 else .82), pan, hall)


def bed(at, name, bars, by=0, vol=1.0, voices=True):
    root, notes = CH[name]; d = bars * BAR
    for i, n in enumerate(notes):
        put("music", at, strings(up(n, by), d + .12), .10 * vol, [-.6, .5, -.25, .35][i], .35)
        if voices and i > 0: put("music", at, choir(up(n, by), d + .15), .12 * vol, [0, .5, -.5, .1][i], .6)
    t = t_(d); r = hz(up(root, by))
    put("music", at, spectrum(saws(r, d, 3, .004, 8), low(420)) * env(d, .01, .08), .12 * vol)
    put("music", at, np.sin(2 * np.pi * r * t) * env(d, .01, .08), .06 * vol)


def oompah(at, name, vol=1.0, by=0):
    root, notes = CH[name]
    put("music", at, pluck(up(root, by + 12), .8, .8), .50 * vol, -.2, .25)
    put("music", at + 3 * E8, pluck(up(notes[1], by), .7, .8), .34 * vol, -.2, .25)
    for i in (1, 2, 4, 5):
        for k, n in enumerate(notes[2:]): put("music", at + i * E8 + k * .008, pluck(up(n, by + 12), .35, .3), .17 * vol, .3 + .2 * k, .3)


def gallop(at, name, by=0, vol=1.0, octave=0):
    notes = CH[name][1]
    for i, k in enumerate([0, 2, 3, 1, 3, 2]):
        for half in range(2):
            put("music", at + i * E8 + half * E8 / 2, stac(up(notes[k], by + 12 * octave)), .25 * vol * (1.0 if i % 3 == 0 and not half else .55 if half else .78), .45 if i % 2 else -.45, .22)


def drums(at, level=2):
    for i in range(6):
        x = at + i * E8
        if i in (0, 5): put("drums", x, taiko(56, 1.1), .60 if i == 0 else .36, 0, .18)
        if i == 3: put("drums", x, taiko(88, .7), .42, .3, .2); put("drums", x, snare(), .22, -.1, .25)
        if level > 1 and i in (1, 2, 4): put("drums", x, taiko(124, .4), .19, -.4, .2)
        put("drums", x, shaker(), .035 if i % 3 else .02, .4, .05)
    if level > 2:                    # three against two: the ground starts to roll
        for i in range(3): put("drums", at + i * E8 * 2, taiko(70, .8), .34, -.3 + .3 * i, .2)


def hit(at, vol=1.0):
    put("fx", at, boom(), .42 * vol, 0, .25); put("drums", at, taiko(48, 1.5), .6 * vol, 0, .3); put("drums", at, cymbal(), .06 * vol, .2, .3)


def swell(at, d, vol):
    """A chord played backwards."""
    s = sum(musicbox(n, d) for n in ("D4", "A4", "E5", "G#5")) + spectrum(noise(d), low(1800)) * np.exp(-t_(d) / (d * .3)) * .4
    put("fx", at, s[::-1], vol, 0, .4)


def bars(n): return n * BAR


# --- 0-6 s: a closed shop. A clock, somebody asleep, a bell ----------------------------------------------
for i in range(10): clock(i * .6, .16, i % 2 == 1)
put("music", 0, strings("D2", 6.1, 380, 2.0, .6) + .5 * strings("A2", 6.1, 480, 2.4, .6), .20, 0, .5)
put("fx", 2.4, bell(), .16, .3, .9); put("fx", 2.62, bell(), .07, .3, .9)
tune(3.0, TUNE[:4], musicbox, .20, stretch=1.5, long=6, hall=.8)        # she is not quite awake
ratchet(4.95, 14, .10, .045, .08)

# --- 6-13.2 s: the stall. Plucked strings, a sleepy clarinet, a toy piano that answers ------------------------
for i, c in enumerate(["Dm", "Dm", "Bb", "A", "Gm", "A"]): oompah(6 + bars(i), c, 1.0 + .05 * i)
tune(6, TUNE, reed, .20, by=-12, long=.88, pan=-.15, hall=.35)
tune(6, [n for n in TUNE if n[0] >= 6 and n[0] < 12], toy_piano, .16, pan=.4, long=5, hall=.4)
tune(10.8, [(0, 1, "D5"), (1, 1, "E5"), (2, 1, "F5"), (3, 2, "G5"), (5, 1, "G#5"), (6, 5, "A5")], reed, .21, by=-12, long=.9, hall=.35)
for i in range(12): clock(6 + i * .6, .10, i % 2 == 1, .2)
for i in range(6): put("drums", 6 + bars(i) + 3 * E8, taiko(110, .4), .16, .2, .15)
put("fx", 11.4, riser(1.72), .24, 0, .2)
for i in range(6): put("drums", 12.6 + i * .1, taiko(80 + 6 * i, .5), .14 + .05 * i, 0, .15)

# --- 13.2-22.8 s: into the globes. The tune learns to run --------------------------------------------------------
at = bars(11); hit(at)
for i, c in enumerate(WALK):
    bed(at + bars(i), c, 1, vol=.9, voices=i > 3); gallop(at + bars(i), c); drums(at + bars(i), 2 if i < 6 else 3)
    if i > 3: gallop(at + bars(i), c, vol=.4, octave=1)
tune(at, TUNE, brass, .46, by=-12, hall=.45, pan=-.15)
tune(at, TUNE, lambda n, d: strings(n, d, 3200, .03, .08), .13, hall=.4, pan=.3)
tune(at + bars(4), ANSWER, brass, .48, by=-12, hall=.45, pan=-.1)
tune(at + bars(4), ANSWER, brass, .22, by=-24, hall=.4, pan=.2)
tune(at + bars(4), ANSWER, lambda n, d: strings(n, d, 3200, .03, .08), .15, hall=.4, pan=.3)
hit(at + bars(4), .8)
for i in (2, 4, 6): put("fx", at + bars(i) - .4, whoosh(.5), .26, 0, .2)
# The two new globes, only a breath of each: ice, and a reed over warm sand.
for i, n in enumerate(["A6", "E6", "G#6", "D7"]): put("music", at + bars(4) + .2 * i, musicbox(n, 1.6), .06, .6 - .4 * i, .9)
tune(at + bars(6), [(0, 2, "D5"), (2, 1, "D#5"), (3, 1, "F#5"), (4, 1, "D#5"), (5, 1, "D5")], reed, .10, pan=-.5, hall=.7)
put("fx", bars(19) - 1.2, riser(1.15), .26, 0, .2)

# --- 22.8-26.4 s: the world holds its breath ---------------------------------------------------------------------
at = bars(19); hit(at, 1.25)
put("music", at, choir("D3", 3.4) + choir("G#3", 3.4) * .8 + choir("D4", 3.4) * .5, .10, 0, .9)
for i in range(5): clock(at + .6 + .6 * i, .20 + .02 * i, i % 2 == 1, .7)
for x in (.6, 1.8): put("fx", at + x, heart(), .5, 0, .1); put("fx", at + x + .22, heart(), .32, 0, .1)
swell(at + 1.5, 2.06, .26)

# --- 26.4-36 s: everybody at once, a step higher ------------------------------------------------------------------
at = bars(22); hit(at, 1.25)
for i, c in enumerate(WALK):
    x = at + bars(i)
    bed(x, c, 1, 2, 1.1); gallop(x, c, 2, 1.05); gallop(x, c, 2, .5, 1); drums(x, 3)
tune(at, TUNE, brass, .52, by=-10, hall=.45, pan=-.15); tune(at, TUNE, brass, .28, by=-22, hall=.4, pan=.2)
tune(at, TUNE, toy_piano, .13, by=14, long=4, pan=.5, hall=.5)
tune(at + bars(4), ANSWER, brass, .54, by=-10, hall=.45, pan=-.15); tune(at + bars(4), ANSWER, brass, .30, by=-22, hall=.4, pan=.2)
tune(at + bars(4), ANSWER, lambda n, d: strings(n, d, 3400, .03, .08), .16, by=2, hall=.4, pan=.3)
tune(at + bars(4), ANSWER, toy_piano, .13, by=14, long=4, pan=.5, hall=.5)
for i, n in enumerate(["B4", "C#5", "D5", "C#5", "E5", "F#5", "F5", "E5"]): put("music", at + bars(i), choir(n, BAR + .1), .17, .3, .7)
hit(at + bars(2), .6); hit(at + bars(4), .9); hit(at + bars(6), .7)
put("fx", at + bars(8) - 2.0, riser(1.85), .34, 0, .2)
for i in range(9): put("drums", at + bars(7) + .3 + i * .08, taiko(70 + 5 * i, .5), .20 + .03 * i, 0, .15)

# --- 36-40.8 s: the title, and the note that was missing all along ------------------------------------------------------
at = bars(30); hit(at, 1.35)
for n, v, p in [("E3", .9, 0), ("B3", .9, -.5), ("E4", 1, .4), ("G#4", 1, -.3), ("B4", .8, .5), ("E5", .9, 0)]:
    put("music", at, strings(n, 4.8, 2400, .03, 3.4), .11 * v, p, .6)
    put("music", at, brass(n, 2.9, .8), .11 * v, -p, .6)
    put("music", at, choir(n, 4.2), .08 * v, p, .8)
put("music", at, np.sin(2 * np.pi * hz("E2") * t_(4.2)) * env(4.2, .01, 3.2), .28)
for i, n in enumerate(["E6", "B5", "G#5", "E5", "F#5", "G#5", "B5", "E6"]): put("music", at + .6 + i * .3, musicbox(n, 2.2), .13, .3 * (-1) ** i, .8)

# --- 40.8-45.6 s: the shop is dark again ------------------------------------------------------------------------------
at = bars(34)
for i in range(5): clock(at + .3 + i * .6, .13, i % 2 == 1, .7)
tune(at + .3, [(b - 12, d, n) for b, d, n in TUNE if b >= 12], musicbox, .19, stretch=1.25, long=6, hall=.9)
clock(44.4, .24, False, 1.0)

finish([(13.1, 13.2), (26.34, 26.4), (35.86, 36.0)], 45.2, 45.6, .58)
