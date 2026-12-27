#!/usr/bin/env python3
"""Synthesises every sound and tune in the game into game/assets/audio. Needs numpy and ffmpeg.

    tools/make_audio.py              make everything
    tools/make_audio.py hit coin     make only these
    tools/make_audio.py check        measure the finished files against the targets below

The style is tiny, dry and light: soft wooden taps, felt and plucks. No noise, no metal, no sub bass,
no echo, nothing much above 6 kHz, because many of these play every second. Tuned effects only use
G A B D E: those notes fit all tunes (menu C major, forest G major, haunted A minor, future D major
without its C#, boss, frozen and frozen_boss E minor).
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
    return NAMES[note[0]] + ("#" in note) + 12 * (int(note[-1]) + 1)


def hz(note):
    return 440.0 * 2 ** (((midi(note) if isinstance(note, str) else note) - 69) / 12)


def secs(dur):
    return np.arange(int(dur * SR)) / SR


def soft_start(t, attack):
    return np.sin(np.clip(t / attack, 0, 1) * np.pi / 2) ** 2


def modes(partials, attack=0.003):
    """Struck object: sum of decaying partials (frequency, level, decay in seconds)."""
    t = secs(max(decay for _, _, decay in partials) * 6)
    out = sum(level * np.sin(2 * np.pi * f * t) * np.exp(-t / decay) for f, level, decay in partials)
    return out * soft_start(t, attack)


def mix(*parts):
    """Parts are (start in seconds, level, signal)."""
    out = np.zeros(max(int(at * SR) + len(s) for at, _, s in parts))
    for at, level, s in parts:
        i = int(at * SR)
        out[i:i + len(s)] += level * s
    return out


# --- The toy box: effects ------------------------------------------------------------

def tap(f, decay=0.014):
    """Fingertip on a small wooden block."""
    return modes([(f, 1, decay), (f * 2.57, 0.07, decay * 0.4)], 0.005)


def felt(f, decay=0.022):
    """Padded mallet: round and short, never a boom."""
    return modes([(f, 1, decay), (f * 2, 0.3, decay * 0.7)], 0.010)


def pluck(note, decay=0.09):
    f = hz(note)
    return modes([(f, 1, decay), (f * 2, 0.10, decay * 0.5), (f * 3, 0.02, decay * 0.25)], 0.010)


def bend(low, high, dur):
    """A soft breath of a tone sliding between two pitches. Stands in for air and springs."""
    x = secs(dur) / dur
    return np.sin(2 * np.pi * np.cumsum(low * (high / low) ** x) / SR) * np.sin(np.pi * x ** 0.7) ** 2


def run(notes, step, decay=0.09, last=0.2):
    """Evenly spaced plucks, '.' waits, '+' together. The last one rings a little longer."""
    names = notes.split()
    return mix(*[(i * step, 0.9, pluck(n, last if i == len(names) - 1 else decay))
                 for i, name in enumerate(names) if name != "." for n in name.split("+")])


# --- Sound effects -------------------------------------------------------------------
# Loudness is the loudest 100 ms, weighted roughly like the ear (dB below full scale).
# Order of importance: your own hit > pickups > hits of others (sound.gd lowers those).
# Swings, steps, spawning and other constant things have no sound at all on purpose.

SFX = {}


def sfx(loudness, longest, takes=1):
    def add(make):
        SFX[make.__name__] = (loudness, longest, takes, make)
        return make
    return add


# Fighting. Heard constantly.

@sfx(-34, 0.10, 4)
def hit(k):
    f = [470, 520, 430, 560][k]
    return mix((0, 1, tap(f, 0.013)), (0, 0.5, felt(f * 0.5, 0.016)))

@sfx(-31.5, 0.14, 2)
def hit_heavy(k):
    return mix((0, 1, felt(190 + 14 * k, 0.026)), (0, 0.7, tap(380 + 25 * k, 0.018)))

@sfx(-31.5, 0.15)
def crit(k):
    return mix((0, 0.8, tap(430, 0.014)), (0, 0.5, felt(215, 0.02)), (0.02, 0.5, pluck("D6", 0.03)))

@sfx(-32, 0.15, 2)
def hurt(k):
    return mix((0, 1, felt(230 - 16 * k, 0.026)), (0.035, 0.5, bend(330, 240, 0.1)))

@sfx(-30, 0.8)
def down(k):
    """Clockwork running out."""
    return mix((0, 0.8, pluck("D5")), (0.12, 0.8, pluck("B4")), (0.27, 0.8, pluck("G4")), (0.46, 0.9, pluck("E4", 0.08)))

@sfx(-30, 0.6)
def revive(k):
    return run("G4 B4 D5 G5", 0.075, 0.06, 0.07)

@sfx(-30, 0.25, 2)
def explode(k):
    return mix((0, 1, felt(170 + 12 * k, 0.04)), (0, 0.5, tap(290 + 20 * k, 0.025)), (0.06, 0.2, tap(470, 0.014)), (0.1, 0.12, tap(560, 0.014)))

@sfx(-36, 0.15, 2)
def bubble(k):
    return mix((0, 1, bend(380 + 30 * k, 640, 0.08)), (0.06, 0.6, bend(560, 820, 0.07)))

# Pickups. sound.gd steps coin upward when many arrive together.

@sfx(-37, 0.12)
def coin(k):
    return pluck("G5", 0.026)

@sfx(-35, 0.25)
def item(k):
    return run("D5 G5", 0.06, 0.04, 0.04)

@sfx(-31, 0.6)
def item_rare(k):
    return run("G4 B4 D5 G5", 0.07, 0.07, 0.08)

@sfx(-29, 1.2)
def level_up(k):
    return mix((0, 1, run("G4 B4 D5 . G5", 0.1, 0.1, 0.2)), (0.4, 0.4, pluck("B4", 0.2)), (0.4, 0.4, pluck("D5", 0.2)))

@sfx(-28, 1.5)
def victory(k):
    """The motif all three tunes share, landing on a chord."""
    return mix((0, 1, run("G4 B4 D5 . E5 . D5", 0.12, 0.13, 0.15)), (0.84, 0.8, run("G4+B4+D5+G5", 1, last=0.17)), (0, 0.5, pluck("G3", 0.15)), (0.84, 0.5, pluck("G3", 0.17)))

@sfx(-29, 1.5)
def defeat(k):
    return mix((0, 0.9, pluck("E5", 0.12)), (0.2, 0.9, pluck("D5", 0.12)), (0.42, 0.9, pluck("B4", 0.13)), (0.72, 0.9, pluck("E4", 0.2)), (0.72, 0.5, pluck("B3", 0.2)))

# Enemies.

@sfx(-35, 0.15, 3)
def foe_die(k):
    """Two loose wooden pieces."""
    f = [410, 370, 450][k]
    return mix((0, 1, tap(f, 0.016)), (0.05, 0.6, tap(f * 0.75, 0.014)))

# Boss.

@sfx(-29, 0.8)
def boss_roar(k):
    """A big wooden creak."""
    return mix((0, 1, bend(150, 230, 0.4)), (0.3, 0.9, bend(240, 140, 0.45)), (0, 0.35, bend(300, 460, 0.4)), (0.3, 0.3, bend(480, 280, 0.45)))

@sfx(-29, 0.3)
def boss_slam(k):
    return mix((0, 1, felt(155, 0.045)), (0, 0.6, felt(240, 0.035)), (0.09, 0.2, tap(420)))

@sfx(-29, 0.9)
def boss_phase(k):
    """Winding tighter, then two warning notes."""
    winding = [(0.07 * i, 0.3 + 0.05 * i, tap(400 * 1.09 ** i)) for i in range(6)]
    return mix(*winding, (0.45, 0.8, run("E4+B4 E5", 0.13, 0.08, 0.07)))

@sfx(-28, 0.9)
def boss_die(k):
    return mix((0, 0.8, felt(140, 0.05)), (0.08, 0.4, tap(420)), (0.15, 0.35, tap(350)), (0.24, 0.8, run("E4 G4 B4 E5", 0.09, 0.08, 0.09)))

# Sandbox Desert.

@sfx(-34, 0.35)
def sand_spout(k):
    """A soft push from below, then a few grains landing."""
    return mix((0, 1, bend(180, 420, 0.22)), (0, 0.5, felt(175, 0.03)), (0.2, 0.25, tap(520, 0.01)), (0.26, 0.18, tap(470, 0.01)))

@sfx(-32, 0.7)
def sand_fall(k):
    """A sandcastle that gives way: it sinks, and the last lumps follow."""
    return mix((0, 0.9, bend(330, 170, 0.4)), (0.1, 0.8, felt(200, 0.035)), (0.26, 0.6, felt(175, 0.035)), (0.4, 0.3, tap(360, 0.014)), (0.5, 0.2, tap(310, 0.014)))

# Dicey Heights.

@sfx(-33, 0.45)
def die_roll(k):
    """One big wooden die that turns over twice and lies still."""
    return mix((0, 0.9, felt(190, 0.03)), (0, 0.4, tap(330, 0.016)), (0.13, 0.5, tap(290, 0.014)), (0.23, 0.3, tap(310, 0.012)))

@sfx(-35, 0.35)
def tile_flip(k):
    """A few boards that turn over, not quite together."""
    return mix((0, 0.7, bend(210, 330, 0.12)), (0.1, 0.6, felt(200, 0.025)), (0.14, 0.25, tap(380, 0.012)))

# The level.

@sfx(-34, 0.45)
def gate_open(k):
    return mix((0, 0.6, tap(300)), (0.09, 0.7, tap(340)), (0.18, 1, run("D4 G4", 0.08, 0.05, 0.045)))

@sfx(-33, 0.3)
def gate_close(k):
    return mix((0, 0.6, tap(340)), (0.09, 1, felt(180, 0.032)), (0.09, 0.5, tap(280, 0.02)))

@sfx(-32, 0.6)
def chest_open(k):
    return mix((0, 0.6, tap(360)), (0.09, 0.9, run("D4 G4 B4 D5", 0.07, 0.06, 0.07)))

@sfx(-31, 0.6)
def wave_start(k):
    return mix((0, 0.8, felt(190, 0.03)), (0.13, 0.8, felt(190, 0.03)), (0.26, 0.9, pluck("D4", 0.06)), (0.26, 0.6, pluck("A4", 0.06)))

@sfx(-31, 0.8)
def checkpoint(k):
    return run("G4 D5 B4 G5", 0.11, 0.09, 0.09)

# Abilities and consumables.

@sfx(-34, 0.35)
def ability_whirl(k):
    return mix(*[(0.09 * i, 0.9 - 0.15 * i, bend(300 + 40 * i, 480 + 50 * i, 0.12)) for i in range(3)])

@sfx(-33, 0.3)
def ability_leap(k):
    return mix((0, 1, bend(230, 560, 0.24)), (0, 0.4, felt(200)))

@sfx(-34, 0.25)
def ability_bomb(k):
    return mix((0, 0.8, tap(330, 0.018)), (0.04, 0.6, bend(280, 420, 0.15)))

@sfx(-35, 5.0)
def ability_music_box(k):
    """Healing tune: the shared motif, then an answer that comes home."""
    top = "G4 . B4 . D5 . . . E5 . D5 . . . B4 . A4 . B4 . G4"
    low = "G3 . . . . . . . E3 . . . . . . . D3 . . . G3"
    return mix((0, 0.9, run(top, 0.21, 0.3, 0.16)), (0, 0.35, run(low, 0.21, 0.35, 0.16)))

@sfx(-33, 0.5)
def ability_overwind(k):
    return mix(*[(0.045 * i, 0.4 + 0.08 * i, tap(420 * 1.08 ** i, 0.01)) for i in range(6)], (0.29, 0.8, pluck("E5", 0.035)))

@sfx(-34, 0.35)
def ability_bubble(k):
    return mix((0, 1, bend(260, 520, 0.22)), (0.18, 0.4, pluck("D5", 0.03)))

@sfx(-34, 0.35)
def use_oil_can(k):
    return mix((0, 0.7, tap(520)), (0.08, 0.7, tap(560)), (0.17, 0.8, pluck("B4", 0.03)))

@sfx(-35, 0.2)
def use_firecracker(k):
    return mix((0, 0.7, tap(480)), (0.03, 0.7, bend(360, 620, 0.14)))

@sfx(-34, 0.35)
def use_candy(k):
    return run("D5 E5 G5", 0.065, 0.04, 0.035)

@sfx(-32, 0.5)
def use_spare_key(k):
    return mix((0, 0.5, tap(450)), (0.07, 0.6, tap(490)), (0.16, 0.9, run("G4 D5", 0.08, 0.05, 0.05)))

# Ultimates: a short flourish each, a little above ordinary abilities.

@sfx(-32, 0.45)
def ult_ready(k):
    return run("D5 G5", 0.1, 0.06, 0.055)

@sfx(-30, 0.6)
def ult_guard(k):
    """A shield set down."""
    return mix((0, 1, felt(165, 0.045)), (0, 0.5, tap(330, 0.022)), (0.1, 0.6, run("G3+D4+G4", 1, last=0.08)))

@sfx(-30, 0.6)
def ult_brawler(k):
    """Three knocks, each bigger."""
    return mix(*[(0.1 * i, 0.6 + 0.2 * i, felt(270 - 25 * i, 0.03)) for i in range(3)], (0.2, 0.5, pluck("E4", 0.06)), (0.2, 0.4, pluck("B4", 0.06)))

@sfx(-30, 0.7)
def ult_tinker(k):
    """Gears catching one after another."""
    return mix(*[(0.055 * i, 0.5, tap([400, 500, 450, 560, 510][i])) for i in range(5)], (0.28, 0.9, run("E4 B4 E5", 0.07, 0.05, 0.055)))

@sfx(-30, 0.7)
def ult_puppet(k):
    """Strings pulled up, then a little skip."""
    return mix((0, 0.8, bend(260, 520, 0.25)), (0.2, 0.9, run("A4 D5 A4 E5", 0.08, 0.05, 0.05)))

@sfx(-30, 0.9)
def ult_music(k):
    return run("G4 B4 D5 E5 D5+G5", 0.09, 0.12, 0.1)

@sfx(-31, 0.6)
def ult_guard_parade(k):
    """Four small feet in step."""
    return mix(*[(0.12 * i, 0.8 if i % 2 == 0 else 0.6, tap(380 if i % 2 == 0 else 330, 0.014)) for i in range(4)], (0.36, 0.5, pluck("G4", 0.05)))

@sfx(-31, 0.6)
def ult_guard_magnet(k):
    """A hum that leans in, then a soft thud."""
    return mix((0, 0.7, bend(220, 330, 0.34)), (0.34, 1, felt(165, 0.045)))

@sfx(-31, 0.5)
def ult_brawler_top(k):
    """A string pulled off a top."""
    return mix((0, 0.7, bend(240, 480, 0.3)), (0.28, 0.6, pluck("E4", 0.05)))

@sfx(-31, 0.5)
def ult_brawler_punch(k):
    """A lid, a spring, a pillow."""
    return mix((0, 0.5, tap(430)), (0.09, 0.5, tap(430)), (0.18, 0.7, bend(260, 420, 0.12)), (0.29, 1, felt(180, 0.045)))

@sfx(-31, 0.7)
def ult_tinker_train(k):
    """Two notes of a toy whistle, felt wheels below."""
    return mix((0, 0.8, pluck("B4", 0.09)), (0, 0.6, pluck("D5", 0.09)), (0.16, 0.8, pluck("B4", 0.09)), (0.16, 0.6, pluck("E5", 0.09)), *[(0.3 + 0.08 * i, 0.4, felt(210, 0.02)) for i in range(3)])

@sfx(-31, 0.6)
def ult_tinker_coil(k):
    """Three pieces click together, and a light goes on."""
    return mix(*[(0.09 * i, 0.6, tap(340 + 60 * i)) for i in range(3)], (0.3, 0.8, run("G4 D5", 0.07, 0.05, 0.06)))

@sfx(-31, 0.6)
def ult_puppet_curtain(k):
    """Cloth drawn shut, one small bow."""
    return mix((0, 0.8, bend(420, 240, 0.3)), (0.28, 0.7, run("E5 A4", 0.1, 0.05, 0.06)))

@sfx(-31, 0.6)
def ult_puppet_strings(k):
    """A few strings pulled tight."""
    return run("A4 D5 G5+E5", 0.08, 0.05, 0.07)

@sfx(-31, 0.7)
def ult_maker_march(k):
    """Boom, boom, tap-tap."""
    return mix((0, 1, felt(170, 0.04)), (0.2, 1, felt(170, 0.04)), (0.36, 0.5, tap(420)), (0.44, 0.5, tap(420)), (0.44, 0.4, pluck("G4", 0.05)))

@sfx(-33, 1.0)
def ult_maker_lullaby(k):
    """A cradle song's last three notes, very slow."""
    return run("E5 B4 G4", 0.2, 0.12, 0.12)

