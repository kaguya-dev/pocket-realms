"""Keeper Shushworth's own tune: A minor, 126 beats a minute, 32 bars (61 s).

The idea: the sentence of the Library (up a fourth, a step, a step) cannot be kept quiet any longer. It starts on tiptoe, and twice
everybody is told to hush: the band stops, a long shh, and on it goes, louder. In the last phase nobody listens to the shh."""
import score
from render import Tune, boss

BPM, BARS = 126, 32
WHISPER = "Am G/B C F Am/E Dm7 E7sus E7"
ALOUD = "Am G/B C F Dm7 Am/E Dm7,E7 Am"
SHELVES = "F G Em7 Am Dm7 Bm7b5 E7sus E7"
CHORDS = " ".join((WHISPER, ALOUD, SHELVES, ALOUD))
TOES = """E4:.5 A4:1 B4:.5 C5:1 A4:1 | B4:1 A4:.5 G4:.5 D5:1 B4:1 | G4:.5 C5:1 D5:.5 E5:1 C5:1 | A4:1 C5:1 F4:1 r:1 |
          E5:1 D5:.5 C5:.5 A4:1 C5:1 | D5:1 C5:.5 A4:.5 F4:1 A4:1 | B4:1 D5:1 E5:1 B4:1 | G#4:1 B4:1 r:2"""
VOICE = """E4:.5 A4:1 B4:.5 C5:1 E5:1 | D5:1 C5:.5 B4:.5 G4:1 B4:1 | C5:.5 E5:1 F5:.5 G5:1 E5:1 | F5:1 A5:1 C5:1 F5:1 |
           A5:1 G5:.5 F5:.5 D5:1 F5:1 | E5:1.5 D5:.5 C5:1 A4:1 | F5:1 D5:1 B4:1 G#4:1 | A4:2 r:2"""
TOWER = """A5:3 C5:1 | B4:2 D5:1 G5:1 | E5:3 D5:1 | C5:3 E5:1 | F5:3 D5:1 | A5:2 F5:1 D5:1 | E5:3 B4:1 | D5:1 B4:1 G#4:2"""
AGAINST = "C5:4 | D5:4 | E5:2 C5:2 | A4:4 | F4:2 A4:2 | C5:4 | A4:2 B4:2 | C5:2 r:2"
SHH = (7, 15)      # bars whose second half belongs to the Keeper
PAGES = {3: "C5 F5 A5", 11: "A4 C5 F5", 19: "E5 A5 C6", 27: "A4 C5 F5"}


def build(silent=False):
    m = Tune("library_boss", BPM, BARS, CHORDS)
    m.silent = silent
    hunt(m)
    fury(m)
    return m


