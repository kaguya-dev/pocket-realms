"""Results: a cup of tea after the adventure, in G, 96 beats a minute, 16 bars (40 s). One recording, no layer.

The idea: a deep breath in (the melody opens in three steps), and a long one out."""
import score
from render import Tune, alone

BPM, BARS = 96, 16
CHORDS = "G C G/B D7 Em Am7 D7sus D7 G C G/B E7 Am7 Cm6 G/D,D7 G"
TEA = """D4:1 G4:.5 A4:.5 B4:2 | E5:1.5 D5:.5 C5:2 | D5:1.5 B4:.5 G4:1 B4:1 | A4:3 r:1 |
         G4:1 B4:1 E5:2 | E5:1 G5:1 E5:1 C5:1 | A4:1 C5:1 D5:1 G5:1 | F#5:3 r:1"""
CHAIR = """D4:1 G4:.5 A4:.5 B4:2 | E5:1.5 D5:.5 C5:1 E5:1 | D5:1 G5:1 B5:2 | G#5:2 E5:1 B4:1 |
           C5:1 E5:1 A5:2 | G5:1 Eb5:1 C5:2 | B4:1 D5:1 C5:.5 B4:.5 A4:1 | G4:3 r:1"""


def build(silent=False):
    m = Tune("results", BPM, BARS, CHORDS, swing=.12)
    m.silent = silent
    m.melody("marimba", 0, TEA, .95, .52)
    m.melody("tines", 8, CHAIR, 1.0, .55, release=1.4)
    m.melody("marimba", 8, CHAIR, .42, .45, main=False)
    voiced = score.voicings(m.chords, 50, 66)
    for bar, row in enumerate(m.chords):
        at = bar * 4
        here = lambda beat: int(beat / 4 * len(row) + 1e-6)
        for k, c in enumerate(row): m.note("bass", at + k * 4 / len(row), c.bass(33), 3 / len(row), .42, .54, .5)
        for beat, k, level in ((0, 0, .32), (1, 2, .26), (1.5, 1, .2), (2, 0, .28), (3, 2, .26), (3.5, 1, .2)):
            m.note("lute", at + beat, voiced[bar][here(beat)][k], .9, .3, level, .5)
        if bar >= 4:
            for k in range(len(row)):
                for n in voiced[bar][k][:2]: m.note("violins", at + k * 4 / len(row), n + (12 if n < 55 else 0), 4 / len(row) * .98, .2, .24, .45)
        if bar >= 8: m.hit("shaker", at + 1, .4, .12); m.hit("shaker", at + 3, .4, .12)
    return m


def finish(m):
    alone(m, "results", "8-resultado", "Resultado")