@sfx(-30, 0.9)
def ult_together(k):
    """A big key turned three times, and a wide warm chord."""
    return mix(*[(0.11 * i, 0.5, tap(300 + 40 * i)) for i in range(3)], (0.36, 0.9, run("G3+D4+G4 B4+D5", 0.1, 0.12, 0.13)))
@sfx(-31, 0.7)
def ult_archer(k):
    """Rubber pulled back, let go, and a soft plop."""
    return mix((0, 0.7, bend(210, 330, 0.32)), (0.34, 0.6, pluck("D4", 0.06)), (0.46, 0.9, bend(300, 190, 0.12)))

@sfx(-32, 0.6)
def ult_archer_target(k):
    """A nail tapped in twice, then a little bell."""
    return mix((0, 0.7, tap(360)), (0.12, 0.7, tap(360)), (0.26, 0.8, run("B4+E5", 0.1, 0.08)))

@sfx(-32, 0.7)
def ult_archer_pegs(k):
    """Pegs popping up one after the other."""
    return mix(*[(0.06 * i, 0.6, tap(300 + 36 * i)) for i in range(5)], (0.32, 0.7, run("G4 B4", 0.07, 0.05, 0.06)))

# Menus.

@sfx(-40, 0.06)
def ui_click(k):
    return tap(430, 0.009)

