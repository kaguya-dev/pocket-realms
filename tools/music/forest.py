"""Forest: a walk in F, 100 beats a minute, 32 bars (76.8 s). Two stems: the calm walk and what a fight adds.

The idea: the melody climbs a little hill, looks around (a sigh at the top), and a cuckoo answers from the trees."""
import numpy as np
import score
from render import Tune, master, save, SR, loudness

BPM, BARS = 100, 32
CHORDS = """F Dm7 Gm7 C7  F/A Bb F/C,C7 F
            F Dm7 Gm7 C7  F/A Bb,Bbm6 F/C,C7 F
            Dm Am/C Bb F/A  Gm7 A7/C# Dm C7
            F Dm7 Gm7 C7  F/A Bb,Bbm6 F/C,C7 F"""
# The walk: climb, sigh; again one step higher; then over the top and home.
WALK = """C4:.5 F4:.5 A4:1.5 G4:.5 A4:1 | F4:2 r:2 | D4:.5 F4:.5 Bb4:1.5 A4:.5 Bb4:1 | G4:2 r:2 |
          C4:.5 F4:.5 A4:1.5 C5:.5 A4:1 | D5:1.5 C5:.5 Bb4:2 | A4:1 F4:1 G4:1 E4:1 | F4:3 r:1"""
# The same path, but now it opens to a view (F5), a cloud passes (Db), and it finds home.
VIEW = """C4:.5 F4:.5 A4:1.5 G4:.5 A4:1 | F4:2 r:2 | D4:.5 F4:.5 Bb4:1.5 A4:.5 Bb4:1 | G4:1 A4:.5 Bb4:.5 C5:2 |
          A4:.5 C5:.5 F5:1.5 D5:.5 C5:1 | D5:1.5 C5:.5 Db5:2 | C5:1 A4:1 G4:1.5 E4:.5 | F4:3 r:1"""
# The clearing: long notes that fall a third and rise again, each pair a step higher, up to the highest note (A5).
CLEARING = """A4:2 F4:1 A4:1 | C5:3 r:1 | Bb4:2 D5:1 F5:1 | C5:3 r:1 |
              D5:2 Bb4:1 D5:1 | E5:2 C#5:1 E5:1 | F5:1.5 G5:.5 A5:2 | G5:1 E5:1 C5:2"""
HOME = """C4:.5 F4:.5 A4:1.5 G4:.5 A4:1 | F4:2 r:2 | D4:.5 F4:.5 Bb4:1.5 A4:.5 Bb4:1 | G4:1 A4:.5 Bb4:.5 C5:2 |
          A4:.5 C5:.5 F5:1.5 D5:.5 C5:1 | D5:1.5 C5:.5 Db5:2 | A4:1 C5:1 Bb4:.5 A4:.5 G4:1 | F4:3 r:1"""
# The cuckoo: a falling third in the holes of the melody.
CUCKOO = {1: "C5 A4", 3: "Bb4 G4", 7: "C5 A4", 9: "C5 A4", 17: "E5 C5", 19: "C5 A4", 25: "C5 A4", 31: "C5 A4"}


def build(silent=False):
    m = Tune("forest", BPM, BARS, CHORDS, swing=.10)
    m.silent = silent
    calm(m)
    fight(m)
    return m


