"""Ears for somebody who cannot listen: python3 measure.py file.mp3 ... (prints), with PICTURE=out.png also a spectrogram.

Balance between low and high, level every four bars, the seam of the loop, the tuning of the melody in the finished file.
    python3 measure.py game future ...      the files of the game, one line each, with forest as the yardstick"""
import os, re, sys
import numpy as np
from sampler import SR, decode, hz
from render import WORK, loudness

BANDS = (30, 80, 160, 320, 640, 1250, 2500, 5000, 10000, 20000)


def balance(x):
    s = np.abs(np.fft.rfft(x.mean(0))) ** 2
    f = np.fft.rfftfreq(x.shape[1], 1 / SR)
    return [round(float(10 * np.log10(s[(f >= a) & (f < b)].sum() / s.sum())), 1) for a, b in zip(BANDS, BANDS[1:])]


def seam(x):
    """How the join of the loop compares with every other moment: the step, and the fizz around it (percentile)."""
    step = np.abs(x[:, 0] - x[:, -1]).max()
    usual = np.quantile(np.abs(np.diff(x)), .999)
    fizz = lambda s: np.sqrt(np.mean(np.diff(s, 3) ** 2))
    here = fizz(np.r_[x[0, -256:], x[0, :256]])
    all_ = [fizz(x[0, i:i + 512]) for i in range(0, x.shape[1] - 512, 2048)]
    return f"step {step:.4f} (usual maximum {usual:.4f}), fizz louder than {np.mean(np.array(all_) < here) * 100:.0f} % of the tune"


def melody(x, notes, beat, who, stem=None):
    """Cents off, and how loud the note stands against the strongest thing sounding with it."""
    s = np.r_[x.mean(0), x.mean(0)[:SR]]
    off, over = [], []
    for st, w, at, n, beats, _ in notes:
        if w != who or beats * beat < .2 or (stem and st != stem): continue
        a = int((at * beat + .05) * SR)
        cut = s[a:a + int(min(beats * beat, .5) * SR)]
        spec = np.abs(np.fft.rfft(cut * np.hanning(len(cut)), 1 << 17))
        f = np.fft.rfftfreq(1 << 17, 1 / SR)
        near = (f > hz(n) * 2 ** (-1 / 13)) & (f < hz(n) * 2 ** (1 / 13))
        off.append(1200 * np.log2(f[near][np.argmax(spec[near])] / hz(n)))
        over.append(20 * np.log10(spec[near].max() / spec[(f > 250) & (f < 2500)].max()))
    return f"{who}: {len(off)} notes, median {np.median(np.abs(off)):.0f} cents off, {np.mean(np.abs(off) < 15) * 100:.0f} % within 15; {np.median(over):.0f} dB under the strongest (a tenth are under {np.quantile(over, .1):.0f})"