@sfx(-40, 0.12)
def ui_back(k):
    return mix((0, 0.7, tap(430, 0.009)), (0.045, 1, tap(340, 0.011)))

@sfx(-38, 0.12)
def ui_equip(k):
    return mix((0, 0.7, tap(380, 0.01)), (0.03, 0.8, pluck("D5", 0.016)))

@sfx(-36, 0.25)
def ui_buy(k):
    return run("D5 G5", 0.055, 0.03, 0.035)

@sfx(-36, 0.25)
def ui_sell(k):
    return run("G5 D5", 0.055, 0.03, 0.035)

@sfx(-34, 0.35)
def ui_ready(k):
    return run("G4 D5", 0.08, 0.05, 0.045)

@sfx(-37, 0.2)
def ui_error(k):
    return mix((0, 1, felt(250, 0.016)), (0.08, 1, felt(215, 0.018)))

@sfx(-31, 0.7)
def ui_start(k):
    return run("G4 B4 D5 G5", 0.08, 0.07, 0.09)

@sfx(-35, 0.3)
def room_wait(k):
    """A friend has arrived; the others are still missing."""
    return run("D5 E5", 0.08, 0.04, 0.04)

@sfx(-31, 0.8)
def room_start(k):
    return mix((0, 1, run("D4 G4 B4 D5", 0.09, 0.08, 0.1)), (0.27, 0.5, pluck("G4", 0.1)))

@sfx(-38, 0.2)
def map_open(k):
    return mix((0, 0.6, tap(340)), (0.03, 0.8, bend(300, 480, 0.13)))

@sfx(-38, 0.2)
def map_close(k):
    return mix((0, 0.8, bend(460, 300, 0.12)), (0.1, 0.6, tap(320)))

@sfx(-33, 0.45)
def perk(k):
    return run("B4 D5 E5", 0.075, 0.05, 0.05)

@sfx(-33, 0.45)
def class_pick(k):
    return mix((0, 0.5, felt(220)), (0, 0.9, run("G4+D5 B4", 0.1, 0.06, 0.055)))

@sfx(-40, 0.62)
def tic_hoot(k):
    """The shopkeeper is pleased: two round, breathy hoots, far away in her felt."""
    def hoo(note, dur):
        t = secs(dur)
        f = hz(note) * (1 + 0.03 * np.exp(-t / 0.05) - 0.03 * t / dur)
        tone = np.sin(2 * np.pi * np.cumsum(f) / SR)
        return tone * np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 1.5
    return mix((0, 0.7, hoo("E4", 0.17)), (0.23, 1, hoo("D4", 0.33)))


# Frozen Music Box. Its glowing plates play up the chord, one note each.

def frost_note(note):
    return lambda k: mix((0, 1, pluck(note, 0.11)), (0, 0.12, pluck(midi(note) + 12, 0.05)))

for _i, _note in enumerate("G4 B4 D5 E5 G5".split()):
    SFX[f"frost_note_{_i + 1}"] = (-33.5, 0.45, 1, frost_note(_note))

@sfx(-32, 0.9)
def frost_all(k):
    """The whole little melody was caught: everything around freezes."""
    return mix((0, 0.8, run("G5 E5 D5 B4", 0.07, 0.09, 0.14)), (0.3, 0.8, pluck("E4", 0.12)), (0.3, 0.5, pluck("B4", 0.12)))

@sfx(-37, 0.3)
def frost_pipe(k):
    """A small organ pipe pops out of the snow."""
    return mix((0, 0.5, felt(196, 0.03)), (0.01, 0.6, bend(330, 392, 0.24)))


# --- The toy box: music --------------------------------------------------------------

def ring(f):
    """High notes die away sooner, like on real tines."""
    return (440.0 / f) ** 0.5


def kalimba(f, _hold):
    r = ring(f)
    return modes([(f, 1, 0.5 * r), (2 * f, 0.10, 0.25 * r), (3 * f, 0.02, 0.1 * r)], 0.014)


def marimba(f, _hold):
    r = ring(f)
    return modes([(f, 1, 0.2 * r), (3.93 * f, 0.03, 0.04)], 0.012)


def bass(f, hold):
    dur = hold + 0.15
    t = secs(dur)
    s = sum(level * np.sin(2 * np.pi * f * n * t) * np.exp(-t / decay) for n, level, decay in ((1, 1, 0.6), (2, 0.4, 0.35), (3, 0.12, 0.2)))
    return s * soft_start(t, 0.012) * soft_start(dur - t, 0.15)


def held(f, hold, harmonics, attack, release, vibrato=0.0):
    dur = hold + release
    t = secs(dur)
    phase = 2 * np.pi * np.cumsum(f * (1 + vibrato * np.sin(2 * np.pi * 4.6 * t) * np.clip((t - 0.3) / 0.5, 0, 1))) / SR
    tone = sum(level * np.sin(phase * (i + 1)) for i, level in enumerate(harmonics))
    return tone * soft_start(t, attack) * soft_start(dur - t, release)


def whistle(f, hold):
    """Little wooden flute."""
    return held(f, hold * 0.92, (1, 0.10, 0.04), 0.09, 0.16, 0.0025)


def pad(f, hold):
    """Quiet warm bed under the plucks."""
    return held(f, hold, (1, 0.2, 0.06), 0.5, 0.6)


def music_box(f, _hold):
    """Two tines a hair apart, so every note shimmers slowly."""
    r = ring(f)
    return modes([(f * 0.999, 0.6, 0.6 * r), (f * 1.001, 0.4, 0.7 * r), (2 * f, 0.07, 0.25 * r), (3 * f, 0.015, 0.08 * r)], 0.018)


def ghost(f, hold):
    """A shy little hum that slides in and out."""
    return held(f, hold * 0.9, (1, 0.07, 0.02), 0.22, 0.4, 0.004)


def bloop(f, _hold):
    """Round toy synth: almost a sine, dropping onto its note like a small bounce."""
    t = secs(1.8 * ring(f))
    phase = 2 * np.pi * np.cumsum(f * (1 + 0.02 * np.exp(-t / 0.015))) / SR
    return (np.sin(phase) + 0.05 * np.sin(3 * phase) * np.exp(-t / 0.08)) * np.exp(-t / (0.3 * ring(f))) * soft_start(t, 0.016)


def glow(f, hold):
    """Soft held synth."""
    return held(f, hold * 0.92, (1, 0.05, 0.05), 0.14, 0.25, 0.002)


def glass(f, hold):
    """A wet finger on the rim of a glass."""
    return held(f, hold * 0.95, (1, 0.03, 0.05), 0.2, 0.55, 0.0022)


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
            self.cache[key] = voice(hz(pitch), beats * self.beat)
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
            echo[:len(t)] = rng.standard_normal(len(t)) * np.exp(-t / 0.3) * soft_start(t, 0.02)
            echo /= np.sqrt(np.sum(echo ** 2))
            spec[side] *= np.fft.rfft(echo)
        spec = (spec * mellow(n, 2500) + np.fft.rfft(self.dry, axis=1)) * mellow(n, 5000)
        out = np.fft.irfft(spec, n, axis=1)
        out *= 10 ** ((loudness - weighted_level(out.mean(0), None)) / 20)
        return limit(out)


def voicing(name, low):
    """Chord tones packed upward from a given note."""
    root, tones = chord_tones(name)
    return sorted(low + (root + t - low) % 12 for t in tones)


def root_of(name, low):
    return low + (chord_tones(name)[0] - low) % 12


def music_menu():
    """Slow waltz in C, 69 s: theme, answer, a middle in A minor, theme again."""
    m = Tune(84, 3, 32)
    chords = "C F C G Am F G C  C F F C Dm C G C  Am Em F C Dm F G G  C F C G Am F G C".split()
    theme = """C4:1 E4:1 G4:1 | A4:3 | G4:2 E4:1 | D4:3 | C4:1 E4:1 G4:1 | C5:3 | B4:2 A4:1 | G4:3 |
        C4:1 E4:1 G4:1 | A4:3 | C5:2 A4:1 | G4:3 | F4:1 A4:1 G4:1 | E4:2 D4:1 | D4:2 B3:1 | C4:3"""
    middle = "E4:2 A4:1 | G4:3 | F4:2 A4:1 | E4:3 | D4:2 F4:1 | A4:2 C5:1 | B4:3 | r:3"
    last = "C4:1 E4:1 G4:1 | A4:3 | G4:2 E4:1 | D4:3 | E4:1 G4:1 C5:1 | A4:2 F4:1 | E4:1 D4:2 | C4:3"
    m.line(0, theme, kalimba, 0.5, 0.1, lead=True)
    m.line(16, middle, whistle, 0.26, -0.1, lead=True)
    m.line(24, last, kalimba, 0.5, 0.1, lead=True)
    for bar, name in enumerate(chords):
        tones = voicing(name, 55)
        m.note(bar * 3, bass, root_of(name, 40), 0.34, 0, 2.4, 0.1)
        for beat, k in ((1, 1), (2, 2)):
            m.note(bar * 3 + beat, kalimba, tones[k], 0.13, 0.25)
        if bar >= 8:
            for p in tones:
                m.note(bar * 3, pad, p, 0.05, -0.2, 2.8, 0.3)
    return m, -34


