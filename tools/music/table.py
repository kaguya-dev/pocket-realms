"""Table: game night, in B flat, a lazy shuffle, 108 beats a minute, 32 bars (71.1 s).

The idea: roll, then hop as many squares as you rolled, and stop to think. While somebody thinks, the others hum and the clock ticks."""
import score
from render import Tune, world

BPM, BARS = 108, 32
ROLL = "Bb G7 Cm7 F7 Bb/D G7 Cm7,F7 Bb"
LUCKY = "Bb G7 Cm7 F7 Bb/D Eb,Ebm6 Bb/F,F7 Bb"
THINK = "Gm D7 Eb Bb/D Cm7 G7/B Cm7 F7sus"
CHORDS = " ".join((ROLL, LUCKY, THINK, LUCKY))
HOPS = """F4:.5 r:.5 Bb4:.5 r:.5 D5:1 r:1 | D5:.5 C5:.5 B4:1 G4:1 r:1 | G4:.5 r:.5 Bb4:.5 r:.5 Eb5:1 C5:1 | A4:1 C5:.5 D5:.5 Eb5:1 r:1 |
          D5:.5 r:.5 Bb4:.5 r:.5 F5:1 D5:1 | F5:.5 Eb5:.5 D5:1 B4:1 r:1 | C5:1 Eb5:1 D5:.5 C5:.5 A4:1 | Bb4:1 F4:1 Bb4:1 r:1"""
SIX = """F4:.5 r:.5 Bb4:.5 r:.5 D5:1 r:1 | D5:.5 C5:.5 B4:1 G4:1 r:1 | G4:.5 r:.5 Bb4:.5 r:.5 Eb5:1 G5:1 | F5:1 Eb5:.5 C5:.5 A4:1 r:1 |
         D5:.5 r:.5 F5:.5 r:.5 Bb5:1 F5:1 | G5:1.5 F5:.5 Gb5:1 Eb5:1 | D5:1 F5:1 Eb5:.5 D5:.5 C5:1 | Bb4:3 r:1"""
HMM = """Bb4:3 D5:1 | C5:3 A4:1 | G4:2 Bb4:1 Eb5:1 | D5:3 r:1 | C5:2 Eb5:1 G5:1 | F5:3 D5:1 | Eb5:2 G5:1 Bb5:1 | F5:3 r:1"""
DICE = {1: 3, 3: 4, 5: 3, 9: 3, 11: 4, 15: 6, 25: 3, 27: 4, 31: 6}      # bar: how many clicks before it lies still


def build(silent=False):
    m = Tune("table", BPM, BARS, CHORDS, swing=.26)
    m.silent = silent
    calm(m)
    fight(m)
    return m


