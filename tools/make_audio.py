#!/usr/bin/env python3
"""Synthesises every sound and tune in the game into game/assets/audio. Needs numpy and ffmpeg.

    tools/make_audio.py              make everything
    tools/make_audio.py hit coin     make only these
    tools/make_audio.py check        measure the finished files (levels, clicks, loop seams, tuning)

Everything is built from struck wood, tin, felt, springs and plucked tines, so it all sounds like it
came out of the same toy box. Tuned effects only use G A B D E: those notes fit all three tunes
(menu C major, forest G major, boss E minor).
"""
import pathlib
import subprocess
import sys
import wave
import zlib

import numpy as np

SR = 44100
OUT = pathlib.Path(__file__).resolve().parent.parent / "game/assets/audio"
rng = np.random.default_rng(1)

# --- Building blocks -----------------------------------------------------------------

NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def midi(note):
    """'F#5' -> 78"""
    return NAMES[note[0]] + ("#" in note) - ("b" in note[1:]) + 12 * (int(note[-1]) + 1)


def hz(note):
    return 440.0 * 2 ** (((midi(note) if isinstance(note, str) else note) - 69) / 12)


def secs(dur):
    return np.arange(int(dur * SR)) / SR


def modes(dur, partials):
    """Struck object: sum of decaying partials (frequency, level, decay in seconds)."""
    t = secs(dur)
    out = np.zeros(len(t))
    for f, level, decay in partials:
        if f < 15000:
            out += level * np.sin(2 * np.pi * f * t) * np.exp(-t / decay)
    return out * np.minimum(t / 0.0012, 1)


def noise(dur, lo, hi):
    """Noise between two frequencies with soft edges, about RMS 1."""
    n = int(dur * SR)
    spec = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR) + 1e-9
    spec *= 1 / np.sqrt(1 + (lo / f) ** 6) / np.sqrt(1 + (f / hi) ** 6)
    out = np.fft.irfft(spec, n)
    return out / (np.sqrt(np.mean(out ** 2)) + 1e-9)


def puff(dur, lo, hi, decay, attack=0.002):
    t = secs(dur)
    return noise(dur, lo, hi) * np.exp(-t / decay) * np.minimum(t / attack, 1)


def glide(dur, curve, harmonics=(1.0,)):
    """Tone whose frequency follows curve(progress 0..1)."""
    t = secs(dur)
    phase = 2 * np.pi * np.cumsum(curve(t / dur)) / SR
    return sum(a * np.sin(phase * (i + 1)) for i, a in enumerate(harmonics))


def whoosh(dur, start, end, peak=0.4, width=0.45):
    """Air rushing past: a noise band that slides from one frequency to another."""
    x = secs(dur) / dur
    centre = np.log2(start) + (np.log2(end) - np.log2(start)) * x
    out = np.zeros(len(x))
    for band in np.arange(np.log2(min(start, end)) - 1, np.log2(max(start, end)) + 1, 0.4):
        weight = np.exp(-((band - centre) / width) ** 2)
        out += weight * noise(dur, 2 ** (band - 0.2), 2 ** (band + 0.2))
    rise = np.clip(x / peak, 0, 1)
    fall = np.clip((1 - x) / (1 - peak), 0, 1)
    return out * np.sin(rise * np.pi / 2) ** 2 * fall ** 2


def mix(*parts):
    """Parts are (start in seconds, level, signal)."""
    out = np.zeros(max(int(at * SR) + len(s) for at, _, s in parts))
    for at, level, s in parts:
        i = int(at * SR)
        out[i:i + len(s)] += level * s
    return out


# --- The toy box ---------------------------------------------------------------------

def wood(f, decay=0.045):
    return mix((0, 1, modes(decay * 7, [(f, 1, decay), (f * 2.57, 0.45, decay * 0.5), (f * 4.3, 0.18, decay * 0.25)])),
               (0, 0.12, puff(0.03, 600, 4500, 0.005, 0.0008)))


def tin(f, decay=0.12):
    ratios = [(1, 0.8, 1), (1.51, 0.6, 0.8), (2.32, 0.5, 0.6), (3.13, 0.3, 0.45), (4.17, 0.16, 0.3)]
    return modes(decay * 6, [(f * r, a, decay * d) for r, a, d in ratios])


def felt(f, decay=0.09):
    """Soft thump: a padded mallet on something hollow."""
    dur = decay * 6
    t = secs(dur)
    body = glide(dur, lambda x: f * (1 + 1.1 * np.exp(-x * dur / 0.018)), (1, 0.35, 0.12))
    return mix((0, 1, body * np.exp(-t / decay) * np.minimum(t / 0.002, 1)), (0, 0.16, puff(0.06, 150, 1100, 0.014)))


def spring(low, high, dur, wobble=22, depth=0.12):
    """Boing: slides between two pitches while it wobbles slower and slower."""
    t = secs(dur)
    sway = np.sin(2 * np.pi * np.cumsum(wobble * (1 - 0.55 * t / dur)) / SR)
    tone = glide(dur, lambda x: low * (high / low) ** x * (1 + depth * sway * (1 - x)), (1, 0.4, 0.2, 0.08))
    return tone * np.exp(-3.2 * t / dur) * np.minimum(t / 0.004, 1)


def ratchet(count, first, last, f=1500):
    """Winding key: ticks whose spacing goes from first to last (seconds)."""
    parts, at = [], 0.0
    for i in range(count):
        parts.append((at, 0.7 + 0.3 * (i % 2), wood(f * (1 + 0.1 * (i % 2)), 0.012)))
        at += first + (last - first) * i / max(count - 1, 1)
    return mix(*parts)


def ring(f):
    """High notes die away sooner, like on real tines."""
    return (440.0 / f) ** 0.5


def kalimba(f, dur=None, _hold=0):
    r = ring(f)
    return mix((0, 1, modes(dur or 2.6 * r, [(f, 1, 0.42 * r), (2 * f, 0.10, 0.2 * r), (5.4 * f, 0.07, 0.035)])),
               (0, 0.05, puff(0.03, 200, 1500, 0.007)))


def tine(f, dur=None, _hold=0):
    """Music box comb."""
    r = ring(f)
    return modes(dur or 4.2 * r, [(f, 1, 0.75 * r), (2 * f, 0.07, 0.4 * r), (6.27 * f, 0.10, 0.09), (17.5 * f, 0.02, 0.02)])


def bell(f, dur=None, _hold=0):
    r = ring(f)
    return modes(dur or 3.6 * r, [(f, 1, 0.6 * r), (1.003 * f, 0.4, 0.6 * r), (2.76 * f, 0.16, 0.2 * r), (5.4 * f, 0.06, 0.07)])


def marimba(f, dur=None, _hold=0):
    r = ring(f)
    return modes(dur or 1.1 * r, [(f, 1, 0.17 * r), (3.93 * f, 0.18, 0.05), (9.2 * f, 0.04, 0.015)])


