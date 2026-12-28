"""Circus: a wind-up carousel, in E flat, a quick waltz, 168 beats a minute, 64 bars (68.6 s).

The idea: up on the horse, round, and down again. After three rounds the spring is empty, the carousel limps, somebody winds the
key (wooden clicks) and round it goes. One bar is one big beat."""
import score
from render import Tune, world

BPM, BARS, METER = 168, 64, 3
ROUND = "Eb Eb Bb7/F Bb7 Bb7 Bb7/D Eb Eb Eb Eb7 Ab Abm6 Eb/Bb Bb7 Eb Bb7"
ROUND_HOME = "Eb Eb Bb7/F Bb7 Bb7 Bb7/D Eb Eb Eb Eb7 Ab Abm6 Eb/Bb Bb7 Eb Eb"
TENT = "Cm Cm G7/D G7 G7 G7/B Cm C7/E Fm Fm Cm/Eb Cm F7 F7 Bb7sus Bb7"
CHORDS = " ".join((ROUND, ROUND_HOME, TENT, ROUND_HOME))
HORSES = """G4:2 Bb4:1 | Eb5:2 D5:.5 Eb5:.5 | F5:1 D5:1 Bb4:1 | Ab4:2 r:1 | F4:2 Ab4:1 | D5:2 C5:.5 D5:.5 | Eb5:1 Bb4:1 G4:1 | Bb4:2 r:1 |
            G4:2 Bb4:1 | Eb5:2 Db5:1 | C5:1 Eb5:1 Ab5:1 | Ab5:2 F5:1 | G5:1 Eb5:1 Bb4:1 | C5:1 D5:1 F5:1 | Eb5:2 r:1 | r:3"""
FASTER = """G4:1 Bb4:1 Eb5:1 | G5:2 F5:.5 G5:.5 | F5:1 D5:1 Bb4:1 | Ab4:2 r:1 | F4:1 Ab4:1 D5:1 | F5:2 Eb5:.5 F5:.5 | Eb5:1 Bb4:1 G4:1 | Bb4:2 r:1 |
            G4:1 Bb4:1 Eb5:1 | G5:2 Eb5:1 | C5:1 Eb5:1 Ab5:1 | B5:2 Ab5:1 | G5:1 Eb5:1 Bb4:1 | D5:1 F5:1 D5:1 | Eb5:2 r:1 | r:3"""
LANTERNS = """Eb5:2 D5:1 | C5:2 G4:1 | F5:2 Eb5:1 | D5:2 B4:1 | D5:2 F5:1 | Ab5:1 G5:1 F5:1 | Eb5:2 G5:1 | Bb5:2 G5:1 |
              Ab5:2 F5:1 | C5:2 F5:1 | Eb5:2 D5:1 | C5:2 r:1 | A4:2 C5:1 | Eb5:2 C5:1 | Bb4:2 r:1 | r:3"""
TAILS = {3: "D5 F5", 7: "G5 Eb5", 15: "D5 F5 Ab5", 19: "D5 F5", 23: "G5 Eb5", 31: "G5 Bb5 Eb6", 51: "D5 F5", 55: "G5 Eb5", 63: "Bb5 G5 Eb5"}


def build(silent=False):
    m = Tune("circus", BPM, BARS, CHORDS, METER)
    m.silent = silent
    calm(m)
    fight(m)
    return m


