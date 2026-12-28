"""Dona Cartola's own tune: C minor, 150 beats a minute, 48 bars (76.8 s).

The idea: one tune that changes its clothes every eight bars, as she changes the rules: a gallop, a tango, the gallop again,
tiptoes under a hat, a grand parade in E flat, and the gallop home."""
import numpy as np
import score
from render import IN_GAME_BOSS, WORK, Tune, for_game, glue, journey, master, save

BPM, BARS = 150, 48
GALLOP = "Cm Cm/Eb Fm G7 Cm Ab Fm,G7 Cm"
TANGO = "Ab Eb/G Fm7 Cm/Eb Dm7b5 G7 Cm G7"
PARADE = "Eb Bb/D Cm Gm Ab Eb/G Fm7 G7"
LAST = "Cm Cm/Eb Fm G7 Ab F#dim7 Cm/G,G7 Cm"
CHORDS = " ".join((GALLOP, TANGO, GALLOP, GALLOP, PARADE, LAST))
HAT = """G4:.5 C5:.5 Eb5:1 D5:.5 C5:.5 G4:1 | C5:.5 Eb5:.5 G5:1 F5:.5 Eb5:.5 C5:1 | Ab5:1.5 G5:.5 F5:1 C5:1 | D5:1.5 B4:.5 G4:1 r:1 |
         G4:.5 C5:.5 Eb5:1 D5:.5 C5:.5 G5:1 | Ab5:1.5 Eb5:.5 C5:1 Eb5:1 | F5:1 Ab5:1 G5:1 B4:1 | C5:2 r:2"""
ROSE = """C5:1.5 Bb4:.5 Ab4:1 C5:1 | Bb4:1.5 C5:.5 Bb4:1 G4:1 | Ab4:1.5 G4:.5 F4:1 Ab4:1 | G4:3 r:1 |
          F4:1 Ab4:1 C5:1 D5:1 | F5:1.5 Eb5:.5 D5:1 B4:1 | C5:1.5 D5:.5 Eb5:1 C5:1 | D5:2 r:2"""
TIPTOE = """G4:.5 r:.5 C5:.5 r:.5 Eb5:.5 r:1.5 | r:2 Eb5:.5 r:.5 C5:.5 r:.5 | Ab4:.5 r:.5 C5:.5 r:.5 F5:.5 r:1.5 | r:2 D5:.5 r:.5 B4:.5 r:.5 |
            G4:.5 r:.5 C5:.5 r:.5 Eb5:.5 r:1.5 | r:2 Eb5:.5 r:.5 C5:.5 r:.5 | F4:.5 r:.5 Ab4:.5 r:.5 B4:1 D5:1 | C5:2 r:2"""
CROWD = """G5:2 Eb5:1 G5:1 | F5:2 D5:1 Bb4:1 | Eb5:2 C5:1 Eb5:1 | D5:3 r:1 |
           C5:1 Eb5:1 Ab5:2 | G5:1.5 F5:.5 Eb5:2 | F5:1 Ab5:1 C6:2 | B5:2 G5:2"""
BOW = """G4:.5 C5:.5 Eb5:1 D5:.5 C5:.5 G4:1 | C5:.5 Eb5:.5 G5:1 F5:.5 Eb5:.5 C5:1 | Ab5:1.5 G5:.5 F5:1 C5:1 | D5:1.5 B4:.5 G4:1 r:1 |
         Ab5:1 C6:1 Ab5:1 Eb5:1 | A5:1.5 F#5:.5 Eb5:1 C5:1 | G5:1 Eb5:1 D5:1 B4:1 | C5:3 r:1"""
AGAINST = "C5:4 | G4:4 | Ab4:4 | G4:2 B4:2 | C5:4 | C5:2 Ab4:2 | Ab4:2 B4:2 | G4:4"
AGAINST_LAST = "C5:4 | G4:4 | Ab4:4 | G4:2 B4:2 | C5:4 | A4:4 | G4:2 B4:2 | G4:4"
RUNS = {7: "G4 Ab4 Bb4 C5", 15: "G4 A4 B4 C5 D5 Eb5 F5 G5", 23: "Eb5 D5 C5 G4", 31: "G4 Ab4 Bb4 C5 D5 Eb5 F5 Ab5", 47: "G5 F5 Eb5 D5"}
PLAIN = (0, 2, 5)      # the galloping parts


