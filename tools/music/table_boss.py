"""Baron Boardom's own tune: a tango in G minor, 120 beats a minute, 32 bars (64 s).

The idea: long, short, step, step, with the chin up. He is so sure of himself that his foot is always in the next bar too early."""
import score
from render import Tune, boss

BPM, BARS = 120, 32
CHALLENGE = "Gm Gm/Bb Cm D7 Gm Eb Am7b5,D7 Gm"
MOVE = "Gm Gm/Bb Cm D7 Eb Cm6 D7sus,D7 Gm"
MIRROR = "Bb F/A Gm D7/F# Eb Bb/D Cm7 D7"
CHORDS = " ".join((CHALLENGE, MOVE, MIRROR, MOVE))
CHIN = """D5:1.5 C5:.5 Bb4:1 G4:1 | Bb4:1.5 A4:.5 G4:1 D5:1 | Eb5:1.5 D5:.5 C5:1 Eb5:1 | D5:1 F#4:1 A4:1 r:1 |
          D5:1.5 C5:.5 Bb4:1 D5:1 | G5:1.5 F5:.5 Eb5:1 Bb4:1 | C5:1 Eb5:1 D5:.5 C5:.5 A4:1 | G4:1 Bb4:1 G4:1 r:1"""
CAPE = """D5:1.5 C5:.5 Bb4:1 G4:1 | Bb4:1 D5:1 G5:1.5 D5:.5 | Eb5:1 G5:1 C5:1.5 Eb5:.5 | D5:1 C5:1 A4:1 F#4:1 |
          G5:1.5 F5:.5 Eb5:1 G5:1 | A5:1.5 G5:.5 Eb5:1 C5:1 | D5:1 G5:1 F#5:1 D5:1 | G5:1 D5:1 G4:1 r:1"""
# He sees himself in the varnish.
VAIN = """F5:2 D5:1 Bb4:1 | C5:2 A4:1 F5:1 | D5:1.5 Eb5:.5 D5:1 Bb4:1 | A4:3 r:1 |
          G4:1 Bb4:1 Eb5:2 | D5:1.5 C5:.5 Bb4:2 | C5:1 Eb5:1 G5:1 Bb5:1 | A5:2 F#5:1 D5:1"""
AGAINST = "G4:4 | G4:2 Bb4:2 | C5:4 | A4:4 | Bb4:4 | A4:2 G4:2 | A4:4 | Bb4:3 r:1"
RUNS = {7: "D4 E4 F#4 G4 A4 Bb4", 15: "D5 Eb5 E5", 23: "D5 C5 Bb4 A4", 31: "A4 Bb4 C5"}
DICE = {3: 3, 11: 4, 19: 3, 27: 4}


def build(silent=False):
    m = Tune("table_boss", BPM, BARS, CHORDS)
    m.silent = silent
    game(m)
    fury(m)
    return m


