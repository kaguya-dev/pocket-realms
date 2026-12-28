"""Menu: the workshop in the evening, in C, 80 beats a minute, 24 bars (72 s). One recording, no layer: nobody fights here.

The idea: somebody turns a key, to and fro, to and fro, and a small toy opens its eyes."""
import score
from render import Tune, alone

BPM, BARS = 80, 24
WAKE = "C Em/B Am7 F C/E Dm7 G7sus G7"
LOOK = "F G Em Am F C/E Dm7 G7"
STAY = "C Em/B Am7 F C/E F,Fm6 C/G,G7 C"
CHORDS = " ".join((WAKE, LOOK, STAY))
KEY = """E4:.5 G4:.5 E4:.5 G4:.5 C5:2 | B4:1.5 G4:.5 E4:2 | E4:.5 A4:.5 E4:.5 A4:.5 C5:1 E5:1 | C5:1.5 A4:.5 F4:1 r:1 |
         G4:.5 C5:.5 G4:.5 C5:.5 E5:2 | F5:1.5 E5:.5 D5:1 A4:1 | C5:1 D5:1 F5:1 D5:1 | B4:3 r:1"""
WINDOW = """A4:1.5 C5:.5 F5:2 | D5:1.5 B4:.5 G4:2 | B4:1 E5:1 G5:2 | E5:1.5 D5:.5 C5:2 |
            A5:1.5 G5:.5 F5:1 C5:1 | E5:1.5 D5:.5 C5:1 G4:1 | A4:1 D5:1 F5:1 A5:1 | G5:3 r:1"""
HOME = """E4:.5 G4:.5 E4:.5 G4:.5 C5:2 | B4:1.5 G4:.5 E4:2 | E4:.5 A4:.5 E4:.5 A4:.5 C5:1 E5:1 | C5:1.5 A4:.5 F4:1 r:1 |
          G4:.5 C5:.5 G4:.5 C5:.5 E5:2 | A5:1 F5:1 Ab5:1 D5:1 | E5:1 C5:1 D5:.5 C5:.5 B4:1 | C5:3 r:1"""
STARS = {3: "A5 C6", 7: "D5 F5", 11: "E5 A5", 15: "D5 B4", 19: "A5 C6", 23: "E5 G5"}


def build(silent=False):
    m = Tune("menu", BPM, BARS, CHORDS, swing=.06)
    m.silent = silent
    m.eq = {"violins": 2500, "tines": 5000, "lute": 3400}
    m.melody("tines", 0, KEY, 1.05, .55, release=1.5)
    m.melody("violins", 8, WINDOW, .78, .36, sing=True, release=.4)
    m.melody("tines", 8, WINDOW, .62, .45, release=1.5)
    m.melody("tines", 16, HOME, 1.05, .6, release=1.5)
    m.melody("marimba", 16, HOME, .45, .45, main=False, release=.9)
    for bar, two in STARS.items():
        for n, beat, level in zip(two.split(), (3, 3.5), (.3, .24)): m.note("chimes", bar * 4 + beat, score.midi(n), 1, .35, level, 1.5)
    voiced = score.voicings(m.chords, 50, 66)
    for bar, row in enumerate(m.chords):
        at, part = bar * 4, bar // 8
        here = lambda beat: int(beat / 4 * len(row) + 1e-6)
        for k, c in enumerate(row): m.note("bass", at + k * 4 / len(row), c.bass(36), 3.4 / len(row), .4, .56, .6)
        for i in range(8):                                        # rocking, like somebody's foot on a chair
            v, k = voiced[bar][here(i / 2)], (0, 2, 1, 2, 0, 2, 1, 2)[i]
            if part == 0 and i % 2 and bar < 4: continue
            m.note("lute" if part == 1 else "marimba", at + i / 2, v[k], .9, .25 + .08 * (i % 4 == 0), .3 if i % 4 == 0 else .21, .7)
        if part or bar >= 4:
            for k in range(len(row)):
                for n in voiced[bar][k][:2]: m.note("violins", at + k * 4 / len(row), n + (12 if n < 55 else 0), 4 / len(row) * .98, .2, .24, .5)
    return m


def finish(m):
    alone(m, "menu", "6-menu", "Menu")