def calm(m):
    m.stem = "calm"
    m.melody("marimba", 0, WALK, .95, .55)
    m.melody("marimba", 8, VIEW, .95, .6)
    m.melody("kalimba", 8, VIEW, .45, .5)
    m.melody("kalimba", 16, CLEARING, 1.0, .6, release=1.6)
    m.melody("marimba", 24, HOME, .95, .62)
    m.melody("kalimba", 24, HOME, .55, .5)
    for bar, call in CUCKOO.items():
        clearing = 16 <= bar < 24                                 # there the kalimba sings, so the marimba answers
        for n, beat, level in zip(call.split(), (2.5, 3), (.7, .55)):
            m.note("marimba" if clearing else "kalimba", bar * 4 + beat, score.midi(n) + (0 if clearing else 12), 1, .5, level, 1.4)
    voiced = score.voicings(m.chords, 52, 67)
    for bar, row in enumerate(m.chords):
        at, clearing = bar * 4, 16 <= bar < 24
        for half in (0, 1):                                       # the wooden steps: bass, then two soft tones above
            c, v = row[half * len(row) // 2], voiced[bar][half * len(row) // 2]
            low = c.bass(41)
            if half == 0 or len(row) > 1:
                m.note("marimba", at + half * 2, low, 2, .35, .62, 1.2)
            elif bar % 2 == 0 or clearing:
                m.note("marimba", at + 2, c.tone((c.low + 7) % 12, 41) if (c.low + 7) % 12 in c.tones else low, 2, .2, .4, 1.0)
            if clearing:                                          # rocking under the kalimba
                for k, n in enumerate((v[0], v[2], v[1], v[2])):
                    m.note("marimba", at + half * 2 + k * .5, n, .5, .2 + .1 * (k == 0), .27, .7)
            elif bar >= 8:
                m.note("marimba", at + half * 2 + 1, v[1], 1, .2, .24, .8)
                m.note("marimba", at + half * 2 + 1.5, v[2], 1, .15, .2, .8)
            elif half == 1 or bar >= 4:
                m.note("marimba", at + half * 2 + 1, v[1], 1, .2, .24, .8)
                m.note("marimba", at + half * 2 + 1, v[0], 1, .2, .2, .8, loose=.009)
        if bar >= 16 and (clearing or bar >= 28):                 # far strings, more felt than heard
            for k, c in enumerate(row):
                for n in voiced[bar][k][:2]:
                    m.note("violins", at + k * 4 / len(row), n + (12 if n < 55 else 0), 4 / len(row) * .98, .2, .30, .45)


def fight(m):
    m.stem = "fight"
    for bar, row in enumerate(m.chords):
        at, clearing, last, full = bar * 4, 16 <= bar < 24, bar % 8 == 7, bar >= 24
        for i in range(16):                                       # cellos: 3+3+2, the gaps filled softly in the last part
            beat = i / 4
            c = row[int(beat / 4 * len(row))]
            low = c.bass(43)
            fifth = low + 7 if (low + 7) % 12 in c.tones else c.tone(c.root, low)
            accent = i in (0, 6, 12)
            if clearing:
                if i % 2: continue
                n, force, level = (low + 12, low, fifth, low)[i // 2 % 4] if i else low, .75 if accent else .45, .95 if accent else .6
            else:
                if i % 2 and not (full or i in (3, 15)): continue
                n = low + 12 if accent and i else low if i % 4 != 2 else fifth
                force, level = (.85, 1.05) if accent else (.45, .62) if i % 2 == 0 else (.25, .36)
            m.note("cellos", at + beat, n, .17, force, level, .12, loose=.004)
        for beat, force, level in ((0, .9, 1.0), (1.5, .6, .7), (3, .7, .8)) + (((3.5, .5, .5),) if bar % 2 else ()):
            c = row[int(beat / 4 * len(row))]
            low = c.bass(29)
            m.note("bass", at + beat, low, .8 if beat < 3 else .4, force, level, .12)
        # Hands on skins: deep strokes on 3+3+2, light ones around them, a roll at the end of each part.
        for beat, level in ((0, 1.0), (1.5, .7), (3, .85)): m.hit("boom", at + beat, level, .7)
        m.hit("big_drum", at, .75, .7)
        if bar % 2 or full: m.hit("big_drum", at + 2.5, .45, .6)
        if not last:
            for beat, level in ((1, .8), (2, .55), (2.75, .45), (3.5, .7)): m.hit("tap", at + beat, level, .35)
        for i in range(16):
            if i in (0, 4, 6, 8, 11, 12, 14): continue
            m.hit("mute", at + i / 4, .75 if i % 4 == 2 else .42, .2)
        if last:
            for i in range(8): m.hit("tap", at + 2 + i / 4, .4 + .08 * i, .3, 1.0 - .02 * i)
        if bar >= 8:
            for i in range(8): m.hit("shaker", at + i / 2, .9 if i % 2 else .5, .16)


def finish(m):
    a, b = m.mixed("calm"), m.mixed("fight")
    k = 10 ** ((-18 - loudness(a)[0]) / 20)
    print("calm", loudness(a * k), "what the fight adds", loudness(b * k), "together", loudness((a + b) * k))
    one, two = master(a), master(a + b)
    save("1-floresta-calma", one, "Floresta, calma")
    save("2-floresta-luta", two, "Floresta, luta")
    save("4-floresta-transicao", transition(one, two), "Floresta, da calma para a luta e de volta")


def transition(calm_, fight_):
    """Calm 20 s, fight 30 s, calm again: one clock, only the balance moves (up in 1.2 s, down in 5 s, as sound.gd does)."""
    n = 70 * SR
    t = np.arange(n) / SR
    heat = np.interp(t, (20, 21.2, 50, 55), (0, 1, 1, 0))
    y = calm_[:, :n] * (1 - heat) + fight_[:, :n] * heat
    y *= np.interp(t, (0, .01, 67, 70), (0, 1, 1, 0))
    return y