def calm(m):
    m.stem = "calm"
    m.melody("marimba", 0, HOPS, .95, .55, release=.5)
    m.melody("pizz", 0, HOPS, .42, .5, -12, main=False, release=.25)
    m.melody("lute", 8, SIX, .95, .6, release=.45)
    m.melody("marimba", 8, SIX, .42, .45, main=False, release=.4)
    m.melody("hum", 16, HMM, 1.0, .42, sing=True, release=.3)
    m.melody("tines", 16, HMM, .45, .45, main=False, release=1.3)
    m.melody("marimba", 24, SIX, .95, .6, release=.5)
    m.melody("lute", 24, SIX, .5, .5, main=False, release=.4)
    for bar, count in DICE.items():
        for i in range(count): m.hit("wood", bar * 4 + 4 - (count - i) / 4, .75 - .08 * i, .2, 1.12 - .05 * i, .008)
    voiced = score.voicings(m.chords, 50, 66)
    for bar, row in enumerate(m.chords):
        at, thinking = bar * 4, bar // 8 == 2
        here = lambda beat: int(beat / 4 * len(row) + 1e-6)
        a, b = row[0], row[here(2)]
        low = a.bass(36)
        other = b.bass(36) if b is not a else a.tone(a.tones[2] if a.low == a.root else a.root, low - 5)
        m.note("bass", at, low, 1.4, .5, .62, .25)
        m.note("bass", at + 2, other, 1.3, .4, .5, .25)
        for beat in (1, 3):                                       # the others tap their fingers: a small chord on 2 and 4
            for k, n in enumerate(voiced[bar][here(beat)]):
                m.note("lute" if 8 <= bar < 16 or thinking else "marimba", at + beat + .02 * k, n, .5, .3, .25 if not thinking else .2, .3, loose=.003)
        if bar % 2 and not thinking: m.note("marimba", at + 3.5, voiced[bar][here(3.5)][1], .4, .25, .2, .3)
        if thinking:
            for beat in range(4): m.hit("wood", at + beat, .42 if beat % 2 == 0 else .3, .2, .9 if beat % 2 == 0 else .78)      # the clock
            for n in voiced[bar][0][1:]: m.note("violins", at, n + (12 if n < 55 else 0), 3.9, .2, .22, .4)
        elif bar >= 8:
            for beat in (1, 2.5, 3): m.hit("shaker", at + beat, .5 if beat != 2.5 else .3, .12)


def fight(m):
    """The pieces march off the board: a walking bass, and drums that shuffle."""
    m.stem = "fight"
    voiced = score.voicings(m.chords, 57, 72)
    for bar, row in enumerate(m.chords):
        at, part, last = bar * 4, bar // 8, bar % 8 == 7
        full = part in (1, 3)
        here = lambda beat: int(beat / 4 * len(row) + 1e-6)
        after = m.chords[(bar + 1) % len(m.chords)][0]
        for beat in range(4):                                     # up the chord, then lean into the next one
            c = row[here(beat)]
            low = c.bass(40)
            n = (low, c.tone(c.tones[1], low + 1), c.tone(c.tones[2], low + 1), after.bass(40) + (1 if after.bass(40) < low + 4 else -1))[beat]
            if len(row) > 1: n = (row[0].bass(40), row[0].tone(row[0].tones[2], 41), row[1].bass(40), n)[beat]
            m.note("cellos", at + beat, n, .42, .85 if beat == 0 else .62, 1.05 if beat % 2 == 0 else .85, .1, loose=.004)
            m.note("bass", at + beat, n - 12 if n - 12 >= 28 else n, .8, .75 if beat % 2 == 0 else .55, .9 if beat % 2 == 0 else .62, .1)
            if full or beat in (1, 3): m.note("cellos", at + beat + .5, n if beat != 3 else row[-1].bass(40), .2, .4, .48, .1, loose=.004)
        for beat, level in ((0, .95), (2, .7)) + (((2.5, .45),) if bar % 2 else ()): m.hit("big_drum", at + beat, level, .55, 1.1)
        for beat, level in ((0, .8), (1.5, .5), (2, .65), (3.5, .5)): m.hit("boom", at + beat, level, .4)
        if not last:
            for beat in (1, 3): m.hit("tap", at + beat, 1.0, .3)
            if bar % 2: m.hit("tap", at + 3.5, .5, .25)
        else:
            for i in range(6): m.hit("tap" if i % 3 else "boom", at + 1 + i / 2, .5 + .08 * i, .28, 1.04 - .03 * i)
        for i in range(8): m.hit("mute", at + i / 2, .75 if i % 2 else .42, .17)
        for i in range(8): m.hit("shaker", at + i / 2, (.9 if i % 4 == 2 else .55) * (1 if part else .7), .13)
        for beat in (1.5, 3.5) if part != 2 else (1, 3):
            for n in voiced[bar][here(beat)][1:]: m.note("violins_short", at + beat, n, .28, .5, .46 if full else .36, .1)


def finish(m):
    world(m, "table", "2-mesa", "Mesa: calma, luta, calma")