def hunt(m):
    sing = dict(sing=True)
    m.melody("pizz", 0, TOES, 1.2, .6, release=.3)
    m.melody("tines", 0, TOES, .85, .55, main=False, release=.8)
    m.melody("violin", 8, VOICE, 1.0, .74, **sing)
    m.melody("marimba", 8, VOICE, .42, .55, main=False, release=.35)
    m.melody("violins", 16, TOWER, 1.25, .55, **sing)
    m.melody("tines", 16, TOWER, .6, .5, main=False, release=1.0)
    m.melody("violin", 24, VOICE, 1.1, .86, **sing)
    m.melody("tines", 24, VOICE, .6, .6, main=False, release=.6)
    m.melody("violins", 24, AGAINST, .9, .55, **sing)
    for bar, page in PAGES.items():
        for i, n in enumerate(page.split()): m.note("chimes", bar * 4 + 3.25 + i / 4, score.midi(n), .6, .4, .4, .9)
    for bar in SHH:
        for i in range(6): m.hit("shaker", bar * 4 + 2 + i / 4, 1.5 - .17 * i, .3, .7, .003)
    voiced = score.voicings(m.chords, 53, 70)
    for bar, row in enumerate(m.chords):
        at, part, last = bar * 4, bar // 8, bar % 8 == 7
        here = lambda beat: int(beat / 4 * len(row) + 1e-6)
        until = 2 if bar in SHH else 4
        quiet, full = part == 0, part == 3
        for i in range(until * 4):                                # feet: eighths first, running later
            c, strong = row[here(i / 4)], i in (0, 6, 8, 14)
            if i % 2 and (quiet or part == 1 and i % 4 == 1): continue
            low = c.bass(40)
            fifth = low + 7 if (low + 7) % 12 in c.tones else c.tone(c.root, low + 1)
            n = low + 12 if strong and i % 8 else fifth if i % 8 == 4 else low
            m.note("cellos", at + i / 4, n, .2, .82 if strong else .42, (1.0 if strong else .56 if i % 2 == 0 else .36) * (.75 if quiet else 1), .1, loose=.003)
        for beat, force, level in ((0, .9, 1.0), (1.5, .6, .65), (2, .75, .85), (3, .65, .7)):
            if beat < until: m.note("bass", at + beat, row[here(beat)].bass(29), .7, force, level, .1)
        for beat in (.5, 1.5, 2.5, 3.5):
            if beat >= until or quiet and beat % 2 == .5: continue
            for n in voiced[bar][here(beat)][1:]:
                m.note("marimba" if quiet else "violins_short", at + beat, n, .26, .5, .28 if quiet else .44, .1)
        if part >= 2:
            for k in range(len(row)):
                for n in voiced[bar][k][:2]: m.note("violins", at + k * 4 / len(row), n, 4 / len(row) * .97, .3, .28, .25)
        for beat in range(until):
            m.hit("wood", at + beat, .7 if beat % 2 == 0 else .5, .2, 1.0 if beat % 2 == 0 else .84)      # the clock in the reading room
            m.hit("big_drum" if beat % 2 == 0 else "tap", at + beat, (.95 if beat % 2 == 0 else .9) * (.75 if quiet else 1), .4, 1.2 if beat % 2 == 0 else 1.0, .003)
            m.hit("shaker", at + beat + .5, .7, .12, 1.0, .003)
        if until == 4: m.hit("boom", at + 2.5, .6, .3)
        for i in range(until * 4):
            if i % 4 == 2 or i % 4 == 3 and not quiet: m.hit("mute", at + i / 4, .6 if i % 4 == 2 else .34, .15, 1.0, .003)
        if last and until == 4:
            for i in range(6): m.hit("tap" if i % 3 else "boom", at + 2.5 + i / 4, .45 + .1 * i, .27, 1.05 - .03 * i)


def fury(m):
    """All the books fall down. No hush is long enough: cellos and drums run straight through it."""
    m.stem = "fury"
    m.melody("violins", 0, TOES, .95, .65, main=False, sing=True)
    m.melody("violins", 8, VOICE, .95, .7, -12, main=False, sing=True)
    m.melody("violin", 16, TOWER, .75, .78, main=False, sing=True)
    m.melody("violins", 24, VOICE, 1.0, .75, -12, main=False, sing=True)
    voiced = score.voicings(m.chords, 55, 72)
    for bar, row in enumerate(m.chords):
        at, last = bar * 4, bar % 8 == 7
        here = lambda beat: int(beat / 4 * len(row) + 1e-6)
        for i in range(16):
            c, v, strong = row[here(i / 4)], voiced[bar][here(i / 4)], i % 4 == 0 or i in (6, 14)
            m.note("cellos", at + i / 4, c.bass(36) + (12 if i % 4 == 2 else 0), .2, .8 if strong else .4, .92 if strong else .5, .1, loose=.003)
            m.note("violins_short", at + i / 4, v[(0, 1, 2, 1)[i % 4]], .2, .6 if strong else .35, .52 if strong else .32, .1, loose=.003)
            if i % 4 == 2: m.note("pizz", at + i / 4, v[2], .25, .5, .42, .12)
            m.hit("mute", at + i / 4, .8 if i % 4 == 2 else .45, .15, 1.0, .003)
            if i % 2: m.hit("shaker", at + i / 4, .6, .1, 1.0, .003)
        for i in range(8): m.note("bass", at + i / 2, row[here(i / 2)].bass(29), .42, .75 if i % 2 == 0 else .5, .8 if i % 2 == 0 else .5, .08)
        for beat in range(4):
            m.hit("big_drum", at + beat, 1.0 if beat % 2 == 0 else .75, .36, 1.3)
            m.hit("boom", at + beat, .7, .3)
            if not last: m.hit("tap", at + beat + .5, .95 if beat % 2 else .65, .25)
        if last:
            for i in range(8): m.hit("tap" if i % 3 else "boom", at + 2 + i / 4, .5 + .08 * i, .26, 1.08 - .03 * i)


def finish(m):
    boss(m, "library_boss", "2-chefe-da-biblioteca", "Guardiao Psiuvaldo, da primeira para a ultima fase")
