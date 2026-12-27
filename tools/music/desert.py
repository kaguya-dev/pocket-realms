"""Desert: a caravan through the sandbox, in G with a flat seventh, 6/8, 80 lopes a minute, 48 bars (72 s).

The idea: every phrase draws the two humps of a camel, a big one and a smaller one, and then somebody plods on.
Beats are eighths here. Lead: a plucked lute (a double bass, played high)."""
import score
from render import Tune, world

BPM, BARS, METER = 240, 48, 6
WAY = "G G F C G C F G"
SHIMMER = "Am Em F C Dm Am F D7sus"
OASIS = "C G/B Am7 Em F C/E Dm7 D7sus"
CHORDS = " ".join((WAY, WAY, SHIMMER, WAY, OASIS, WAY))
HUMPS = """G4:1 B4:1 D5:1 E5:1 D5:1 B4:1 | D5:3 r:3 | F4:1 A4:1 C5:1 D5:1 C5:1 A4:1 | C5:2 G4:1 E4:3 |
           G4:1 B4:1 D5:1 G5:2 F5:1 | E5:2 D5:1 C5:2 G4:1 | A4:1 C5:1 A4:1 F4:2 A4:1 | G4:3 r:3"""
HIGHER = """G4:1 B4:1 D5:1 E5:1 D5:1 B4:1 | D5:2 E5:1 D5:3 | F4:1 A4:1 C5:1 D5:1 C5:1 A4:1 | C5:2 E5:1 G5:3 |
            G5:1 E5:1 D5:1 B4:2 D5:1 | E5:1 D5:1 C5:1 G4:2 C5:1 | A4:1 C5:1 F5:1 E5:1 D5:1 C5:1 | B4:3 r:3"""
# The air over the sand: a fiddle that hardly moves, a step higher every time it returns.
HEAT = """E5:4 D5:1 C5:1 | B4:5 r:1 | A4:4 G4:1 A4:1 | G4:5 r:1 |
          F5:4 E5:1 D5:1 | C5:3 E5:3 | F5:2 E5:1 D5:1 C5:1 A4:1 | G4:3 A4:2 r:1"""
SHADE = """E5:3 G5:3 | D5:5 r:1 | C5:3 E5:3 | B4:5 r:1 | A4:3 C5:3 | G4:3 E5:3 | F5:2 E5:1 D5:1 C5:1 A4:1 | C5:3 D5:3"""
HOME = """G4:1 B4:1 D5:1 E5:1 D5:1 B4:1 | D5:2 E5:1 D5:3 | F4:1 A4:1 C5:1 D5:1 C5:1 A4:1 | C5:2 E5:1 G5:3 |
          B5:2 A5:1 G5:1 D5:1 G5:1 | E5:2 F5:1 E5:1 D5:1 C5:1 | A4:1 C5:1 A4:1 F4:2 A4:1 | G4:3 r:3"""
# In the holes: hooves that answer with the end of what they heard.
HOOVES = {1: "B4 D5", 7: "D4 G4", 15: "G4 D5", 25: "B4 D5", 31: "D4 G4", 47: "D4 G4"}


def build(silent=False):
    m = Tune("desert", BPM, BARS, CHORDS, METER)
    m.silent = silent
    calm(m)
    fight(m)
    return m


def lute(m, bar, text, level=1.0):
    """The lute's own way of speaking: a quick grace note from below into some held notes, and a second stroke on the long ones."""
    m.melody("lute", bar, text, level, .62, release=.5)
    for at, n, beats in score.notes(text, bar, METER):
        if beats >= 2 and at % METER in (0, 3):
            c = score.chord_at(m.chords, at, METER)
            below = max(k for k in range(n - 4, n) if (k % 12) in (7, 9, 11, 0, 2, 4, 5))
            m.note("lute", at - .32, below, .3, .35, level * .42, .06)
            if beats >= 3: m.note("lute", at + 2, n if n % 12 in c.tones else below, .8, .3, level * .4, .4)


