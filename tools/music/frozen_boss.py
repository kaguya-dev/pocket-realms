"""Maestro Tusk: a walrus conducts a waltz that is too fast for his weight. B minor, exactly 90 beats a minute in three, 36 bars (72 s).

The idea: a proud bow upward, then a stumble down the stairs; in the middle he forgets the fight and his music box plays."""
import numpy as np
import score
from render import IN_GAME_BOSS, WORK, Tune, for_game, glue, journey, master, save

BPM, BARS, METER = 90, 36, 3
STAGE = "Bm F#7/A# G D/F# Em Bm/F# C#m7b5 F#7"
CURTAIN = "Bm F#7/A# G D/F# Em Bm/F# F#7 Bm"
BOX = "G D/F# Em Bm G D Em7 F#7"
CHORDS = " ".join(("Bm Bm G F#7", STAGE, CURTAIN, BOX, CURTAIN))
BOW = """B4:1.5 C#5:.5 D5:1 | C#5:1 F#5:2 | G5:1 F#5:.5 E5:.5 D5:1 | F#5:2 A4:1 |
         B4:1 E5:1 G5:1 | F#5:1.5 E5:.5 D5:1 | E5:1 D5:.5 C#5:.5 B4:1 | A#4:2 r:1"""
GRAND = """B4:1.5 C#5:.5 D5:1 | C#5:1 F#5:1 A#5:1 | B5:1.5 A5:.5 G5:1 | A5:2 F#5:1 |
           G5:1 B5:1 E6:1 | D6:1.5 C#6:.5 B5:1 | C#6:1 A#5:1 F#5:1 | B5:2 r:1"""
DREAM = """B5:2 D6:1 | A5:2 F#5:1 | G5:2 B5:1 | F#5:2 r:1 | D5:1 G5:1 B5:1 | A5:1 F#5:1 D5:1 | E5:1 G5:1 B5:1 | A#5:2 C#6:1"""


def build(silent=False):
    m = Tune("frozen_boss", BPM, BARS, CHORDS, METER)
    m.silent = silent
    voiced = score.voicings(m.chords, 55, 71)
    m.stem = "first"
    for bar, text, level in ((4, BOW, .95), (12, GRAND, 1.0), (28, GRAND, 1.05)):
        m.melody("violin", bar, text, level, .75, sing=True)
        m.melody("marimba", bar, text, .4, .55, -12, main=False, release=.4)
    m.melody("violins", 28, GRAND, .7, .6, -12, main=False, sing=True)
    m.melody("box", 20, DREAM, 1.45, .55, release=1.6)
    m.melody("violins", 20, DREAM, .62, .3, -12, main=False, sing=True)
    for bar, row in enumerate(m.chords):
        at, c, v, dream, big, fill = bar * METER, row[0], voiced[bar][0], 20 <= bar < 28, bar >= 28 or 12 <= bar < 20, bar in (3, 11, 19, 27, 35)
        low = c.bass(30)
        m.note("bass", at, low, 1.2 if not dream else 2.5, .9 if not dream else .5, 1.0 if not dream else .55, .15)
        if dream:
            for beat in (1, 2): m.note("kalimba", at + beat, v[beat] + (12 if v[beat] < 60 else 0), 1, .35, .5, 1.0)
            for beat in range(3): m.hit("boom", at + beat, .3 if beat else .42, .4)
            if bar >= 25:                                         # he remembers where he is
                for i in range(12): m.note("cellos", at + i / 4, c.bass(42), .18, .35, .16 + .06 * (bar - 25) + .015 * i, .1)
            continue
        for beat in (1, 2):                                       # the heavy steps: ONE two three
            for n in v[1:]: m.note("violins_short", at + beat, n, .4, .55, .52, .12)
            m.note("cellos", at + beat, v[0] - 12 if v[0] > 57 else v[0], .3, .55, .7, .1, loose=.003)
        for i in (0, 2, 3) + ((9, 10, 11) if big or fill else (10,)):
            m.note("cellos", at + i / 4, c.bass(36) if i < 9 else c.bass(43), .22, .85 if i == 0 else .5, 1.05 if i == 0 else .6, .1, loose=.003)
        m.hit("big_drum", at, 1.0, .5, 1.15)
        m.hit("boom", at, .8, .4)
        for beat in (1, 2): m.hit("tap", at + beat, .85 if beat == 1 else 1.0, .3, loose=.003)
        for i in (2, 3, 6, 7, 10, 11) if big else (2, 6, 10): m.hit("mute", at + i / 4, .7 if i % 4 == 2 else .4, .16, 1.0, .003)
        for i in range(6): m.hit("shaker", at + i / 2, .85 if i % 2 else .5, .13, 1.0, .003)
        if fill:
            for i in range(6): m.hit("tap" if i % 3 else "boom", at + 1.5 + i / 4, .5 + .1 * i, .27, 1.05 - .03 * i)
    m.stem = "fury"
    for bar, text in ((4, BOW), (12, GRAND), (28, GRAND)):
        m.melody("violins", bar, text, .85, .7, main=False, sing=True)
    for bar, row in enumerate(m.chords):
        at, c, v, dream = bar * METER, row[0], voiced[bar][0], 20 <= bar < 28
        grow = .45 + .07 * (bar - 20) if dream else 1
        for i in range(12):
            strong = i % 4 == 0
            m.note("cellos", at + i / 4, c.bass(36) + (12 if i in (4, 8) else 0), .2, .8 if strong else .4, (1.0 if strong else .55) * grow, .1, loose=.003)
            m.note("violins_short", at + i / 4, v[(2, 1, 0, 1)[i % 4]], .2, .55 if strong else .35, (.55 if strong else .32) * grow, .1, loose=.003)
            m.hit("mute", at + i / 4, (.75 if i % 4 == 2 else .42) * grow, .15, 1.0, .003)
        for i in range(6): m.note("bass", at + i / 2, c.bass(30), .42, .7 if i % 2 == 0 else .45, (.75 if i % 2 == 0 else .48) * grow, .1)
        for beat in range(3):
            m.hit("big_drum", at + beat, (1.0 if beat == 0 else .7) * grow, .4, 1.25, .003)
            m.hit("boom", at + beat, .7 * grow, .3, 1.0, .003)
            m.hit("tap", at + beat + .5, .75 * grow, .25, 1.0, .003)
    return m


def finish(m):
    first = master(glue(master(m.mixed("first")), -20, 1.5))
    last = master(glue(master(m.mixed("first") + m.mixed("fury")), -20, 1.8), -16.5)
    for name, y in (("frozen_boss_first", first), ("frozen_boss_last", last)): np.save(WORK / f"{name}.npy", y.astype("f4"))
    for_game("frozen_boss", "frozen_boss_fury", first, last, IN_GAME_BOSS)
    save("5-chefe-congelado", journey(first, last, 30, 80, 70), "Maestro Tusk, da primeira para a ultima fase")
