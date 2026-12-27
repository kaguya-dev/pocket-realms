"""Boss theme: D minor, 160 beats a minute, 64 bars (96 s). A wind-up violin that will not stop.

The idea: one galloping step (long, short, two leaps) over a bass that walks down the stairs; every answer trips on the off-beat."""
import numpy as np
import score
from render import IN_GAME_BOSS, WORK, Tune, for_game, glue, journey, master, save

BPM, BARS = 160, 64
CLOCK = "Dm Dm Bb Bb Gm Gm A7sus A7"
STAIRS = "Dm C Bb F/A Gm Dm/F Em7b5 A7"
STAIRS_HOME = "Dm C Bb F/A Gm Dm/F Em7b5,A7 Dm"
FIFTHS = "Gm C7 F Bb Em7b5 A7 Dm A7"
STORM = "Dm Dm Bb Bb Gm Gm A7 A7"
QUIET = "Bb F/A Gm Dm/F Bb C Asus A7"
CHORDS = " ".join((CLOCK, STAIRS, STAIRS_HOME, FIFTHS, STORM, QUIET, STAIRS, STAIRS_HOME))
AT = dict(clock=0, theme=8, answer=16, fifths=24, storm=32, quiet=40, back=48, last=56)

THEME = """D5:1.5 E5:.5 F5:1 A5:1 | G5:1 F5:.5 E5:1 C5:1.5 | D5:1.5 C5:.5 D5:1 F5:1 | C5:2.5 r:.5 A4:.5 C5:.5 |
           D5:1.5 C5:.5 Bb4:1 G4:1 | A4:1 D5:.5 F5:1 A5:1.5 | G5:1 F5:.5 E5:1 D5:1.5 | C#5:3 r:1"""
ANSWER = """D5:1.5 E5:.5 F5:1 A5:1 | G5:1 F5:.5 E5:1 C5:1.5 | D5:1.5 F5:.5 Bb5:2 | A5:1 G5:.5 F5:1 C5:1.5 |
            Bb5:1.5 A5:.5 G5:1 D5:1 | A5:1.5 G5:.5 F5:1 D5:1 | G5:1 F5:.5 E5:.5 C#5:2 | D5:3 r:1"""
# Fifths: held notes that become the tension of the next chord and melt a step down, then a leap to the top.
FIFTHS_SONG = """Bb5:2.5 A5:.5 G5:1 | G5:2 E5:1 G5:1 | A5:2.5 G5:.5 F5:1 | F5:2 D5:1 F5:1 |
                 G5:2.5 F5:.5 E5:1 | E5:2 C#5:1 E5:1 | F5:1 A5:1 D6:2 | C#6:2 A5:1 r:1"""
# The storm: these four notes a bar are the top of a rocking figure over two lower strings.
STORM_TOPS = "D5 F5 A5 F5 | E5 F5 D5 A4 | D5 F5 Bb5 F5 | A5 Bb5 F5 D5 | G5 Bb5 D6 Bb5 | A5 Bb5 G5 D5 | E5 G5 A5 G5 | C#6 A5 G5 E5"
LULLABY = """F5:3 D5:1 | C5:3 r:1 | Bb4:3 D5:1 | A4:3 r:1 | D5:1.5 C5:.5 D5:1 F5:1 | G5:3 E5:1 | D5:4 | E5:2 r:2"""
LAST = """D5:1.5 E5:.5 F5:1 A5:1 | G5:1 F5:.5 E5:1 G5:1.5 | D5:1.5 F5:.5 Bb5:2 | A5:1 G5:.5 F5:1 C6:1.5 |
          Bb5:1.5 A5:.5 G5:1 Bb5:1 | A5:1.5 F5:.5 A5:1 D6:1 | D6:1 Bb5:1 A5:1 C#5:1 | D5:3 r:1"""
