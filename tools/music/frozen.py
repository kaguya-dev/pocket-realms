"""Frozen: a music box on the ice, in D, three to a bar, exactly 90 beats a minute (frozen_beat.gd), 36 bars (72 s).

The idea: a snowflake falls, is lifted by a breath of wind and falls again, each time from a little higher."""
import score
from render import Tune, world

BPM, BARS, METER = 90, 36, 3
FALL = "D A/C# Bm7 F#m G D/F# Em7 A7"
LIFT = "D A/C# Bm7 F#m G D/F# Em7,A7 D"
SKATE = "Bm F#m G D Em Bm G A7sus Bm F#m G A7"
CHORDS = " ".join((FALL, LIFT, SKATE, LIFT))
SNOW = """A5:1.5 B5:.5 A5:1 | E5:2 r:1 | F#5:1.5 G5:.5 F#5:1 | C#5:2 r:1 |
          D5:1 G5:1 B5:1 | A5:2 F#5:1 | G5:1 F#5:.5 E5:.5 D5:1 | E5:2 r:1"""
WIND = """A5:1.5 B5:.5 A5:1 | E5:1 A5:1 C#6:1 | D6:1.5 C#6:.5 B5:1 | C#6:2 A5:1 |
          B5:1 D6:1 G6:1 | F#6:1.5 E6:.5 D6:1 | B5:1 G5:.5 C#6:1.5 | D6:2 r:1"""
GLIDE = """D5:2 C#5:.5 B4:.5 | A4:2 C#5:1 | B4:2 D5:1 | F#5:2 r:1 | G5:2 F#5:.5 E5:.5 | D5:2 F#5:1 |
           B5:2 A5:.5 G5:.5 | E5:2 A5:1 | B5:1 F#5:1 D5:1 | C#5:2 F#5:1 | G5:1 D5:1 B4:1 | C#5:2 E5:1"""
HOME = """A5:1.5 B5:.5 A5:1 | E5:1 A5:1 C#6:1 | D6:1.5 C#6:.5 B5:1 | C#6:2 A5:1 |
          B5:1 A5:.5 G5:.5 D5:1 | A5:2 F#5:1 | E5:1 G5:.5 E5:1.5 | D5:2 r:1"""
ICICLES = {1: "E6 C#6", 3: "C#6 A5", 7: "C#6 G5", 15: "A5 F#5", 19: "A6 F#6", 35: "F#5 D5"}


def build(silent=False):
    m = Tune("frozen", BPM, BARS, CHORDS, METER)
    m.silent = silent
    calm(m)
    fight(m)
    return m


def calm(m):
    m.stem = "calm"
    m.melody("box", 0, SNOW, 1.0, .5, release=1.6)
    m.melody("box", 8, WIND, 1.0, .55, release=1.6)
    m.melody("kalimba", 8, WIND, .42, .5, -12, main=False, release=1.4)
    m.melody("violins", 16, GLIDE, .62, .35, sing=True, release=.35)
    m.melody("kalimba", 16, GLIDE, .7, .5, release=1.6)
    m.melody("box", 28, HOME, 1.0, .55, release=1.6)
    m.melody("kalimba", 28, HOME, .42, .5, -12, main=False, release=1.4)
    for bar, two in ICICLES.items():
        for n, beat, level in zip(two.split(), (2, 2.5), (.36, .28)):
            m.note("box", bar * METER + beat, score.midi(n), 1, .4, level, 1.6)
    voiced = score.voicings(m.chords, 57, 72)
    for bar, row in enumerate(m.chords):
        at, skating = bar * METER, 16 <= bar < 28
        here = lambda beat: int(beat / METER * len(row) + 1e-6)
        v = voiced[bar]
        m.note("marimba", at, row[0].bass(42), 2.8, .4, .55, 1.4)
        if bar >= 8: m.note("bass", at, row[0].bass(38), 2.4, .4, .34, .6)
        # The comb of the box: a plain one, two, three, so that everybody hears where the beat is.
        for beat in (1, 2): m.note("kalimba", at + beat, v[here(beat)][beat], 1, .35, .34 if not skating else .26, 1.2)
        if skating:                                               # glitter over the skaters, two to a beat
            for i, k in enumerate((0, 1, 2, 1, 2, 1)):
                m.note("box", at + i / 2, v[here(i / 2)][k] + 12, .5, .3, .25 if i % 2 == 0 else .17, 1.3)
        elif bar >= 8:
            m.note("box", at + 1.5, v[here(1.5)][2] + 12, .5, .25, .15, 1.2)
        if 8 <= bar < 16 or bar >= 28:                            # breath
            for c in range(len(row)):
                for n in v[c][:2]: m.note("violins", at + c * METER / len(row), n, METER / len(row) * .98, .2, .30, .45)


def fight(m):
    """A quick-step on ice. Every beat gets a stroke of its own: here people strike and dodge in time."""
    m.stem = "fight"
    voiced = score.voicings(m.chords, 57, 72)
    for bar, row in enumerate(m.chords):
        at, skating, last, full = bar * METER, 16 <= bar < 28, bar in (7, 15, 27, 35), 8 <= bar < 16 or bar >= 28
        here = lambda beat: int(beat / METER * len(row) + 1e-6)
        for i in range(12):                                       # one TWO-and three-and
            beat = i / 4
            c = row[here(beat)]
            if i % 2 and not (full and i in (3, 7, 11)): continue
            low = c.bass(43)
            fifth = low + 7 if (low + 7) % 12 in c.tones else c.tone(c.root, low)
            n = low if i in (0, 3, 6) else low + 12 if i in (4, 8) else fifth
            strong = i % 4 == 0
            m.note("cellos", at + beat, n, .2, .85 if i == 0 else .65 if strong else .4, 1.05 if i == 0 else .82 if strong else .52 if i % 2 == 0 else .34, .1, loose=.003)
        for beat, force, level in ((0, .9, 1.0), (1, .5, .5), (2, .6, .62)):
            c = row[here(beat)]
            m.note("bass", at + beat, c.bass(31) if beat == 0 else c.tone(c.tones[2], 33), .8, force, level, .1)
        m.hit("big_drum", at, .85, .6)
        m.hit("boom", at, 1.0, .5)
        for beat in (1, 2): m.hit("tap", at + beat, .75 if beat == 1 else .85, .3, loose=.003)
        if bar % 2: m.hit("boom", at + 2.5, .5, .35)
        for i in range(12):
            if i % 4 == 0: continue
            if i % 2 == 0 or full or last: m.hit("mute", at + i / 4, .65 if i % 4 == 2 else .34, .16, 1.05, .003)
        for i in range(6): m.hit("shaker", at + i / 2, (.9 if i % 2 else .6) * (1 if bar >= 4 else .6), .14, 1.1, .003)
        if last:
            for i in range(6): m.hit("tap", at + 1.5 + i / 4, .4 + .1 * i, .26, 1.1 - .03 * i)
        if full or skating and bar % 2:                           # short bows: the ice cracks on the half beats
            for beat in (.5, 1.5, 2.5):
                for n in voiced[bar][here(beat)][1:]: m.note("violins_short", at + beat, n + (12 if skating else 0), .3, .5, .42 if full else .3, .1)
        elif not skating:
            for beat in (1, 2):
                for n in voiced[bar][here(beat)][1:]: m.note("violins_short", at + beat, n, .3, .45, .4, .1)


def finish(m):
    world(m, "frozen", "2-congelado", "Congelado: calma, luta, calma")
