"""How a tune is written down, and the rules it is held to.

Melody: 'C5:1.5 A4:.5 r:2 | ...' = note:beats, r = rest, | = bar line; every bar must add up.
Chords: 'F Dm7 Bb,Bbm6 C7/E' = one word a bar, a comma splits the bar into equal parts, /X = other bass note."""
import re

STEP = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
KIND = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "m6": (0, 3, 7, 9), "m7b5": (0, 3, 6, 10), "sus": (0, 5, 7), "7sus": (0, 5, 7, 10), "6": (0, 4, 7, 9), "dim7": (0, 3, 6, 9)}


def pitch_class(name):
    return (STEP[name[0]] + name.count("#") - name.count("b")) % 12


def midi(name):
    letter, sign, octave = re.fullmatch(r"([A-G])([#b]?)(\d)", name).groups()
    return STEP[letter] + (sign == "#") - (sign == "b") + 12 * (int(octave) + 1)


class Chord:
    def __init__(self, name):
        self.name = name
        body, _, bass = name.partition("/")
        root, kind = re.fullmatch(r"([A-G][#b]?)(.*)", body).groups()
        self.root = pitch_class(root)
        self.tones = [(self.root + t) % 12 for t in KIND[kind]]
        self.low = pitch_class(bass) if bass else self.root

    def bass(self, lowest):
        """The bass note, in the octave that starts at `lowest`."""
        return lowest + (self.low - lowest) % 12

    def tone(self, pc, lowest):
        return lowest + (pc - lowest) % 12


def chords(text):
    return [[Chord(c) for c in bar.split(",")] for bar in text.split()]


def chord_at(bars, beat, meter=4):
    bar = bars[int(beat // meter) % len(bars)]
    return bar[int((beat % meter) / meter * len(bar) + 1e-6)]


def voicings(bars, lowest=53, highest=70):
    """Three notes per chord, each moving as little as it can from the chord before (good voice leading).
    Sevenths replace the fifth. Returns [[voicing, ...] per bar]."""
    out, last = [], None
    for bar in bars:
        row = []
        for c in bar:
            t = c.tones
            three = [t[0], t[1], t[3] if len(t) > 3 else t[2]]
            choices = []
            for a in range(lowest, highest + 1):
                for b in range(a + 2, highest + 1):
                    for d in range(b + 2, highest + 1):
                        if sorted((a % 12, b % 12, d % 12)) == sorted(three) and d - a <= 13:
                            choices.append((a, b, d))
            middle = (lowest + highest) / 2 - 1
            cost = lambda v: (sum(abs(x - y) for x, y in zip(v, last)) if last else 0) + .25 * abs(sum(v) / 3 - middle)
            last = min(choices, key=cost)
            row.append(last)
        out.append(row)
    return out


def notes(text, first_bar=0, meter=4):
    """[(beat, midi, beats)] of a written melody."""
    out = []
    for i, bar in enumerate(text.split("|")):
        at = 0.0
        for word in bar.split():
            name, beats = word.split(":")
            if name != "r":
                out.append(((first_bar + i) * meter + at, midi(name), float(beats)))
            at += float(beats)
        assert abs(at - meter) < 1e-6, f"bar {first_bar + i + 1} has {at} beats: {bar}"
    return out


def check_melody(name, line, bars, meter=4):
    """Every note that is held (over a beat, or over a chord change) belongs to its chord;
    any other note outside the chord is short and leaves by a step. Returns the list of faults."""
    bad = []
    for i, (at, n, beats) in enumerate(line):
        after = line[(i + 1) % len(line)]
        heard = {id(c): c for c in (chord_at(bars, at + k * .25, meter) for k in range(int(beats * 4)))}.values()
        for c in heard:
            if n % 12 in c.tones:
                continue
            step = abs(after[1] - n) in (1, 2)
            if beats > 1 or not step:
                bad.append(f"{name} bar {int(at // meter) + 1} beat {at % meter + 1:g}: {n} for {beats:g} against {c.name}")
    return bad


def rubs(written, meter=4):
    """Notes of different parts that grind: a semitone (or its octaves) apart and sounding together for a beat or more."""
    held = sorted((at, n, beats, who) for _, who, at, n, beats, _ in written if n and beats >= 1)
    bad = []
    for i, (at, n, beats, who) in enumerate(held):
        for at2, n2, beats2, who2 in held[i + 1:]:
            if at2 >= at + beats: break
            together = min(at + beats, at2 + beats2) - at2
            if together >= .95 and abs(n - n2) in (1, 13):
                bad.append(f"bar {int(at2 // meter) + 1} beat {at2 % meter + 1:g}: {who} {n} and {who2} {n2} for {together:g}")
    return bad
