#!/usr/bin/env python3
"""Cuts the long film (16:9, about six minutes): how the bot was made. The voice sets the time: build/long/roteiro.json has what
is said, build/long/voz2/ the recordings and when each word is spoken. With the letters and signs of the upright films.
    tools/trailer/long08.py plan | music | sheet [a b] | pictures | join      Films: dev/short08_peek and short08_master_peek at 1920x1080"""
import json
import math
import pathlib
import subprocess
import sys
import unicodedata
import wave
from concurrent.futures import ProcessPoolExecutor

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import numpy as np
import short08 as S
from edit import LOGO, TEXT, TITLE, back_out, font, logo, paste, words
from PIL import Image, ImageDraw, ImageFilter
from short08 import CREAM, GOLD, INK, RED, add_pop, load, plate, sign

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "build/long"
W, H, FPS, RATE = 1920, 1080, 30, 48000
X = W / 2
GREEN, TEAL, GREY = (126, 211, 90), (34, 160, 190), (98, 80, 110)
SCRIPT = json.loads((OUT / "roteiro.json").read_text())
WORDS = json.loads((OUT / "voz2/words.json").read_text())
TEMPO = {"": 1.0}      # how fast the voice goes: as it was spoken
def tempo(k): return TEMPO.get(k, TEMPO[""])
for _k, _v in WORDS.items(): _v["duration"] /= tempo(_k); _v["words"] = [(w, a / tempo(_k), b / tempo(_k)) for w, a, b in _v["words"]]
CARD = 1.7                                  # a chapter's name, before its first word
GAP = .58
AFTER = {"01": 1.3, "02": 1.3, "05b": 1.0, "06": 0.9, "07": 1.6, "09": 0.2, "09b": 2.6, "10": 2.0, "11b": 1.0, "14": 1.5, "12": 0.9, "17": 1.0, "15": 1.6, "16": 1.6, "18": 1.7, "19": 1.0, "20": 1.2, "21": 1.3, "22b": 1.2, "23": 1.4, "24": 2.0, "25": 0.9, "26": 6.0, "26b": 2.2, "27": 4.6, "27b": 2.2, "28": 3.0, "29": 2.2, "30": 2.2, "31b": 1.6, "32": 4.2, "33": 3.0, "34": 8.0, "05": 0.9, "08": 0.8, "13": 0.9}


def plain_word(w): return "".join(c for c in unicodedata.normalize("NFD", w.lower()) if c.isalnum())


SCRIPT = [x for x in SCRIPT if x["id"] != "14b"]      # recorded, but the middle is better without it
SEG, t = {}, .25
for x in SCRIPT:
    if x["cap"]: t += CARD
    SEG[x["id"]] = dict(start=t, end=t + WORDS[x["id"]]["duration"], cap=x["cap"], words=[(w, a + t, b + t) for w, a, b in WORDS[x["id"]]["words"]])
    t = SEG[x["id"]]["end"] + AFTER.get(x["id"], GAP)
LENGTH = round(t * FPS) / FPS
CAPS = [(k, v) for k, v in SEG.items() if v["cap"]]


def at(seg, word, nth=1):
    """When a word is said."""
    for w, a, _ in SEG[seg]["words"]:
        if plain_word(w).startswith(plain_word(word)):
            nth -= 1
            if nth == 0: return a
    raise SystemExit(f"{seg}: no word {word}")


def s(seg): return SEG[seg]["start"]
def e(seg): return SEG[seg]["end"]


# --- Pictures: when, which film, seconds into it, speed, how it comes in -----------------------------------------
CUTS = []
def cut(when, clip, into, speed=1.0, how="punch"): CUTS.append((when, clip, into, speed, how))
def run(a, b, clips, how="flash"):
    """Several films share the time from a to b."""
    for i, c in enumerate(clips): cut(a + (b - a) * i / len(clips), *c, how=how if i == 0 else "punch")


cut(0, "play1", 173.6, how="cut"); cut(at("01", "dezesseis"), "play2", 407.0); cut(at("01", "venceu"), "do_i_yeti_thump", 1.0); cut(at("01", "sem"), "play1", 183.6); cut(at("01", "era"), "play1", 258.4, .35, "flash")
cut(s("02") - .2, "ways", 35.0, how="flash"); cut(at("02", "treinou"), "grid", 6); cut(at("02", "dois"), "wa7", 4.0); cut(at("02", "no"), "clash", .4, .8, "flash"); cut(at("02", "nao"), "wa7", 20.0, .6)
cut(s("03") - CARD, "run_up", .1, .5, "flash"); run(at("03", "brinquedos"), at("03", "em"), [("six", .4), ("do_c_twins_leap", .9)]); run(at("03", "em"), s("04"), [(w + "_up", .3, 1.2) for w in ("forest", "haunted", "future", "desert", "table", "circus")])
cut(s("04"), "play1", 236.8); cut(at("04", "batem"), "do_boss_slam", .8); cut(at("04", "aguentam"), "do_t_dragon_breath", 1.2); cut(at("04", "vem"), "play1", 258.0); cut(at("04", "mas"), "dance", 0, .7, "flash"); cut(at("04", "todo"), "dumb", 180.0)
cut(s("05"), "play2", 93.0, how="flash"); cut(at("05", "cem"), "play2", 240.6); cut(at("05", "entao"), "w3", 5.0); cut(s("05b") - .1, "dumb", 120.0, how="flash"); cut(at("05b", "se", 2), "play1", 357.0); cut(at("05b", "ele", 2), "six", .25)
cut(s("06") - CARD, "dumb", 9.0, how="flash"); cut(at("06", "num"), "dumb", 137.0); cut(s("07") - .1, "dumb", 188.8, how="flash")
cut(s("08") - CARD, "ways", 6.0, how="flash"); cut(at("08", "as"), "ways", 9.0); cut(at("08", "os"), "play1", 91.4); cut(at("08", "ondas"), "do_boss_slam", 1.1); cut(at("08", "investidas"), "do_b_pirate_anchor", .6)
cut(s("09"), "ways", 9.1, .5, "flash"); cut(s("10") - .1, "ways", 47.0, .6, "flash")
cut(s("11"), "ways", 70.0, .7); cut(at("11", "entao"), "play2", 59.0, how="flash"); cut(s("11b"), "play2", 264.8, how="flash")
cut(s("12") - CARD, "ways", 36.5, .7, "flash"); cut(s("13") - .1, "grid", 8, how="flash");
cut(s("15"), "table_scrap", .1, .3, "flash"); cut(at("15", "os"), "play1", 299.0, .5); cut(s("16") - .1, "ways", 62.0, .8, "flash"); cut(at("16", "o", 1), "ways", 71.0, .7); cut(at("16", "jeito") - .3, "ways", 10.5, .5, "flash")
cut(s("17") - CARD, "do_boss_slam", 0, .43, "flash"); cut(at("17", "qualquer"), "wa1", 4.0); cut(s("18") - .1, "play2", 149.0, .8, "flash"); cut(at("18", "no"), "play2", 9.4)
cut(s("19") - CARD, "do_i_yeti_snowball", .6, .5, "flash"); cut(at("19", "pauleira"), "play1", 389.0); cut(at("19", "com"), "play2", 406.8); cut(at("19", "hardcore") - .3, "wa8", 4.0)
cut(s("20") - .2, "play2", 93.2, how="flash"); cut(at("20", "bonito", 2), "play2", 378.0, .5); cut(s("21") - .1, "play2", 200.0, 1.3, "flash"); cut(at("21", "ou"), "ways", 8.0, 1.25); cut(s("22") - .1, "u_tinker", .3, .5, "flash"); cut(at("22", "cam"), "play1", 329.3, .2); cut(s("22b"), "play1", 59.6, .25)
cut(s("23"), "play1", 120.0, how="flash"); cut(at("23", "uma"), "grid", 20, 2.5)
cut(s("24") - CARD, "clash", .2, .4, "flash"); cut(at("24", "reflexo"), "wa2", 4.0, .93)
cut(s("25") - .1, "wa1", 3.0, how="flash"); cut(at("25", "duas"), "wa2", 3.3); cut(at("25", "tres"), "w3", 2.2); cut(at("25", "na"), "wa4", max(0, 4.72 - at("25", "dezoito") + at("25", "na"))); cut(at("25", "dezoito"), "wa4", 4.78, .24 / (at("25", "venceu", 2) - .25 - at("25", "dezoito")), "cut"); cut(at("25", "venceu", 2) - .25, "wa4", 5.05, 1.0, "cut"); cut(at("25", "cinco"), "w5", 2.3); cut(at("25", "seis"), "w6", 2.7)
FALL7, FALL8 = s("26b") - .15, s("27b") - .1
cut(s("26") - .1, "wa7", 3.6, how="flash"); cut(FALL7 - 3.2, "wa7", 17.97); cut(s("27") - .1, "wa8", 2.6, .8, "flash"); cut(FALL8 - 2.4, "wa8t", 3.33)
cut(s("28") - .1, "w9", 2.0, how="flash"); cut(at("28", "dez"), "w10", 2.1); cut(at("28", "placar"), "wa3b", 3.6, .8, "flash")
cut(s("29") - .1, "two", 0, .6, "flash")
cut(s("30") - CARD, "dance", 0, .5, "flash"); cut(at("30", "um"), "dumb", 56.0); cut(at("30", "outro", 2), "play1", 62.0); cut(at("30", "na"), "play1", 357.0, .5, "flash"); cut(s("31") - .1, "play2", 265.0, .7, "flash"); cut(at("31", "e", 3) if False else at("31", "esse"), "ways", 24.0, .7); cut(s("31b"), "do_f_boss_punch", 0, .3, "flash")
cut(s("32") - CARD, "run_up", .2, .5, "flash"); cut(at("32", "a"), "u_guard_parade", .1, .35); cut(at("32", "se"), "do_c_lion_roar", .3, .35, "flash"); cut(e("32") + 1.2, "do_d_genie_twisters", .3, .4); cut(s("33") - .1, "play2", 354.0, .8, "flash"); cut(s("34") - .1, "dance", 0, .46, "flash")
CUTS.sort(key=lambda c: c[0]); CUTS.append((LENGTH, "", 0, 1, ""))
HITS = {a[0]: .5 for a in CUTS if a[4] == "flash"} | {at("01", "mentira"): 1.6, FALL7: 1.6, FALL8: 1.6, at("20", "bonito", 2): .8}