def music_forest():
    """An easy walk in G, 74 s: theme twice, a whistled middle in E minor, theme with everybody."""
    m = Tune(104, 4, 32, swing=0.1)
    chords = "G C G D G C D G  G C Am D Em Am D G  Em Em C G Am Am D D  G C G D Em C D G".split()
    theme = """G4:1 B4:1 D5:2 | E5:2 D5:2 | B4:1 A4:1 G4:2 | A4:3 r:1 | G4:1 B4:1 D5:2 | E5:1 G5:1 E5:2 | D5:1 B4:1 A4:1 B4:1 | G4:3 r:1 |
        G4:1 B4:1 D5:2 | E5:2 D5:2 | C5:1 B4:1 A4:2 | F#4:3 r:1 | E4:1 G4:1 B4:2 | C5:1 B4:1 A4:2 | B4:1 A4:1 F#4:1 A4:1 | G4:3 r:1"""
    middle = "B4:3 A4:1 | G4:3 r:1 | E4:1 G4:1 C5:2 | B4:3 r:1 | A4:3 B4:1 | C5:2 E5:2 | D5:3 C5:1 | A4:3 r:1"
    last = "G4:1 B4:1 D5:2 | E5:2 D5:2 | B4:1 A4:1 G4:2 | A4:3 r:1 | B4:1 D5:1 G5:2 | E5:2 C5:2 | D5:1 B4:1 A4:2 | G4:4"
    m.line(0, theme, kalimba, 0.46, 0.1, lead=True)
    m.line(16, middle, whistle, 0.24, -0.1, lead=True)
    m.line(24, last, kalimba, 0.44, 0.1, lead=True)
    m.line(24, last, whistle, 0.07, -0.25)
    for bar, name in enumerate(chords):
        at = bar * 4
        root = root_of(name, 40)
        tones = voicing(name, 55)
        m.note(at, bass, root, 0.36, 0, 1.5, 0.08)
        m.note(at + 2, bass, root + 7 - (12 if root > 45 else 0), 0.26, 0, 1.2, 0.08)
        if 16 <= bar < 24:
            for i, k in enumerate((0, 1, 2, 1)):
                m.note(at + i, kalimba, tones[k], 0.15, 0.3)
            for p in tones:
                m.note(at, pad, p, 0.04, -0.2, 3.8, 0.3)
        else:
            for beat in (1, 3):
                for p in tones[1:]:
                    m.note(at + beat, marimba, p, 0.13, 0.3)
    return m, -34


def music_haunted():
    """A sleepy music-box waltz in A minor, 65 s: theme twice, a humming ghost, theme with both."""
    m = Tune(88, 3, 32)
    chords = "Am Am Dm Em F C Em Em  Am Am Dm Em F Dm Em Am  F F Em Em Dm Dm Em Em  Am Am Dm Em F Dm Em Am".split()
    theme = """A4:2 C5:1 | E4:3 | F4:2 A4:1 | G4:3 | A4:2 C5:1 | G4:2 E4:1 | D4:1 E4:1 G4:1 | E4:3 |
        A4:2 C5:1 | E4:3 | F4:2 A4:1 | G4:3 | A4:2 C5:1 | D5:2 C5:1 | B4:2 G4:1 | A4:3"""
    middle = "A4:3 | C5:2 A4:1 | B4:3 | G4:3 | F4:3 | A4:2 F4:1 | E4:2 G4:1 | E4:3"
    last = "A4:2 C5:1 | E4:3 | F4:2 A4:1 | G4:3 | A4:2 C5:1 | D5:2 C5:1 | B4:2 G4:1 | A4:3"
    m.line(0, theme, music_box, 0.44, 0.1, lead=True)
    m.line(16, middle, ghost, 0.2, -0.1, lead=True)
    m.line(24, last, music_box, 0.42, 0.1, lead=True)
    m.line(24, last, ghost, 0.06, -0.25)
    for bar, name in enumerate(chords):
        at = bar * 3
        tones = voicing(name, 55)
        m.note(at, bass, root_of(name, 40), 0.3, 0, 2.4, 0.1)
        # Tick, tock: the first time round only every second bar answers.
        if bar >= 8 or bar % 2:
            m.note(at + 1, music_box, tones[1], 0.12, 0.3)
            m.note(at + 2, music_box, tones[2], 0.1, 0.3)
        if bar >= 16:
            for p in tones:
                m.note(at, pad, p, 0.04, -0.2, 2.8, 0.3)
    return m, -35


def music_future():
    """A calm, bouncy toy synth in D, 65 s: theme, a glowing middle, a breather, theme with both."""
    m = Tune(104, 4, 28, swing=0.1)
    chords = "D Bm G Em D Bm Em D  G D Em Bm G D Em D  Bm G Em D  D Bm G Em D Bm Em D".split()
    theme = """D4:1 F#4:1 A4:2 | B4:2 A4:2 | B4:1.5 A4:0.5 G4:2 | E4:3 r:1 |
        D4:1 F#4:1 A4:2 | D5:2 B4:2 | G4:1.5 F#4:0.5 E4:2 | D4:3 r:1"""
    middle = "B4:3 A4:1 | F#4:4 | G4:2 B4:2 | D5:3 r:1 | B4:2 D5:2 | A4:3 F#4:1 | G4:2 E4:2 | A4:3 r:1"
    breather = "F#4:1 r:1 B4:2 | r:4 | E4:1 r:1 B4:2 | A4:3 r:1"
    m.line(0, theme, bloop, 0.44, 0.1, lead=True)
    m.line(8, middle, glow, 0.17, -0.1, lead=True)
    m.line(16, breather, bloop, 0.38, 0.1, lead=True)
    m.line(20, theme, bloop, 0.42, 0.1, lead=True)
    m.line(20, theme, glow, 0.06, -0.25)
    for bar, name in enumerate(chords):
        at = bar * 4
        root = root_of(name, 40)
        tones = voicing(name, 55)
        m.note(at, bass, root, 0.32, 0, 1.3, 0.08)
        if not 16 <= bar < 20:
            m.note(at + 2.5, bass, root, 0.2, 0, 0.8, 0.08)
            # Two little bounces between the beats.
            m.note(at + 1.5, bloop, tones[1], 0.12, 0.3)
            m.note(at + 3, bloop, tones[2], 0.11, 0.3)
        if bar >= 8:
            for p in tones:
                m.note(at, pad, p, 0.035, -0.2, 3.8, 0.3)
    return m, -35


# Eight bars that everything in the frozen world is built on. Both of its tunes tick at exactly 90 beats
# a minute, three to a bar, because the enemies there keep time with them (see frozen_beat.gd).
FROST = "Em Bm C G Am Em C D".split()


def music_frozen():
    """A round for two music boxes over the same eight bars, 64 s. One box starts alone, the other
    answers with the phrase it has just heard, a glass joins in, and then the spring runs low."""
    m = Tune(90, 3, 32)
    long = "B4:3 | D5:2 B4:1 | C5:3 | B4:2 G4:1 | A4:3 | B4:2 G4:1 | E4:2 G4:1 | F#4:3"
    falling = """E5:1 B4:1 G4:1 | F#4:1 B4:1 D5:1 | E5:1 C5:1 G4:1 | D5:1 B4:1 G4:1 |
        C5:1 A4:1 E4:1 | G4:1 B4:1 E5:1 | G5:1 E5:1 C5:1 | D5:2 A4:1"""
    turning = """G5:1 F#5:.5 E5:.5 B4:1 | F#5:1 D5:1 B4:1 | E5:1 D5:.5 C5:.5 G4:1 | B4:1 D5:.5 G5:.5 D5:1 |
        E5:1 C5:.5 D5:.5 E5:1 | B4:2 E5:1 | C5:1 E5:.5 D5:.5 C5:1 | A4:1 D5:1 F#4:1"""
    last = "B4:3 | D5:2 B4:1 | C5:3 | B4:2 G4:1 | A4:3 | B4:2 G4:1 | E4:3 | r:3"
    m.line(0, long, music_box, 0.44, 0.15, lead=True)
    m.line(8, falling, music_box, 0.42, 0.15, lead=True)
    m.line(8, long, music_box, 0.17, -0.45, -12)
    m.line(16, turning, music_box, 0.4, 0.15, lead=True)
    m.line(16, falling, music_box, 0.13, -0.45, -12)
    m.line(16, long, glass, 0.075, 0.0)
    m.line(24, last, glass, 0.2, 0.0, lead=True)
    m.line(24, falling.rsplit("|", 2)[0], music_box, 0.1, -0.4)
    for bar in range(32):
        at = bar * 3
        name = FROST[bar % 8]
        tones = voicing(name, 52)
        m.note(at, bass, root_of(name, 40), 0.27, 0, 2.5, 0.1)
        if bar < 4 or bar >= 30:
            continue        # it starts and ends almost bare
        if bar < 24:
            m.note(at + 1, music_box, tones[1], 0.1, 0.35)
            m.note(at + 2, music_box, tones[2], 0.09, 0.35)
        elif bar % 2 == 0:
            m.note(at + 1.5, music_box, tones[2], 0.08, 0.35)
        if bar >= 12:
            for p in tones:
                m.note(at, pad, p, 0.035, -0.2, 2.8, 0.35)
    return m, -35.5