def build(silent=False):
    m = Tune("circus_boss", BPM, BARS, CHORDS)
    m.silent = silent
    show(m)
    fury(m)
    return m


def show(m):
    sing = dict(sing=True)
    m.melody("violin", 0, HAT, 1.0, .75, **sing)
    m.melody("marimba", 0, HAT, .42, .5, main=False, release=.35)
    m.melody("violin", 8, ROSE, 1.0, .7, **sing)
    m.melody("lute", 8, ROSE, .5, .6, main=False, release=.3)
    m.melody("violin", 16, HAT, 1.05, .82, **sing)
    m.melody("chimes", 16, HAT, .45, .5, main=False, release=.7)
    m.melody("violins", 16, AGAINST, .85, .5, **sing)
    m.melody("pizz", 24, TIPTOE, 1.15, .6, release=.3)
    m.melody("chimes", 24, TIPTOE, .5, .45, main=False, release=.9)
    m.melody("violins", 32, CROWD, 1.5, .65, **sing)
    m.melody("violin", 32, CROWD, .7, .7, main=False, **sing)
    m.melody("marimba", 32, CROWD, .45, .6, main=False, release=.4)
    m.melody("violin", 40, BOW, 1.1, .88, **sing)
    m.melody("marimba", 40, BOW, .45, .6, main=False, release=.35)
    m.melody("violins", 40, AGAINST_LAST, .95, .6, **sing)
    for bar, run in RUNS.items():
        names = run.split()
        for i, n in enumerate(names):
            m.note("violin_short", bar * 4 + 4 - (len(names) - i) / 4, score.midi(n), .22, .5 + .4 * i / len(names), .55 + .35 * i / len(names), .12, loose=.002)
    voiced = score.voicings(m.chords, 53, 70)
    for bar, row in enumerate(m.chords):
        at, part, last = bar * 4, bar // 8, bar % 8 == 7
        here = lambda beat: int(beat / 4 * len(row) + 1e-6)
        v = lambda beat: voiced[bar][here(beat)]
        low = lambda beat, floor: row[here(beat)].bass(floor)
        if part == 3:                                             # tiptoes: a clock, a held breath, a drum far away
            for beat in range(4): m.hit("wood", at + beat, .8 if beat % 2 == 0 else .55, .2, 1.0 if beat % 2 == 0 else .84)
            m.note("bass", at, low(0, 31), 1.0, .5, .6, .2)
            if len(row) > 1: m.note("bass", at + 2, low(2, 31), 1.0, .5, .6, .2)
            for beat in (1.5, 3.5):
                for n in v(beat)[1:]: m.note("marimba", at + beat, n, .4, .3, .3, .2)
            if bar % 8 >= 4:
                for i in range(8): m.note("cellos", at + i / 2, low(i / 2, 38), .25, .3 + .04 * (bar % 8), .16 + .1 * (bar % 8 - 4) + .015 * i, .1)
                for beat in range(4): m.hit("boom", at + beat, .2 + .1 * (bar % 8 - 4) + .03 * beat, .4)
            continue
        if part == 1:                                             # tango: long, short, step, step
            for beat, force, level in ((0, .9, 1.05), (1.5, .6, .7), (2, .75, .85), (3, .65, .75)):
                m.note("cellos", at + beat, low(beat, 43) if beat != 1.5 else low(beat, 43) + 12, .5 if beat else .8, force, level, .12, loose=.003)
                m.note("bass", at + beat, low(beat, 31), .7, force, level * .85, .1)
                m.hit("big_drum" if beat in (0, 2) else "boom", at + beat, level * .85, .42, 1.2)
            for beat in (1.5, 2, 3):
                for n in v(beat)[1:]: m.note("violins_short", at + beat, n, .35, .5, .5, .12)
            m.hit("tap", at + 1.5, .7, .28); m.hit("tap", at + 3, 1.0, .3)
            if bar % 2: m.hit("tap", at + 3.5, .6, .25)
            for i in (2, 5, 7): m.hit("mute", at + i / 2, .55, .16)
        else:                                                     # gallop: da-da-dum under everything
            parade = part == 4
            for i in range(16):
                if i % 4 == 1: continue
                n = low(i / 4, 43) if i % 8 < 4 else row[here(i / 4)].tone(row[here(i / 4)].root, 43) if i % 4 == 0 else low(i / 4, 43)
                m.note("cellos", at + i / 4, n + (12 if parade and i % 8 == 6 else 0), .2, .82 if i % 4 == 0 else .42, 1.0 if i % 4 == 0 else .5, .1, loose=.003)
            for beat in range(4):
                c = row[here(beat)]
                n = low(beat, 31) if beat % 2 == 0 else c.tone(c.tones[2] if c.low == c.root else c.root, 31)
                m.note("bass", at + beat, n, .7, .8 if beat == 0 else .6, .95 if beat % 2 == 0 else .7, .08)
                for n in v(beat + .5)[1:]: m.note("violins_short", at + beat + .5, n, .28, .5, .44 if part else .32, .1)
                m.hit("big_drum" if beat % 2 == 0 else "tap", at + beat, .95, .38, 1.25 if beat % 2 == 0 else 1.0, .003)
                m.hit("shaker", at + beat + .5, .9, .12, 1.0, .003)
            m.hit("boom", at + 2.5, .6, .3)
            for i in range(16):
                if i % 4 in (2, 3): m.hit("mute", at + i / 4, .55 if i % 4 == 2 else .32, .15, 1.05, .003)
            if parade or part == 5:
                for k in range(len(row)):
                    for n in voiced[bar][k]: m.note("violins", at + k * 4 / len(row), n, 4 / len(row) * .97, .4, .3 if parade else .2, .2)
        if last:
            for i in range(6): m.hit("tap" if i % 3 else "boom", at + 2.5 + i / 4, .5 + .1 * i, .27, 1.05 - .03 * i)


