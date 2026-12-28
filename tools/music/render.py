"""The one renderer: puts notes of recorded instruments into a ring (whatever rings past the end lands on the start,
so a loop has no seam), adds the shared room, sets loudness, writes files.

    python3 render.py forest boss         # -> build/music-try/083 to listen to, and the files of the game
    python3 render.py check forest boss   # the written notes against their chords, no sound"""
import importlib, os, pathlib, subprocess, sys, zlib
import numpy as np
import score
from sampler import SHELF, SR, Drum, decode, instrument

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = pathlib.Path(os.environ.get("MUSIC_OUT", ROOT.parents[1] / "build/music-try/083"))
WORK = pathlib.Path(os.environ.get("MUSIC_WORK", ROOT.parent / "music_try/083"))      # wavs and note lists for measuring
LOUDNESS, CEILING = -18.0, -1.5
IN_GAME, IN_GAME_BOSS = -28.0, -26.5      # as loud as the tunes that were there before, so that the effects still fit
GAME = ROOT / "game/assets/audio"

# Where everybody sits: volume, left-right, how much room, highs softened above (Hz), lows cut below (Hz).
SEAT = {
    "violin": (.52, .06, .34, 2700, 170), "violin_short": (.40, .10, .30, 3000, 170),
    "violins": (.20, -.28, .5, 3600, 170), "violins_short": (.22, -.30, .35, 3000, 170),
    "cellos": (.34, -.32, .22, 5000, 60), "bass": (.52, 0, .08, 3000, 50),
    "marimba": (.50, .14, .24, 8000, 45), "kalimba": (.44, -.16, .34, 8000, 120), "tines": (.44, -.16, .34, 8000, 120),
    "box": (.43, .10, .27, 7000, 200), "chimes": (.43, .10, .27, 6000, 200), "lute": (.50, .12, .2, 4200, 110), "pizz": (.50, -.08, .22, 4000, 60), "hum": (.42, -.10, .5, 1600, 150),
    "big_drum": (.28, 0, .14, 2500, 52), "boom": (.30, .12, .2, 4500, 60), "tap": (.26, .28, .25, 5500, 120),
    "mute": (.17, .22, .2, 5000, 120), "shaker": (.055, -.45, .15, 8000, 500), "wood": (.07, .35, .5, 5000, 200),
}


class Tune:
    def __init__(self, name, bpm, bars, chords, meter=4, swing=0.0):
        self.name, self.bpm, self.bars, self.meter, self.swing = name, bpm, bars, meter, swing
        self.beat = 60 / bpm
        size = bars * meter * self.beat * SR
        self.size = round(size)
        assert abs(size - self.size) < 1e-6, "choose a tempo whose bars are whole samples"
        self.chords = score.chords(chords)
        assert len(self.chords) == bars, f"{len(self.chords)} chords for {bars} bars"
        self.stems, self.written, self.faults = {}, [], []
        self.stem = "all"
        self.silent = False
        self.rng = {}
        self.eq = {}                  # who: where the highs are softened in this tune, instead of SEAT

    def dice(self, who):
        """Every part has its own dice, so changing one part leaves the others as they were."""
        key = self.stem + who
        if key not in self.rng:
            self.rng[key] = np.random.default_rng(zlib.crc32((self.name + key).encode()))
        return self.rng[key]

    def put(self, who, beat, y, level, lead=0.0, loose=.005):
        dice = self.dice(who)
        part = beat % 1
        late = self.swing * (1 - abs(part - .5) * 2) * .5
        volume, pan, room, _, _ = SEAT[who]
        start = int(((beat + late) * self.beat - lead + np.clip(dice.normal(0, loose), -2 * loose, 2 * loose)) * SR)
        level *= volume * 10 ** (dice.normal(0, .6) / 20)
        dry, wet = self.stems.setdefault(self.stem, {}).setdefault(who, np.zeros((2, 2, self.size), "f4"))
        where = np.arange(start, start + y.shape[1]) % self.size
        for side, gain in enumerate((np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4))):
            sound = (y[side] * .65 + y[1 - side] * .35) * level * gain * 1.4 * .1
            np.add.at(dry[side], where, sound)
            np.add.at(wet[side], where, sound * room)

    def note(self, who, beat, pitch, beats, force=.6, level=1.0, release=.12, slur=False, loose=.005):
        self.written.append((self.stem, who, beat, pitch, beats, level))
        if self.silent:
            return
        y, lead = instrument(who).play(pitch, force, beats * self.beat, release, slur)
        if beats * self.beat > .7 and instrument(who).kind == "bow":      # a held bow breathes
            y *= 1 + .16 * np.sin(np.linspace(0, np.pi, y.shape[1])) ** 2 - .08
        self.put(who, beat, y, level * (.72 + .4 * force), lead, loose)

    def hit(self, who, beat, level=1.0, seconds=.5, rate=1.0, loose=.004):
        self.written.append((self.stem, who, beat, None, 0, level))
        if not self.silent:
            self.put(who, beat, instrument(who).play(rate, seconds, self.dice(who)), level, 0, loose)

    def melody(self, who, first_bar, text, level=1.0, force=.65, shift=0, release=None, sing=False, main=True, full=1.0):
        """A written melody. sing = bowed: new bow on beats 1 and 3 and after rests, the rest slurred and overlapping."""
        line = score.notes(text, first_bar, self.meter)
        if main:
            self.faults += score.check_melody(f"{self.name}/{who}", line, self.chords, self.meter)
        top = max(n for _, n, _ in line)
        end = None
        for at, n, beats in line:
            place = at % self.meter
            f = force + (.10 if place == 0 else 0) - (.08 if place % 1 else 0) - .012 * min(top - n, 10)
            slur = sing and end is not None and abs(at - end) < 1e-6 and place % (self.meter / 2 if self.meter % 2 == 0 else self.meter) != 0
            self.note(who, at, n + shift, beats * full, float(np.clip(f, 0, .99)), level, release or (.10 if sing else .9), slur, .003 if sing else .005)
            end = at + beats

    def mixed(self, stem):
        """One stem with its room, before loudness."""
        f = np.fft.rfftfreq(self.size, 1 / SR)
        dry, wet = np.zeros((2, len(f)), complex), np.zeros((2, len(f)), complex)
        for who, (d, w) in self.stems[stem].items():
            high, low = self.eq.get(who, SEAT[who][3]), SEAT[who][4]
            shape = 1 / np.sqrt(1 + (f / high) ** 4) / np.sqrt(1 + (low / np.maximum(f, 1)) ** 4)
            dry += np.fft.rfft(d, axis=1) * shape
            wet += np.fft.rfft(w, axis=1) * shape
        return np.fft.irfft(dry + wet * room(self.size, f), self.size, axis=1)