def music_frozen_boss():
    """The maestro turns the same eight bars into a heavy-footed waltz, 72 s."""
    m = Tune(90, 3, 36)
    stomp = """E4:1.5 F#4:.5 G4:1 | F#4:2 B4:1 | G4:1.5 A4:.5 B4:1 | D5:2 B4:1 |
        C5:1.5 B4:.5 A4:1 | B4:2 E4:1 | G4:1 E4:1 C5:1 | F#4:2 r:1"""
    whirl = """E5:.5 D5:.5 B4:1 G4:1 | F#4:.5 G4:.5 B4:1 D5:1 | C5:.5 B4:.5 G4:1 E4:1 | D5:.5 B4:.5 G4:1 B4:1 |
        A4:.5 B4:.5 C5:1 E5:1 | B4:2 G4:1 | C5:.5 B4:.5 A4:1 G4:1 | A4:1 F#4:1 D4:1"""
    aria = "E5:2 C5:1 | D5:2 A4:1 | B4:3 | G4:2 B4:1 | C5:1 D5:1 E5:1 | F#5:2 D5:1 | E5:3 | r:3"
    chords = FROST[:4] + FROST + FROST + "C D Em Em C D Em Bm".split() + FROST
    m.line(4, stomp, kalimba, 0.44, 0.1, lead=True)
    m.line(12, whirl, kalimba, 0.4, 0.1, lead=True)
    m.line(12, stomp, music_box, 0.12, -0.4)
    m.line(20, aria, glass, 0.2, 0.0, lead=True)
    m.line(28, stomp, kalimba, 0.42, 0.1, lead=True)
    m.line(28, whirl, music_box, 0.17, -0.4)
    for bar, name in enumerate(chords):
        at = bar * 3
        root = root_of(name, 40)
        tones = voicing(name, 55)
        m.note(at, bass, root, 0.38, 0, 1.2, 0.06)
        m.add(at, felt(110, 0.04), 0.2, 0, 0.05)
        for beat in (1, 2):
            if 20 <= bar < 28:
                m.note(at + beat, music_box, tones[beat], 0.11, 0.3)
            else:
                for p in tones[1:]:
                    m.note(at + beat, marimba, p, 0.13, 0.3)
        if bar % 2 and bar >= 4:
            m.note(at + 2.5, bass, root + 7, 0.17, 0, 0.4, 0.05)
        if bar >= 12:
            for p in tones:
                m.note(at, pad, p, 0.038, -0.2, 2.8, 0.3)
    return m, -33


def oud(f, _hold):
    """A soft gut string on a small wooden box: rounder than a guitar, with a short warm body."""
    r = ring(f)
    return modes([(f, 1, 0.42 * r), (2 * f, 0.26, 0.24 * r), (3 * f, 0.09, 0.14 * r), (4 * f, 0.025, 0.07 * r), (f * 0.5, 0.05, 0.08)], 0.011)


def music_desert():
    """A lazy stroll in D, 75 s, plucked: theme, answer, a flute over a low string, theme with both.
    The F natural and C natural of the middle give it its late-afternoon colour."""
    m = Tune(96, 4, 30, swing=0.14)
    chords = "D D G D Bm G Em D  G D Em Bm G D Em D  Dm C Dm C G Dm  D D G D Bm G Em D".split()
    theme = """D4:1.5 E4:0.5 F#4:1 A4:1 | B4:1.5 A4:0.5 F#4:2 | G4:1 B4:1 A4:1 G4:1 | F#4:3 r:1 |
        B4:1.5 A4:0.5 F#4:1 D4:1 | E4:1 G4:1 B4:2 | A4:1.5 G4:0.5 E4:1 F#4:1 | D4:3 r:1"""
    answer = """B4:1 D5:2 B4:1 | A4:1.5 F#4:0.5 A4:2 | G4:1 E4:1 G4:1 B4:1 | F#4:3 r:1 |
        B4:1 D5:1 E5:1 D5:1 | A4:1.5 B4:0.5 A4:2 | G4:1 F#4:1 E4:1 G4:1 | D4:3 r:1"""
    middle = "D5:3 C5:1 | G4:3 r:1 | A4:1 C5:1 D5:2 | E5:2 C5:2 | B4:2 A4:1 G4:1 | A4:3 r:1"
    m.line(0, theme, oud, 0.42, 0.1, lead=True)
    m.line(8, answer, oud, 0.42, 0.1, lead=True)
    m.line(16, middle, whistle, 0.22, -0.1, lead=True)
    m.line(22, theme, oud, 0.4, 0.1, lead=True)
    m.line(22, theme, whistle, 0.055, -0.25)
    for bar, name in enumerate(chords):
        at = bar * 4
        root = root_of(name, 40)
        tones = voicing(name, 55)
        # A camel's walk: long, short, long.
        m.note(at, bass, root, 0.32, 0, 1.4, 0.08)
        m.note(at + 2.5, bass, root + 7 - (12 if root > 45 else 0), 0.2, 0, 1.0, 0.08)
        if 16 <= bar < 22:
            for i, k in enumerate((0, 1, 2, 1)):
                m.note(at + i, oud, tones[k], 0.13, 0.3)
            for p in tones:
                m.note(at, pad, p, 0.035, -0.2, 3.8, 0.3)
        else:
            # An answering strum, one string after the other; sparser the first time round.
            for beat in ((1.5, 3) if bar >= 8 else (3,)):
                for i, p in enumerate(tones):
                    m.note(at + beat + i * 0.06, oud, p, 0.085, 0.3)
        if bar >= 8 and bar % 2:
            m.add(at + 3.5, felt(196, 0.03), 0.07, -0.3, 0.1)
    return m, -35


def music_table():
    """Game night, 43 s: an easy-going shuffle in C. Somebody hums while the others think."""
    m = Tune(100, 4, 18, swing=0.16)
    chords = "C Am Dm G C Am Dm G  F C Dm G  F C Dm G C C".split()
    theme = """r:0.5 E4:1 G4:0.5 A4:1 G4:1 | C5:1 A4:1 E4:2 | F4:1.5 A4:0.5 D5:1 A4:1 | B4:2 G4:2 |
        E4:1.5 G4:0.5 A4:1 C5:1 | E5:1 C5:1 A4:2 | D5:1 A4:1 F4:1 A4:1 | G4:3 r:1"""
    middle = "A4:1 C5:1 F5:2 | E5:2 C5:2 | D5:1 F5:1 E5:1 D5:1 | B4:3 r:1"
    end = "A4:1 C5:1 A4:1 F4:1 | G4:2 E4:2 | F4:1 A4:1 D4:1 F4:1 | E4:1 D4:1 B4:2 | C5:4 | r:4"
    m.line(0, theme, marimba, 0.4, 0.1, lead=True)
    m.line(8, middle, whistle, 0.2, -0.1, lead=True)
    m.line(12, end, marimba, 0.38, 0.1, lead=True)
    for bar, name in enumerate(chords):
        at = bar * 4
        root = root_of(name, 40)
        tones = voicing(name, 55)
        m.note(at, bass, root, 0.3 if bar else 0.2, 0, 1.6, 0.08)      # softer where the loop begins
        m.note(at + 2, bass, root + 7 - (12 if root > 45 else 0), 0.2, 0, 1.4, 0.08)
        if 8 <= bar < 12:
            for p in tones:
                m.note(at, pad, p, 0.035, -0.2, 3.8, 0.3)
        # The others: a chord on the second and the fourth beat, now and then a counted step.
        for beat in (1, 3):
            for i, p in enumerate(tones):
                m.note(at + beat + i * 0.03, oud, p, 0.075, 0.3)
        if bar % 4 == 3:
            for i, k in enumerate((0, 1, 2)):
                m.note(at + 3 + i * 0.33, kalimba, tones[k] + 12, 0.08, -0.35)
    return m, -35