def bass(f, _dur=None, hold=0.3):
    dur = hold + 0.12
    t = secs(dur)
    s = modes(dur, [(f, 1, 0.5), (2 * f, 0.5, 0.3), (3 * f, 0.22, 0.16), (4 * f, 0.09, 0.08)])
    return s * np.clip((dur - t) / 0.12, 0, 1) * np.minimum(t / 0.004, 1)


def held(f, hold, harmonics, attack, release, vibrato):
    dur = hold + release
    t = secs(dur)
    sway = 1 + vibrato * np.sin(2 * np.pi * 5.1 * t) * np.clip((t - 0.15) / 0.3, 0, 1)
    tone = glide(dur, lambda _: f * sway, harmonics)
    env = np.sin(np.clip(t / attack, 0, 1) * np.pi / 2) ** 2 * np.cos(np.clip((t - hold) / release, 0, 1) * np.pi / 2) ** 2
    return tone, env


def whistle(f, _dur=None, hold=0.4):
    """Little wooden flute."""
    tone, env = held(f, hold * 0.92, (1, 0.14, 0.09, 0.02), 0.035, 0.09, 0.004)
    return (tone + 0.045 * noise(len(tone) / SR, f * 0.8, f * 2.5)[:len(tone)]) * env


def reed(f, _dur=None, hold=1.0):
    """Toy harmonium, for soft held chords."""
    a, env = held(f * 1.0015, hold, (1, 0.42, 0.24, 0.12, 0.07), 0.12, 0.22, 0.0)
    b, _ = held(f * 0.9985, hold, (1, 0.42, 0.24, 0.12, 0.07), 0.12, 0.22, 0.0)
    return (a + b) * env * 0.5


def tune(notes, voice, step, last=None):
    """Evenly spaced notes, '.' waits. The last note may ring for longer."""
    parts = []
    names = notes.split()
    for i, name in enumerate(names):
        if name != ".":
            for n in name.split("+"):
                parts.append((i * step, 1.0, voice(hz(n), last if i == len(names) - 1 else None)))
    return mix(*parts)


def room(s, amount=0.18, size=0.25):
    """A small wooden room."""
    tail = np.concatenate([s, np.zeros(int(size * 3 * SR))])
    t = secs(size * 3)
    echo = noise(size * 3, 250, 4200) * np.exp(-t / (size / 2.2)) * np.minimum(t / 0.006, 1)
    n = len(tail) + len(echo)
    wet = np.fft.irfft(np.fft.rfft(tail, n) * np.fft.rfft(echo, n), n)[:len(tail)]
    return tail + wet * amount * np.sqrt(np.mean(s ** 2) / (np.mean(wet ** 2) + 1e-12))


# --- Sound effects -------------------------------------------------------------------
# Loudness is the loudest 100 ms, frequency-weighted roughly like the ear (dB below full scale).

SFX = {}


def sfx(loudness, takes=1):
    def add(make):
        SFX[make.__name__] = (loudness, takes, make)
        return make
    return add


# Fighting. Heard constantly, so short and soft.

@sfx(-27, 3)
def swing(k):
    return whoosh(0.19 + 0.02 * k, 500 + 80 * k, 1500 + 150 * k)

@sfx(-24, 2)
def swing_heavy(k):
    return mix((0, 1, whoosh(0.34, 260 + 40 * k, 1000, 0.55)), (0, 0.35, whoosh(0.3, 900, 1900, 0.6)))

@sfx(-22, 4)
def hit(k):
    f = [430, 480, 390, 520][k]
    return mix((0, 1, wood(f, 0.04)), (0, 0.7, felt(150 + 8 * k, 0.045)), (0.002, 0.10, tin(1250 + 90 * k, 0.04)))

@sfx(-19, 2)
def hit_heavy(k):
    return room(mix((0, 1, felt(92 + 8 * k, 0.11)), (0, 0.8, wood(290 + 30 * k, 0.06)), (0.012, 0.18, tin(820, 0.1))), 0.15)

@sfx(-18.5)
def crit(k):
    return room(mix((0, 0.9, felt(100, 0.1)), (0, 0.7, wood(330, 0.05)), (0.01, 0.35, bell(hz("D6"), 0.5)), (0.05, 0.3, bell(hz("G6"), 0.5))), 0.15)

@sfx(-19, 2)
def hurt(k):
    return mix((0, 1, felt(125 - 10 * k, 0.09)), (0.0, 0.4, wood(240, 0.06)), (0.02, 0.35, spring(330, 190, 0.24, 26, 0.09)))

@sfx(-18)
def down(k):
    """Clockwork running out."""
    slide = glide(0.95, lambda x: 392 * (0.38 ** x) * (1 + 0.04 * np.sin(x * 60)), (1, 0.4, 0.15)) * np.linspace(1, 0, int(0.95 * SR)) ** 1.5
    return room(mix((0, 0.5, slide), (0, 0.4, ratchet(9, 0.05, 0.19, 1100)), (0.98, 0.9, felt(85, 0.12)), (1.1, 0.4, wood(260, 0.05))))

@sfx(-18)
def revive(k):
    return room(mix((0, 0.45, ratchet(8, 0.07, 0.035, 1300)), (0.4, 0.8, tune("G4 B4 D5 G5", kalimba, 0.075)), (0.7, 0.3, bell(hz("D6"), 0.9))))

@sfx(-25, 2)
def dodge(k):
    return mix((0, 1, whoosh(0.24, 420, 1250 + 200 * k, 0.3)), (0, 0.35, spring(260, 420, 0.16, 30, 0.06)))

@sfx(-33, 4)
def step(k):
    return mix((0, 1, felt(165 + 14 * k, 0.022)), (0, 0.35, wood([620, 700, 560, 660][k], 0.014)))

@sfx(-24, 2)
def bolt(k):
    zip_ = glide(0.2, lambda x: 1150 * (0.45 ** x) * (1 + 0.05 * k), (1, 0.25, 0.1)) * np.exp(-secs(0.2) / 0.06)
    return mix((0, 0.8, zip_), (0, 0.5, tine(hz("E6"), 0.25)), (0, 0.15, puff(0.1, 1200, 4000, 0.025)))

@sfx(-24)
def bomb_tick(k):
    """The fuse of a thrown bomb."""
    return mix(*[(i * 0.11, 0.7 + 0.1 * i, wood(1050 if i % 2 else 840, 0.02)) for i in range(4)])

@sfx(-17, 2)
def explode(k):
    return room(mix((0, 1, felt(62 + 5 * k, 0.2)), (0, 0.30, puff(0.6, 90, 900, 0.11)), (0.01, 0.4, wood(210, 0.08)),
                    (0.09, 0.14, tin(620, 0.1)), (0.17, 0.10, tin(840, 0.09)), (0.26, 0.10, wood(720, 0.03))), 0.2)

@sfx(-22, 2)
def land(k):
    return mix((0, 1, felt(105 + 10 * k, 0.06)), (0.012, 0.4, wood(340, 0.03)), (0, 0.06, puff(0.14, 300, 1600, 0.04)))

@sfx(-24, 2)
def bubble(k):
    pop = lambda f, d: glide(d, lambda x: f * (1 + 1.3 * x ** 2), (1, 0.12)) * np.sin(np.linspace(0, np.pi, int(d * SR))) ** 1.5
    return mix((0, 1, pop(390 + 40 * k, 0.09)), (0.07, 0.6, pop(620 + 40 * k, 0.07)), (0.12, 0.35, pop(880, 0.06)))

