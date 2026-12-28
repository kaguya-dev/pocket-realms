"""Orla's song: she sings it once, over her own music box, in C, 84 beats a minute, 12 bars (34.3 s).

Her melody is the one she always had. It is no loop, so it is written with an empty bar behind it, where everything rings out, and cut
after bar 12. Do not change tempo or length: her mouth and skirt move to 1.4 beats a second (EggModels.BEAT) for 33.5 s (EggProp.SONG)."""
import numpy as np
import score
from render import SR, Tune, alone

BPM, BARS = 84, 13
SONG = """E4:1.5 G4:.5 C5:2 | B4:1 G4:1 A4:2 | F4:1.5 A4:.5 G4:2 | E4:3 r:1 | D4:1 E4:1 F4:1 A4:1 | G4:2 E4:2 |
          D4:1.5 F4:.5 E4:1 D4:1 | D4:3 r:1 | E4:1.5 G4:.5 C5:2 | D5:1 B4:1 C5:2 | A4:1 F4:1 E4:1 D4:1 | C4:3 r:1"""
# The chords go along with her where she sits on a note outside of them.
CHORDS = "C Em,Am F,C C Dm C G G C G,Am Dm7,G7 C C"


def build(silent=False):
    m = Tune("orla", BPM, BARS, CHORDS)
    m.silent = silent
    m.eq = {"tines": 5000, "violins": 2400}
    m.melody("hum", 0, SONG, 1.25, .45, sing=True, release=.3)
    m.melody("tines", 0, SONG, .3, .4, main=False, release=1.0)
    voiced = score.voicings(m.chords, 52, 67)
    for bar, row in enumerate(m.chords[:12]):
        at, end = bar * 4, bar == 11
        here = lambda beat: int(beat / 4 * len(row) + 1e-6)
        for k, c in enumerate(row): m.note("bass", at + k * 4 / len(row), c.bass(36), 2.8 / len(row), .4, .5, .5)
        for beat, k in ((.5, 0), (1.5, 1), (2.5, 2), (3.5, 1)):   # the box in her skirt
            if end and beat > 2: continue
            m.note("chimes", at + beat, voiced[bar][here(beat)][k] + 12, .9, .3, .32, 1.0)
        if bar >= 4 and not end:
            for k in range(len(row)):
                for n in voiced[bar][k][:2]: m.note("violins", at + k * 4 / len(row), n + (12 if n < 55 else 0), 4 / len(row) * .98, .2, .24, .4)
    return m


def finish(m):
    long = round(12 * 4 * m.beat * SR)
    m.cut = lambda y: y[:, :long] * np.clip(np.minimum((long - np.arange(long)) / .6, np.arange(long) / .015) / SR, 0, 1)
    alone(m, "orla", "3-cancao-da-orla", "A cancao da Orla", loop=False)