def calm(m):
    m.stem = "calm"
    m.melody("chimes", 0, HORSES, 1.0, .5, release=1.0)
    m.melody("marimba", 0, HORSES, .55, .5, main=False, release=.4)
    m.melody("marimba", 16, FASTER, .9, .58, release=.4)
    m.melody("chimes", 16, FASTER, .6, .5, main=False, release=1.0)
    m.melody("violin", 32, LANTERNS, .66, .38, sing=True)
    m.melody("tines", 32, LANTERNS, .6, .45, release=1.2)
    m.melody("chimes", 48, FASTER, .95, .55, release=1.0)
    m.melody("marimba", 48, FASTER, .7, .55, main=False, release=.4)
    for bar, tail in TAILS.items():
        names = tail.split()
        for i, n in enumerate(names): m.note("chimes", bar * METER + 3 - len(names) + i, score.midi(n), 1, .4, .42, 1.0)
    voiced = score.voicings(m.chords, 51, 66)
    for bar, row in enumerate(m.chords):
        at, c, v, tent = bar * METER, row[0], voiced[bar][0], 32 <= bar < 48
        if bar == 47: continue                                    # it stands still
        tired = max(0, bar - 43) if tent else 0
        low = c.bass(38)
        if bar % 2 and c.low == c.root: low = c.tone(c.tones[2], 34)
        m.note("pizz", at, low, 1.1, .55, .72 - .08 * tired, .25)
        if bar % 2 == 0: m.note("bass", at, c.bass(31), 2.2, .42, .42, .3)
        for beat in (1, 2):                                       # oom, pah, pah
            if tired >= 2 and beat == 2: continue
            for n in v if not tent else v[1:]: m.note("lute" if tent else "marimba", at + beat, n, .4, .3, (.24 if beat == 1 else .19) * (1 - .12 * tired), .2, loose=.003)
        if tent and bar < 44 and bar % 2 == 0:
            for n in v[1:]: m.note("violins", at, n + (12 if n < 55 else 0), 5.8 if m.chords[bar + 1][0].root == c.root else 2.9, .2, .22, .3)
        if bar >= 16 and not tent: m.hit("shaker", at + 1, .45, .12); m.hit("shaker", at + 2, .35, .12)
    for i in range(12): m.hit("wood", 46 * METER + i / 2, .35 + .035 * i, .18, .8 + .03 * i, .003)      # the key


def fight(m):
    """The carousel runs away: bars pair up, and the low strings count two over the waltz's three."""
    m.stem = "fight"
    voiced = score.voicings(m.chords, 57, 72)
    for bar, row in enumerate(m.chords):
        at, c, v = bar * METER, row[0], voiced[bar][0]
        part, last = bar // 16, bar % 8 == 7
        full, across = part in (1, 3), bar % 8 in (2, 3, 6, 7)
        grow = 1 if bar < 44 or bar >= 48 else .6 + .1 * (bar - 44)
        low = c.bass(40)
        fifth = low + 7 if (low + 7) % 12 in c.tones else c.tone(c.root, low + 1)
        for i in range(6):
            strong = i == 0 or across and (i + 6 * (bar % 2)) % 4 == 0
            if not strong and i % 2 and not full: continue
            n = low if i in (0, 1) else low + 12 if strong else fifth if i in (2, 3) else low
            m.note("cellos", at + i / 2, n, .36, .85 if strong else .42, (1.05 if strong else .56 if i % 2 == 0 else .36) * grow, .1, loose=.003)
        m.note("bass", at, c.bass(29), 1.3, .85, .95 * grow, .12)
        m.note("bass", at + 2, c.tone(c.tones[2] if c.low == c.root else c.root, 31), .7, .5, .55 * grow, .1)
        m.hit("big_drum", at, (1.0 if bar % 2 == 0 else .75) * grow, .5, 1.1, .003)
        m.hit("boom", at, .7 * grow, .4)
        if not last:
            m.hit("tap", at + 1, .55 * grow, .25); m.hit("tap", at + 2, .85 * grow, .28)
        else:
            for i in range(6): m.hit("tap" if i % 3 else "boom", at + i / 2, .5 + .08 * i, .26, 1.06 - .03 * i)
        for i in range(6):
            if i % 2 or full: m.hit("mute", at + i / 2, (.6 if i % 2 else .4) * grow, .14, 1.05, .003)
            if i % 2 == 0 or full: m.hit("shaker", at + i / 2, (.85 if i in (2, 4) else .5) * grow, .11, 1.0, .003)
        if full or part == 2:
            for beat in (1, 2):
                for n in v[1:]: m.note("violins_short", at + beat, n, .28, .5, .42 * grow, .1, loose=.003)


def finish(m):
    world(m, "circus", "4-circo", "Circo: calma, luta, calma")