def picture(xs, path, seconds=None):
    from PIL import Image
    rows = []
    for x in xs:
        s = x.mean(0)[:int(seconds * SR) if seconds else None]
        n, wide = 8192, 1800
        hop = max(1, (len(s) - n) // wide)
        spec = np.array([np.abs(np.fft.rfft(s[i * hop:i * hop + n] * np.hanning(n))) for i in range(min(wide, (len(s) - n) // hop))]).T
        f = np.geomspace(40, 12000, 420)
        img = np.array([np.interp(f, np.fft.rfftfreq(n, 1 / SR), c) for c in spec.T]).T[::-1]
        db = 20 * np.log10(img + 1e-6)
        rows.append(np.clip((db - db.max() + 75) / 75, 0, 1))
        rows.append(np.ones((6, rows[-1].shape[1])))
    w = min(r.shape[1] for r in rows)
    Image.fromarray((np.vstack([r[:, :w] for r in rows]) * 255).astype("u1")).save(path)


def roll(notes, path, beats, whos, first=0):
    """Piano roll of the written notes."""
    from PIL import Image, ImageDraw
    colours = ["#e33", "#28c", "#2a4", "#c80", "#a3c", "#888", "#0aa"]
    img = Image.new("RGB", (1800, 60 * 9), "white"); d = ImageDraw.Draw(img)
    for b in range(int(beats) + 1):
        d.line([(b * 1800 / beats, 0), (b * 1800 / beats, 540)], fill="#999" if b % 4 == 0 else "#eee")
    for _, w, at, n, dur, _ in notes:
        if w in whos and n and first <= at < first + beats:
            x, y = (at - first) * 1800 / beats, 540 - (n - 30) * 9
            d.rectangle([x, y - 8, x + max(3, dur * 1800 / beats - 2), y], fill=colours[whos.index(w)])
    img.save(path)


def tuning(x):
    """How the sounds of a file sit against the piano's keys: (middle, usual distance) in cents, weighted by strength."""
    n, off, weight = 1 << 16, [], []
    f, s = np.fft.rfftfreq(n, 1 / SR), x.mean(0)
    for a in range(0, len(s) - n, n):
        spec = np.abs(np.fft.rfft(s[a:a + n] * np.hanning(n)))
        for k in np.flatnonzero((spec[1:-1] > spec[:-2]) & (spec[1:-1] > spec[2:]) & (spec[1:-1] > spec.max() * .1)) + 1:
            if not 100 < f[k] < 1600: continue
            l, m, r = np.log(spec[k - 1:k + 2])
            key = 69 + 12 * np.log2((k + .5 * (l - r) / (l - 2 * m + r)) * SR / n / 440)
            off.append(100 * (key - round(key))); weight.append(spec[k])
    off, weight = np.array(off), np.array(weight)
    middle = lambda v: v[np.argsort(v)][np.searchsorted(np.cumsum(weight[np.argsort(v)]), weight.sum() / 2)]
    return round(float(middle(off)), 1), round(float(middle(np.abs(off))), 1)


def games(names):
    from render import GAME
    LAYERS = dict(re.findall(r'"(\w+)": "(\w+)"', re.search(r"const LAYERS := \{(.*?)\}", (GAME.parents[1] / "scripts/sound.gd").read_text(), re.S)[1]))
    print(f"{'':24}{'sec':>7}{'LUFS':>7}{'peak':>7}{'>2.5k':>7}{'>5k':>7}{'<160':>7}{'softest..loudest':>18}{'tuning':>14}  seam")
    for name in names:
        x = decode(GAME / f"music_{name}.ogg")
        rows = [(name, x)]
        if name in LAYERS:
            layer = decode(GAME / f"music_{LAYERS[name]}.ogg")
            assert layer.shape == x.shape, name
            rows += [("  the layer alone", layer), ("  both", x + layer)]
        for what, y in rows:
            l, k = loudness(y)
            b = 10 ** (np.array(balance(y)) / 10)
            parts = [20 * np.log10(q.std() + 1e-9) for q in np.array_split(y.mean(0), 16)]
            db = lambda v: 10 * np.log10(v)
            print(f"{what:24}{y.shape[1] / SR:7.1f}{l:7.1f}{k:7.1f}{db(b[6:].sum()):7.1f}{db(b[7:].sum()):7.1f}{db(b[:2].sum()):7.1f}{min(parts):10.1f}{max(parts):8.1f}{str(tuning(y)):>14}  {seam(y)}", flush=True)


if __name__ == "__main__":
    if sys.argv[1:2] == ["game"]:
        games(["forest"] + sys.argv[2:])
        sys.exit()
    sounds = [decode(p) for p in sys.argv[1:]]
    print("dB per band from", BANDS)
    for p, x in zip(sys.argv[1:], sounds):
        l, k = loudness(x)
        parts = [round(float(20 * np.log10(q.std() + 1e-9)), 1) for q in np.array_split(x.mean(0), 16)]
        print(f"{os.path.basename(p)}: {x.shape[1]} samples = {x.shape[1] / SR:.3f} s, {l} LUFS, true peak {k} dBTP, side/mid {(x[0] - x[1]).std() / (x[0] + x[1]).std():.2f}\n  balance {balance(x)}\n  level in 16 parts {parts}\n  seam {seam(x)}")
    if "PICTURE" in os.environ: picture(sounds, os.environ["PICTURE"])