# Pickups. Tuned; sound.gd steps coin upward when many arrive together.

@sfx(-25)
def coin(k):
    return mix((0, 0.8, bell(hz("D6"), 0.3)), (0.045, 1, bell(hz("G6"), 0.4)), (0, 0.12, tin(1700, 0.03)))

@sfx(-22)
def item(k):
    return mix((0, 0.4, wood(520, 0.03)), (0.02, 1, tune("D5 G5 B5", kalimba, 0.07)))

@sfx(-19)
def item_rare(k):
    return room(mix((0, 1, tune("G5 B5 D6 G6 . B6", tine, 0.075, 1.2)), (0.3, 0.35, bell(hz("G5"), 1.2)), (0.45, 0.2, bell(hz("D7"), 0.9))))

@sfx(-17)
def level_up(k):
    chord = mix(*[(0, 0.6, bell(hz(n), 1.5)) for n in ("G5", "B5", "D6")])
    return room(mix((0, 0.3, ratchet(5, 0.05, 0.03)), (0.17, 1, tune("G4 B4 D5 E5 D5 G5", kalimba, 0.095)), (0.74, 0.7, chord), (0.74, 0.5, felt(98, 0.12))))

@sfx(-16)
def victory(k):
    """The shared motif, finished off with a full chord."""
    chord = mix(*[(i * 0.03, 0.55, bell(hz(n), 2.2)) for i, n in enumerate(("G4", "D5", "G5", "B5", "D6"))])
    line = [(0, "G5"), (0.15, "B5"), (0.3, "D6"), (0.6, "E6"), (0.9, "D6"), (1.2, "B5"), (1.35, "D6")]
    parts = [(at, 0.8, tine(hz(n))) for at, n in line] + [(at, 0.5, kalimba(hz(midi(n) - 12))) for at, n in line]
    drums = [(at, 0.5, felt(98, 0.08)) for at in (0, 0.6, 1.2)] + [(at, 0.3, wood(700, 0.03)) for at in (0.3, 0.9, 1.35)]
    return room(mix(*parts, *drums, (1.5, 1, chord), (1.5, 0.8, felt(82, 0.16)), (1.5, 0.3, tine(hz("G6"), 1.6))))

@sfx(-18)
def defeat(k):
    """The motif in minor, winding down."""
    line = [(0, "E5"), (0.24, "D5"), (0.5, "B4"), (0.84, "A4"), (1.26, "G4"), (1.78, "E4")]
    parts = [(at, 1 - 0.06 * i, kalimba(hz(n))) for i, (at, n) in enumerate(line)]
    return room(mix(*parts, (0.1, 0.18, ratchet(9, 0.09, 0.3, 1000)), (1.78, 0.6, bell(hz("E3"), 1.6)), (2.3, 0.6, felt(80, 0.12))))

# Enemies.

@sfx(-20, 3)
def foe_die(k):
    """Falls apart into wooden pieces."""
    bits = [(0.05 + 0.045 * i + 0.01 * k, 0.5 - 0.07 * i, wood([610, 480, 730, 550, 820][(i + k) % 5], 0.028)) for i in range(5)]
    return mix((0, 0.8, felt(135, 0.06)), (0, 0.4, spring(520 + 40 * k, 230, 0.22, 24)), *bits)

@sfx(-24)
def foe_spawn(k):
    return mix((0, 0.8, spring(190, 470, 0.32, 20)), (0.0, 0.25, whoosh(0.3, 400, 1200)), (0.24, 0.5, wood(560, 0.03)))

@sfx(-23)
def foe_windup(k):
    """Warning before an attack: a key turning faster, rising."""
    rise = glide(0.4, lambda x: 330 * (1.7 ** x), (1, 0.3, 0.15)) * np.sin(np.linspace(0, np.pi / 2, int(0.4 * SR)))
    fade = np.clip((0.4 - secs(0.4)) / 0.03, 0, 1)
    return mix((0, 0.9, ratchet(9, 0.06, 0.03, 1150)), (0, 0.35, rise * fade))

@sfx(-23, 2)
def foe_shoot(k):
    return mix((0, 1, spring(300 + 30 * k, 520, 0.16, 32)), (0, 0.6, wood(430, 0.03)), (0, 0.2, whoosh(0.16, 900, 1700, 0.2)))

# Boss.

def growl(dur, low, high):
    """Big creaky wind-up voice: a low reed with fluttering air."""
    t = secs(dur)
    shape = lambda x: low + (high - low) * np.sin(np.pi * np.clip(x * 1.15, 0, 1)) ** 0.8
    tone = glide(dur, shape, (1, 0.7, 0.55, 0.4, 0.3, 0.2, 0.12, 0.07))
    flutter = 0.72 + 0.28 * np.sin(2 * np.pi * 24 * t)
    env = np.minimum(t / 0.07, 1) * np.clip((dur - t) / (dur * 0.5), 0, 1)
    return (tone + 0.35 * noise(dur, 200, 1200)) * flutter * env

@sfx(-16.5)
def boss_roar(k):
    return room(mix((0, 0.45, growl(1.25, 78, 138)), (0, 0.7, felt(60, 0.18)), (0, 0.18, ratchet(16, 0.03, 0.09, 900)), (0.05, 0.08, tin(480, 0.3))), 0.25, 0.4)

@sfx(-17)
def boss_slam(k):
    return room(mix((0, 1, felt(52, 0.24)), (0, 0.55, wood(170, 0.1)), (0, 0.2, puff(0.5, 90, 800, 0.09)), (0.03, 0.16, tin(440, 0.18)), (0.14, 0.2, wood(520, 0.03)), (0.21, 0.14, wood(640, 0.03))), 0.25, 0.4)

@sfx(-15.5)
def boss_phase(k):
    """Overwinding: the key spins up, then a bell warns you."""
    toll = mix(*[(0, 0.5, bell(hz(n), 1.6)) for n in ("E4", "B4", "E5", "G5")])
    return room(mix((0, 0.5, ratchet(20, 0.07, 0.025, 1000)), (0, 0.35, spring(110, 330, 0.9, 14, 0.05)[::-1]), (0.92, 1, toll), (0.92, 0.8, felt(62, 0.2)), (1.2, 0.25, growl(0.7, 90, 130))), 0.25, 0.4)

@sfx(-15)
def boss_die(k):
    bits = [(0.55 + 0.09 * i, 0.5 - 0.035 * i, wood([310, 420, 260, 520, 610, 380, 700, 450, 820][i], 0.05)) for i in range(9)]
    slide = glide(1.1, lambda x: 300 * (0.25 ** x) * (1 + 0.05 * np.sin(x * 90)), (1, 0.5, 0.3, 0.15)) * np.linspace(1, 0, int(1.1 * SR))
    chime = tune("E5 G5 B5 D6 G6", bell, 0.11, 1.3)
    return room(mix((0, 0.8, felt(70, 0.18)), (0, 0.4, slide), *bits, (0.62, 0.9, felt(56, 0.24)), (0.8, 0.12, tin(520, 0.25)), (1.45, 0.55, chime)), 0.22, 0.35)