def game(m):
    sing = dict(sing=True)
    m.melody("lute", 0, CHIN, 1.15, .65, release=.35)
    m.melody("marimba", 0, CHIN, .5, .55, main=False, release=.35)
    m.melody("violin", 8, CAPE, 1.0, .76, **sing)
    m.melody("marimba", 8, CAPE, .4, .55, main=False, release=.35)
    m.melody("violins", 16, VAIN, 1.2, .5, **sing)
    m.melody("chimes", 16, VAIN, .5, .5, main=False, release=.9)
    m.melody("violin", 24, CAPE, 1.1, .85, **sing)
    m.melody("lute", 24, CAPE, .55, .6, main=False, release=.35)
    m.melody("violins", 24, AGAINST, .9, .55, **sing)
    for bar, run in RUNS.items():
        names = run.split()
        for i, n in enumerate(names):
            m.note("violin_short", bar * 4 + 4 - (len(names) - i) / 4, score.midi(n), .22, .5 + .35 * i / len(names), .5 + .35 * i / len(names), .12, loose=.002)
    for bar, count in DICE.items():
        for i in range(count): m.hit("wood", bar * 4 + 4 - (count - i) / 4, .85 - .08 * i, .2, 1.12 - .05 * i, .006)
    voiced = score.voicings(m.chords, 53, 70)
    for bar, row in enumerate(m.chords):
        at, part, last = bar * 4, bar // 8, bar % 8 == 7
        here = lambda beat: int(beat / 4 * len(row) + 1e-6)
        early = m.chords[(bar + 1) % len(m.chords)][0]
        soft = .8 if part in (0, 2) else 1
        for beat, force, level in ((0, .9, 1.05), (1.5, .6, .7), (2, .75, .85), (3, .65, .75), (3.5, .7, .7)):
            c = early if beat == 3.5 else row[here(beat)]         # the foot in the next bar
            low = c.bass(40)
            m.note("cellos", at + beat, low + 12 if beat == 1.5 else low, .8 if beat == 0 else .4, force, level * soft, .12, loose=.003)
            if beat != 1.5: m.note("bass", at + beat, c.bass(31), .9 if beat == 0 else .42, force, level * .85, .1)
        for beat in (1.5, 2, 3):
            for n in voiced[bar][here(beat)][1:]:
                m.note("marimba" if part == 0 else "violins_short", at + beat, n, .32, .5, .3 if part == 0 else .46, .12)
        if part >= 2:
            for k in range(len(row)):
                for n in voiced[bar][k][:2]: m.note("violins", at + k * 4 / len(row), n, 4 / len(row) * .97, .3, .3, .25)
        m.hit("big_drum", at, .95 * soft, .45, 1.2)
        m.hit("big_drum", at + 2, .7 * soft, .4, 1.2)
        m.hit("boom", at + 1.5, .6, .35); m.hit("boom", at + 3.5, .5, .3)
        if not last:
            m.hit("tap", at + 3, 1.0 * soft, .3)
            if part in (1, 3): m.hit("tap", at + 1.5, .65, .26)
        else:
            for i in range(6): m.hit("tap" if i % 3 else "boom", at + 2.5 + i / 4, .45 + .1 * i, .27, 1.05 - .03 * i)
        for i in (2, 5, 7) if part != 3 else (1, 2, 5, 6, 7): m.hit("mute", at + i / 2, .6 if i != 7 else .45, .16)
        if part:
            for beat in range(4): m.hit("shaker", at + beat + .5, .75, .12, 1.0, .003)


def fury(m):
    """He turns the board over: the same steps, but every square between them is danced on, too."""
    m.stem = "fury"
    m.melody("violins", 0, CHIN, .95, .65, main=False, sing=True)
    m.melody("violins", 8, CAPE, .95, .7, -12, main=False, sing=True)
    m.melody("violin", 16, VAIN, .7, .75, main=False, sing=True)
    m.melody("violins", 24, CAPE, 1.0, .75, -12, main=False, sing=True)
    voiced = score.voicings(m.chords, 55, 72)
    for bar, row in enumerate(m.chords):
        at, last = bar * 4, bar % 8 == 7
        here = lambda beat: int(beat / 4 * len(row) + 1e-6)
        for i in range(16):
            c, v, strong = row[here(i / 4)], voiced[bar][here(i / 4)], i in (0, 3, 6, 8, 11, 14)
            m.note("cellos", at + i / 4, c.bass(36) + (12 if strong and i % 8 else 0), .2, .8 if strong else .4, .92 if strong else .5, .1, loose=.003)
            m.note("violins_short", at + i / 4, v[(2, 1, 0, 1)[i % 4]], .2, .6 if strong else .35, .52 if strong else .3, .1, loose=.003)
            if strong: m.note("marimba", at + i / 4, v[(2, 1, 0, 1)[i % 4]], .4, .55, .32, .3)
            m.hit("mute", at + i / 4, .8 if i % 4 == 2 else .45, .15, 1.0, .003)
            if i % 2: m.hit("shaker", at + i / 4, .6, .1, 1.0, .003)
        for i in range(8): m.note("bass", at + i / 2, row[here(i / 2)].bass(31), .42, .75 if i % 2 == 0 else .5, .8 if i % 2 == 0 else .5, .08)
        for beat in range(4):
            m.hit("big_drum", at + beat, 1.0 if beat % 2 == 0 else .75, .36, 1.3)
            m.hit("boom", at + beat, .7, .3)
            if not last: m.hit("tap", at + beat + .5, .95 if beat % 2 else .65, .25)
        if last:
            for i in range(8): m.hit("tap" if i % 3 else "boom", at + 2 + i / 4, .5 + .08 * i, .26, 1.08 - .03 * i)


def finish(m):
    boss(m, "table_boss", "1-chefe-da-mesa", "Barao Tedio, da primeira para a ultima fase")