def room(size, f):
    """A small wooden hall, the same for every tune: early reflections, then a tail that darkens."""
    dice = np.random.default_rng(80)
    n = int(2.0 * SR)
    t = np.arange(n) / SR
    out = []
    for _ in range(2):
        def tail(decay, low, high):
            z = np.zeros(size)
            z[:n] = dice.standard_normal(n) * np.exp(-t / decay) * np.clip((t - .014) / .02, 0, 1)
            return np.fft.rfft(z / np.sqrt((z ** 2).sum())) / np.sqrt(1 + (f / high) ** 4) / np.sqrt(1 + (low / np.maximum(f, 1)) ** 4)
        early = np.zeros(size)
        for k in range(9):
            early[int((.007 + .0052 * k + dice.uniform(0, .003)) * SR)] = .3 * dice.choice([-1, 1]) * .85 ** k
        out.append(tail(.42, 180, 2200) + .5 * tail(.2, 1000, 5500) + np.fft.rfft(early))
    return np.array(out)


def loudness(y):
    """Integrated LUFS and true peak, by ffmpeg's EBU R128 meter."""
    r = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-af", "ebur128=peak=true", "-f", "null", "-"],
                       input=y.T.astype("<f4").tobytes(), capture_output=True).stderr.decode().split("Summary:")[1].split()
    return float(r[r.index("I:") + 1]), float(r[r.index("Peak:") + 1])


