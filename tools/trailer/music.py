#!/usr/bin/env python3
"""Composes the trailer's music: 40 s, 120 beats a minute, E minor to E major. Needs numpy.
    tools/trailer/music.py out.wav
Everything is synthesised here, so nobody else owns any of it. Warm and big rather than harsh:
the top end is rolled off and nothing is clipped."""
import sys
import wave
import numpy as np

SR = 48000
BEAT = 0.5
LEN = 41.0
rng = np.random.default_rng(4)
N = int(LEN * SR)
buses = {k: np.zeros((N, 2)) for k in ("music", "drums", "fx")}
send = np.zeros((N, 2))          # goes to the hall

NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def hz(n):
    if isinstance(n, str):
        n = NAMES[n[0]] + ("#" in n) - ("b" in n) + 12 * (int(n[-1]) + 1)
    return 440.0 * 2 ** ((n - 69) / 12)


def t_(d): return np.arange(int(d * SR)) / SR


def put(bus, at, sig, vol=1.0, pan=0.0, hall=0.0):
    i = int(round(at * SR))
    if i >= N or i < 0: return
    sig = sig[:N - i]
    lr = np.stack([sig * np.cos((pan + 1) * np.pi / 4), sig * np.sin((pan + 1) * np.pi / 4)], 1) * vol * 1.2
    buses[bus][i:i + len(sig)] += lr
    if hall: send[i:i + len(sig)] += lr * hall


def spectrum(sig, shape):
    f = np.fft.rfft(sig, axis=0)
    fr = np.fft.rfftfreq(len(sig), 1 / SR)
    g = shape(fr)
    return np.fft.irfft(f * (g[:, None] if sig.ndim == 2 else g), len(sig), axis=0)


def low(fc, order=2): return lambda f: 1 / np.sqrt(1 + (f / fc) ** (2 * order))
def high(fc, order=2): return lambda f: 1 / np.sqrt(1 + (fc / np.maximum(f, 1e-3)) ** (2 * order))
def noise(d): return rng.standard_normal(int(d * SR))
def env(d, a, r):
    t = t_(d)
    return np.clip(t / a, 0, 1) ** 1.2 * np.clip((d - t) / r, 0, 1) ** 1.2


# --- Instruments ---------------------------------------------------------------------------

def musicbox(n, d=1.8):
    f, t = hz(n), t_(d)
    s = sum(a * np.sin(2 * np.pi * f * m * t) * np.exp(-t / k) for m, a, k in [(1, 1, .55), (2, .28, .3), (3.01, .14, .16), (5.4, .06, .06)])
    return s * np.clip(t / .002, 0, 1)


def saws(f, d, count=5, spread=.006, top=14):
    """Several slightly detuned rich tones: the base of strings and brass."""
    t = t_(d)
    out = np.zeros(len(t))
    for v in range(count):
        ff = f * (1 + spread * (v - (count - 1) / 2) / max(count - 1, 1) * 2)
        ph = rng.random() * 6.28
        vib = .0025 * np.sin(2 * np.pi * (4.7 + .3 * v) * t + ph) * np.clip(t / .5, 0, 1)
        phase = 2 * np.pi * np.cumsum(ff * (1 + vib)) / SR
        for h in range(1, top + 1):
            if ff * h > 9000: break
            out += np.sin(phase * h + ph * h) / h
    return out / count


def strings(n, d, bright=2600, a=.12, r=.25):
    return spectrum(saws(hz(n), d), low(bright, 1)) * env(d, a, r)


def stac(n, bright=3200):
    d = .24
    t = t_(d)
    return spectrum(saws(hz(n), d, 4, .005, 12), low(bright, 1)) * np.clip(t / .006, 0, 1) * np.exp(-t / .075) * 1.3


def brass(n, d, power=1.0):
    """Gets brighter as it swells, like a real horn section."""
    s = saws(hz(n), d, 4, .004, 16)
    dark, light = spectrum(s, low(500, 1)), spectrum(s, low(2400, 1))
    t = t_(d)
    open_ = np.clip(t / .09, 0, 1) * (.45 + .55 * np.exp(-t / .5)) * power
    return (dark * (1 - open_ * .6) + light * open_) * env(d, .035, min(.22, d / 3))


def choir(n, d):
    f = hz(n)
    s = saws(f, d, 6, .009, 22)
    ah = lambda q: .15 * low(500)(q) + np.exp(-((q - 750) / 130) ** 2) + .7 * np.exp(-((q - 1150) / 160) ** 2) + .25 * np.exp(-((q - 2700) / 300) ** 2)
    return spectrum(s, ah) * env(d, .22, .4) * 2.2


def taiko(p=62, d=1.1, hard=1.0):
    t = t_(d)
    f = p * (1 + 1.3 * np.exp(-t / .028))
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / (.26 * d))
    skin = spectrum(noise(d), lambda q: low(900)(q) * high(120)(q)) * np.exp(-t / .035) * .9 * hard
    return np.tanh((body * 1.3 + skin) * 1.15)


def snare(d=.32):
    t = t_(d)
    return spectrum(noise(d), lambda q: low(5200)(q) * high(300)(q)) * np.exp(-t / .07) * .55 + np.sin(2 * np.pi * 190 * t) * np.exp(-t / .05) * .6


def tick():
    t = t_(.05)
    return (np.sin(2 * np.pi * 1900 * t) + .5 * np.sin(2 * np.pi * 3100 * t)) * np.exp(-t / .006)


