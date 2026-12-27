"""Haunted: somebody tiptoes through the hollow and hums to be brave. E minor, 96 beats a minute, swinging, 32 bars (80 s).

The idea: two steps and a stop, a slither up and back; the ghosts hum an answer into every stop, and end up singing along."""
import score
from render import Tune, world

BPM, BARS = 96, 32
CREEP = "Em Em C B7 Am Em F#m7b5,B7 Em"
BRAVE = "Am Am Em Em F#m7b5 B7 Em E7"
MOON = "C G/B Am Em F#m7b5 B7 C B7"
CHORDS = " ".join((CREEP, BRAVE, MOON, CREEP))
TOES = """E4:.5 r:.5 G4:.5 r:.5 B4:.5 A4:.5 G4:1 | F#4:.5 G4:.5 E4:1 r:2 | E4:.5 r:.5 G4:.5 r:.5 C5:.5 B4:.5 C5:1 | B4:.5 A4:.5 F#4:1 r:2 |
          C5:.5 r:.5 A4:.5 r:.5 E5:.5 D5:.5 C5:1 | B4:.5 C5:.5 B4:1 G4:1 E4:1 | A4:.5 G4:.5 F#4:1 D#4:.5 E4:.5 F#4:1 | E4:1 r:3"""
HUM = """C5:2 B4:1 A4:1 | E5:3 r:1 | B4:2 A4:1 G4:1 | E4:3 r:1 | A4:2 C5:1 E5:1 | D#5:2 B4:1 A4:1 | G4:2 B4:1 E5:1 | D5:2 B4:1 G#4:1"""
MOONRISE = """G4:1 C5:1 E5:2 | D5:1.5 C5:.5 B4:2 | A4:1 C5:1 E5:2 | G5:1.5 F#5:.5 E5:2 | A5:2 G5:.5 F#5:1.5 | D#5:1 F#5:1 B5:2 | G5:2 E5:1 C5:1 | B4:3 r:1"""
# Ghosts in the stops, from the shadow: they always sag a semitone or two at the end.
OOH = {1: "B4:.5 G4:1.5", 3: "D#5:.5 B4:1.5", 7: "G4:.5 B4:1.5", 25: "B4:.5 G4:1.5", 27: "D#5:.5 B4:1.5", 31: "B4:.5 E5:1.5"}
BONES = {15: "E5 D5 C#5 C5", 23: "D#5 D5 C#5 C5 B4 A#4 A4 F#4", 31: "E4 D#4 D4 C#4"}


def build(silent=False):
    m = Tune("haunted", BPM, BARS, CHORDS, swing=.30)
    m.silent = silent
    calm(m)
    fight(m)
    return m


def calm(m):
    m.stem = "calm"
    m.melody("pizz", 0, TOES, 1.05, .6, release=.35)
    m.melody("marimba", 0, TOES, .34, .4, -12, main=False, release=.3)
    m.melody("hum", 8, HUM, 1.0, .4, sing=True, release=.3)
    m.melody("hum", 16, MOONRISE, 1.05, .5, sing=True, release=.3)
    m.melody("marimba", 16, MOONRISE, .4, .45, main=False, release=.8)
    m.melody("pizz", 24, TOES, 1.05, .65, release=.35)
    m.melody("hum", 24, TOES.replace(".5 r:.5", ":1").replace("::", ":"), .55, .35, main=False, sing=True, release=.2)
    for bar, text in OOH.items():
        at = bar * 4 + 2
        for word in text.split():
            n, beats = word.split(":")
            m.note("hum", at, score.midi(n), float(beats) * .95, .3, .62, .35, slur=float(beats) > 1)
            at += float(beats)
    for bar, run in BONES.items():
        names = run.split()
        for i, n in enumerate(names):
            m.note("marimba", bar * 4 + 4 - (len(names) - i) / 2, score.midi(n), .4, .5, .42 + .03 * i, .25)
    voiced = score.voicings(m.chords, 48, 64)
    for bar, row in enumerate(m.chords):
        at, part = bar * 4, bar // 8
        here = lambda beat: int(beat / 4 * len(row) + 1e-6)
        for beat in range(4):                                     # the tiptoe: down, wait, up, wait; it walks when the ghosts sing
            c = row[here(beat)]
            low = c.bass(40)
            if part in (0, 3) and beat in (1, 3): continue
            fifth = c.tone(c.tones[2], low + 1) if c.low == c.root else c.tone(c.root, low + 1)
            n = (low, c.tone(c.tones[1], low + 1), fifth, c.tone(c.tones[1], low + 1))[beat]
            m.note("pizz", at + beat, n, .45, .5 if beat == 0 else .35, .66 if beat == 0 else .46, .25)
            if beat == 0: m.note("bass", at, c.bass(28), 1.2, .5, .5, .3)
        for beat in (1, 3): m.hit("wood", at + beat, .8 if beat == 1 else .6, .25, 1.0 if beat == 1 else .84)      # an old clock
        if part in (1, 2):
            for beat in (1.5, 3.5):
                for n in voiced[bar][here(beat)][1:]: m.note("marimba", at + beat, n, .4, .3, .24, .3)
        if part == 2:                                             # moonlight, low
            for n in voiced[bar][0][1:]: m.note("violins", at, n + (12 if n < 55 else 0), 3.9, .2, .28, .4)