# Under the returning theme the violins sing slowly against it.
AGAINST = "A4:4 | G4:4 | F4:4 | A4:2 C5:2 | Bb4:4 | A4:4 | G4:2 Bb4:2 | A4:4"
AGAINST_LAST = "D5:4 | C5:4 | Bb4:2 D5:2 | C5:4 | D5:4 | A4:2 D5:2 | Bb4:2 C#5:2 | D5:4"
RUNS = {7: "A4 B4 C#5 D5 E5 F5 G5 A5", 15: "E5 F5 G5 A5", 23: "D5 E5 F#5 G5", 31: "A5 G5 F5 E5",
        47: "E4 F4 G4 A4 B4 C#5 D5 E5", 55: "E5 F5 G5 A5", 63: "A5 F5 E5 D5"}


def build(silent=False):
    m = Tune("boss", BPM, BARS, CHORDS)
    m.silent = silent
    lead(m)
    ground(m)
    skins(m)
    fury(m)
    return m


def lead(m):
    sing = dict(sing=True)
    m.melody("violin", AT["theme"], THEME, 1.0, .72, **sing)
    m.melody("violin", AT["answer"], ANSWER, 1.0, .82, **sing)
    m.melody("marimba", AT["answer"], ANSWER, .34, .5, main=False, release=.35)
    m.melody("violin", AT["fifths"], FIFTHS_SONG, 1.05, .85, **sing)
    m.melody("violins", AT["fifths"], FIFTHS_SONG, .9, .6, -12, main=False, **sing)
    m.melody("kalimba", AT["quiet"], LULLABY, .85, .5, release=1.5)
    m.melody("violin", AT["quiet"] + 4, "|".join(LULLABY.split("|")[4:]), .55, .3, main=False, **sing)
    m.melody("violin", AT["back"], THEME, 1.05, .85, **sing)
    m.melody("violin", AT["last"], LAST, 1.1, .9, **sing)
    m.melody("marimba", AT["back"], THEME, .4, .6, main=False, release=.35)
    m.melody("marimba", AT["last"], LAST, .4, .6, main=False, release=.35)
    m.melody("violins", AT["back"], AGAINST, .9, .55, **sing)
    m.melody("violins", AT["last"], AGAINST_LAST, 1.0, .65, **sing)
    for bar, run in RUNS.items():
        names = run.split()
        for i, n in enumerate(names):
            m.note("violin_short", bar * 4 + 4 - (len(names) - i) / 4, score.midi(n), .22, .5 + .4 * i / len(names), .55 + .4 * i / len(names), .12, loose=.002)
    # The storm: top note, two inner strings, top again. Bow strokes change recording all the time.
    for b, bar in enumerate(STORM_TOPS.split("|")):
        for q, name in enumerate(bar.split()):
            at, top = (AT["storm"] + b) * 4 + q, score.midi(name)
            tones = m.chords[AT["storm"] + b][0].tones
            below = [n for n in range(top - 1, 54, -1) if n % 12 in tones and top - n > 2]
            for i, n in enumerate((top, below[0], below[1], below[0])):
                m.note("violin_short", at + i / 4, n, .22, (.85, .4, .5, .35)[i], (1.0, .5, .58, .46)[i] * (.8 + .03 * b), .12, loose=.003)
            m.note("violins_short", at, top, .4, .6, .75, .12)
            m.note("marimba", at, top, .8, .55, .4, .3)


