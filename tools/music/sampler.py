"""Recorded instruments (CC0: VSCO-2-CE and VCSL) as playable ones. Every sample's true pitch is measured and put right."""
import concurrent.futures, glob, json, os, pathlib, re, subprocess
import numpy as np
from score import STEP

SR = 44100
HERE = pathlib.Path(__file__).resolve().parent
# The recordings stay outside git. The worktrees live in .work, next to them.
LIB = pathlib.Path(os.environ.get("SAMPLES", next((p / "samples" for p in HERE.parents if (p / "samples/VCSL").is_dir()), HERE)))


def decode(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-f", "f32le", "-ac", "2", "-ar", str(SR), "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, "<f4").reshape(-1, 2).T.astype(float)


def load(path):
    """The recording without the silence in front of it."""
    x = decode(path)
    loud = np.abs(x).max(0)
    return x[:, max(0, np.argmax(loud > .04 * loud.max()) - int(.004 * SR)):]


LONGEST = 5.0       # no note is held longer; the rest of a recording is not kept
NOTES = LIB / "measured.json"       # the pitch measurements, so that they are made once
MEASURED = json.loads(NOTES.read_text()) if NOTES.exists() else {}


def load_all(folder, pattern):
    paths = [p for p in sorted(glob.glob(glob.escape(str(LIB / folder)) + "/*.wav")) if re.search(pattern, os.path.basename(p))]
    assert paths, f"no recordings in {LIB / folder}"
    with concurrent.futures.ThreadPoolExecutor(4) as pool:
        return paths, list(pool.map(load, paths))


def hz(n):
    return 440 * 2 ** ((n - 69) / 12)


def named_pitch(x, guess):
    """The octave a file's name means: makers count octaves differently."""
    s = x.mean(0)[int(.03 * SR):int(.9 * SR)]
    n = 1 << 17
    spec, f = np.abs(np.fft.rfft(s * np.hanning(len(s)), n)), np.fft.rfftfreq(n, 1 / SR)
    scores = {}
    for octave in (-12, 0, 12, 24):
        r = hz(guess + octave) * 2 ** (np.arange(-70, 71, 2) / 1200)
        scores[octave] = max(sum(np.interp(r * h, f, spec) / h ** .5 for h in (1, 2, 3, 4)) - .6 * sum(np.interp(r * h, f, spec) for h in (.5, 1.5)))
    return max(scores, key=scores.get)


def cents_by_partials(x, n, harmonic, start=.06, length=1.3):
    """How far the sound is from note n: centre of energy of its partials (strings) or of its first one (mallets, tines)."""
    s = x.mean(0)[int(start * SR):int((start + length) * SR)]
    size = 1 << 19
    spec, f = np.abs(np.fft.rfft(s * np.hanning(len(s)), size)) ** 2, np.fft.rfftfreq(size, 1 / SR)
    got, weight = [], []
    for h in range(1, 9 if harmonic else 2):
        c = hz(n) * h
        near = (f > c * 2 ** (-70 / 1200)) & (f < c * 2 ** (70 / 1200))
        top = f[near][np.argmax(spec[near])]
        close = (f > top * 2 ** (-35 / 1200)) & (f < top * 2 ** (35 / 1200))
        energy = spec[close].sum()
        got.append(1200 * np.log2((spec[close] * f[close]).sum() / energy / c))
        weight.append(np.sqrt(energy) * h ** .5)
    order = np.argsort(got)                                     # weighted median: one stray partial cannot pull it
    total = np.cumsum(np.array(weight)[order])
    return got[order[np.searchsorted(total, total[-1] / 2)]]