def shaker():
    t = t_(.09)
    return spectrum(noise(.09), lambda q: high(3500)(q) * low(8000)(q)) * np.sin(np.pi * t / .09) ** 2


def cymbal(d=2.6):
    t = t_(d)
    return spectrum(noise(d), lambda q: high(2200)(q) * low(7500, 1)(q)) * np.exp(-t / (d * .28)) * np.clip(t / .004, 0, 1)


def boom(d=2.6):
    t = t_(d)
    f = 34 + 60 * np.exp(-t / .09)
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / (d * .3))
    return np.tanh(s * 1.8 + .5 * np.sin(2 * np.pi * np.cumsum(f * 2) / SR) * np.exp(-t / .3)) + spectrum(noise(d), low(420)) * np.exp(-t / .16) * 1.0


def riser(d):
    t = t_(d); x = t / d
    out = np.zeros(len(t))
    n = noise(d)
    for i in range(24):                       # noise that opens up step by step
        a, b = int(i * len(t) / 24), int((i + 1) * len(t) / 24)
        fc = 300 * 18 ** (i / 23)
        seg = spectrum(n[max(a - 600, 0):min(b + 600, len(t))], lambda q: low(fc)(q) * high(fc * .4)(q))
        w = np.ones(len(seg)); k = min(600, len(seg) // 2)
        w[:k] = np.linspace(0, 1, k); w[-k:] = np.linspace(1, 0, k)
        out[max(a - 600, 0):min(b + 600, len(t))] += seg * w
    tone = np.sin(2 * np.pi * np.cumsum(110 * 2 ** (x * 2)) / SR) * .25
    return (out * 1.2 + tone) * x ** 2.2


def whoosh(d=.5, up=True):
    t = t_(d); x = t / d
    s = spectrum(noise(d), lambda q: low(2600)(q) * high(250)(q))
    return s * np.sin(np.pi * x ** (1.6 if up else .6)) ** 2


def heart():
    t = t_(.5)
    f = 48 + 30 * np.exp(-t / .03)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / .11) * np.clip(t / .004, 0, 1)


def ratchet(at, clicks, first, last, vol):
    x = at
    for i in range(clicks):
        put("fx", x, tick(), vol, rng.uniform(-.15, .15), .15)
        x += first * (last / first) ** (i / max(clicks - 1, 1))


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

# --- The mix ------------------------------------------------------------------------------------------
L = int(2.4 * SR); t = np.arange(L) / SR
hall = np.stack([rng.standard_normal(L), rng.standard_normal(L)], 1) * np.exp(-t / .55)[:, None]
hall = spectrum(hall, lambda q: low(3800, 1)(q) * high(180)(q)); hall /= np.sqrt((hall ** 2).sum(0))
size = N + L
wet = np.fft.irfft(np.fft.rfft(send, size, axis=0) * np.fft.rfft(hall, size, axis=0), size, axis=0)[:N]
# The band makes room for the drums.
hits = np.abs(buses["drums"]).max(1) + np.abs(buses["fx"]).max(1) * .5
hits = np.maximum.accumulate(hits.reshape(-1, 480), 1)[:, -1] if N % 480 == 0 else np.abs(hits[:N // 480 * 480]).reshape(-1, 480).max(1)
g = np.zeros(len(hits)); cur = 0.0
for i, h in enumerate(hits):
    cur = max(min(h, 1.0), cur * .90); g[i] = 1 - .38 * cur
duck = np.interp(np.arange(N), np.arange(len(g)) * 480 + 240, g)[:, None]
mix = (buses["music"] + wet * .55) * duck + buses["drums"] + buses["fx"]
# A breath of silence before the boss and before the name.
gate = np.ones(N)
for a, b in [(3.90, 4.0), (27.93, 28.0), (31.92, 32.0), (35.80, 36.0)]:
    i, j = int(a * SR), int(b * SR); k = int(.03 * SR)
    gate[i:j] = .04; gate[i - k:i] = np.linspace(1, .04, k)
mix *= gate[:, None]
# Less rumble and more tune, so it also works on a phone's speaker.
shelf = lambda q: 1 - .32 / (1 + (q / 170) ** 4) + .42 * np.exp(-(np.log2(np.maximum(q, 1) / 1300) / 1.3) ** 2)
mix = spectrum(mix, lambda q: high(30)(q) * low(11000, 1)(q) * shelf(q))


def limit(x, ceiling):
    step = 96
    peak = np.abs(x).max(1); peak = np.pad(peak, (0, -len(peak) % step)).reshape(-1, step).max(1)
    need = np.minimum(1, ceiling / np.maximum(peak, 1e-6))
    ahead = np.array([need[i:i + 4].min() for i in range(len(need))])
    out = np.empty(len(need)); c = 1.0
    for i, w in enumerate(ahead):
        c = w if w < c else c + (w - c) * .03
        out[i] = c
    out = np.minimum(out, need)
    return x * np.interp(np.arange(len(x)), np.arange(len(out)) * step + step / 2, out)[:, None]


mix = limit(mix * float(sys.argv[2] if len(sys.argv) > 2 else .60), .80)
end = np.ones(N); a, b = int(38.9 * SR), int(40.0 * SR)
end[a:b] = np.linspace(1, 0, b - a) ** 1.3; end[b:] = 0
mix = (mix * end[:, None])[:int(40 * SR)]
print("peak %.2f" % np.abs(mix).max())
with wave.open(sys.argv[1], "wb") as f:
    f.setnchannels(2); f.setsampwidth(2); f.setframerate(SR)
    f.writeframes((np.clip(mix, -1, 1) * 32767).astype("<i2").tobytes())