# The level.

@sfx(-19)
def gate_open(k):
    return room(mix((0, 0.5, ratchet(10, 0.08, 0.055, 620)), (0.02, 0.18, puff(0.75, 120, 500, 0.5, 0.15)), (0.72, 0.9, felt(95, 0.09)), (0.72, 0.5, wood(300, 0.06)), (0.8, 0.5, tune("D5 G5", kalimba, 0.09))))

@sfx(-19)
def gate_close(k):
    return room(mix((0, 0.45, ratchet(6, 0.05, 0.035, 560)), (0.26, 1, felt(72, 0.14)), (0.26, 0.7, wood(210, 0.08)), (0.29, 0.12, tin(560, 0.15)), (0.4, 0.3, wood(330, 0.04))))

@sfx(-18)
def chest_open(k):
    creak = glide(0.3, lambda x: 240 + 170 * x + 25 * np.sin(x * 70), (1, 0.5, 0.3)) * np.sin(np.linspace(0, np.pi, int(0.3 * SR)))
    return room(mix((0, 0.5, tin(900, 0.04)), (0.03, 0.4, wood(480, 0.03)), (0.07, 0.25, creak), (0.33, 0.6, wood(250, 0.06)), (0.38, 1, tune("D5 G5 A5 B5 D6 G6", tine, 0.06, 1.2))))

@sfx(-18)
def wave_start(k):
    """Two knocks and a toy horn."""
    horn = mix((0, 0.5, reed(hz("G4"), None, 0.14)), (0.2, 0.6, reed(hz("D5"), None, 0.42)), (0.2, 0.4, reed(hz("B4"), None, 0.42)))
    return room(mix((0, 0.7, felt(110, 0.08)), (0.14, 0.7, felt(110, 0.08)), (0, 0.3, wood(520, 0.03)), (0.14, 0.3, wood(620, 0.03)), (0.28, 0.6, horn)))

@sfx(-18)
def checkpoint(k):
    return room(mix((0, 1, tune("G4 D5 G5 B5", bell, 0.13, 1.5)), (0, 0.4, felt(98, 0.1)), (0.39, 0.4, kalimba(hz("G4")))))

# Abilities and consumables.

@sfx(-20)
def ability_whirl(k):
    turns = [(i * 0.15, 0.8 - 0.1 * i, whoosh(0.24, 420 + 60 * i, 1150 + 120 * i, 0.5)) for i in range(4)]
    return mix(*turns, (0, 0.5, ratchet(14, 0.025, 0.06, 1200)), (0, 0.3, spring(240, 400, 0.5, 13, 0.08)))

@sfx(-20)
def ability_leap(k):
    return mix((0, 1, spring(170, 520, 0.42, 18, 0.14)), (0, 0.5, felt(120, 0.06)), (0.06, 0.3, whoosh(0.36, 380, 1300)))

@sfx(-21)
def ability_bomb(k):
    return mix((0, 0.7, wood(380, 0.04)), (0.03, 0.8, spring(220, 360, 0.2, 26)), (0.06, 0.3, whoosh(0.26, 400, 1000)), (0.2, 0.35, wood(1050, 0.02)), (0.31, 0.35, wood(840, 0.02)))

@sfx(-20)
def ability_music_box(k):
    """Healing tune: about six seconds, the shared motif answered by a slower one."""
    top = "G5 B5 D6 . E6 . D6 . B5 . A5 B5 D6 . . . E6 D6 B5 . A5 . B5 . G5"
    low = "G4 . D5 . E4 . B4 . G4 . D5 . D4 . A4 . E4 . B4 . D4 . A4 . G4+D5"
    return room(mix((0, 0.25, ratchet(5, 0.05, 0.05)), (0.25, 0.9, tune(top, tine, 0.2, 1.3)), (0.25, 0.4, tune(low, kalimba, 0.2, 1.3))), 0.2, 0.4)

@sfx(-20)
def ability_overwind(k):
    return room(mix((0, 0.8, ratchet(16, 0.06, 0.022, 1250)), (0.1, 0.45, spring(520, 210, 0.6, 16, 0.05)[::-1]), (0.7, 0.8, tune("E5 G5 B5", kalimba, 0.05)), (0.7, 0.4, felt(110, 0.08))))

@sfx(-20)
def ability_bubble(k):
    swell = glide(0.5, lambda x: 230 * (2.3 ** x) * (1 + 0.03 * np.sin(x * 45)), (1, 0.15)) * np.sin(np.linspace(0, np.pi, int(0.5 * SR)))
    return room(mix((0, 0.8, swell), (0.08, 0.3, bubble(0)), (0.4, 0.5, tine(hz("D6"), 0.8)), (0.46, 0.35, tine(hz("G6"), 0.8))))

@sfx(-20)
def use_oil_can(k):
    """Two squirts from a tin can, then everything runs smoothly again."""
    squirt = mix((0, 0.5, tin(760, 0.03)), (0.02, 0.35, puff(0.12, 900, 3200, 0.035, 0.01)), (0.03, 0.4, spring(480, 300, 0.09, 30)))
    return mix((0, 0.8, squirt), (0.19, 0.8, squirt), (0.4, 0.8, tune("G5 B5 D6", kalimba, 0.06)))

@sfx(-20)
def use_firecracker(k):
    return mix((0, 0.5, puff(0.2, 1500, 4200, 0.05, 0.02)), (0.05, 0.4, puff(0.16, 1500, 4200, 0.04, 0.02)), (0.14, 0.7, whoosh(0.28, 500, 1700, 0.3)), (0.12, 0.6, wood(460, 0.03)))

@sfx(-20)
def use_candy(k):
    crunch = [(0.05 * i, 0.5, mix((0, 1, wood(900 + 170 * i, 0.012)), (0, 0.25, puff(0.03, 1200, 3800, 0.008)))) for i in range(3)]
    return mix(*crunch, (0.18, 0.9, tune("D5 E5 G5 A5 B5", kalimba, 0.05)))

@sfx(-19)
def use_spare_key(k):
    return room(mix((0, 0.35, tin(1100, 0.05)), (0.08, 0.7, ratchet(9, 0.075, 0.04, 1200)), (0.62, 0.6, wood(420, 0.04)), (0.64, 0.8, tune("G4 D5 G5", bell, 0.08, 1.0))))

# Menus.

@sfx(-27)
def ui_click(k):
    return mix((0, 1, wood(560, 0.026)), (0, 0.4, felt(190, 0.025)))

@sfx(-35)
def ui_hover(k):
    return wood(840, 0.014)

@sfx(-27)
def ui_back(k):
    return mix((0, 0.8, wood(520, 0.026)), (0.06, 1, wood(390, 0.03)))

@sfx(-24)
def ui_equip(k):
    return mix((0, 0.7, tin(720, 0.04)), (0.035, 1, wood(440, 0.035)), (0.06, 0.4, kalimba(hz("D5"), 0.5)))