def fury(m):
    """Her last trick: every costume at once, and twice as fast."""
    m.stem = "fury"
    for bar, text in ((0, HAT), (8, ROSE), (16, HAT), (40, BOW)):
        m.melody("violins", bar, text, .95, .7, -12 if bar != 8 else 0, main=False, sing=True)
        m.melody("violin", bar, text, .45, .8, main=False, sing=True)
    m.melody("violins", 24, HAT, .75, .5, main=False, sing=True)      # the tune comes out from under the hat
    voiced = score.voicings(m.chords, 55, 72)
    for bar, row in enumerate(m.chords):
        at, part, last = bar * 4, bar // 8, bar % 8 == 7
        here = lambda beat: int(beat / 4 * len(row) + 1e-6)
        grow = .5 + .065 * (bar % 8) if part == 3 else 1
        for i in range(16):
            c, v, strong = row[here(i / 4)], voiced[bar][here(i / 4)], i in (0, 3, 6, 8, 11, 14)
            m.note("cellos", at + i / 4, c.bass(36) + (12 if strong and i % 8 else 0), .2, .8 if strong else .4, (.95 if strong else .5) * grow, .1, loose=.003)
            m.note("violins_short", at + i / 4, v[(2, 1, 0, 1)[i % 4]], .2, .6 if strong else .35, (.52 if strong else .3) * grow, .1, loose=.003)
            if strong: m.note("marimba", at + i / 4, v[(2, 1, 0, 1)[i % 4]], .4, .55, .32 * grow, .3)
            m.hit("mute", at + i / 4, (.8 if i % 4 == 2 else .45) * grow, .15, 1.0, .003)
            if i % 2: m.hit("shaker", at + i / 4, .65 * grow, .1, 1.0, .003)
        for i in range(8): m.note("bass", at + i / 2, row[here(i / 2)].bass(31), .42, .75 if i % 2 == 0 else .5, (.8 if i % 2 == 0 else .5) * grow, .08)
        for beat in range(4):
            m.hit("big_drum", at + beat, (1.0 if beat % 2 == 0 else .75) * grow, .36, 1.3)
            m.hit("boom", at + beat, .75 * grow, .3)
            if not last: m.hit("tap", at + beat + .5, (.95 if beat % 2 else .7) * grow, .25)
        if last:
            for i in range(8): m.hit("tap" if i % 3 else "boom", at + 2 + i / 4, .55 + .08 * i, .26, 1.08 - .03 * i)


def finish(m):
    first = master(glue(master(m.mixed("all")), -20, 1.6))
    last = master(glue(master(m.mixed("all") + m.mixed("fury")), -20, 1.8), -16.5)
    for name, y in (("circus_boss_first", first), ("circus_boss_last", last)): np.save(WORK / f"{name}.npy", y.astype("f4"))
    for_game("circus_boss", "circus_boss_fury", first, last, IN_GAME_BOSS)
    save("5-chefe-do-circo", journey(first, last, 30, 80, 70), "Dona Cartola, da primeira para a ultima fase")