def ground(m):
    voiced = score.voicings(m.chords, 55, 72)
    for bar, row in enumerate(m.chords):
        at, part = bar * 4, bar // 8
        quiet, storm, back = part == 5, part == 4, part >= 6
        here = lambda beat: int(beat / 4 * len(row) + 1e-6)
        # Clockwork: 3+3+2 through the chord. It opens the tune, ticks alone in the quiet part, and hides under the rest.
        if part == 0 or quiet or back:
            for i, k in enumerate((2, 1, 0, 2, 1, 0, 1, 0)):
                if quiet and (bar % 8 < 2 and i % 2 or bar % 8 == 7 and i > 3): continue
                n = voiced[bar][here(i / 2)][k]
                accent = i in (0, 3, 6)
                level = .55 if part == 0 else .26 if quiet else .28
                m.note("marimba", at + i / 2, n + (12 if part == 0 or back else 0), .5, .55 if accent else .3, level * (1 if accent else .66), .4)
                if part == 0 and accent: m.note("kalimba", at + i / 2, n, .5, .5, .45, .9)
        # Held chords.
        if part in (2, 3, 4, 5) or part == 0 and bar >= 4:
            level = {0: .1 + .05 * (bar - 4), 2: .3, 3: .5, 4: .5, 5: .45}[part]
            for c in range(len(row)):
                long = 4 / len(row)
                if bar == AT["quiet"] + 7: long = 2
                for n in voiced[bar][c][:2] if part != 3 else voiced[bar][c]:
                    m.note("violins", at + c * 4 / len(row), n, long * .97, .3 if quiet else .5, level, .2)
        # Bass and cellos drive in eighths; sixteenths when everything is back.
        if quiet:
            if bar % 8 < 7: m.note("bass", at, row[0].bass(33), 3, .5, .6, .4)
            if bar % 8 >= 4 and bar % 8 < 7:                      # something is coming closer
                for i in range(8):
                    m.note("cellos", at + i / 2, row[0].bass(38), .3, .3 + .04 * (bar % 8), .22 + .11 * (bar % 8 - 4) + .012 * i, .1)
            continue
        for beat, force, level in ((0, .9, 1.0), (1.5, .7, .8), (2.5, .6, .66), (3, .7, .78)) if part else ((0, .8, .85), (3, .5, .5)):
            low = row[here(beat)].bass(31)
            m.note("bass", at + beat, low, .7 if beat != 2.5 else .4, force, level, .08)
        if part == 0 and bar < 2: continue
        fast = back or part == 3
        for i in range(16):
            if i % 2 and not (fast and i % 4 == 3 or back and i % 4 == 1): continue
            c = row[here(i / 4)]
            low = c.bass(43)
            upper = c.tone(c.root if c.low != c.root else c.tones[2], low + 1)
            accent = i in (0, 6, 12)
            n = low + 12 if accent and i else upper if i % 8 == 4 else low
            grow = .5 + .06 * bar if part == 0 else 1
            m.note("cellos", at + i / 4, n, .3 if i % 2 == 0 else .18, .85 if accent else .5 if i % 2 == 0 else .3,
                   (1.0 if accent else .64 if i % 2 == 0 else .36) * grow, .1, loose=.003)
        if part in (2, 3) or back:                                # short bows on the off-beats
            for beat in (.5, 2, 3.5) if part != 3 else (.5, 1.5, 2.5, 3.5):
                for n in voiced[bar][here(beat)][1:]:
                    m.note("violins_short", at + beat, n, .3, .5, .42, .12)


def skins(m):
    """Two deep strokes, two answers on 2 and 4, fingers in between: fast, but light."""
    for bar in range(BARS):
        at, part = bar * 4, bar // 8
        fill = bar % 8 == 7
        if part == 5:
            if bar % 8 in (4, 5, 6):
                for beat in range(4): m.hit("boom", at + beat, .22 + .1 * (bar % 8 - 4) + .03 * beat, .5)
            if bar % 8 < 4: m.hit("wood", at + 3, .8, .3)
            continue
        if part == 0:
            m.hit("big_drum", at, .8, .5, 1.25)
            if bar >= 2: m.hit("boom", at + 1.5, .5, .4); m.hit("boom", at + 3, .6, .4)
            if bar >= 4:
                for i in range(8): m.hit("mute", at + i / 2, .5 + .05 * (bar - 4) + .3 * (i % 2), .18)
            if not fill: continue
        big = part in (3, 6, 7)
        if part:
            for beat, level in ((0, 1.0), (2.5, .85)) + (((1.5, .5),) if bar % 2 else ()):
                m.hit("big_drum", at + beat, level * .95, .42, 1.3)
                m.hit("boom", at + beat, level * .7, .35)
            for beat in (1, 3):
                if fill and beat == 3: continue
                m.hit("tap", at + beat, 1.25 if big else 1.05, .3)
                m.hit("mute", at + beat, .9, .2, .9)
            for i in range(16):
                if i in (0, 4, 10, 12) or i % 2 and not big and i not in (7, 9, 15): continue
                m.hit("mute", at + i / 4, .55 if i % 2 == 0 else .3, .16, 1.05, .003)
            for i in range(8): m.hit("shaker", at + i / 2, .95 if i % 2 else .5, .13, 1.0, .003)
        if fill:
            for i in range(6 if bar < 63 else 4): m.hit("tap" if i % 3 else "boom", at + 2.5 + i / 4, .5 + .1 * i, .28, 1.05 - .03 * i)