@sfx(-23)
def ui_buy(k):
    return mix((0, 0.5, wood(520, 0.03)), (0.05, 0.6, bell(hz("D6"), 0.4)), (0.12, 0.8, bell(hz("G6"), 0.6)), (0.05, 0.15, tin(1500, 0.05)))

@sfx(-23)
def ui_sell(k):
    return mix(*[(0.055 * i, 0.7, bell(hz(n), 0.35)) for i, n in enumerate(("G6", "E6", "D6", "B5"))], (0, 0.2, tin(1500, 0.04)))

@sfx(-21)
def ui_ready(k):
    return mix((0, 0.5, felt(130, 0.06)), (0, 1, tune("G4+D5 . G5+B5", kalimba, 0.055)))

@sfx(-24)
def ui_error(k):
    return mix((0, 1, wood(210, 0.05)), (0.11, 1, wood(178, 0.06)), (0, 0.3, felt(120, 0.05)), (0.11, 0.3, felt(105, 0.05)))

@sfx(-18)
def ui_start(k):
    return room(mix((0, 0.6, ratchet(8, 0.06, 0.03, 1200)), (0.36, 0.9, tune("G4 B4 D5 G5 B5", kalimba, 0.07)), (0.64, 0.5, bell(hz("G5"), 1.3)), (0.64, 0.4, bell(hz("D6"), 1.3)), (0.64, 0.6, felt(98, 0.12))))


# --- Music ---------------------------------------------------------------------------

CHORDS = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10)}


def chord_tones(name):
    root = name[:2] if name[1:2] == "#" else name[:1]
    return NAMES[root[0]] + ("#" in root), CHORDS[name[len(root):]]


class Tune:
    """Notes are written into a ring buffer: whatever rings past the end lands on the start,
    so the loop has no seam."""

    def __init__(self, bpm, beats_per_bar, bars, swing=0.0):
        self.beat, self.meter, self.bars, self.swing = 60.0 / bpm, beats_per_bar, bars, swing
        self.size = round(bars * beats_per_bar * self.beat * SR)
        self.dry, self.wet = np.zeros((2, self.size)), np.zeros((2, self.size))
        self.melody = []     # (seconds, midi note) of every lead note, for the tuning check
        self.cache = {}

    def add(self, at, sound, level, pan=0.0, echo=0.25):
        """at is in beats; off-beats arrive a little late when the tune swings."""
        beat = int(at + 1e-6)
        part = at - beat
        late = self.swing * 0.5 * (1 - abs(part - 0.5) * 2)
        start = int((at + late) * self.beat * SR + rng.normal(0, 0.003) * SR)
        where = np.arange(start, start + len(sound)) % self.size
        level *= rng.uniform(0.9, 1.08)
        for side, gain in enumerate((np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4))):
            np.add.at(self.dry[side], where, sound * level * gain)
            np.add.at(self.wet[side], where, sound * level * gain * echo)
        return start / SR

    def note(self, at, voice, pitch, level, pan=0.0, beats=1.0, echo=0.25):
        key = (voice.__name__, pitch, beats)
        if key not in self.cache:
            self.cache[key] = voice(hz(pitch), None, beats * self.beat)
        return self.add(at, self.cache[key], level, pan, echo)

    def line(self, first_bar, text, voice, level, pan=0.0, shift=0, lead=False):
        """'G5:.5 r:1 | ...': note:beats, bars split by |. Every bar has to add up."""
        for i, bar in enumerate(text.split("|")):
            at = 0.0
            for token in bar.split():
                name, beats = token.split(":")
                if name != "r":
                    pitch = midi(name) + shift
                    accent = 1.0 if at == int(at) else 0.86
                    start = self.note((first_bar + i) * self.meter + at, voice, pitch, level * accent, pan, float(beats), 0.35)
                    if lead:
                        self.melody.append((start, pitch))
                at += float(beats)
            assert at == self.meter, f"bar {first_bar + i + 1} has {at} beats: {bar}"

    def master(self, loudness):
        # Circular reverb: the tail of the last bar is already in the first one.
        n = self.size
        t = secs(1.6)
        spec = np.fft.rfft(self.wet, axis=1)
        for side in range(2):
            echo = np.zeros(n)
            echo[:len(t)] = noise(1.6, 300, 4500) * np.exp(-t / 0.32) * np.minimum(t / 0.012, 1)
            echo /= np.sqrt(np.sum(echo ** 2))
            spec[side] *= np.fft.rfft(echo)
        out = self.dry + np.fft.irfft(spec, n, axis=1)
        out *= 10 ** ((loudness - weighted_level(out.mean(0), None)) / 20)
        return limit(out)


def voicing(name, low):
    """Chord tones packed upward from a given note."""
    root, tones = chord_tones(name)
    return sorted(low + (root + t - low) % 12 for t in tones)


def root_of(name, low):
    return low + (chord_tones(name)[0] - low) % 12


def music_menu():
    """Cosy waltz in C, 57 s: theme, theme with answer, a middle that wanders to F, theme an octave up."""
    m = Tune(100, 3, 32)
    chords = "C Am F G Em Am Dm G7 C Am F G Am F G7 C F C Dm Am F Em D7 G7 C Am F G C Dm G7 C".split()
    theme = """C5:1 E5:1 G5:1 | A5:2 G5:1 | F5:1 A5:1 C6:1 | B5:2 G5:1 | E5:1 G5:1 B5:1 | C6:1.5 B5:.5 A5:1 | F5:1 A5:.5 G5:.5 F5:1 | D5:2 r:1 |
        C5:1 E5:1 G5:1 | A5:2 G5:1 | F5:.5 G5:.5 A5:1 C6:1 | D6:1.5 B5:.5 G5:1 | E6:1.5 D6:.5 C6:1 | A5:1.5 G5:.5 F5:1 | E5:.5 F5:.5 D5:1 B4:1 | C5:2 r:1"""
    middle = "A5:1 C6:1 F6:1 | E6:2 C6:1 | D6:1 A5:1 F5:1 | E5:2 r:1 | A5:.5 B5:.5 C6:1 A5:1 | G5:2 E5:1 | F#5:1 A5:1 D6:1 | B5:2 r:1"
    last = "C6:1 E6:1 G6:1 | A6:2 G6:1 | F6:1 E6:.5 D6:.5 C6:1 | D6:2 B5:1 | C6:1 G5:1 E5:1 | A5:1.5 F5:.5 D5:1 | G5:1 F5:.5 D5:.5 B4:1 | C5:3"
    m.line(0, theme, tine, 0.5, 0.12, lead=True)
    m.line(16, middle, bell, 0.40, -0.12, lead=True)
    m.line(24, last, tine, 0.42, 0.12, lead=True)
    m.line(24, last, kalimba, 0.26, -0.15, shift=-12)
    m.line(8, "r:3 | r:1 E5:1 C5:1 | r:3 | r:1 D5:1 B4:1 | r:3 | r:1 C5:1 A4:1 | r:3 | r:.5 G4:.5 C5:.5 E5:.5 G5:1", bell, 0.2, -0.4)
    for bar, name in enumerate(chords):
        at = bar * 3
        tones = voicing(name, 55)
        m.note(at, bass, root_of(name, 40), 0.42, 0, 1.6, 0.1)
        if 16 <= bar < 24:      # the middle flows
            for i, k in enumerate((0, 1, 2, 1, 2, 1)):
                m.note(at + i * 0.5, kalimba, tones[k], 0.2, 0.3 - 0.1 * i)
        else:
            for beat in (1, 2):
                for p in tones[-3:]:
                    m.note(at + beat, kalimba, p, 0.15 if beat == 1 else 0.12, 0.25)
        if bar >= 8:
            for p in tones[:3]:
                m.note(at, reed, p, 0.035, -0.2, 2.9, 0.4)
        m.add(at, felt(88, 0.07), 0.16)
        if bar >= 8:
            m.add(at + 1, wood(980, 0.014), 0.05, 0.35)
            m.add(at + 2, wood(860, 0.014), 0.04, 0.35)
    return m, -23