def calm(m):
    m.stem = "calm"
    lute(m, 0, HUMPS)
    lute(m, 8, HIGHER)
    m.melody("violin", 16, HEAT, .62, .34, sing=True)
    lute(m, 24, HUMPS)
    m.melody("marimba", 24, HUMPS, .36, .45, main=False, release=.4)
    m.melody("kalimba", 32, SHADE, .95, .55, release=1.4)
    lute(m, 40, HOME, 1.05)
    m.melody("marimba", 40, HOME, .4, .5, main=False, release=.4)
    for bar, two in HOOVES.items():
        for n, beat, level in zip(two.split(), (4, 5), (.5, .62)):
            m.note("marimba", bar * METER + beat, score.midi(n), .8, .45, level, .35)
    voiced, song = score.voicings(m.chords, 50, 65), score.notes(SHADE, 32, METER)
    for bar, row in enumerate(m.chords):
        at, part, c, v = bar * METER, bar // 8, row[0], voiced[bar][0]
        low, still = c.bass(36), part in (2, 4)
        fifth = c.tone(c.tones[2], low + 1) if c.low == c.root else c.tone(c.root, low + 1)
        m.note("bass", at, low, 2.6, .6, .54, .3)                 # the lope: long, short, long, short
        m.note("bass", at + 3, fifth, 1.8, .4, .42, .3)
        for beat, k, level in ((2, 0, .22), (3, 1, .3), (5, 2, .24)):
            m.note("marimba", at + beat, v[k], .9, .3, level, .3)
        if part == 2:                                             # the lute rocks under the fiddle
            for beat, k in ((0, 0), (1, 1), (2, 2), (4, 1), (5, 2)): m.note("lute", at + beat, v[k] + 12, .9, .3, .27, .5)
        if part == 4:                                             # water: small falling drops
            for beat, k in ((1, 2), (2, 1), (4, 2), (5, 0)):
                if any(a <= at + beat < a + b and n == v[k] + 12 for a, n, b in song): continue      # never on top of the same held note
                m.note("kalimba", at + beat, v[k] + 12, .9, .3, .17, 1.0)
            for n in v[1:]: m.note("violins", at, n, 5.9, .2, .22, .4)
        for i in range(METER):                                    # sand under feet
            m.hit("shaker", at + i, (.62, .2, .36, .5, .2, .42)[i] * (.6 if still else 1), .13)
        if not still and bar % 4 == 3: m.hit("tap", at + 5, .28, .3)


def fight(m):
    """Hands on skins, and a low riff that counts three over the two of the lope."""
    m.stem = "fight"
    voiced = score.voicings(m.chords, 55, 70)
    for bar, row in enumerate(m.chords):
        at, part, c, v = bar * METER, bar // 8, row[0], voiced[bar][0]
        still, full, last = part in (2, 4), part in (3, 5), bar % 8 == 7
        low = c.bass(43)
        fifth = low + 7 if (low + 7) % 12 in c.tones else c.tone(c.root, low)
        across = bar % 4 in (1, 3) and not still                  # 2+2+2 against 3+3
        accents = (0, 4, 8) if across else (0, 6)
        for i in range(12):
            strong = i in accents
            if not strong and (i % 2 if not full else i % 4 == 1): continue
            if still and i in (2, 8): continue
            n = low if i in (0, 2, 3, 6) else low + 12 if strong else fifth
            m.note("cellos", at + i / 2, n, .42, .85 if strong else .42, 1.05 if strong else .56 if i % 2 == 0 else .34, .1, loose=.004)
        for beat, force, level in ((0, .9, 1.0), (2, .5, .55), (3, .7, .8), (5, .55, .6)):
            m.note("bass", at + beat, c.bass(31) if beat != 5 else c.bass(31) + (12 if full else 0), .9, force, level, .1)
        for i in accents: m.hit("boom", at + i / 2, 1.0 if i == 0 else .75, .5)
        m.hit("big_drum", at, .8, .6)
        if full or bar % 2: m.hit("big_drum", at + 5, .5, .5)
        for i in range(12):                                       # deep on the lope, fingers rolling between
            if i in (4, 10) and not last: m.hit("tap", at + i / 2, .85 if i == 10 else .7, .3)
            elif i not in accents: m.hit("mute", at + i / 2, .75 if i % 2 == 0 else .4, .17)
        if last:
            for i in range(6): m.hit("tap", at + 3 + i / 2, .45 + .1 * i, .28, 1.04 - .02 * i)
        for i in range(12):
            if i % 2 == 0 or full: m.hit("shaker", at + i / 2, .95 if i in (4, 10) else .5, .1)
        if full or part == 1:                                     # small bows kick up sand
            for beat in (1, 4) if not across else (1, 3, 5):
                for n in v[1:]: m.note("violins_short", at + beat, n, .4, .5, .5, .1)


def finish(m):
    world(m, "desert", "1-deserto", "Deserto: calma, luta, calma")