def fury(m):
    """His last third: everything doubles. The tune gets its octave below, the bows go twice as fast, the drums run."""
    m.stem = "fury"
    voiced = score.voicings(m.chords, 55, 72)
    for first, text in ((8, THEME), (16, ANSWER), (48, THEME), (56, LAST)):
        m.melody("violins", first, text, .95, .7, -12, main=False, sing=True)
        m.melody("violin", first, text, .5, .8, main=False, sing=True)
    m.melody("violin", AT["fifths"], FIFTHS_SONG, .5, .8, -12, main=False, sing=True)
    m.melody("violins", AT["quiet"], LULLABY, .8, .5, main=False, sing=True)
    for bar, row in enumerate(m.chords):
        at, part = bar * 4, bar // 8
        quiet, fill = part == 5, bar % 8 == 7
        grow = .45 + .07 * (bar % 8) if quiet else .7 + .04 * bar if part == 0 else 1
        here = lambda beat: row[int(beat / 4 * len(row) + 1e-6)]
        for i in range(16):                                       # cellos: sixteenths without a gap, an octave under the first ones
            c = here(i / 4)
            low, accent = c.bass(36), i in (0, 3, 6, 8, 11, 14)
            m.note("cellos", at + i / 4, low + 12 if accent and i % 8 else low, .2, .8 if accent else .4, (.95 if accent else .5) * grow, .1, loose=.003)
        for i in range(8):                                        # bass in eighths
            m.note("bass", at + i / 2, here(i / 2).bass(31), .42, .75 if i % 2 == 0 else .5, (.8 if i % 2 == 0 else .5) * grow, .08)
        for i in range(16):                                       # small bows: the clockwork, twice as fast
            v = voiced[bar][int(i / 16 * len(row) + 1e-6)]
            k = (2, 1, 0, 2, 1, 0, 2, 1, 0, 2, 1, 0, 2, 1, 2, 1)[i]
            accent = i in (0, 3, 6, 9, 12, 14)
            m.note("violins_short", at + i / 4, v[k], .2, .6 if accent else .35, (.55 if accent else .3) * grow, .1, loose=.003)
            if accent: m.note("marimba", at + i / 4, v[k], .4, .6, .34 * grow, .35)
        for beat in range(4):                                     # a stroke on every beat, answers on every other half
            m.hit("big_drum", at + beat, (1.0 if beat % 2 == 0 else .75) * grow, .36, 1.3)
            m.hit("boom", at + beat, .8 * grow, .3)
            if not fill: m.hit("tap", at + beat + .5, (1.0 if beat % 2 else .7) * grow, .25)
        for i in range(16):
            m.hit("mute", at + i / 4, (.8 if i % 4 == 2 else .45) * grow, .15, 1.0, .003)
            if i % 2: m.hit("shaker", at + i / 4, .7 * grow, .1, 1.0, .003)
        if fill:
            for i in range(8): m.hit("tap" if i % 3 else "boom", at + 2 + i / 4, .6 + .08 * i, .26, 1.08 - .03 * i)


def finish(m):
    first = master(glue(master(m.mixed("all")), -20, 1.6))        # heard and approved 2026-12-27 as build/music-try/080
    last = master(glue(master(m.mixed("all") + m.mixed("fury")), -20, 1.8), -16.5)
    for name, y in (("boss_first", first), ("boss_last", last)): np.save(WORK / f"{name}.npy", y.astype("f4"))
    for_game("boss", "boss_fury", first, last, IN_GAME_BOSS)
    save("4-chefe-ultima-fase", journey(first, last, 30, 80, 70), "Chefe, da primeira para a ultima fase")
