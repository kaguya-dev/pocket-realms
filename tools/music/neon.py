"""Neon: lights that go up floor by floor, in A, 112 beats a minute, 32 bars (68.6 s). A city of tomorrow, built by toys of today.

The idea: the melody climbs in long, long, short, and the tower across the street blinks it back (an echo, three quarters of a beat late)."""
import score
from render import Tune, world

BPM, BARS = 112, 32
CLIMB = "A F#m7 D E A/C# D Bm7 E"
STREET = "F#m D A E F#m D Bm7 E7sus"
ABOVE = "D E C#m F#m Bm7 C#m D E7sus"
HOME_ = "A F#m7 D E A/C# D Bm7,E A"
CHORDS = " ".join((CLIMB, STREET, ABOVE, HOME_))
LIGHTS = """E4:1.5 A4:1.5 C#5:1 | B4:.5 A4:1.5 r:2 | F#4:1.5 A4:1.5 D5:1 | C#5:.5 B4:1.5 r:2 |
            E4:1.5 A4:1.5 E5:1 | D5:1.5 F#5:1.5 D5:1 | B4:1.5 D5:1.5 F#5:1 | E5:3 r:1"""
WALK = """C#5:2 A4:1 C#5:1 | D5:1.5 B4:.5 A4:2 | C#5:1.5 B4:.5 A4:1 E4:1 | B4:3 r:1 |
          C#5:2 A4:1 C#5:1 | F#5:1.5 E5:.5 D5:2 | D5:1 F#5:1 A5:2 | E5:3 r:1"""
SKY = """A5:2 F#5:1 A5:1 | G#5:3 r:1 | E5:2 G#5:1 B5:1 | A5:3 r:1 |
         F#5:2 D5:1 F#5:1 | E5:2 G#5:2 | F#5:1 E5:.5 D5:1.5 F#5:1 | E5:3 r:1"""
HOME = """E4:1.5 A4:1.5 C#5:1 | B4:.5 A4:1.5 r:2 | F#4:1.5 A4:1.5 D5:1 | C#5:.5 B4:1.5 r:2 |
          E4:1.5 A4:1.5 E5:1 | D5:1.5 F#5:1.5 A5:1 | F#5:1 D5:1 E5:1 B4:1 | A4:3 r:1"""


def build(silent=False):
    m = Tune("future", BPM, BARS, CHORDS)
    m.silent = silent
    m.eq = {"violins": 2800, "tines": 6000}
    calm(m)
    fight(m)
    return m


def blink(m, who, bar, text, level, up=0):
    """The echo: later and softer, and only where it still fits the chord and the tune."""
    line = score.notes(text, bar)
    for at, n, beats in line:
        for late, part in ((.75, 1), (1.5, .55)):
            there = at + late
            if there >= m.bars * 4 or n % 12 not in score.chord_at(m.chords, there).tones: continue
            if any(a <= there < a + b and abs(k - n) in (0, 1, 2) for a, k, b in line): continue
            m.note(who, there, n + up, .7, .3, level * part, 1.0)


