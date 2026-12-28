"""Shop: Tic's stall, in D, 120 beats a minute, 24 bars (48 s). One recording, no layer.

The idea: haggling. One voice asks (up), the other shakes its head (down); at the end of each round they agree on the same note."""
import score
from render import Tune, alone

BPM, BARS = 120, 24
HAGGLE = "D Bm7 Em7 A7 D/F# G A7 D"
SHELVES = "G D/F# Em7 D/F# G F#7 Bm7 A7"
CHORDS = " ".join((HAGGLE, SHELVES, HAGGLE))
ASK = """F#4:.5 A4:.5 D5:1 F#5:.5 r:1.5 | E5:.5 D5:.5 B4:1 r:2 | G4:.5 B4:.5 E5:1 G5:.5 r:1.5 | F#5:.5 E5:.5 C#5:1 r:2 |
         A4:.5 D5:.5 F#5:1 A5:1 F#5:1 | G5:1 D5:.5 E5:.5 D5:1 B4:1 | C#5:1 E5:.5 F#5:.5 E5:.5 D5:.5 C#5:1 | D5:2 r:2"""
BROWSE = """B4:1.5 D5:.5 G5:2 | F#5:1.5 E5:.5 D5:2 | E5:1 G5:1 B5:1 G5:1 | A5:3 r:1 |
            B5:1.5 A5:.5 G5:1 D5:1 | C#5:1 E5:1 F#5:1 A#4:1 | B4:1 D5:1 F#5:1.5 D5:.5 | E5:3 r:1"""
NO = {0: "D4 A3", 1: "F#4 D4 B3", 2: "E4 B3", 3: "G4 E4 A3", 7: "A3 F#3 D3"}      # the other one, low, in the holes


def build(silent=False):
    m = Tune("shop", BPM, BARS, CHORDS, swing=.12)
    m.silent = silent
    m.melody("lute", 0, ASK, 1.0, .6, release=.4)
    m.melody("tines", 8, BROWSE, 1.0, .55, release=1.2)
    m.melody("marimba", 8, BROWSE, .4, .45, main=False, release=.5)
    m.melody("lute", 16, ASK, .95, .6, release=.4)
    m.melody("chimes", 16, ASK, .5, .5, main=False, release=.8)
    for first in (0, 16):
        for bar, words in NO.items():
            names = words.split()
            for i, n in enumerate(names): m.note("marimba", (first + bar) * 4 + 4 - (len(names) - i) * .5, score.midi(n), .45, .5, .8, .3)
    voiced = score.voicings(m.chords, 52, 67)
    for bar, row in enumerate(m.chords):
        at, part, c, v = bar * 4, bar // 8, row[0], voiced[bar][0]
        low = c.bass(38)
        m.note("pizz", at, low, .9, .5, .7, .25)
        m.note("pizz", at + 2, c.tone(c.tones[2] if c.low == c.root else c.root, low - 5), .9, .4, .52, .25)
        m.note("bass", at, c.bass(31), 1.6, .4, .36, .3)
        for beat in (1, 3):
            for n in v[1:]: m.note("marimba", at + beat, n, .4, .3, .26, .25)
        if part == 1:                                             # dust in the light between the shelves
            for beat, k in ((.5, 0), (1.5, 2), (2.5, 1), (3.5, 2)): m.note("lute", at + beat, v[k], .7, .25, .24, .4)
            for n in v[:2]: m.note("violins", at, n + (12 if n < 55 else 0), 3.9, .2, .24, .4)
        if part: m.hit("shaker", at + 1, .5, .12); m.hit("shaker", at + 3, .5, .12)
        if bar % 4 == 3:                                          # a small hammer at the back of the stall
            for beat, level in ((3, .6), (3.5, .4)): m.hit("wood", at + beat, level, .2, 1.1)
    return m


def finish(m):
    alone(m, "shop", "7-loja", "Loja")