def music_table_boss():
    """The Baron's tango, 43 s, in A minor: stiff, vain, and one step too early."""
    m = Tune(112, 4, 20)
    chords = "Am Am E Am  Am Dm E Am  F C E Am  Dm Am E E  Am Dm E Am".split()
    theme = "A4:1.5 B4:0.5 C5:1 A4:1 | E5:2 C5:2 | B4:1.5 C5:0.5 D5:1 B4:1 | C5:2 A4:2"
    again = "A4:1.5 B4:0.5 C5:1 E5:1 | F5:2 D5:2 | E5:1 D5:1 B4:1 G#4:1 | A4:3 r:1"
    middle = "C5:2 A4:1 F4:1 | G4:2 E4:2 | B4:1 E5:1 D5:1 B4:1 | C5:3 r:1 | D5:2 F5:1 D5:1 | C5:2 A4:2 | B4:1 C5:1 B4:1 G#4:1 | E4:3 r:1"
    m.line(0, theme, kalimba, 0.42, 0.1, lead=True)
    m.line(4, again, kalimba, 0.42, 0.1, lead=True)
    m.line(8, middle, whistle, 0.24, 0, lead=True)
    m.line(16, again, kalimba, 0.42, 0.1, lead=True)
    m.line(16, again, whistle, 0.08, -0.2)
    for bar, name in enumerate(chords):
        at = bar * 4
        root = root_of(name, 40)
        tones = voicing(name, 55)
        # Long, short, step, step.
        for beat, step, loud in ((0, 0, 0.36), (1.5, 7, 0.2), (2, 12, 0.24), (3, 7, 0.22)):
            m.note(at + beat, bass, root + step, loud, 0, 0.8, 0.05)
        for beat, k in ((1.5, 1), (2, 2), (3, 1)):
            m.note(at + beat, marimba, tones[k], 0.13, 0.3)
        if 8 <= bar < 16:
            for p in tones:
                m.note(at, pad, p, 0.04, -0.2, 3.8, 0.3)
        m.add(at, felt(110, 0.04), 0.2, 0, 0.05)
    return m, -33


def music_boss():
    """Purposeful march in E minor, 80 s: engine starts, theme, variation, wide middle, a drop, variation again."""
    m = Tune(120, 4, 40)
    varied = "Em D C B Em Am B Em"
    chords = f"Em Em C B  Em C Am B Em C Am B  {varied}  G D Am Em C G Am B  Em Em C B  {varied}".split()
    theme = "E4:1 G4:1 B4:2 | C5:2 B4:2 | A4:1 C5:1 E5:2 | D#5:2 B4:2 | E5:2 D5:1 B4:1 | C5:2 G4:2 | A4:1 B4:1 C5:1 A4:1 | B4:3 r:1"
    again = "E4:1 G4:1 B4:2 | A4:2 F#4:2 | G4:1 C5:1 E5:2 | D#5:3 r:1 | E5:1 G5:1 F#5:1 E5:1 | C5:2 A4:2 | B4:1 A4:1 F#4:2 | E4:3 r:1"
    middle = "D5:2 B4:1 G4:1 | A4:2 F#4:1 A4:1 | C5:2 A4:1 E4:1 | B4:3 r:1 | E5:2 D5:1 C5:1 | D5:2 B4:1 G4:1 | C5:1 B4:1 A4:1 C5:1 | B4:2 D#5:2"
    drop = "E4:1 G4:1 B4:2 | r:4 | E4:1 G4:1 C5:2 | B4:3 r:1"
    m.line(4, theme, kalimba, 0.44, 0.1, lead=True)
    m.line(12, again, kalimba, 0.44, 0.1, lead=True)
    m.line(20, middle, whistle, 0.25, 0, lead=True)
    m.line(28, drop, kalimba, 0.4, 0, lead=True)
    m.line(32, again, kalimba, 0.42, 0.1, lead=True)
    m.line(32, again, whistle, 0.09, -0.2)
    for bar, name in enumerate(chords):
        at = bar * 4
        root = root_of(name, 40)
        tones = voicing(name, 55)
        drop_part = 28 <= bar < 32
        # The engine: a soft walking bass, with a little skip into every second bar.
        for i, step in enumerate((0, 7, 12, 7)):
            m.note(at + i, bass, root + step, 0.36 if i == 0 else 0.24, 0, 0.8, 0.05)
        if bar % 2:
            m.note(at + 3.5, bass, root, 0.18, 0, 0.4, 0.05)
        if bar >= 12 and not drop_part:
            for beat, k in ((1.5, 1), (3.5, 2)):
                m.note(at + beat, marimba, tones[k], 0.15, 0.3)
        if bar >= 20 and not drop_part:
            for p in tones:
                m.note(at, pad, p, 0.04, -0.2, 3.8, 0.3)
        if not drop_part:
            for beat in (0, 2):
                m.add(at + beat, felt(110, 0.04), 0.2, 0, 0.05)
    return m, -32.5


def ooh(f, hold):
    """A small voice that sings with its mouth nearly shut."""
    return held(f, hold * 0.94, (1, 0.18, 0.05), 0.07, 0.16, 0.0035)


def music_orla():
    """Orla's song, 34 s in C: she sings it once, softly, over her own music box, and lets it rest."""
    m = Tune(84, 4, 12)
    chords = "C Em F C  Dm C G G  C G F C".split()
    song = """E4:1.5 G4:.5 C5:2 | B4:1 G4:1 A4:2 | F4:1.5 A4:.5 G4:2 | E4:3 r:1 | D4:1 E4:1 F4:1 A4:1 | G4:2 E4:2 |
        D4:1.5 F4:.5 E4:1 D4:1 | D4:3 r:1 | E4:1.5 G4:.5 C5:2 | D5:1 B4:1 C5:2 | A4:1 F4:1 E4:1 D4:1 | C4:3 r:1"""
    m.line(0, song, ooh, 0.34, 0.0, lead=True)
    for bar, name in enumerate(chords):
        tones = voicing(name, 55)
        m.note(bar * 4, bass, root_of(name, 40), 0.28, 0, 3.0, 0.1)
        for beat, k in ((0, 0), (1, 1), (2, 2), (3, 1)):
            m.note(bar * 4 + beat + 0.5, music_box, tones[k] + 12, 0.07, 0.3 if beat % 2 else -0.3)
        if bar >= 4:
            for p in tones:
                m.note(bar * 4, pad, p, 0.04, -0.15, 3.6, 0.3)
    return m, -36


def felted(f, _hold):
    """An old piano with a blanket over its strings, played late, when others sleep."""
    r = ring(f)
    return modes([(f, 1, 0.62 * r), (2 * f, 0.20, 0.34 * r), (3 * f, 0.045, 0.16 * r), (4 * f, 0.010, 0.08 * r)], 0.022)


def music_library():
    """Reading late, 53 s in D without sharps: a felted piano, slow as turning pages, a hum in the middle,
    and long pauses at the end of every sentence."""
    m = Tune(72, 4, 16)
    chords = "Dm F C G  Dm Am F G  F C Dm F  F G Dm Dm".split()
    theme = """A4:1.5 G4:.5 F4:1 A4:1 | C5:2.5 A4:1.5 | G4:1.5 E4:.5 G4:1 C5:1 | B4:3 r:1 |
        A4:1.5 G4:.5 F4:1 D4:1 | E4:2 C5:2 | A4:1.5 F4:.5 G4:1 A4:1 | G4:3 r:1"""
    middle = "F4:1 A4:1 C5:2 | G4:2 E4:2 | F4:1 A4:1 D5:2 | C5:3 r:1"
    end = "A4:1 C5:1 D5:1 C5:1 | B4:2 G4:2 | A4:1 F4:1 E4:2 | D4:3 r:1"
    m.line(0, theme, felted, 0.42, 0.1, lead=True)
    m.line(8, middle, ghost, 0.21, -0.1, lead=True)
    m.line(12, end, felted, 0.40, 0.1, lead=True)
    for bar, name in enumerate(chords):
        at = bar * 4
        tones = voicing(name, 52)
        m.note(at, bass, root_of(name, 38), 0.26 if bar else 0.18, 0, 3.4, 0.1)
        # A page turns: three notes up, and one more on the way back.
        for beat, k in ((1, 0), (1.5, 1), (2, 2), (3, 1)):
            if bar < 15 or beat < 2:
                m.note(at + beat, felted, tones[k], 0.105, -0.3)
        if 4 <= bar < 15:
            for p in tones:
                m.note(at, pad, p, 0.036, 0.2, 3.7, 0.35)
        if bar % 4 == 3 and bar < 15:       # the lamp hums along where the sentence ends
            m.note(at + 2, glass, tones[2] + 12, 0.05, 0.35, 2.0, 0.4)
    return m, -36