def fight(m):
    """Now everything that creaked runs after you: cellos slink round each chord by half steps."""
    m.stem = "fight"
    voiced = score.voicings(m.chords, 55, 70)
    for bar, row in enumerate(m.chords):
        at, part, last = bar * 4, bar // 8, bar % 8 == 7
        full = part >= 2
        here = lambda beat: row[int(beat / 4 * len(row) + 1e-6)]
        for i in range(8):
            beat = i / 2
            c = here(beat)
            low = c.bass(40)
            fifth = low + 7 if (low + 7) % 12 in c.tones else c.tone(c.root, low + 1)
            n = (low, low, low + 12, fifth, low, low, fifth, low - 1 if low > 40 else low + 1)[i]
            if part == 1 and i in (1, 5): continue
            strong = i in (0, 2, 5) if full else i in (0, 2, 6)
            m.note("cellos", at + beat, n, .3 if i % 2 == 0 else .2, .85 if strong else .5, 1.05 if strong else .62, .1, loose=.004)
            if full and i % 2 == 0: m.note("cellos", at + beat + .5, n, .16, .3, .34, .1, loose=.004)
        for beat, force, level in ((0, .9, 1.0), (1.5, .55, .6), (2, .75, .85), (3.5, .5, .5)):
            m.note("bass", at + beat, here(beat).bass(28), .8 if beat % 1 == 0 else .35, force, level, .12)
        m.hit("big_drum", at, .85, .7)
        m.hit("big_drum", at + 2, .6, .6)
        for beat in (0, 1.5, 2): m.hit("boom", at + beat, 1.0 if beat == 0 else .7, .5)
        if not last:
            for beat in (1, 3): m.hit("tap", at + beat, .95, .32)
            if bar % 2: m.hit("tap", at + 3.5, .5, .25)
        else:
            for i in range(6): m.hit("tap" if i % 3 else "boom", at + 2.5 + i / 4, .5 + .09 * i, .28, 1.05 - .04 * i)
        for i in range(8): m.hit("mute", at + i / 2, .75 if i % 2 else .4, .18)
        if full:
            for i in range(8): m.hit("shaker", at + i / 2, .9 if i % 2 else .55, .14)
        for beat in (1, 3) if part != 1 else (1.5, 3.5):          # bony bows
            for n in voiced[bar][int(beat / 4 * len(row) + 1e-6)][1:]: m.note("violins_short", at + beat, n, .3, .55, .5, .1)
        if full and bar % 2:
            c = here(3.5)
            m.note("violins_short", at + 3.5, c.tone(c.root, 67) - 1, .2, .5, .4, .08)


def finish(m):
    world(m, "haunted", "3-assombrado", "Assombrado: calma, luta, calma")