def music_forest():
    """Bouncy adventure in G, 61 s, slightly swung: theme twice, a whistled middle in E minor, theme with everybody."""
    m = Tune(126, 4, 32, swing=0.16)
    chords = "G C G D Em C Am D G C G D C G Am,D G Em Bm C G Am Em C D G C G D Em C D G".split()
    start = "G5:.5 B5:.5 D6:1 E6:1 D6:1 | C6:.5 E6:.5 D6:.5 C6:.5 G5:1 r:1 | B5:.5 D6:.5 G6:1 E6:1 D6:1 |"
    theme = start + """ A5:1.5 B5:.5 A5:1 r:1 | G5:.5 B5:.5 E6:1 D6:.5 B5:.5 G5:1 | E5:.5 G5:.5 C6:1 B5:.5 C6:.5 D6:1 | C6:.5 B5:.5 A5:1 C6:.5 B5:.5 A5:1 | F#5:.5 A5:.5 D6:1 D5:1 r:1 |
        """ + start + " F#6:1 E6:.5 D6:.5 A5:1 r:1 | E6:.5 G6:.5 E6:.5 C6:.5 G5:1 E5:1 | D6:.5 B5:.5 G5:1 D5:1 r:1 | A5:.5 C6:.5 B5:.5 A5:.5 F#5:.5 A5:.5 D6:1 | G5:1 r:.5 D5:.5 G5:1 r:1"
    middle = """E5:1 G5:1 B5:1.5 A5:.5 | F#5:2 D5:1 r:1 | E5:1 G5:1 C6:1.5 B5:.5 | B5:2 G5:1 r:1 |
        A5:1 C6:1 E6:1.5 D6:.5 | B5:2 G5:1 r:1 | C6:.5 B5:.5 A5:.5 G5:.5 E5:1 G5:1 | A5:1 D5:.5 E5:.5 F#5:.5 G5:.5 A5:1"""
    last = start + " F#6:1 E6:.5 D6:.5 A5:1 r:1 | B5:.5 E6:.5 G6:1 F#6:.5 E6:.5 B5:1 | C6:.5 E6:.5 G6:1 E6:.5 D6:.5 C6:1 | D6:.5 C6:.5 A5:.5 F#5:.5 D5:1 F#5:1 | G5:1 B5:.5 D6:.5 G6:1 r:1"
    m.line(0, theme, kalimba, 0.5, 0.1, lead=True)
    m.line(8, theme.split("|", 8)[8], bell, 0.15, -0.3)
    m.line(16, middle, whistle, 0.24, -0.1, lead=True)
    m.line(24, last, kalimba, 0.46, 0.1, lead=True)
    m.line(24, last, whistle, 0.10, -0.25)
    # Answers in the gaps of the melody.
    m.line(1, "r:3 E6:.5 G6:.5 | r:4 | r:3 D6:.5 F#6:.5", bell, 0.16, -0.45)
    m.line(17, "r:3 D6:.5 F#6:.5 | r:4 | r:2 B5:.5 D6:.5 G6:1 | r:4 | r:2 G5:.5 B5:.5 E6:1", bell, 0.2, 0.4)
    for bar, name in enumerate(chords):
        middle_part = 16 <= bar < 24
        for half, chord in enumerate((name.split(",") * 2)[:2]):
            at = bar * 4 + half * 2
            root = root_of(chord, 40)
            m.note(at, bass, root if half == 0 or "," in name else root + 7 - (12 if root > 45 else 0), 0.5, 0, 0.75, 0.08)
            if half and bar % 2:
                m.note(at + 1.5, bass, root, 0.34, 0, 0.4, 0.08)
            tones = voicing(chord, 57)
            if middle_part:     # rolling arpeggio under the whistle
                for i, k in enumerate((0, 1, 2, 1)):
                    m.note(at + i * 0.5, marimba, tones[k], 0.26, 0.35)
            else:
                for beat in (0.5, 1, 1.5) if bar >= 8 else (1,):
                    for p in tones:
                        m.note(at + beat, marimba, p, 0.2 if beat == 1 else 0.11, 0.35)
        at = bar * 4
        for beat in (0, 2) if bar % 4 != 3 else (0, 2, 3.5):
            m.add(at + beat, felt(74, 0.08), 0.42, 0, 0.05)
        if bar >= 4 and not middle_part:
            for beat in (1, 3):
                m.add(at + beat, wood(760, 0.025), 0.15, -0.25)
        if middle_part:
            for beat, f in ((1, 640), (2.5, 760), (3, 640)):
                m.add(at + beat, wood(f, 0.02), 0.1, -0.35)
        if bar >= 8:
            for i in range(8):
                m.add(at + i * 0.5, puff(0.06, 3500, 7500, 0.014, 0.004), 0.022 if i % 2 else 0.012, 0.45, 0.1)
        if bar in (7, 15, 23, 31):
            for i in range(4):
                m.add(at + 3 + i * 0.25, wood(520 + 90 * i, 0.025), 0.1 + 0.03 * i, 0.2)
    return m, -22