# --- What stands over them: from, to, what ------------------------------------------------------------------------
OVER = []
def over(a, b, what): OVER.append((a, b, what))
def big(a, b, text, color=CREAM, y=250, size=150, x=X): over(a, b, lambda f, t, d: words(f, text, t, d, x, y, size, color if isinstance(color, list) else (color,), step=.012))
def tag(a, b, text, color=TEAL, x=X, y=250, size=84, turn=0.0): over(a, b, lambda f, t, d: sign(f, text, color, x, y, back_out(t / .2) * min(1, (d - t) / .12), size, turn, INK if color == GOLD else CREAM))


def bars(f, t, rows, top, y=300, gap=170, unit="", left=640, long=900, say=lambda v: f"{v:.0f}"):
    """Bars that grow: name, value, colour."""
    for i, (name, v, color) in enumerate(rows):
        k = min(max((t - i * .35) / .7, 0), 1); k = 1 - (1 - k) ** 3
        if t < i * .35: continue
        im = Image.new("RGBA", (W, 130), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
        d.text((left - 34, 62), name, font=font(TITLE, 62), fill=CREAM + (255,), anchor="rm", stroke_width=8, stroke_fill=INK + (255,))
        d.rounded_rectangle((left, 16, left + long, 110), 36, fill=INK + (235,)); w = max(76, (long - 20) * v / top * k)
        d.rounded_rectangle((left + 10, 26, left + 10 + w, 100), 28, fill=color + (255,))
        d.text((left + long + 34, 62), say(v * k) + unit, font=font(TITLE, 78), fill=color + (255,), anchor="lm", stroke_width=8, stroke_fill=INK + (255,))
        f.paste(im, (0, y + i * gap), im)


def dots(f, t, many, of, color, y, name, across=18):
    """So many lamps, and how many of them shine."""
    r = 25; im = Image.new("RGBA", (W, 190), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.text((500, 80), name, font=font(TITLE, 58), fill=CREAM + (255,), anchor="rm", stroke_width=8, stroke_fill=INK + (255,))
    for i in range(of):
        x, yy = 560 + (i % across) * 62, 48 + (i // across) * 64; on = i < many and t > .15 + i * .035
        d.ellipse((x - r - 5, yy - r - 5, x + r + 5, yy + r + 5), fill=INK + (255,)); d.ellipse((x - r, yy - r, x + r, yy + r), fill=(color if on else GREY) + (255,))
    d.text((1705, 80), str(sum(t > .15 + i * .035 for i in range(many))), font=font(TITLE, 110), fill=color + (255,), anchor="lm", stroke_width=9, stroke_fill=INK + (255,))
    f.paste(im, (0, y), im)


def lamps(f, t, state, y=120, r=34, gap=88):
    """Round lamps: True won, False lost, None still to come."""
    n = len(state)
    for i, (v, since) in enumerate(state):
        im = Image.new("RGBA", (r * 2 + 10, r * 2 + 16), (0, 0, 0, 0)); d = ImageDraw.Draw(im); m = r * 2 + 9; c = m / 2; q = r / 38
        d.ellipse((0, 6, m, m + 6), fill=INK + (255,)); d.ellipse((0, 0, m, m), fill=INK + (255,)); d.ellipse((7, 7, m - 7, m - 7), fill=(GREY if v is None else GREEN if v else RED) + (255,))
        if v: d.line([(c - 18 * q, c), (c - 5 * q, c + 13 * q), (c + 18 * q, c - 13 * q)], fill=CREAM + (255,), width=9, joint="curve")
        if v is False: d.line([(c - 13 * q, c - 13 * q), (c + 13 * q, c + 13 * q)], fill=CREAM + (255,), width=9); d.line([(c + 13 * q, c - 13 * q), (c - 13 * q, c + 13 * q)], fill=CREAM + (255,), width=9)
        paste(f, im, X + (i - (n - 1) / 2) * gap, y, 1 + (.6 * max(0, 1 - since / .2) if v is not None else 0))


_ways = []
def ways(f, t, now):
    """Every way the bot thought about at this very picture: green the good ones, red the bad ones."""
    if not _ways: _ways.extend(json.loads(line) if len(line) > 3 else [] for line in open(OUT / "raw/ways.ways"))
    i = min(int(now), len(_ways) - 1); some = _ways[i]
    if not some: return
    worst, best = max(w[1] for w in some), min(w[1] for w in some); im = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    for line, bad, _ in sorted(some, key=lambda w: -w[1]):
        q = (bad - best) / max(worst - best, .01); color = tuple(round(a + (b - a) * min(q * 1.6, 1)) for a, b in zip((90, 230, 90), (235, 60, 60))); p = [(x * W, y * H) for x, y in line]
        if len(p) < 2 or max(abs(p[0][0] - p[-1][0]), abs(p[0][1] - p[-1][1])) < 6: continue
        d.line(p, fill=INK + (150,), width=13, joint="curve"); d.line(p, fill=color + (235,), width=7, joint="curve"); x, y = p[-1]; d.ellipse((x - 9, y - 9, x + 9, y + 9), fill=color + (255,), outline=INK + (255,), width=3)
    first = min(some, key=lambda w: w[1])[0]; p = [(x * W, y * H) for x, y in first]
    if len(p) > 1: d.line(p, fill=(255, 255, 255, 255), width=12, joint="curve")
    f.paste(im, (0, 0), im)


def gauge(f, t, v, y=300):
    """From too easy to too hard."""
    im = Image.new("RGBA", (1240, 190), (0, 0, 0, 0)); d = ImageDraw.Draw(im); d.rounded_rectangle((0, 50, 1239, 140), 45, fill=INK + (255,))
    for i in range(1200):
        q = i / 1199; c = tuple(round(a + (b - a) * abs(q - .5) * 2) for a, b in zip(GREEN, (90, 170, 230) if q < .5 else RED)); d.line((20 + i, 66, 20 + i, 124), fill=c + (255,))
    x = 20 + 1200 * v; d.ellipse((x - 58, 37, x + 58, 153), fill=INK + (255,)); d.ellipse((x - 46, 49, x + 46, 141), fill=CREAM + (255,)); paste(f, im, X, y)
    for text, xx in (("fácil demais", 440), ("difícil demais", 1480)): S.plain(f, text, t, 99, xx, y + 100, 52, CREAM, 700, 0, .2)


ASKED = [(3, at("12", "distancia"), at("12", "quanto") - .1), (13, at("12", "medo"), at("12", "quando") - .1), (23, at("12", "golpe"), at("12", "vinte") - .1)]      # the number a question is about, and when it is asked
def sliders(f, t, many=27):
    """Its numbers, turning."""
    im = Image.new("RGBA", (1500, 520), (0, 0, 0, 0)); d = ImageDraw.Draw(im); d.rounded_rectangle((0, 0, 1499, 519), 50, fill=INK + (225,))
    for i in range(many):
        if t < i * .03: break
        x, y = 90 + (i % 9) * 158, 100 + (i // 9) * 160; v = .5 + .42 * math.sin(t * (.6 + i % 5 * .23) + i * 1.7); c = LOGO[i % 5]; lit = next((n for n, a, b in ASKED if n == i and a <= t + s("12") < b), None)
        if lit is not None: d.rounded_rectangle((x - 78, y - 42, x + 78, y + 42), 22, fill=GOLD + (120,), outline=GOLD + (255,), width=6)
        d.rounded_rectangle((x - 60, y - 7, x + 60, y + 7), 7, fill=GREY + (255,)); d.rounded_rectangle((x - 60, y - 7, x - 60 + 120 * v, y + 7), 7, fill=c + (255,)); d.ellipse((x - 78 + 120 * v, y - 18, x - 42 + 120 * v, y + 18), fill=CREAM + (255,))
    paste(f, im, X, 400, back_out(t / .3))


POP = [f"g0-r{i:02d}" for i in range(10)] + ["hand-tuned", "champion"]
OUTS = ["g0-r03", "g0-r07", "g0-r08", "g0-r04", "g0-r09", "g0-r06", "g0-r05", "g0-r00"]      # in the order the search let them go
def cells(f, t, gone, crown=False, black=0):
    """The grid of twelve: numbers, who is out, and the one that is only born later."""
    d = ImageDraw.Draw(f, "RGBA")
    for i in range(12):
        x, y = (i % 4) * 480, 135 + (i // 4) * 270; hidden = i == 11 and not crown
        lost = POP[i] in OUTS[:gone]
        if i < black: d.rectangle((x, y, x + 480, y + 270), fill=(16, 8, 20, 255))
        if hidden: d.rectangle((x, y, x + 480, y + 270), fill=INK + (255,)); d.text((x + 240, y + 135), "?", font=font(TITLE, 170), fill=GREY + (255,), anchor="mm")
        elif lost: d.rectangle((x, y, x + 480, y + 270), fill=(20, 8, 24, 190)); d.line((x + 170, y + 70, x + 310, y + 200), fill=RED + (255,), width=26); d.line((x + 310, y + 70, x + 170, y + 200), fill=RED + (255,), width=26)
        d.rectangle((x, y, x + 480, y + 270), outline=INK + (255,), width=8)
        if crown and i == 11: d.rectangle((x + 4, y + 4, x + 476, y + 266), outline=GOLD + (255,), width=14)
        if not hidden: add_pop(f, str(i + 1), 9, x + 48, y + 48, 64, GOLD if i == 11 else LOGO[i % 5])


def grid(f, t):
    """The twelve as they are at this moment, and how closely we look: x, y and how many times larger."""
    a, b = at("13", "piores"), at("14", "campeao")
    if s("13") - .1 <= t < s("15"): cells(f, t, 0 if t < a else min(8, int((t - a) / .16) + 1), t > b)
    def near(u, v, x, y, z): k = min(max((t - u) / .45, 0), 1) * min(max((v - t) / .45, 0), 1); k = k * k * (3 - 2 * k); return X + (x - X) * k, H / 2 + (y - H / 2) * k, 1 + (z - 1) * k
    if at("13", "jogaram") <= t < a + .3: return near(at("13", "jogaram"), a + .3, 1680, 405, 1.9)      # the two that go first
    if b - .1 <= t < s("15"): return near(b - .1, s("15"), 1680, 810, 2.3)                                # the champion
    return X, H / 2, 1


def phone(f, t, d):
    """The game on a phone, and a comment being written."""
    at0 = s("32") + .2; into = t
    clip = ("phone_f_3", 1.0) if into < 3.6 else ("phone_f_4", .6 - 3.6) if into < 7.6 else ("phone_c_1", -7.4)
    pic = still(clip[0], max(into + clip[1], 0)).resize((980, 441), Image.LANCZOS); g = 26
    im = Image.new("RGBA", (980 + g * 2, 441 + g * 2 + 14), (0, 0, 0, 0)); q = ImageDraw.Draw(im); q.rounded_rectangle((0, 14, im.width - 1, im.height - 1), 68, fill=(20, 10, 24, 255)); q.rounded_rectangle((0, 0, im.width - 1, im.height - 15), 68, fill=INK + (255,))
    mask = Image.new("L", (980, 441), 0); ImageDraw.Draw(mask).rounded_rectangle((0, 0, 979, 440), 44, fill=255); im.paste(pic, (g, g), mask); paste(f, im, X, 500, back_out(t / .35), 1.6 * math.sin(t * 1.2))


def comment(f, t, d, text="Pocket Realms"):
    n = min(max(int(t / .1), 0), len(text)); w, h = 900, 140; im = Image.new("RGBA", (w + 8, h + 14), (0, 0, 0, 0)); q = ImageDraw.Draw(im)
    q.rounded_rectangle((0, 8, w + 7, h + 13), 72, fill=INK + (255,)); q.rounded_rectangle((8, 8, w - 1, h - 2), 64, fill=CREAM + (255,)); q.ellipse((24, 20, 124, 120), fill=(255, 138, 101, 255), outline=INK + (255,), width=6); q.ellipse((56, 38, 92, 74), fill=CREAM + (255,)); q.pieslice((40, 78, 108, 142), 180, 360, fill=CREAM + (255,))
    q.text((152, 70), text[:n] or "Comente aqui...", font=font(TEXT, 62, 700), fill=(INK if n else (165, 150, 160)) + (255,), anchor="lm"); q.ellipse((w - 118, 18, w - 14, 122), fill=((34, 181, 173) if n == len(text) else (190, 180, 186)) + (255,), outline=INK + (255,), width=6); q.polygon([(w - 84, 44), (w - 84, 96), (w - 38, 70)], fill=CREAM + (255,))
    paste(f, im, X, 820, back_out((t + .25) / .25))


def match(f, t, d):
    """The ten that count: which one it is, how the others ended, and the health of the bot at this very picture."""
    now = t + s("24") + .0; ends = ENDS; i = next((k for k in range(10) if now < ends[k][0]), 10)
    lamps(f, t, [(ends[k][1] if now >= ends[k][0] else None, now - ends[k][0]) for k in range(10)], 110)


ENDS = [(at("25", "duas") - .12, True), (at("25", "tres") - .12, True), (at("25", "venceu") + .1, True), (at("25", "venceu", 2) + .1, True), (at("25", "seis") - .1, True), (e("25") + .25, True), (FALL7, False), (FALL8, False), (at("28", "venceu") + .1, True), (at("28", "venceu", 2) + .1, True)]
NAMES = [(s("25") - .1, "Partida 1"), (at("25", "duas"), "Partida 2"), (at("25", "tres"), "Partida 3"), (at("25", "na"), "Partida 4"), (at("25", "cinco"), "Partida 5"), (at("25", "seis"), "Partida 6"), (s("26") - .1, "Partida 7"), (FALL7, ""), (s("27") - .1, "Partida 8"), (FALL8, ""), (s("28") - .1, "Partida 9"), (at("28", "dez"), "Partida 10"), (at("28", "placar"), "")]


def vida(f, t, d, seg):
    """Health out of the notes of the film that is being shown."""
    now = seg + t; c = [x for x in CUTS if x[0] <= now][-1]; notes = health(c[1])
    if not notes or FALL7 + .4 < now < s("27") - .1 or FALL8 + .4 < now < s("28") - .1: return
    v = notes[min(int((FROM.get(c[1], 0) + c[2] + (now - c[0]) * c[3]) * 30), len(notes) - 1)]; w, h = 560, 88
    im = Image.new("RGBA", (w, h + 6), (0, 0, 0, 0)); q = ImageDraw.Draw(im); q.rounded_rectangle((0, 6, w - 1, h + 5), 30, fill=INK + (255,)); q.rounded_rectangle((0, 0, w - 1, h - 1), 30, fill=INK + (255,)); q.rounded_rectangle((8, 8, w - 9, h - 9), 22, fill=GREY + (255,))
    if v > .01: q.rounded_rectangle((8, 8, 8 + max(46, (w - 17) * v), h - 9), 22, fill=(GREEN if v > .5 else GOLD if v > .25 else RED) + (255,))
    q.text((w / 2, h / 2), f"vida  {v * 100:.0f}%", font=font(TEXT, 56, 700), fill=CREAM + (255,), anchor="mm", stroke_width=6, stroke_fill=INK + (255,)); paste(f, im, 350, 350, 1 + (.05 * math.sin(t * 20) if v < .3 else 0))


FROM = {"w3": 35, "w5": 99, "w6": 136, "w9": 180, "w10": 103, "wa1": 336, "wa2": 385, "wa3b": 580, "wa4": 350, "wa7": 450, "wa8": 370, "wa8t": 391.5}      # seconds of the mission before the wide films begin; their notes begin with the mission
_health = {}
def health(clip):
    if clip not in _health:
        _health[clip] = []
        p = OUT / f"raw/{clip}.csv"
        if p.exists(): _health[clip] = [float(r.split(",")[1]) for r in p.read_text().splitlines() if r.count(",") == 8]
        elif clip.startswith("b_p"): _health[clip] = json.loads((ROOT / "build/short/bot_health.json").read_text()).get(clip, [])
    return _health[clip]


a, b = s("01"), at("01", "era")
over(at("01", "dezesseis"), at("01", "so"), lambda f, t, d: lamps(f, t, [(True if t > .05 * i else None, t - .05 * i) for i in range(16)], 330, 36, 100))
big(at("01", "dezesseis"), at("01", "so"), "16 partidas. 16 vitórias.", GOLD, 180, 130); big(at("01", "era"), e("01") + .95, "ERA MENTIRA.", RED, 430, 270)
over(s("02") - .2, at("02", "treinou"), lambda f, t, d: ways(f, t, (35.0 + t) * 30)); big(at("02", "setecentas"), at("02", "dois"), "775 partidas", GOLD, 230, 190); big(at("02", "dois"), at("02", "no"), "2 erros", RED, 230, 210); big(at("02", "ele", 2), e("02") + .4, "valendo", LOGO, 230, 210)
over(at("03", "pocket") - .1, s("04") - .3, lambda f, t, d: logo(f, t, d, X, 270, 190)); tag(at("03", "oito"), s("04") - .1, "8 mundos", (200, 90, 150), X, 560, 80)
tag(at("04", "pauleira"), at("04", "mas"), "Pauleira", (255, 118, 50), X, 190, 130, -2)
over(at("04", "mas"), e("04") + .3, lambda f, t, d: gauge(f, t, .5 + .43 * (math.sin(t * 2.2) if t < at("04", "se") - at("04", "mas") else -1 if t < at("04", "se", 2) - at("04", "mas") else 1), 300))
big(at("05", "dez"), at("05", "cem"), "1 partida = 10 min", CREAM, 220, 150); big(at("05", "cem"), at("05", "entao"), "100 partidas", CREAM, 200, 150); big(at("05", "mais"), at("05", "entao"), "+16 horas", RED, 370, 190); big(at("05", "ele"), e("05") + .35, "Ele.", GOLD, 240, 230)
tag(at("05b", "todo"), at("05b", "se", 2), "tudo parece impossível", (200, 60, 70), X, 230, 92); tag(at("05b", "todo", 2), at("05b", "ele", 2), "tudo parece fácil", (70, 140, 210), X, 230, 92); tag(at("05b", "parecido"), e("05b") + .4, "como gente", (70, 160, 80), X, 230, 110)
over(at("06", "trinta"), s("07") - .2, lambda f, t, d: dots(f, t, 3 if t > at("06", "tres") - at("06", "trinta") else 0, 36, GOLD, 230, "36 missões"))
big(e("07") + .1, s("08") - CARD - .1, "Perdeu.", RED, 420, 230)
for word, text, color in (("areas", "áreas vermelhas", (214, 58, 70)), ("tiros", "tiros", (120, 160, 40)), ("ondas", "ondas", (220, 150, 30)), ("investidas", "investidas", (120, 80, 170))): tag(at("08", word), at("08", {"areas": "os", "tiros": "as", "ondas": "as"}.get(word, word), {"tiros": 2, "ondas": 3}.get(word, 1)) if word != "investidas" else e("08") + .4, text, color, X, 200, 104)
big(at("08", "catorze"), at("08", "ele"), "14x por segundo", GOLD, 210, 170)
over(s("09"), s("10") - .1, lambda f, t, d: ways(f, t, (9.1 + t * .5) * 30)); big(at("09", "quarenta"), at("09", "ficar"), "49 jogadas", GOLD, 170, 180); tag(at("09", "parado"), at("09", "andar"), "1 parado", TEAL, 360, 170, 84); tag(at("09", "doze"), at("09", "ou"), "12 andando", TEAL, 360, 170, 84); tag(at("09", "rolar"), at("09", "e", 1) if False else at("09", "calcula"), "36 rolando", TEAL, 360, 170, 84)
tag(at("09b", "verde"), at("09b", "vermelho"), "verde: bom", (60, 160, 80), X, 170, 96); tag(at("09b", "vermelho"), e("09b") + 1.2, "vermelho: apanha", (214, 58, 70), X, 170, 96)
over(s("10") - .1, s("11"), lambda f, t, d: ways(f, t, (47.0 + t * .6) * 30)); over(at("16", "jeito") - .3, s("17") - CARD, lambda f, t, d: ways(f, t, (10.5 + t * .5) * 30))
for word, text, y in (("levar", "levar golpe", 170), ("ficar", "ficar cercado", 290), ("gastar", "rolar à toa", 410)): tag(at("10", word), at("10", "ele"), text + "  −", (214, 58, 70), 380, y, 66)
tag(at("10", "melhor"), e("10"), "o melhor futuro", (60, 160, 80), X, 170, 104)
big(at("11", "maquina"), at("11", "entao"), "perfeito = inútil", RED, 210, 160); big(at("11", "quarto"), at("11", "e", 1) if False else at("11", "erra"), "reação: 0,27 s", GOLD, 220, 180); tag(at("11", "erra"), e("11") + .3, "e erra um pouco", TEAL, X, 220, 110)
tag(at("11b", "nao"), at("11b", "so"), "sem trapaça", (60, 160, 80), X, 210, 120)
over(s("12"), s("13") - .1, sliders_all := (lambda f, t, d: sliders(f, t))); big(at("12", "vinte"), e("12") + .3, "27 números", GOLD, 770, 150)
for (_, a, b), word in zip(ASKED, ("distância", "medo", "golpe especial")): tag(a, b, word, (120, 80, 170), X, 770, 100)
big(at("13", "evolucao"), at("13", "varias"), "evolução", LOGO, 66, 110); tag(at("13", "mutacoes"), at("13", "de") - .2, "mistura + mutação", (120, 80, 170), X, 62, 70); tag(at("13", "de") - .15, at("13", "de", 2) - .25, "geração 2", TEAL, X, 62, 70); tag(at("13", "de", 2) - .2, e("13") + .5, "geração 3", TEAL, X, 62, 70); big(at("14", "setecentas"), at("14", "campeao") - .1, "775 partidas", GOLD, 66, 110); big(at("14", "campeao"), e("14") + .3, "o campeão", GOLD, 66, 110)
big(at("15", "cento"), at("15", "os"), "120 missões novas", CREAM, 220, 160)
over(at("15", "os"), s("16") - .1, lambda f, t, d: bars(f, t, [("no olho", 108, TEAL)] + ([("treinado", 104, GOLD)] if t > at("15", "quatro") - at("15", "os") - .3 else []), 120, 260) if t > at("15", "cento", 2) - at("15", "os") else None)
tag(at("15", "cento", 2), s("16") - .1, "missões vencidas, de 120", TEAL, X, 150, 76); big(at("16", "nada"), at("16", "a"), "nada mudou", RED, 230, 190); big(at("16", "jeito"), e("16") + .8, "o jeito de pensar", GOLD, 230, 180)
tag(at("17", "chefe"), at("17", "segunda"), "1. o golpe", (214, 58, 70), 460, 200, 104); tag(at("17", "logo"), at("17", "segunda"), "2. a onda", (220, 150, 30), 1460, 200, 104)
big(at("18", "memoria"), at("18", "no"), "memória", LOGO, 210, 200)
over(at("18", "trinta"), e("18") + 1.1, lambda f, t, d: (dots(f, t, 34, 36, GREEN, 150, "novo"), dots(f, t - at("18", "antigo") + at("18", "trinta"), 3, 36, GOLD, 350, "antigo") if t > at("18", "antigo") - at("18", "trinta") else None))
for word, text, color, y in (("pauleira", "Pauleira", (255, 118, 50), 180), ("turbo", "Turbo", TEAL, 340), ("hardcore", "Hardcore", (214, 58, 70), 500)): tag(at("19", word), e("19") + .6, text, color, X, y, 116, -2 if y == 340 else 2)
over(s("20"), at("20", "e"), lambda f, t, d: lamps(f, t, [(True if t > .08 * i else None, t - .08 * i) for i in range(16)], 330, 36, 100)); big(s("20"), at("20", "bonito"), "16 de 16", GOLD, 170, 170); big(at("20", "demais"), at("20", "e"), "Bonito DEMAIS.", RED, 170, 170); big(at("20", "desconfia"), e("20") + .9, "desconfie", RED, 270, 220)
tag(s("21"), at("21", "e"), "erro 1: o relógio", (214, 58, 70), X, 150, 92); over(at("21", "ou"), e("21") + .6, lambda f, t, d: bars(f, t, [("sem Turbo", 27, GREEN), ("com Turbo", 22, RED)], 30, 260, unit=" s", say=lambda v: f"{v / 100:.2f}".replace(".", ",")))
tag(at("21", "ou"), e("21") + .6, "tempo de reação do bot", TEAL, X, 150, 76); tag(s("22"), at("22", "so"), "erro 2: câmera lenta", (214, 58, 70), X, 150, 92); big(at("22", "nunca"), e("22") + .3, "nunca mais saía", RED, 200, 170); tag(at("22b", "nada"), at("22b", "placar") - .05, "nada parecia errado", GREY, X, 200, 100); over(at("22b", "placar"), e("22b") + .8, lambda f, t, d: lamps(f, t, [(True if t > .05 * i else None, t - .05 * i) for i in range(16)], 330, 36, 100)); big(at("22b", "placar"), e("22b") + .8, "16 de 16", GREEN, 170, 170)
over(at("23", "uma"), e("23") + .8, lambda f, t, d: bars(f, t, [("antes", 205, RED)] + ([("agora", 40, GREEN)] if t > at("23", "quarenta") - at("23", "uma") - .2 else []), 215, 290, unit=" s")); tag(at("23", "uma"), e("23") + .8, "tempo de uma missão no teste", TEAL, X, 160, 76); big(at("23", "sete"), at("23", "uma"), "até 7x mais rápido", GREEN, 230, 170)
over(s("24"), e("28") + 1.5, match)
for i, (when, name) in enumerate(NAMES[:-1]):
    if name: tag(when, NAMES[i + 1][0] - .02, name, INK, 350, 235, 92)
over(s("25") - .1, at("28", "placar"), lambda f, t, d: vida(f, t, d, s("25") - .1))
big(FALL7, FALL7 + 1.9, "Caiu.", RED, 430, 260); big(FALL8, FALL8 + 1.9, "Caiu de novo.", RED, 430, 220); big(at("28", "oito"), e("28") + 1.5, "8 vitórias", GREEN, 300, 150, 520); big(at("28", "duas"), e("28") + 1.5, "2 derrotas", RED, 300, 150, 1400)
tag(at("29", "mesma"), e("29") + 2.6, "câmera do jogo", TEAL, 480, 180, 72); tag(at("29", "outro"), e("29") + 2.6, "outro ângulo", (120, 80, 170), 1440, 180, 72)
tag(at("30", "medio"), at("30", "outro", 2), "jogador médio", TEAL, X, 200, 110); tag(at("30", "outro", 2), at("30", "na"), "jogador bom", (120, 80, 170), X, 200, 110)
over(at("30", "na"), s("31") - .1, lambda f, t, d: bars(f, t, ([("bom", 71, GREEN)] if t > at("30", "setenta") - at("30", "na") else []) + ([("médio", 0, RED)] if t > at("30", "nenhuma") - at("30", "na") - .1 else []), 100, 300, unit="%")); tag(at("30", "na"), s("31") - .1, "Pauleira: missões vencidas", (255, 118, 50), X, 160, 80)
big(at("31", "possivel"), at("31", "esse") + .2, "possível", GREEN, 230, 160, 500); big(at("31", "impossivel"), at("31", "esse") + .2, "impossível", RED, 230, 160, 1400); tag(at("31", "gente"), e("31") + .3, "como gente joga?", GOLD, X, 220, 110)
over(at("31b", "no"), e("31b") + 1.4, lambda f, t, d: bars(f, t, [("bom, antes", 96, GREY), ("bom, depois", 92, GREEN)] + ([("médio, antes", 8, GREY), ("médio, depois", 0, RED)] if t > at("31b", "derrubaram") - at("31b", "no") - .4 else []), 100, 270, 140, "%")); tag(at("31b", "no"), e("31b") + 1.4, "Feroz, golpes mais fortes: missões vencidas", (200, 60, 70), X, 150, 66)
over(s("32") + .2, e("32") + 3.9, phone); over(at("32", "comenta"), e("32") + 3.9, comment); tag(at("32", "android"), at("32", "se") - .05, "Versão Android planejada", TEAL, X, 130, 76); big(at("32", "se"), e("32") + 3.9, "Quer no Android? Comente:", GOLD, 130, 122)
big(s("33"), e("33") + 2.4, "Você aguentaria?", CREAM, 200, 170); tag(at("33", "sim"), e("33") + 2.4, "SIM", (60, 160, 80), X - 330, 460, 150, -3); tag(at("33", "ou"), e("33") + 2.4, "NÃO", (214, 58, 70), X + 330, 460, 150, 3)
over(at("34", "pocket") - .1, LENGTH, lambda f, t, d: logo(f, t, 99, X, 230, 190)); tag(at("34", "a"), LENGTH, "sou um dev indie", GOLD, X, 470, 70); over(e("34") + .6, LENGTH, comment); big(e("34") + .3, LENGTH, "Quer no Android? Comente:", CREAM, 690, 92)


# --- Pictures -----------------------------------------------------------------------------------------------------
def film(clip): return next(p for p in (OUT / f"raw/{clip}.mkv", ROOT / f"build/short/raw/{clip}.mkv") if p.exists())
_size, _still = {}, {}
def size(clip):
    if clip not in _size: _size[clip] = tuple(int(v) for v in subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v", "-show_entries", "stream=width,height", "-of", "csv=p=0", film(clip)], capture_output=True, text=True).stdout.strip().split(",")[:2])
    return _size[clip]


def read(clip, a, speed, count):
    """Pictures of a film for so many pictures of ours."""
    w, h = size(clip); shape = [] if (w, h) == (W, H) or h > w else ["-s", f"{W}x{H}"]
    p = subprocess.Popen(["ffmpeg", "-v", "error", "-ss", f"{a:.3f}", "-i", film(clip), "-vf", f"setpts=(PTS-STARTPTS)/{speed},fps={FPS}", "-frames:v", str(count + 1), *shape, "-f", "rawvideo", "-pix_fmt", "rgb24", "-"], stdout=subprocess.PIPE)
    if shape: w, h = W, H
    last = None
    for _ in range(count):
        b = p.stdout.read(w * h * 3)
        if len(b) == w * h * 3: last = Image.frombytes("RGB", (w, h), b)
        yield last
    p.stdout.close(); p.kill(); p.wait()


def still(clip, t):
    """One picture after the other of a second film inside the picture."""
    k = _still.get(clip); n = int(t * FPS)
    if not k or n < k["n"]: k = _still[clip] = dict(n=n - 1, it=read(clip, t, 1.0, 900), im=None)
    while k["n"] < n: k["im"] = next(k["it"], k["im"]) or k["im"]; k["n"] += 1
    return k["im"]


yy, xx = np.mgrid[0:H, 0:W]
SHADE = (1 - .22 * np.clip(np.hypot((xx - X) / X, (yy - H / 2) / (H / 2)) - .65, 0, 1) ** 1.5 - .34 * np.clip((yy - 840) / 200, 0, 1))[..., None].astype(np.float32)


def upright(im):
    """A film that stands: whole in the middle, and itself, large and soft, behind."""
    back = im.resize((W, round(im.height * W / im.width))).crop((0, 1000, W, 1000 + H)).filter(ImageFilter.GaussianBlur(26)).point(lambda v: v * .5)
    w = round(im.width * H / im.height); back.paste(im.resize((w, H), Image.LANCZOS), (round(X - w / 2), 0)); d = ImageDraw.Draw(back)
    for x in (X - w / 2, X + w / 2): d.line((x, 0, x, H), fill=INK, width=10)
    return back


def finish(im, t, since, c):
    clip, how = c[1], c[4]
    if im.height > im.width: im = upright(im)
    if clip in ("play1", "play2", "dumb"): im = im.crop((400, 40, 1520, 670) if clip == "dumb" and c[2] > 188 else (115, 20, 1725, 926)).resize((W, H), Image.BICUBIC)      # without the belt, where the words are
    shake = sum(v * math.exp(-(t - a) / .14) for a, v in HITS.items() if 0 <= t - a < .9)
    zoom = 1 + (0 if clip in ("grid", "ways", "two") else .012 * min(since, 5) + .03 * min(shake, 1.5) + (.05 * math.exp(-since / .08) if how in ("punch", "flash") else 0))
    if zoom > 1.002:
        w, h = W / zoom, H / zoom; x = min(max((W - w) / 2 + math.sin(t * 91) * 12 * shake, 0), W - w); y = min(max((H - h) / 2 + math.cos(t * 77) * 10 * shake, 0), H - h)
        im = im.transform((W, H), Image.AFFINE, (w / W, 0, x, 0, h / H, y), Image.BICUBIC)
    if clip == "grid" and t > s("03"):
        im = im.copy(); x, y, z = grid(im, t)
        if z > 1.002: w, h = W / z, H / z; im = im.transform((W, H), Image.AFFINE, (w / W, 0, min(max(x - w / 2, 0), W - w), 0, h / H, min(max(y - h / 2, 0), H - h)), Image.BICUBIC)
    card = next(((k, v) for k, v in CAPS if v["start"] - CARD <= t < v["start"] - .1), None)
    dim = 1.0
    if card: im = im.filter(ImageFilter.GaussianBlur(2)); dim = .62
    elif any(a <= t < b for a, b in DIM): im = im.filter(ImageFilter.GaussianBlur(5)); dim = .62
    p = np.asarray(im).astype(np.float32) * SHADE * dim
    if at("22", "cam") <= t < s("23"): g = p.mean(2, keepdims=True); p = (p * .45 + g * .55) * np.array([.72, .86, 1.15], np.float32)
    if at("01", "era") <= t < s("02") - .2 or FALL7 <= t < s("27") - .1 or FALL8 <= t < s("28") - .1: g = p.mean(2, keepdims=True); p = (p * .3 + g * .7) * np.array([.8, .62, .7], np.float32)
    white = .75 * math.exp(-since / .08) if how == "flash" else 0
    if white > .01: p += (255 - p) * white * np.array([1, .97, .9], np.float32)
    f = Image.fromarray(np.clip(p, 0, 255).astype(np.uint8))
    for a, b, what in OVER:
        if a <= t < b: what(f, t - a, b - a)
    if card: chapter(f, t - card[1]["start"] + CARD, [k for k, _ in CAPS].index(card[0]) + 1, card[1]["cap"])
    else: caption(f, t)
    return Image.blend(f, Image.new("RGB", (W, H)), min((t - LENGTH + .5) / .45, 1)) if t > LENGTH - .5 else f


DIM = [(at("06", "trinta"), s("07") - .2), (s("12"), s("13") - .1), (at("15", "os"), s("16") - .1), (at("18", "trinta"), e("18") + 1.1), (at("21", "ou"), e("21") + .6), (at("23", "uma"), e("23") + .8), (at("30", "na"), s("31") - .1), (at("31b", "no"), e("31b") + 1.4), (at("04", "mas"), e("04") + .3), (s("32") + .2, e("32") + 3.9)]


def chapter(f, t, n, name):
    words(f, name, t - .04, CARD - .12, X, 500, 178 if len(name) < 18 else 140, LOGO, step=.007, pop=.14)


_lines = {}
def caption(f, t):
    """What is said, a few words at a time; the one that is being spoken is gold."""
    for k, v in SEG.items():
        if not v["start"] - .05 <= t < v["end"] + .25: continue
        if k not in _lines:
            rows, row = [], []
            for w in v["words"]:
                if row and (sum(len(x[0]) + 1 for x in row) + len(w[0]) > 34 or row[-1][0][-1] in ".:?" ): rows.append(row); row = []
                row.append(w)
            _lines[k] = rows + [row]
        row = next((r for i, r in enumerate(_lines[k]) if i + 1 == len(_lines[k]) or t < _lines[k][i + 1][0][1] - .04), None)
        fo = font(TITLE, 66); space = fo.getlength(" ") * 1.15; wide = sum(fo.getlength(w[0]) for w in row) + space * (len(row) - 1); x = X - wide / 2; d = ImageDraw.Draw(f)
        for w, a, b in row:
            now = a - .03 <= t < b + .06; d.text((x, 985 if CUTS[max(i for i, c in enumerate(CUTS) if c[0] <= t)][1] != "grid" else 1040), w, font=fo, fill=GOLD if now else CREAM, anchor="ls", stroke_width=9, stroke_fill=INK); x += fo.getlength(w) + space
        return


def segment(job):
    i, n0, n1, only = job
    if only is not None and not only & set(range(n0, n1)): return []
    c = CUTS[i]; first = c[2] + (n0 / FPS - c[0]) * c[3]; out = []
    pipe = None if only is not None else subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", f"{W}x{H}", "-r", str(FPS), "-i", "-", "-c:v", "libx264", "-threads", "1", "-preset", "ultrafast", "-qp", "11", "-pix_fmt", "yuv444p", str(OUT / f"half_{n0:05d}.mkv")], stdin=subprocess.PIPE)
    for n, im in zip(range(n0, n1), read(c[1], max(first, 0), c[3], n1 - n0)):
        if only is not None and n not in only: continue
        if im is None: raise SystemExit(f"{c[1]} has no picture at {first:.2f} (cut at {c[0]:.2f})")
        im = finish(im, n / FPS, n / FPS - c[0], c)
        if pipe: pipe.stdin.write(im.tobytes())
        else: out.append((n, im.resize((480, 270), Image.LANCZOS)))
    if pipe:
        pipe.stdin.close()
        if pipe.wait() == 0: (OUT / f"half_{n0:05d}.mkv").rename(OUT / f"part_{n0:05d}.mkv")      # only what is whole counts
    return out


def jobs(only=None):
    out = []
    for i in range(len(CUTS) - 1):
        a, b = round(CUTS[i][0] * FPS), round(CUTS[i + 1][0] * FPS)
        while a < b: out.append((i, a, min(a + 120, b), only)); a += 120
    return out


# --- Sound --------------------------------------------------------------------------------------------------------
TUNES = [(0, "music_boss_fury", 36, .9), (s("03") - CARD, "music_menu", 0, 1.0), (s("06") - CARD, "music_table", 0, 1.0), (s("08") - CARD, "music_library", 0, 1.0), (s("12") - CARD, "music_forest_fight", 0, .9), (s("15") - .1, "music_library", 24, 1.0), (s("17") - CARD, "music_forest", 0, 1.0),
         (s("19") - CARD, "music_boss", 12, .9), (s("21") - .1, "music_haunted", 0, 1.0), (s("24") - CARD, "music_boss_fury", 0, 1.0), (at("28", "placar"), "music_results", 0, 1.0), (s("30") - CARD, "music_menu", 30, 1.0), (s("32") - CARD, "music_forest_fight", 10, .9), (LENGTH, "", 0, 0)]


def music():
    n = int(LENGTH * RATE) + RATE; voice, tune, sfx = (np.zeros((n, 2), np.float32) for _ in range(3))
    def add(to, sound, when, gain):
        i = max(int(when * RATE), 0); k = min(len(sound), n - i); to[i:i + k] += sound[:k] * gain
    for k, v in SEG.items():
        w = subprocess.run(["ffmpeg", "-v", "error", "-i", OUT / f"voz2/{k}.wav", "-af", f"atempo={tempo(k)}", "-ac", "2", "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True).stdout; add(voice, np.frombuffer(w, np.float32).reshape(-1, 2), v["start"], 1.0)
    for k, v in CAPS:      # the chapter's name, said over its card
        if (OUT / f"voz2/cap{k}.wav").exists(): w = subprocess.run(["ffmpeg", "-v", "error", "-i", OUT / f"voz2/cap{k}.wav", "-ac", "2", "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True).stdout; add(voice, np.frombuffer(w, np.float32).reshape(-1, 2), v["start"] - CARD + .15, 1.0)
    for (a, name, into, gain), nxt in zip(TUNES, TUNES[1:]):
        song = load(name); song = song / (np.sqrt((song ** 2).mean()) + 1e-6) * .1; long = int((nxt[0] - a + .6) * RATE); i = int(into * RATE)
        part = np.concatenate([song[i:]] + [song] * (long // len(song) + 1))[:long].copy(); f = int(.6 * RATE); part[:f] *= np.linspace(0, 1, f)[:, None]; part[-f:] *= np.linspace(1, 0, f)[:, None]; add(tune, part, a, gain)
    loud = np.abs(voice).max(1); k = int(.05 * RATE); env = np.repeat(np.maximum.reduceat(loud, np.arange(0, n, k)) > .01, k)[:n].astype(np.float32); soft = int(.35 * RATE); c = np.concatenate([[0.0], np.cumsum(np.pad(env, (soft // 2, soft - soft // 2), "edge"), dtype=np.float64)]); env = ((c[soft:] - c[:-soft]) / soft)[:n].astype(np.float32)
    tune *= (1.0 - .70 * np.clip(env * 1.6, 0, 1))[:, None]
    for a, b in ((FALL7, FALL7 + 1.7), (FALL8, FALL8 + 1.7), (at("01", "era"), s("02") - .2)): tune[int(a * RATE):int(b * RATE)] *= .15
    tm = np.arange(int(1.4 * RATE)) / RATE; boom = (np.sin(2 * np.pi * (38 * tm + 9 * (1 - np.exp(-tm * 14)))) * np.exp(-tm * 3.6) * np.minimum(tm * 300, 1)).astype(np.float32)[:, None].repeat(2, 1)
    for a in (at("01", "mentira"), FALL7, FALL8): add(sfx, boom, a, .5); add(sfx, load("boss_slam"), a, .5)
    for _, v in CAPS: add(sfx, load("class_pick"), v["start"] - CARD, .45)
    for a in (FALL7, FALL8): add(sfx, load("down"), a, .5)
    for a, won in ENDS:
        if won: add(sfx, load("coin"), a, .4)
    for i in range(16): add(sfx, load("coin"), at("01", "dezesseis") + .05 * i, .10); add(sfx, load("coin"), s("20") + .08 * i, .12)
    for a, b, _ in OVER: add(sfx, load("ui_equip"), a, .10)
    for i in range(8): add(sfx, load("ui_error"), at("13", "piores") + .1 + i * .16, .10)
    add(sfx, load("victory"), at("14", "campeao"), .35); add(sfx, load("ui_error"), at("16", "nada"), .4); add(sfx, load("level_up"), at("18", "memoria"), .35); add(sfx, load("victory"), at("28", "oito"), .35); add(sfx, load("item_rare"), at("32", "comenta") + 1.4, .4)
    mix = np.tanh((voice * 1.5 + tune * .62 + sfx) * .95) / 1.0; mix = mix[:int(LENGTH * RATE)]; f = int(.8 * RATE); mix[-f:] *= np.linspace(1, 0, f)[:, None]
    with wave.open(str(OUT / "mix.wav"), "wb") as w: w.setnchannels(2); w.setsampwidth(2); w.setframerate(RATE); w.writeframes((np.clip(mix, -1, 1) * 32000).astype("<i2").tobytes())
    (OUT / "music.wav").unlink(missing_ok=True)      # an old one must never pass for the new one
    said = subprocess.run(["ffmpeg", "-i", OUT / "mix.wav", "-af", "ebur128", "-f", "null", "-"], capture_output=True, text=True).stderr; gain = -14.5 - float(said.rsplit("I:", 1)[1].split()[0])
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", OUT / "mix.wav", "-af", "volume=%.2fdB,alimiter=limit=.72:level=false" % gain, "-ar", str(RATE), OUT / "music.wav"], check=True)


def main():
    if "plan" in sys.argv:
        print("%.1f s = %d:%02d, %d cuts, %d signs" % (LENGTH, LENGTH // 60, LENGTH % 60, len(CUTS) - 1, len(OVER)))
        for k, v in CAPS: print("  %d:%04.1f  %s" % (v["start"] // 60, v["start"] % 60, v["cap"]))
        for c, nxt in zip(CUTS, CUTS[1:]):
            try: long = float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", film(c[1])], capture_output=True, text=True).stdout)
            except StopIteration: print("missing", c[1]); continue
            if c[2] + (nxt[0] - c[0]) * c[3] > long + .05: print("too short: %s at %.1f needs %.1f, has %.1f" % (c[1], c[0], c[2] + (nxt[0] - c[0]) * c[3], long))
        return
    if "music" in sys.argv: return music()
    if "sheet" in sys.argv:
        a, b = (float(v) for v in (sys.argv[2:4] or (0, LENGTH))); step = max(1, round((b - a) * FPS / 60)); only = {n for n in range(int(a * FPS) + step // 2, int(min(b, LENGTH) * FPS), step)}
        with ProcessPoolExecutor(6) as pool: found = sorted((f for r in pool.map(segment, jobs(only)) for f in r), key=lambda f: f[0])
        sheet = Image.new("RGB", (480 * 5, 270 * -(-len(found) // 5)))
        for j, (n, im) in enumerate(found): ImageDraw.Draw(im).text((8, 6), "%d:%05.2f" % (n / FPS // 60, n / FPS % 60), fill=(255, 255, 255), font=font(TEXT, 22, 700), stroke_width=3, stroke_fill=(0, 0, 0)); sheet.paste(im, (j % 5 * 480, j // 5 * 270))
        sheet.save(OUT / f"sheet_{int(a):03d}.jpg", quality=84); return
    if "join" not in sys.argv:
        if "missing" not in sys.argv:
            for old in OUT.glob("part_*.mkv"): old.unlink()
        for again in range(4):
            todo = [j for j in jobs() if not (OUT / f"part_{j[1]:05d}.mkv").exists()]
            if not todo: break
            print("round", again, len(todo), "parts", flush=True)
            with ProcessPoolExecutor(5 if again == 0 else 3) as pool:
                for done in [pool.submit(segment, j) for j in todo]:
                    try: done.result()
                    except Exception as x: print("  once more:", type(x).__name__, x, flush=True)
        for old in OUT.glob("half_*.mkv"): old.unlink()
    if "pictures" in sys.argv: return
    if len(jobs()) != len(list(OUT.glob("part_*.mkv"))): raise SystemExit("parts are missing")
    parts = sorted(OUT.glob("part_*.mkv")); (OUT / "parts.txt").write_text("".join(f"file '{p.name}'\n" for p in parts))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-i", OUT / "parts.txt", "-i", OUT / "music.wav", "-map", "0:v", "-map", "1:a", "-c:v", "libx264", "-preset", "medium", "-crf", "19", "-maxrate", "14M", "-bufsize", "28M", "-pix_fmt", "yuv420p", "-vf", "scale=out_color_matrix=bt709",
                    "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-c:a", "aac", "-b:a", "256k", "-movflags", "+faststart", "-t", str(LENGTH), OUT / "PocketRealms-bot-long.mp4"], check=True)
    for p in parts: p.unlink()


if __name__ == "__main__": main()