def calm(m):
    m.stem = "calm"
    m.melody("tines", 0, LIGHTS, 1.0, .55, release=1.2)
    m.melody("marimba", 0, LIGHTS, .5, .5, main=False, release=.5)
    blink(m, "chimes", 0, LIGHTS, .34, 12)
    m.melody("marimba", 8, WALK, .95, .58)
    m.melody("tines", 8, WALK, .4, .5, main=False)
    blink(m, "tines", 8, WALK, .3)
    m.melody("violins", 16, SKY, .78, .38, sing=True, release=.35)
    m.melody("tines", 16, SKY, .72, .5, release=1.5)
    m.melody("tines", 24, HOME, 1.0, .6, release=1.2)
    m.melody("marimba", 24, HOME, .6, .5, main=False, release=.5)
    blink(m, "chimes", 24, HOME, .36, 12)
    voiced = score.voicings(m.chords, 52, 67)
    for bar, row in enumerate(m.chords):
        at, part = bar * 4, bar // 8
        here = lambda beat: int(beat / 4 * len(row) + 1e-6)
        for beat, force, level in ((0, .5, .62), (1.5, .35, .42), (3, .4, .48)):      # the lift: the same three steps everywhere
            c = row[here(beat)]
            m.note("pizz", at + beat, c.bass(40), 1.2, force, level, .3)
        m.note("bass", at, row[0].bass(33), 2.6, .4, .42, .5)
        for i in range(8):                                        # windows, lit one after another, three by three
            if part == 0 and bar < 4 and i % 2: continue
            v, k = voiced[bar][here(i / 2)], (0, 1, 2)[i % 3]
            m.note("marimba", at + i / 2, v[k], .5, .3, (.3 if i in (0, 3, 6) else .2) * (.8 if part == 2 else 1), .45)
        if part in (1, 2, 3):
            for k, c in enumerate(row):
                for n in voiced[bar][k][:2]: m.note("violins", at + k * 4 / len(row), n + (12 if n < 55 else 0), 4 / len(row) * .98, .2, .28 if part != 3 else .22, .4)
        if part:
            for beat in (.5, 1.5, 2.5, 3.5): m.hit("shaker", at + beat, .45, .12)


def fight(m):
    """The city dances: a stroke on every beat, the bass jumps between them."""
    m.stem = "fight"
    voiced = score.voicings(m.chords, 57, 72)
    for bar, row in enumerate(m.chords):
        at, part, last = bar * 4, bar // 8, bar % 8 == 7
        full = part in (1, 3)
        here = lambda beat: int(beat / 4 * len(row) + 1e-6)
        for i in range(16):
            c = row[here(i / 4)]
            low, strong = c.bass(40), i in (0, 3, 6, 10, 12)
            if not strong and i % 2 and not full: continue
            n = low + 12 if i % 4 == 2 else low if i % 8 < 6 else c.tone(c.tones[2] if c.low == c.root else c.root, low + 1)
            m.note("cellos", at + i / 4, n, .19, .82 if strong else .4, 1.0 if strong else .55 if i % 2 == 0 else .32, .1, loose=.003)
        for i in range(8):                                        # down, UP, down, UP
            low = row[here(i / 2)].bass(28)
            m.note("bass", at + i / 2, low + (12 if i % 2 else 0), .42, .75 if i % 2 == 0 else .5, .85 if i % 2 == 0 else .5, .1)
        for beat in range(4):
            m.hit("big_drum", at + beat, .85 if beat % 2 == 0 else .68, .4, 1.2, .003)
            m.hit("boom", at + beat, .55, .3, 1.0, .003)
            if beat % 2 and not (last and beat == 3): m.hit("tap", at + beat, .95, .3, 1.0, .003)
        for i in range(16):
            if i % 4 == 2: m.hit("mute", at + i / 4, .8, .16, 1.05, .003)
            elif i % 2 and (full or i in (3, 7, 11)): m.hit("mute", at + i / 4, .36, .14, 1.05, .003)
            if i % 4 == 2 or full and i % 2 == 0: m.hit("shaker", at + i / 4, .95 if i % 4 == 2 else .5, .12, 1.0, .003)
        if last:
            for i in range(6): m.hit("tap" if i % 3 else "boom", at + 2.5 + i / 4, .45 + .09 * i, .26, 1.06 - .03 * i)
        for beat in ((.5, 1.5, 2.5, 3.5) if full else (.75, 1.5, 3) if part == 2 else (1.5, 3.5)):
            for n in voiced[bar][here(beat)][1:]: m.note("violins_short", at + beat, n, .25, .5, .42, .1, loose=.003)


def finish(m):
    world(m, "future", "1-neon", "Neon: calma, luta, calma")