def music_boss():
    """Clockwork chase in E minor, 64 s: engine starts, theme twice, wide middle, a tense drop, full theme."""
    m = Tune(150, 4, 40)
    theme2 = "Em D C B Em Am B Em"
    chords = f"Em Em C B  Em C Am B Em C Am B  {theme2}  G D Am Em C G Am B  Em Em C B  {theme2}".split()
    theme = """E5:.5 G5:.5 B5:1 C6:1 B5:1 | A5:.5 G5:.5 E5:1 G5:1 r:1 | A5:.5 C6:.5 E6:1 D6:1 C6:1 | B5:1 D#6:.5 B5:.5 F#5:1 r:1 |
        E6:.5 D6:.5 B5:.5 G5:.5 B5:1 E5:1 | C6:.5 B5:.5 G5:.5 E5:.5 G5:1 C6:1 | A5:.5 B5:.5 C6:.5 D6:.5 E6:1 C6:1 | D#6:1 F#6:.5 D#6:.5 B5:1 r:1"""
    again = """E5:.5 G5:.5 B5:1 C6:1 B5:1 | A5:.5 F#5:.5 D5:1 F#5:1 A5:1 | G5:.5 C6:.5 E6:1 D6:.5 C6:.5 G5:1 | F#5:1 B5:.5 C6:.5 D#6:1 r:1 |
        E6:.5 G6:.5 F#6:.5 E6:.5 B5:1 G5:1 | A5:.5 C6:.5 E6:.5 C6:.5 A5:1 E5:1 | F#5:.5 A5:.5 B5:.5 D#6:.5 F#6:1 D#6:1 | E6:1 B5:.5 G5:.5 E5:1 r:1"""
    middle = "D6:2 B5:1 G5:1 | A5:2 F#5:1 A5:1 | C6:2 A5:1 E5:1 | B5:3 r:1 | E6:2 D6:1 C6:1 | D6:2 B5:1 G5:1 | C6:1 B5:1 A5:1 C6:1 | B5:2 D#6:2"
    drop = "E5:.5 G5:.5 B5:1 C6:1 B5:1 | r:4 | E5:.5 G5:.5 B5:1 C6:1 E6:1 | D#5:.5 F#5:.5 B5:.5 D#6:.5 F#6:1 r:1"
    assert len(chords) == m.bars
    m.line(4, theme, tine, 0.36, 0.1, lead=True)
    m.line(4, theme, marimba, 0.4, -0.1, shift=-12)
    m.line(12, again, tine, 0.36, 0.1, lead=True)
    m.line(12, again, marimba, 0.42, -0.1)
    m.line(20, middle, whistle, 0.27, 0, lead=True)
    m.line(28, drop, tine, 0.36, 0, lead=True)
    m.line(32, again, tine, 0.36, 0.1, lead=True)
    m.line(32, again, marimba, 0.42, -0.1)
    m.line(32, again, whistle, 0.10, 0.25)
    for bar, name in enumerate(chords):
        at = bar * 4
        root = root_of(name, 40)
        minor = name.endswith("m")
        drop_part, middle_part = 28 <= bar < 32, 20 <= bar < 28
        # The engine: a bass riff that never stops.
        for i, step in enumerate((0, 0, 12, 0, 3 if minor else 4, 0, 7, 12)):
            m.note(at + i * 0.5, bass, root + step, 0.42 if i % 4 == 0 else 0.3, 0, 0.4, 0.06)
        tones = voicing(name, 59)
        if middle_part or bar >= 32:
            for i in range(8):
                m.note(at + i * 0.5, kalimba, (tones + [tones[0] + 12])[(0, 1, 2, 3, 2, 1, 2, 1)[i]], 0.17, 0.4 if i % 2 else -0.4)
        elif bar >= 12 and not drop_part:
            for beat in (0.5, 1.5, 2.5, 3.5):
                for p in tones:
                    m.note(at + beat, marimba, p, 0.15, 0.35)
        if bar < 4:
            for i in range(0, 8, 1 if bar >= 2 else 2):
                m.note(at + i * 0.5, kalimba, tones[(0, 1, 2, 1)[i % 4]], 0.26, 0.3 if i % 2 else -0.3)
        if bar >= 4 and not drop_part:
            for p in tones:
                m.note(at, reed, p, 0.03 if not middle_part else 0.045, 0.2, 3.8, 0.4)
        # Ticking clock, drums, tin.
        for i in range(8 if bar < 20 or drop_part else 16):
            step = 0.5 if bar < 20 or drop_part else 0.25
            m.add(at + i * step, wood(1180 if i % 2 else 930, 0.012), 0.10 if i % 4 == 0 else 0.06, -0.3)
        if not drop_part:
            for beat in (0, 1.5, 2) if bar % 2 == 0 else (0, 1.5, 2, 3.5):
                m.add(at + beat, felt(66, 0.09), 0.5, 0, 0.05)
        if bar >= 4 and not drop_part:
            for beat in (1, 3):
                m.add(at + beat, tin(640, 0.035), 0.09, 0.25)
                m.add(at + beat, wood(350, 0.035), 0.2, 0.1)
        if bar in (3, 11, 19, 27, 31, 39):     # tom run into the next part
            for i in range(8):
                m.add(at + 2 + i * 0.25, felt(130 - 7 * i, 0.07), 0.2 + 0.03 * i, -0.5 + i / 7, 0.2)
    return m, -21


MUSIC = {"menu": music_menu, "forest": music_forest, "boss": music_boss}


# --- Levels and files ----------------------------------------------------------------

def ear(f):
    """How strongly we hear each frequency: A-weighting, softened because it undersells
    low thumps at normal listening levels (they would come out far too strong)."""
    f2 = np.maximum(f, 1.0) ** 2
    a = 1.259 * 12194 ** 2 * f2 ** 2 / ((f2 + 20.6 ** 2) * np.sqrt((f2 + 107.7 ** 2) * (f2 + 737.9 ** 2)) * (f2 + 12194 ** 2))
    return a ** 0.6


def weighted_level(s, window=0.1):
    """Loudness in dB, of the loudest window or (None) of the whole."""
    s = np.fft.irfft(np.fft.rfft(s) * ear(np.fft.rfftfreq(len(s), 1 / SR)), len(s))
    if window is None:
        return 10 * np.log10(np.mean(s ** 2) + 1e-12)
    n = int(window * SR)
    total = np.concatenate([[0], np.cumsum(np.concatenate([s ** 2, np.zeros(n)]))])
    return 10 * np.log10(np.max(total[n:] - total[:-n]) / n + 1e-12)


def limit(s, ceiling=0.80):
    """Rounds off peaks above 60 % of the ceiling instead of clipping them."""
    knee = 0.6 * ceiling
    over = np.abs(s) > knee
    s = s.copy()
    s[over] = np.sign(s[over]) * (knee + (ceiling - knee) * np.tanh((np.abs(s[over]) - knee) / (ceiling - knee)))
    return s


def finish(s, loudness):
    """Trim, fade the ends so they can't click, and set the loudness."""
    s = np.fft.irfft(np.fft.rfft(s) * (np.fft.rfftfreq(len(s), 1 / SR) > 35), len(s))
    loud = np.nonzero(np.abs(s) > 0.005 * np.max(np.abs(s)))[0]
    s = s[:loud[-1] + 1]
    ins, outs = int(0.001 * SR), min(int(0.25 * SR), len(s) // 3)
    s[:ins] *= np.linspace(0, 1, ins)
    s[-outs:] *= np.cos(np.linspace(0, np.pi / 2, outs)) ** 2
    # The silence in front gives vorbis room to smear the attack without starting on a step.
    s = np.concatenate([np.zeros(int(0.005 * SR)), s, np.zeros(64)])
    for _ in range(3):      # rounding peaks costs a little loudness
        s = limit(s * 10 ** ((loudness - weighted_level(s)) / 20))
    return s


def write(path, s, quality):
    pcm = (np.clip(s, -1, 1) * 32767 + rng.uniform(-0.5, 0.5, s.shape)).round().astype("<i2")
    channels = 1 if s.ndim == 1 else 2
    if path.suffix == ".wav":
        with wave.open(str(path), "wb") as f:
            f.setnchannels(channels)
            f.setsampwidth(2)
            f.setframerate(SR)
            f.writeframes(pcm.tobytes())
        return
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", str(channels), "-i", "-",
                    "-c:a", "libvorbis", "-q:a", str(quality), "-fflags", "+bitexact", "-flags:a", "+bitexact", str(path)],
                   input=pcm.T.tobytes(), check=True)