def music_library_boss():
    """Something moves between the shelves, 46 s: the same sentence on tiptoe, over a walking gut string."""
    m = Tune(104, 4, 20, swing=0.08)
    chords = "Dm Dm Am Am  Dm F G Am  F C G Am  Dm G Am Dm  Dm F G Am".split()
    sneak = """A4:.5 G4:.5 F4:1 A4:1 D4:1 | F4:1 E4:1 D4:2 | E4:.5 F4:.5 G4:1 C5:1 A4:1 | E4:3 r:1 |
        A4:.5 G4:.5 F4:1 A4:1 D5:1 | C5:1 A4:1 F4:2 | G4:1 B4:1 D5:1 B4:1 | A4:3 r:1"""
    wide = "C5:2 A4:2 | G4:2 E4:2 | B4:1 D5:1 B4:1 G4:1 | C5:3 r:1 | A4:2 F4:2 | B4:1 G4:1 D5:2 | C5:1 B4:1 A4:1 E4:1 | D4:3 r:1"
    last = "A4:.5 G4:.5 F4:1 A4:1 D5:1 | C5:1 A4:1 F4:2 | G4:1 B4:1 D5:1 B4:1 | A4:3 r:1"
    m.line(0, sneak, felted, 0.42, 0.1, lead=True)
    m.line(8, wide, whistle, 0.22, -0.05, lead=True)
    m.line(16, last, felted, 0.42, 0.1, lead=True)
    m.line(16, last, ghost, 0.07, -0.25)
    for bar, name in enumerate(chords):
        at = bar * 4
        root = root_of(name, 38)
        tones = voicing(name, 55)
        for beat, step, loud in ((0, 0, 0.34), (1, 7, 0.18), (2, 12, 0.24), (3, 7, 0.18)):
            m.note(at + beat, oud, root + step, loud, 0, 0.8, 0.06)
        m.note(at, bass, root, 0.22, 0, 1.4, 0.06)
        for beat, k in ((1.5, 1), (2.5, 2)) if bar % 2 == 0 else ((1.5, 2),):
            m.note(at + beat, marimba, tones[k], 0.13, 0.3)
        if 8 <= bar < 16:
            for p in tones:
                m.note(at, pad, p, 0.040, -0.2, 3.8, 0.3)
        m.add(at, felt(110, 0.04), 0.17, 0, 0.05)
    return m, -33.5


# --- Layers --------------------------------------------------------------------------
# A layer is a second recording of the same length and the same chords as its tune. The game plays both in
# step and turns the layer up when a fight begins, see LAYERS in sound.gd. Alone it may sound unfinished.

def horn(f, hold):
    """A small paper horn: warm, a little proud."""
    return held(f, hold * 0.88, (1, 0.34, 0.14, 0.04), 0.045, 0.14, 0.002)


def drums(m, at, beats, level, busy=1.0):
    """One bar on a hand drum: beats is a string of eighths. O deep, o softer, x a tap on the rim."""
    for i, c in enumerate(beats):
        if c == "O":
            m.add(at + i / 2, felt(104, 0.065), level, 0, 0.12)
        elif c == "o":
            m.add(at + i / 2, felt(156, 0.045), level * 0.6, 0.12, 0.12)
        elif c == "x":
            m.add(at + i / 2, tap(620, 0.018), level * 0.34 * busy, -0.3, 0.2)


FOREST = "G C G D G C D G  G C Am D Em Am D G  Em Em C G Am Am D D  G C G D Em C D G".split()


def layer_forest_fight():
    """The walk becomes a run: hand drum, a trotting bass, marimbas in eighths and a horn that calls."""
    m = Tune(104, 4, 32, swing=0.1)
    call = "r:4 | r:4 | r:2 G4:.5 B4:.5 D5:1 | D5:1.5 C5:.5 A4:1 r:1 | r:4 | r:4 | r:2 E4:.5 F#4:.5 G4:1 | B4:2 r:2"
    wide = "E4:3 G4:1 | B4:3 r:1 | C5:2 G4:2 | D5:3 r:1 | C5:3 A4:1 | A4:2 E4:2 | F#4:2 A4:2 | D5:3 r:1"
    m.line(0, call, horn, 0.16, -0.2)
    m.line(8, call.replace("D5:1.5 C5:.5 A4:1", "D5:1.5 C5:.5 F#4:1").replace("E4:.5 F#4:.5 G4:1", "F#4:.5 A4:.5 C5:1"), horn, 0.17, -0.2)
    m.line(16, wide, horn, 0.13, -0.2)
    m.line(24, call, horn, 0.17, -0.2)
    for bar, name in enumerate(FOREST):
        at = bar * 4
        root = root_of(name, 40)
        tones = voicing(name, 55)
        last = bar % 8 == 7
        drums(m, at, "Ox.xOxoo" if last else "OxxoOxxx" if bar % 2 else "OxxxOxox", 0.5)
        for step, up in ((0, 0), (0.5, 0), (1.5, 7), (2, 0), (3, 7), (3.5, 12)):
            m.note(at + step, bass, root + up - (12 if root + up > 57 else 0), 0.3 if step in (0, 2) else 0.2, 0, 0.45, 0.05)
        for i, k in enumerate((0, 2, 1, 2, 0, 2, 1, 2)):
            m.note(at + i / 2, marimba, tones[k] + 12 * (bar >= 24 and k == 2), 0.17 if i % 2 == 0 else 0.11, 0.35, 0.5)
    return m, -34.5


FOREST_BOSS = "Em Em C B  Em Em C B Em G Am B  Em Em C B Em G B Em  G C G D Em C Am B  Em Em C B".split()


def music_forest_boss():
    """The Forest's bosses, 61 s in E minor: a spring being wound, a proud tune that leans forward, and in the
    middle the walking song of the Forest itself, now in earnest."""
    m = Tune(126, 4, 32)
    winding = "E4:.5 r:.5 E4:.5 G4:1 F#4:.5 E4:1 | E4:.5 r:.5 E4:.5 B4:1 A4:.5 G4:1 | C5:.5 r:.5 C5:.5 B4:1 G4:.5 E4:1 | F#4:1 A4:1 B4:2"
    theme = """E5:1.5 B4:1.5 G4:1 | A4:1 G4:.5 F#4:.5 E4:2 | G4:1.5 C5:1.5 E5:1 | D#5:2 B4:1 r:1 |
        E5:1.5 B4:1.5 G4:1 | D5:1 B4:.5 A4:.5 G4:2 | A4:1 C5:1 E5:1 C5:1 | B4:3 r:1"""
    again = """E5:1.5 B4:1.5 G4:1 | A4:1 G4:.5 F#4:.5 E4:2 | G4:1.5 C5:1.5 E5:1 | D#5:2 B4:1 r:1 |
        E5:1.5 B4:1.5 G4:1 | D5:1 E5:.5 D5:.5 B4:2 | A4:1 B4:1 F#4:2 | E4:3 r:1"""
    song = """G4:1 B4:1 D5:2 | E5:2 D5:1 C5:1 | B4:1 A4:1 G4:2 | A4:2 F#4:2 |
        G4:1 B4:1 E5:2 | E5:1 D5:1 C5:2 | A4:1 B4:1 C5:1 E5:1 | D#5:2 B4:2"""
    m.line(0, winding, kalimba, 0.36, 0, lead=True)
    m.line(4, theme, kalimba, 0.45, 0.1, lead=True)
    m.line(12, again, kalimba, 0.45, 0.1, lead=True)
    m.line(12, again, whistle, 0.08, -0.25)
    m.line(20, song, whistle, 0.25, 0, lead=True)
    m.line(28, winding, kalimba, 0.38, 0, lead=True)
    for bar, name in enumerate(FOREST_BOSS):
        at = bar * 4
        root = root_of(name, 40)
        tones = voicing(name, 55)
        # Three, three, two: the bass leans the same way as the tune.
        for step, up, level in ((0, 0, 0.36), (1.5, 0, 0.28), (3, 7, 0.26), (3.5, 0, 0.18)):
            m.note(at + step, bass, root + up, level, 0, 0.9 if step < 3 else 0.4, 0.05)
        drums(m, at, "O..o..O." if bar < 4 else "O..O..Oo" if bar % 4 == 3 else "O..O..O.", 0.34)
        if bar >= 4:
            for beat in (1, 2.5):
                for p in tones[1:]:
                    m.note(at + beat, marimba, p, 0.12, 0.3)
        if 12 <= bar < 28:
            for p in tones:
                m.note(at, pad, p, 0.04, -0.2, 3.8, 0.3)
    return m, -32.5


def layer_forest_boss_fury():
    """Added as the boss loses health: a full drum, marimbas that never stop, and horns under the tune."""
    m = Tune(126, 4, 32)
    under = "E4:3 r:1 | E4:3 G4:1 | G4:3 E4:1 | F#4:3 r:1 | G4:3 r:1 | G4:1.5 A4:1.5 B4:1 | C5:2 A4:2 | B4:1 A4:1 F#4:1 r:1"
    home = "E4:3 r:1 | E4:3 G4:1 | G4:3 E4:1 | F#4:3 r:1 | G4:3 r:1 | B4:1.5 A4:1.5 G4:1 | F#4:2 B4:2 | E4:3 r:1"
    song = "D5:3 B4:1 | C5:3 G4:1 | D5:3 B4:1 | A4:3 r:1 | B4:3 G4:1 | G4:3 E4:1 | E4:2 A4:2 | F#4:2 B4:2"
    m.line(4, under, horn, 0.17, -0.25)
    m.line(12, home, horn, 0.17, -0.25)
    m.line(20, song, horn, 0.17, -0.25)
    for bar, name in enumerate(FOREST_BOSS):
        at = bar * 4
        root = root_of(name, 40)
        tones = voicing(name, 55)
        drums(m, at, "OxoOxoOo" if bar % 4 == 3 else "OxxOxxOx", 0.52)
        for i in range(8):
            m.note(at + i / 2, bass, root + (12 if i in (3, 6) else 0), 0.24 if i in (0, 3, 6) else 0.14, 0, 0.42, 0.04)
        for i, k in enumerate((0, 1, 2, 0, 1, 2, 1, 2)):
            m.note(at + i / 2, marimba, tones[k] + 12, 0.16 if i in (0, 3, 6) else 0.10, 0.35, 0.5)
    return m, -33