def glue(y, over, ratio):
    """Slow, gentle compression around the ring. For tunes that are not crossfaded with another."""
    size = y.shape[1]
    w = int(.08 * SR)
    kernel = np.zeros(size)
    kernel[:w] = np.hanning(w) / np.hanning(w).sum()
    power = np.fft.irfft(np.fft.rfft((y ** 2).mean(0)) * np.fft.rfft(np.roll(kernel, -w // 2)), size)
    level = 10 * np.log10(np.maximum(power, 1e-10))
    return y * 10 ** (-np.maximum(level - over, 0) * (1 - 1 / ratio) / 20)


def master(y, target=LOUDNESS):
    """Set the loudness; catch the few highest peaks with a smooth, short dip in volume (no distortion)."""
    for _ in range(4):
        y = y * 10 ** ((target - loudness(y)[0]) / 20)
        peak = np.abs(y).max(0)
        for k in (.25, .5, .75):                                  # peaks between the samples
            peak = np.maximum(peak, np.abs(y * (1 - k) + np.roll(y, -1, 1) * k).max(0))
        top = 10 ** ((CEILING - .6) / 20)
        need = np.minimum(1, top / np.maximum(peak, 1e-9))
        w = int(.006 * SR)
        low = need.copy()
        for k in range(1, w):                                     # hold, then smooth: never above the ceiling
            if need.min() >= 1: break
            low = np.minimum(low, np.minimum(np.roll(need, k), np.roll(need, -k)))
        win = np.hanning(2 * w + 1); win /= win.sum()
        gain = np.convolve(np.r_[low[-w:], low, low[:w]], win, "valid")
        y = y * gain
        if abs(loudness(y)[0] - target) < .05: break
    return y


def save(name, y, tag=""):
    OUT.mkdir(parents=True, exist_ok=True)
    WORK.mkdir(parents=True, exist_ok=True)
    np.save(WORK / f"{name}.npy", y.astype("f4"))
    pcm = y.T.astype("<f4").tobytes()
    base = ["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-"]
    subprocess.run(base + ["-c:a", "libvorbis", "-q:a", "5", "-metadata", f"title={tag or name}", str(OUT / f"{name}.ogg")], input=pcm, check=True)
    print(f"{name}: {y.shape[1] / SR:.2f} s, {loudness(decode(OUT / f'{name}.ogg'))}, {os.path.getsize(OUT / f'{name}.ogg') / 1e6:.2f} MB to listen to", flush=True)


def write(path, y):
    """A file of the game."""
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "4",
                    "-fflags", "+bitexact", "-flags:a", "+bitexact", str(path)], input=y.T.astype("<f4").tobytes(), check=True)
    return decode(path)


def for_game(name, layer, calm, hot, target):
    """Two files for the game. `layer` holds what is missing between the calm mix and the wild one, so the game, which turns it
    up from 0 to 1 over the calm one, plays exactly a crossfade between the two mixes. Never louder than the louder of them."""
    gain = 10 ** ((target - loudness(calm)[0]) / 20)
    made = []
    for file, y in ((name, calm), (layer, hot - calm)):
        path = GAME / f"music_{file}.ogg"
        made.append(write(path, y * gain))
    assert made[0].shape == made[1].shape == calm.shape, "the two files are not equally long"
    both, want = made[0] + made[1], hot * gain
    off = 10 * np.log10(((both - want) ** 2).mean() / (want ** 2).mean())
    sizes = [round(os.path.getsize(GAME / f"music_{f}.ogg") / 1e6, 2) for f in (name, layer)]
    print(f"game {name}: calm {loudness(made[0])}, with {layer} {loudness(both)}; differs from the wild mix by {off:.0f} dB; {calm.shape[1]} samples; MB {sizes}", flush=True)


def journey(calm, wild, up, down, end, rise=1.2, fall=5.0):
    """Calm until `up`, wild until `down`, calm until `end`: one clock, only the balance moves, at the speed of sound.gd."""
    t = np.arange(int(end * SR)) / SR
    at = np.arange(len(t)) % calm.shape[1]
    heat = np.interp(t, (up, up + rise, down, down + fall), (0, 1, 1, 0))
    return (calm[:, at] * (1 - heat) + wild[:, at] * heat) * np.interp(t, (0, .01, end - 3, end), (0, 1, 1, 0))


def world(m, name, file, tag):
    """What every world needs: calm and fight for the game, and one file to listen to."""
    a, b = m.mixed("calm"), m.mixed("fight")
    calm, wild = master(a), master(a + b)
    print("what the fight adds:", loudness(b)[0] - loudness(a)[0], "LU over the calm one")
    for part, y in (("calm", calm), ("fight", wild)): np.save(WORK / f"{name}_{part}.npy", y.astype("f4"))
    for_game(name, name + "_fight", calm, wild, IN_GAME)
    save(file, journey(calm, wild, 30, 60, 75), tag)


def boss(m, name, file, tag):
    """A boss: his tune, and what his last phase adds."""
    first = master(glue(master(m.mixed("all")), -20, 1.6))
    last = master(glue(master(m.mixed("all") + m.mixed("fury")), -20, 1.8), -16.5)
    for part, y in (("first", first), ("last", last)): np.save(WORK / f"{name}_{part}.npy", y.astype("f4"))
    for_game(name, name + "_fury", first, last, IN_GAME_BOSS)
    save(file, journey(first, last, 30, 80, 70), tag)


def alone(m, name, file, tag, loop=True):
    """A tune without a layer: one recording for the game, once round (and the first bars again) to listen to."""
    y = m.mixed("all")
    y = master(y if loop else m.cut(y))
    np.save(WORK / f"{name}.npy", y.astype("f4"))
    made = write(GAME / f"music_{name}.ogg", y * 10 ** ((IN_GAME - loudness(y)[0]) / 20))
    assert made.shape == y.shape, "the file is not as long as the tune"
    print(f"game {name}: {loudness(made)}; {y.shape[1]} samples; MB {os.path.getsize(GAME / f'music_{name}.ogg') / 1e6:.2f}", flush=True)
    save(file, journey(y, y, 0, 1, y.shape[1] / SR + 8) if loop else y, tag)


if __name__ == "__main__":
    args = sys.argv[1:]
    dry = args[:1] == ["check"]
    for name in args[dry:]:
        piece = importlib.import_module(name)
        tune = piece.build(silent=dry)
        for fault in tune.faults: print("  ", fault)
        for rub in score.rubs(tune.written, tune.meter): print("   rub:", rub)
        print(f"{name}: {len(tune.written)} notes and strokes, {len(tune.faults)} faults", flush=True)
        if not dry:
            WORK.mkdir(parents=True, exist_ok=True)
            np.save(WORK / f"{name}_notes.npy", np.array(tune.written, dtype=object), allow_pickle=True)
            print("same recording twice in a row:", {k: f"{i.repeats / i.strokes:.0%}" for k, i in SHELF.items() if not isinstance(i, Drum) and i.strokes})
            piece.finish(tune)