def make(wanted):
    global rng
    OUT.mkdir(parents=True, exist_ok=True)
    for name, (loudness, takes, build) in SFX.items():
        if wanted and name not in wanted:
            continue
        for old in list(OUT.glob(f"{name}.*")) + list(OUT.glob(f"{name}_[0-9].*")):
            if old.suffix != ".import":
                old.unlink()
        for k in range(takes):
            rng = np.random.default_rng(zlib.crc32(f"{name}{k}".encode()))     # same files every time
            s = finish(build(k), loudness)
            # Short sounds stay wav: instant to start, and vorbis smears hard attacks.
            kind = "wav" if len(s) < 0.3 * SR else "ogg"
            write(OUT / (f"{name}_{k + 1}.{kind}" if takes > 1 else f"{name}.{kind}"), s, 4)
    for name, build in MUSIC.items():
        if not wanted or "music_" + name in wanted:
            rng = np.random.default_rng(zlib.crc32(name.encode()))
            m, loudness = build()
            write(OUT / f"music_{name}.ogg", m.master(loudness), 2.5)


# --- Measuring -----------------------------------------------------------------------

def read(path, channels):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-f", "f32le", "-ac", str(channels), "-ar", str(SR), "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, "<f4").astype(float).reshape(-1, channels).T


def strongest(s, f, cents=60):
    """Exact frequency near f, as cents away from it."""
    n = 1 << 18
    spec = np.abs(np.fft.rfft(s * np.hanning(len(s)), n))
    freqs = np.fft.rfftfreq(n, 1 / SR)
    near = (freqs > f * 2 ** (-cents / 1200)) & (freqs < f * 2 ** (cents / 1200))
    return 1200 * np.log2(freqs[near][np.argmax(spec[near])] / f)


def check():
    bad = []
    print(f"{'file':26}{'sec':>7}{'peak dB':>9}{'rms dB':>8}{'loud dB':>9}{'centre Hz':>11}{'first':>8}{'last':>8}")
    for path in sorted(OUT.glob("*.wav")) + sorted(OUT.glob("*.ogg")):
        is_music = path.name.startswith("music_")
        x = read(path, 2 if is_music else 1)
        s = x.mean(0)
        spec = np.abs(np.fft.rfft(s)) ** 2
        freqs = np.fft.rfftfreq(len(s), 1 / SR)
        centre = np.sum(spec * freqs) / np.sum(spec)
        peak = np.max(np.abs(x))
        db = lambda v: 20 * np.log10(v + 1e-9)
        loud = weighted_level(s, None if is_music else 0.1)
        print(f"{path.name:26}{len(s) / SR:7.2f}{db(peak):9.1f}{db(np.sqrt(np.mean(s ** 2))):8.1f}{loud:9.1f}{centre:11.0f}{abs(s[0]):8.4f}{abs(s[-1]):8.4f}")
        fail = lambda why: bad.append(f"{path.name}: {why}")
        if peak > 0.92: fail("too close to clipping")
        if not 80 < centre < 3500: fail("dull or shrill")
        if abs(np.mean(s)) > 0.002: fail("dc offset")
        rounded = np.mean(np.abs(x) > 0.48) * 100
        if rounded > 1.5: fail(f"{rounded:.1f} % of it is in the limiter")
        if is_music:
            check_music(path.stem[6:], x, fail)
        else:
            if max(abs(s[0]), abs(s[-1])) > 0.003: fail("clicks at an end")
            if not 0.04 < len(s) / SR < 7.5: fail("odd length")
            if abs(loud - SFX[path.stem if path.stem in SFX else path.stem[:-2]][0]) > 1.0: fail("loudness off target")
    size = sum(p.stat().st_size for p in OUT.iterdir() if p.suffix in (".wav", ".ogg"))
    print(f"total {size / 1e6:.2f} MB")
    if size > 3e6: bad.append("folder over 3 MB")
    print("\n".join(bad) or "all good")
    return 1 if bad else 0


def check_music(name, x, fail):
    global rng
    rng = np.random.default_rng(zlib.crc32(name.encode()))
    m, _ = MUSIC[name]()
    if x.shape[1] != m.size: fail(f"length {x.shape[1]} is not {m.size}")
    # Loop seam: the jump and the fizz across it must look like any other moment of the tune.
    jumps = np.abs(np.diff(x, axis=1))
    seam = np.max(np.abs(x[:, 0] - x[:, -1]))
    print(f"    seam step {seam:.4f}, 99.9 % of all steps are under {np.quantile(jumps, 0.999):.4f}")
    if seam > np.quantile(jumps, 0.999): fail("loop seam clicks")
    around = np.concatenate([x[0, -2048:], x[0, :2048]])
    fizz = lambda s: np.sqrt(np.mean(np.diff(s, 3)[1000:-1000] ** 2))
    usual = [fizz(x[0, i:i + 4096]) for i in range(0, x.shape[1] - 4096, 2048)]
    print(f"    seam fizz is louder than {np.mean(np.array(usual) < fizz(around)) * 100:.0f} % of the tune")
    if fizz(around) > max(usual): fail("loop seam fizz")
    # Every lead note should be found at its pitch in the finished file.
    s = np.concatenate([x.mean(0), x.mean(0)[:SR]])
    off = [abs(strongest(s[int((at + 0.02) * SR):int((at + 0.24) * SR)], hz(p))) for at, p in m.melody if at >= 0]
    print(f"    {len(off)} lead notes, median {np.median(off):.1f} cents off, {np.mean(np.array(off) < 15) * 100:.0f} % within 15 cents")
    if np.mean(np.array(off) < 15) < 0.9: fail("melody out of tune")
    # Energy per pitch class, from the bass up to the top of the melody's fundamentals.
    spec = np.abs(np.fft.rfft(x.mean(0))) ** 2
    freqs = np.fft.rfftfreq(x.shape[1], 1 / SR)
    use = (freqs > 180) & (freqs < 1500)
    pitch = 69 + 12 * np.log2(freqs[use] / 440)
    share = np.bincount(np.round(pitch).astype(int) % 12, spec[use], 12)
    scale = {"menu": "CDEFGAB", "forest": "GABCDE", "boss": "EGABCD"}[name]
    inside = [NAMES[n] for n in scale] + ([] if name == "menu" else [6])
    print(f"    {share[inside].sum() / share.sum() * 100:.1f} % of the energy is in key")
    if share[inside].sum() / share.sum() < 0.9: fail("out of key")
    # Rough check that sections differ and nothing drops out.
    parts = np.array_split(x.mean(0), m.bars // 4)
    print("    level every 4 bars:", " ".join(f"{weighted_level(p, None):.0f}" for p in parts))


if __name__ == "__main__":
    if sys.argv[1:] == ["check"]:
        sys.exit(check())
    make(sys.argv[1:])