MUSIC = {"menu": music_menu, "forest": music_forest, "haunted": music_haunted, "future": music_future, "desert": music_desert, "boss": music_boss,
         "frozen": music_frozen, "frozen_boss": music_frozen_boss, "table": music_table, "table_boss": music_table_boss, "orla": music_orla, "library": music_library, "library_boss": music_library_boss,
         "forest_boss": music_forest_boss}
LAYERS = {"forest_fight": ("forest", layer_forest_fight), "forest_boss_fury": ("forest_boss", layer_forest_boss_fury)}      # name: the tune below it, and how it is made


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


def mellow(size, corner):
    """Smooth roll-off for the high end, as a gain per frequency."""
    return 1 / np.sqrt(1 + (np.fft.rfftfreq(size, 1 / SR) / corner) ** 6)


def limit(s, ceiling=0.2):
    """Rounds off peaks above 60 % of the ceiling instead of clipping them."""
    knee = 0.6 * ceiling
    over = np.abs(s) > knee
    s = s.copy()
    s[over] = np.sign(s[over]) * (knee + (ceiling - knee) * np.tanh((np.abs(s[over]) - knee) / (ceiling - knee)))
    return s


def finish(s, loudness, longest):
    """Take off the fizz, cut to length with faded ends, and set the loudness."""
    s = np.concatenate([s, np.zeros(2048)])
    s = np.fft.irfft(np.fft.rfft(s) * mellow(len(s), 5000), len(s))
    loud = np.nonzero(np.abs(s) > 0.01 * np.max(np.abs(s)))[0]
    s = s[:min(loud[-1] + 1, int((longest - 0.007) * SR))]
    outs = min(int(0.15 * SR), len(s) // 3)
    s[-outs:] *= np.cos(np.linspace(0, np.pi / 2, outs)) ** 2
    # The silence in front gives vorbis room to smear the attack without starting on a step.
    s = np.concatenate([np.zeros(int(0.005 * SR)), s, np.zeros(64)])
    return limit(s * 10 ** ((loudness - weighted_level(s)) / 20))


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
    for name, (loudness, longest, takes, build) in SFX.items():
        if wanted and name not in wanted:
            continue
        for old in list(OUT.glob(f"{name}.*")) + list(OUT.glob(f"{name}_[0-9].*")):
            if old.suffix != ".import":
                old.unlink()
        for k in range(takes):
            rng = np.random.default_rng(zlib.crc32(f"{name}{k}".encode()))     # same files every time
            s = finish(build(k), loudness, longest)
            # Short sounds stay wav: instant to start, and vorbis smears hard attacks.
            kind = "wav" if len(s) < 0.3 * SR else "ogg"
            write(OUT / (f"{name}_{k + 1}.{kind}" if takes > 1 else f"{name}.{kind}"), s, 4)
    for name, build in {**MUSIC, **{name: build for name, (_, build) in LAYERS.items()}}.items():
        if not wanted or "music_" + name in wanted:
            rng = np.random.default_rng(zlib.crc32(name.encode()))
            m, loudness = build()
            write(OUT / f"music_{name}.ogg", m.master(loudness), 3)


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


def measure(x):
    """Seconds, peak dB, rms dB, spectral centre in Hz, % of energy above 4 kHz, flatness (1 = white noise)."""
    s = x.mean(0)
    spec = np.abs(np.fft.rfft(s)) ** 2
    freqs = np.fft.rfftfreq(len(s), 1 / SR)
    # Flatness over 100 Hz to 10 kHz, in bands so that short and long files compare.
    edges = np.geomspace(100, 10000, 49)
    bands = [spec[(freqs >= lo) & (freqs < hi)] for lo, hi in zip(edges, edges[1:])]
    bands = np.array([b.mean() for b in bands if len(b)]) + 1e-15
    db = lambda v: 20 * np.log10(v + 1e-9)
    return (len(s) / SR, db(np.max(np.abs(x))), db(np.sqrt(np.mean(s ** 2))), np.sum(spec * freqs) / spec.sum(),
            100 * spec[freqs > 4000].sum() / spec.sum(), np.exp(np.mean(np.log(bands))) / np.mean(bands))


def check():
    bad = []
    print(f"{'file':26}{'sec':>7}{'peak dB':>9}{'rms dB':>8}{'loud dB':>9}{'centre Hz':>11}{'>4k %':>8}{'flat':>8}")
    for path in sorted(OUT.glob("*.wav")) + sorted(OUT.glob("*.ogg")):
        is_music = path.name.startswith("music_")
        x = read(path, 2 if is_music else 1)
        s = x.mean(0)
        length, peak, rms, centre, high, flat = measure(x)
        loud = weighted_level(s, None if is_music else 0.1)
        print(f"{path.name:26}{length:7.2f}{peak:9.1f}{rms:8.1f}{loud:9.1f}{centre:11.0f}{high:8.2f}{flat:8.4f}")
        fail = lambda why: bad.append(f"{path.name}: {why}")
        if peak > -14: fail("peak over -14 dB")
        if not 120 < centre < 900: fail("boomy or shrill")
        if high > 0.5: fail("over 0.5 % above 4 kHz")
        if flat > 0.05: fail("noisy")
        if abs(np.mean(s)) > 0.002: fail("dc offset")
        if is_music:
            check_music(path.stem[6:], x, fail)
        else:
            target, longest, _, _ = SFX[path.stem if path.stem in SFX else path.stem[:-2]]
            if max(abs(s[0]), abs(s[-1])) > 0.002: fail("clicks at an end")
            if length > longest + 0.005: fail(f"longer than {longest} s")
            if abs(loud - target) > 1.0: fail("loudness off target")
    size = sum(p.stat().st_size for p in OUT.iterdir() if p.suffix in (".wav", ".ogg"))
    print(f"total {size / 1e6:.2f} MB")
    if size > 9e6: bad.append("folder over 9 MB")
    print("\n".join(bad) or "all good")
    return 1 if bad else 0


def check_music(name, x, fail):
    global rng
    rng = np.random.default_rng(zlib.crc32(name.encode()))
    m, _ = (MUSIC[name] if name in MUSIC else LAYERS[name][1])()
    if name in LAYERS:
        below = read(OUT / f"music_{LAYERS[name][0]}.ogg", 2)
        if below.shape != x.shape: fail("not as long as the tune below it")
        if np.max(np.abs(below + x)) > 10 ** (-9 / 20): fail("too loud together with its tune")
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
    if off: print(f"    {len(off)} lead notes, median {np.median(off):.1f} cents off, {np.mean(np.array(off) < 15) * 100:.0f} % within 15 cents")
    if off and np.mean(np.array(off) < 15) < 0.9: fail("melody out of tune")
    # Energy per pitch class, from the bass up to the top of the melody's fundamentals.
    spec = np.abs(np.fft.rfft(x.mean(0))) ** 2
    freqs = np.fft.rfftfreq(x.shape[1], 1 / SR)
    use = (freqs > 120) & (freqs < 1000)
    pitch = 69 + 12 * np.log2(freqs[use] / 440)
    share = np.bincount(np.round(pitch).astype(int) % 12, spec[use], 12)
    scale = {"menu": "CDEFGAB", "forest": "GABCDE", "haunted": "ABCDEFG", "future": "DEGAB", "desert": "DEFGABC", "boss": "EGABCD",
             "frozen": "EGABCD", "frozen_boss": "EGABCD", "table": "CDEFGAB", "table_boss": "ABCDEFG", "orla": "CDEFGAB", "library": "DEFGABC", "library_boss": "DEFGABC",
             "forest_boss": "EGABCD", "forest_fight": "GABCDE", "forest_boss_fury": "EGABCD"}[name]
    # The others have F#, and the desert has both.
    inside = [NAMES[n] for n in scale] + ([] if name in ("menu", "haunted", "table", "orla", "library", "library_boss") else [8] if name == "table_boss" else [6])
    print(f"    {share[inside].sum() / share.sum() * 100:.1f} % of the energy is in key")
    if share[inside].sum() / share.sum() < 0.9: fail("out of key")
    # Rough check that sections differ and nothing drops out.
    parts = np.array_split(x.mean(0), m.bars // 4)
    print("    level every 4 bars:", " ".join(f"{weighted_level(p, None):.0f}" for p in parts))


if __name__ == "__main__":
    if sys.argv[1:] == ["check"]:
        sys.exit(check())
    make(sys.argv[1:])