def cents_by_period(x, n, harmonic, start=.06, length=1.3):
    """The same question answered another way (length of the period), to check the first answer."""
    s = x.mean(0)[int(start * SR):int((start + length) * SR)]
    s = s * np.hanning(len(s))
    size = 1 << int(np.ceil(np.log2(len(s) * 2)))
    spec, f = np.fft.rfft(s, size), np.fft.rfftfreq(size, 1 / SR)
    spec[(f < hz(n) * .75) | (f > hz(n) * (8.5 if harmonic else 1.4))] = 0
    up = 8
    pad = np.zeros(size * up // 2 + 1, complex)
    pad[:len(spec)] = np.abs(spec) ** 2
    auto = np.fft.irfft(pad)
    window = np.fft.irfft(np.r_[np.abs(np.fft.rfft(np.hanning(len(s)), size)) ** 2, np.zeros(size * up // 2 - size // 2)])
    periods = max(1, int(min(.12, len(s) / SR / 4) * hz(n)))      # over many periods the answer is finer
    want = SR * up / hz(n)
    best = None
    for k in range(1, periods + 1):                               # follow the peak outward, period by period
        centre = (best if best else want) * k
        reach = centre * (2 ** (70 / 1200) - 1) if k == 1 else want * .12
        lags = np.arange(max(1, int(centre - reach)), int(centre + reach) + 2)
        best = lags[np.argmax(auto[lags] / window[lags])] / k
    return 1200 * np.log2(want / best)


def cents_by_turns(x, n, end):
    """For held bows: the average pitch over the vibrato, from how often each partial turns between 0.1 s and `end`.
    An energy measurement leans to whichever side of the vibrato rings louder; this one does not."""
    s, size, got = x.mean(0)[:int(2.5 * SR)], 1 << 18, []
    spec, f = np.fft.fft(s, size), np.fft.fftfreq(size, 1 / SR)
    t = np.arange(int(.1 * SR), int(end * SR), 50)
    fade = np.hanning(len(t)) + 1e-3
    for h in range(1, 6):
        c = hz(n) * h
        phase = np.unwrap(np.angle(np.fft.ifft(np.where((f > c * .945) & (f < c * 1.055), spec, 0))[:len(s)]))[t]
        got.append(1200 * np.log2((np.gradient(phase, 50 / SR) * fade).sum() / fade.sum() / 2 / np.pi / c))
    return float(np.median(got))


def resample(x, rate, count):
    """x read `rate` times as fast, with a 16-point windowed sinc (no fizz from cheap interpolation)."""
    count = min(count, int((x.shape[1] - 20) / rate))
    at = np.arange(count) * rate
    i = at.astype(int)
    frac = (at - i).astype("f4")
    out = np.zeros((2, count))
    padded = np.pad(x, ((0, 0), (8, 24)))
    for k in range(-7, 9):
        d = frac - k
        w = np.sinc(d) * np.cos(np.pi * d / 17) ** 2
        out += padded[:, i + 8 + k] * w
    return out


class Instrument:
    """A pitched instrument. `kind`: 'mallet' (rings), 'short' (short bow or pluck), 'bow' (held notes, slurs)."""

    def __init__(self, folder, pattern, layers, kind, harmonic=True, only="", up=0, soft=False):
        """`up`: play recordings from that many semitones lower. A mbira an octave up is a music box, a double bass up a lute.
        `soft`: without the click of the fingernail in front of the note."""
        self.up = up
        self.name, self.kind, self.layers = folder.split("/", 2)[-1], kind, len(layers)
        paths, sounds = load_all(folder, only or ".")
        self.zones = {k: [] for k in range(len(layers))}
        self.report = []
        self.turn = self.strokes = self.repeats = 0
        self.last = None
        named = []
        for path, x in zip(paths, sounds):
            note, layer = re.search(pattern, os.path.basename(path)).groups()
            named.append((re.fullmatch(r"([A-G])(#?)(\d)", note).groups(), layer, x, os.path.basename(path)))
        plain = [STEP[a] + (b == "#") + 12 * (int(c) + 1) for (a, b, c), _, _, _ in named]
        fresh = [n[3] for n in named if n[3] not in MEASURED]
        if fresh:
            octave = int(np.median([named_pitch(x, g) for g, (_, _, x, _) in zip(plain, named)]))
            for g, (_, _, x, file) in zip(plain, named):
                n = g + octave
                MEASURED[file] = [n, *((cents_by_turns(x, n, .8), cents_by_turns(x, n, 1.6)) if kind == "bow" else (cents_by_partials(x, n, harmonic), cents_by_period(x, n, harmonic)))]
            NOTES.write_text(json.dumps(MEASURED))
        for _, layer, x, file in named:
            n, first, second = MEASURED[file]
            if abs(first - second) > 20:                          # no clear pitch: leave this recording out
                self.report.append((file, n, None, second - first))
                continue
            off = (first + second) / 2
            self.report.append((file, n, off, abs(first - second) / 2))
            x = x[:, :int(LONGEST * SR)]
            smooth = np.convolve((x ** 2).mean(0), np.ones(int(.012 * SR)) / int(.012 * SR), "same")
            if kind == "bow":
                level = np.sqrt((x[:, int(.12 * SR):int(1.2 * SR)] ** 2).mean())
                rise = np.argmax(smooth > (.6 * level) ** 2) / SR
            else:
                wide = np.convolve((x ** 2).mean(0)[:SR], np.ones(int(.12 * SR)) / int(.12 * SR), "valid")
                level = np.sqrt(wide.max())
                rise = np.argmax(smooth > .45 * smooth[:int(.3 * SR)].max()) / SR
                early = max(0, rise - (.06 if kind == "short" else .012))      # noises before the stroke
                x, rise = x[:, int(early * SR):], rise - early
                if soft:
                    f = np.fft.rfftfreq(x.shape[1], 1 / SR)
                    dull = np.fft.irfft(np.fft.rfft(x, axis=1) / np.sqrt(1 + (f / 1800) ** 6), x.shape[1], axis=1)
                    clear = np.clip((np.arange(x.shape[1]) / SR / 2 ** (up / 12) - .008) / .025, 0, 1)
                    x = dull * (1 - clear) + x * clear
            self.zones[layers.index(layer)].append((n + off / 100, x / level, min(rise, .2), file))

    def pick(self, note, force):
        zone = self.zones[min(int(force * self.layers), self.layers - 1)]
        far = min(abs(z[0] - note) for z in zone)
        # The nearest key, its neighbour when it is almost as near: more different strokes in a row.
        near = [z for z in zone if abs(z[0] - note) < max(far + .6, 2.6 if self.kind == "short" else 0)]
        self.turn += 1
        choice = near[self.turn % len(near)]
        if choice[3] == self.last and len(near) > 1:
            choice = near[(self.turn + 1) % len(near)]
        if choice[3] == self.last:                                # never the same recording twice if there is another way:
            others = [z for z in zone if abs(z[0] - note) < 3.6 and z[3] != self.last]          # the next key,
            if self.kind == "mallet":                             # or the same key struck a little harder or softer
                others = [z for l in self.zones.values() for z in l if abs(z[0] - choice[0]) < .5 and z[3] != self.last][:1] or others
            if others: choice = min(others, key=lambda z: abs(z[0] - note))
        self.strokes += 1
        self.repeats += choice[3] == self.last
        self.last = choice[3]
        return choice

    def play(self, note, force, seconds, release, slur=False):
        """(sound, seconds before the beat at which it has to start)."""
        key, x, rise, file = self.pick(note - self.up, force)
        rate = 2 ** ((note - key) / 12)
        skip = 0
        if slur:                                                  # inside a slur the bow is already moving
            skip = int(max(0, rise * .8) * SR)
        lead = max(0, rise / rate - skip / SR / rate - .008)
        count = int((lead + seconds + release) * SR)
        y = resample(x[:, skip:], rate, count).copy()
        if slur:
            n = int(.035 * SR)
            y[:, :n] *= np.sin(np.linspace(0, np.pi / 2, n)) ** 2
        else:
            y[:, :40] *= np.linspace(0, 1, 40)
        hold = int((lead + seconds) * SR)
        if y.shape[1] > hold:
            y[:, hold:] *= np.cos(np.linspace(0, np.pi / 2, y.shape[1] - hold)) ** 2
        else:                                                     # the recording ended first: let it go softly
            n = min(int(.08 * SR), y.shape[1])
            y[:, -n:] *= np.linspace(1, 0, n)
        return y, lead


class Drum:
    """Strokes of one drum, softest to loudest take in turn."""

    def __init__(self, folder, only):
        self.name = folder.split("/")[-1] + " " + only
        _, sounds = load_all(folder, only)
        self.sounds = []
        for x in sounds:
            wide = np.convolve((x ** 2).mean(0)[:SR], np.ones(int(.05 * SR)) / int(.05 * SR), "valid")
            self.sounds.append(x / np.sqrt(wide.max()) * .5)
        self.turn = 0

    def play(self, rate, seconds, rng):
        self.turn += 1
        x = self.sounds[self.turn % len(self.sounds)]
        y = resample(x, rate * 2 ** (rng.normal(0, .25) / 12), int(seconds * SR)).copy()
        n = y.shape[1] * 2 // 5
        y[:, -n:] *= np.cos(np.linspace(0, np.pi / 2, n)) ** 2
        return y


STRINGS, IDIO, SKIN = "VSCO-2-CE/Strings/", "VCSL/Idiophones/", "VCSL/Membranophones/Struck Membranophones/"
BOOK = {
    "violin": lambda: Instrument(STRINGS + "Solo Violin/Arco Vib", r"ArcoVib_([A-G]#?\d)_([pf])", ["p", "f"], "bow"),
    "violin_short": lambda: Instrument(STRINGS + "Solo Violin/spic", r"spic_([A-G]#?\d)_(v\d)", ["v1", "v2"], "short"),
    "violins": lambda: Instrument(STRINGS + "Violin Section/susVib", r"susVib_([A-G]#?\d)_(v\d)", ["v1", "v2"], "bow"),
    "violins_short": lambda: Instrument(STRINGS + "Violin Section/Spic", r"Spic_([A-G]#?\d)_(v\d)", ["v1", "v2"], "short"),
    "cellos": lambda: Instrument(STRINGS + "Cello Section/spic", r"spic_([A-G]#?\d)_(v\d)", ["v1", "v2"], "short"),
    # Strength v2 is missing here, and v3 only exists for the lowest notes: v1 everywhere is the even choice.
    "bass": lambda: Instrument(STRINGS + "Solo Contrabass/Pizz", r"Pizz_([A-G]#?\d)_(v\d)", ["v1"], "pluck", only="_v1_"),
    "marimba": lambda: Instrument(IDIO + "Struck Idiophones/Marimba", r"_([A-G]#?\d)_(\w+?)_", ["soft", "med", "loud"], "mallet", harmonic=False),
    "kalimba": lambda: Instrument(IDIO + "Plucked Idiophones/Kalimba, Kenya", r"_([A-G]#?\d)_k\d+_(vl\d)", ["vl3"], "mallet", harmonic=False),
    # Only the keys that sound one clear pitch from the start (the others beat, up to 23 cents off): for tunes that lie around A4.
    "tines": lambda: Instrument(IDIO + "Plucked Idiophones/Kalimba, Kenya", r"_([A-G]#?\d)_k\d+_(vl\d)", ["vl3"], "mallet", harmonic=False, only=r"_k(1|7|8|12|13|14)_", soft=True),
    # The same recordings in other clothes: see `up`, and SEAT in render.py for how bright they are.
    "box": lambda: Instrument(IDIO + "Plucked Idiophones/Kalimba, Kenya", r"_([A-G]#?\d)_k\d+_(vl\d)", ["vl3"], "mallet", harmonic=False, only=r"_k(?!9_)", up=14),      # k9 wobbles, and that high one hears it
    "chimes": lambda: Instrument(IDIO + "Plucked Idiophones/Kalimba, Kenya", r"_([A-G]#?\d)_k\d+_(vl\d)", ["vl3"], "mallet", harmonic=False, only=r"_k(?!9_)", up=14, soft=True),
    "lute": lambda: Instrument(STRINGS + "Solo Contrabass/Pizz", r"Pizz_([A-G]#?\d)_(v\d)", ["v1"], "pluck", only="_v1_", up=20),
    "pizz": lambda: Instrument(STRINGS + "Solo Contrabass/Pizz", r"Pizz_([A-G]#?\d)_(v\d)", ["v1"], "pluck", only="_v1_", up=12),
    "hum": lambda: Instrument(STRINGS + "Violin Section/susVib", r"susVib_([A-G]#?\d)_(v\d)", ["v1", "v2"], "bow"),
    "big_drum": lambda: Drum(SKIN + "Bass Drum 1", "v[23]"),
    "boom": lambda: Drum(SKIN + "Frame Drum", "HDrumL_(Hit_|Hand)"),
    "tap": lambda: Drum(SKIN + "Frame Drum", "HDrumS_(Hit_|Hand)"),
    "mute": lambda: Drum(SKIN + "Frame Drum", "HDrum[SL]_HitMuted"),
    "shaker": lambda: Drum(IDIO + "Struck Idiophones/Shaker, Small", "Faster_(Down|Up)"),
    "wood": lambda: Drum(IDIO + "Struck Idiophones/Woodblock", "click_(pp|mp)"),
}
SHELF = {}


def instrument(name):
    if name not in SHELF:
        SHELF[name] = BOOK[name]()
    return SHELF[name]


if __name__ == "__main__":
    worst = 0
    for name in BOOK:
        inst = instrument(name)
        if isinstance(inst, Drum):
            print(f"{name:14}{len(inst.sounds)} strokes")
            continue
        used = [r for r in inst.report if r[2] is not None]
        zones = [z for l in inst.zones.values() for z in l]
        print(f"{name:14}{len(used)} samples, notes {sorted({round(z[0]) for z in zones})}\n    were up to {max(abs(r[2]) for r in used):.0f} cents off; "
              f"now within {max(r[3] for r in used):.1f} (median {np.median([r[3] for r in used]):.1f}) by both ways of measuring; length {min(z[1].shape[1] for z in zones) / SR:.1f} s and more; "
              f"left out: {[r[0] for r in inst.report if r[2] is None]}")
