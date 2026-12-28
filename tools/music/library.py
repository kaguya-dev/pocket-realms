"""Library: reading by lamplight, in A minor, 84 beats a minute, 24 bars (68.6 s).

The idea: a long sentence with a comma in the middle, read half aloud; at every full stop a page turns (three quick notes up)
and somebody says shh (the shaker). In a fight the same slow sentence runs over feet twice as fast."""
import score
from render import Tune, world

BPM, BARS = 84, 24
READ = "Am G/B C F Am/E Dm7 E7sus E7"
DREAM = "F G Em7 Am Dm7 G7 C E7"
CLOSE = "Am G/B C F Dm7 Am/E Dm7,E7 Am"
CHORDS = " ".join((READ, DREAM, CLOSE))
SENTENCE = """E4:1 A4:1.5 B4:.5 C5:1 | B4:1.5 A4:.5 G4:2 | G4:1 C5:1.5 D5:.5 E5:1 | C5:3 r:1 |
              E5:1.5 D5:.5 C5:1 A4:1 | D5:1.5 C5:.5 A4:1 F4:1 | E4:1 A4:1 B4:1 D5:1 | B4:3 r:1"""
ADVENTURE = """A4:1 C5:1 F5:2 | D5:2 B4:1 D5:1 | E5:1.5 D5:.5 B4:2 | C5:3 r:1 |
               D5:1 F5:1 A5:2 | G5:1.5 F5:.5 D5:2 | E5:1.5 D5:.5 C5:1 E5:1 | B4:3 r:1"""
END = """E4:1 A4:1.5 B4:.5 C5:1 | B4:1.5 A4:.5 G4:2 | G4:1 C5:1.5 E5:.5 G5:1 | F5:1.5 D5:.5 C5:2 |
         D5:1.5 E5:.5 F5:1 A5:1 | E5:2 C5:1 A4:1 | A4:1 F4:1 G#4:1 B4:1 | A4:3 r:1"""
BESIDE = "C5:4 | D5:4 | E5:4 | A4:4 | F4:4 | A4:2 C5:2 | D5:2 E5:2 | C5:3 r:1"
PAGES = {3: "C5 F5 A5", 7: "E5 G#5 B5", 11: "C5 E5 A5", 15: "E5 G#5 B5", 23: "C5 E5 A5"}


def build(silent=False):
    m = Tune("library", BPM, BARS, CHORDS)
    m.silent = silent
    m.eq = {"violins": 2800, "tines": 6000}
    calm(m)
    fight(m)
    return m


def calm(m):
    m.stem = "calm"
    m.melody("tines", 0, SENTENCE, 1.15, .55, release=1.5)
    m.melody("marimba", 0, SENTENCE, .55, .4, -12, main=False, release=.9)
    m.melody("violin", 8, ADVENTURE, .62, .34, sing=True)
    m.melody("marimba", 8, ADVENTURE, .36, .4, main=False, release=.9)
    m.melody("tines", 16, END, .98, .58, release=1.5)
    m.melody("marimba", 16, END, .42, .45, -12, main=False, release=.9)
    m.melody("hum", 16, BESIDE, .42, .3, main=False, sing=True, release=.3)
    for bar, page in PAGES.items():
        for i, n in enumerate(page.split()): m.note("chimes", bar * 4 + 3 + i / 4, score.midi(n), .6, .35, .3 + .05 * i, 1.3)
        m.hit("shaker", bar * 4 + 2.5, .95, .3, .8)               # shh
    voiced = score.voicings(m.chords, 50, 66)
    for bar, row in enumerate(m.chords):
        at, part = bar * 4, bar // 8
        here = lambda beat: int(beat / 4 * len(row) + 1e-6)
        for k, c in enumerate(row): m.note("bass", at + k * 4 / len(row), c.bass(33), 3.2 / len(row), .42, .56, .5)
        for beat, k, level in ((0, 0, .34), (1, 1, .28), (1.5, 2, .24), (2.5, 1, .26), (3, 2, .22)) if part != 1 else tuple((i / 2, (0, 1, 2, 1)[i % 4], .3 if i % 4 == 0 else .22) for i in range(8)):
            m.note("lute", at + beat, voiced[bar][here(beat)][k], 1.2, .3, level * 1.15, .6)
        if part or bar >= 4:                                      # the lamp
            for k in range(len(row)):
                for n in voiced[bar][k][:2] if part else voiced[bar][k][1:2]:
                    m.note("violins", at + k * 4 / len(row), n + (12 if n < 55 else 0), 4 / len(row) * .98, .2, .26, .5)


def fight(m):
    """Something runs between the shelves: plucked sixteenths, hands on skins, everybody trying to be quiet about it."""
    m.stem = "fight"
    voiced = score.voicings(m.chords, 55, 70)
    for bar, row in enumerate(m.chords):
        at, part, last = bar * 4, bar // 8, bar % 8 == 7
        full = part == 2
        here = lambda beat: int(beat / 4 * len(row) + 1e-6)
        for i in range(16):
            c = row[here(i / 4)]
            low, strong = c.bass(40), i in (0, 3, 6, 8, 11, 14)
            fifth = low + 7 if (low + 7) % 12 in c.tones else c.tone(c.root, low + 1)
            n = low if i in (0, 1, 2, 8, 9) else low + 12 if i in (3, 11) else fifth if i % 2 == 0 else low
            if strong or full or i % 2 == 0:
                m.note("cellos", at + i / 4, n, .18, .85 if i in (0, 8) else .6 if strong else .35, 1.05 if i in (0, 8) else .78 if strong else .42, .1, loose=.003)
            if part == 1 or full:
                m.note("pizz", at + i / 4, voiced[bar][here(i / 4)][(0, 1, 2, 1)[i % 4]], .22, .4, .42 if strong else .26, .12, loose=.003)
        for beat, force, level in ((0, .9, 1.0), (.75, .5, .5), (1.5, .6, .65), (2, .8, .85), (2.75, .5, .5), (3.5, .6, .6)):
            m.note("bass", at + beat, row[here(beat)].bass(28), .45, force, level, .1)
        for beat, level in ((0, 1.0), (1.5, .6), (2, .8)): m.hit("big_drum", at + beat, level, .45, 1.15, .003)
        for beat, level in ((0, .7), (.75, .45), (2, .6), (2.75, .45)): m.hit("boom", at + beat, level, .32)
        for beat in (1, 3):
            if not (last and beat == 3): m.hit("tap", at + beat, .95, .3)
        if last:
            for i in range(8): m.hit("tap" if i % 4 else "boom", at + 2 + i / 4, .4 + .07 * i, .26, 1.06 - .02 * i)
        for i in range(16):
            if i % 4 == 0: continue
            m.hit("mute", at + i / 4, .7 if i % 4 == 2 else .38, .15, 1.0, .003)
            if i % 2 == 0 or full: m.hit("shaker", at + i / 4, .85 if i % 4 == 2 else .45, .11, .95, .003)
        for beat in (.5, 1.5, 2.5, 3.5) if full else (1.5, 3.5):
            for n in voiced[bar][here(beat)][1:]: m.note("violins_short", at + beat, n, .22, .5, .44, .1)


def finish(m):
    world(m, "library", "3-biblioteca", "Biblioteca: calma, luta, calma")
