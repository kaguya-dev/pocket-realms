"""Instruments and the mix for the trailers' music. Everything is synthesised here, so nobody else owns any of it."""
import os
import sys
import wave
import numpy as np

SR = 48000
LEN = float(os.environ.get("LEN", 47))
rng = np.random.default_rng(4)
N = int(LEN * SR)
buses = {k: np.zeros((N, 2)) for k in ("music", "drums", "fx")}
send = np.zeros((N, 2))          # goes to the hall

NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def hz(n):
    if isinstance(n, str):
        n = NAMES[n[0]] + ("#" in n) - ("b" in n) + 12 * (int(n[-1]) + 1)
    return 440.0 * 2 ** ((n - 69) / 12)


def t_(d): return np.arange(int(d * SR)) / SR


def put(bus, at, sig, vol=1.0, pan=0.0, hall=0.0):
    i = int(round(at * SR))
    if i >= N or i < 0: return
    sig = sig[:N - i]
    lr = np.stack([sig * np.cos((pan + 1) * np.pi / 4), sig * np.sin((pan + 1) * np.pi / 4)], 1) * vol * 1.2
    buses[bus][i:i + len(sig)] += lr
    if hall: send[i:i + len(sig)] += lr * hall


def spectrum(sig, shape):
    f = np.fft.rfft(sig, axis=0)
    fr = np.fft.rfftfreq(len(sig), 1 / SR)
    g = shape(fr)
    return np.fft.irfft(f * (g[:, None] if sig.ndim == 2 else g), len(sig), axis=0)


def low(fc, order=2): return lambda f: 1 / np.sqrt(1 + (f / fc) ** (2 * order))
def high(fc, order=2): return lambda f: 1 / np.sqrt(1 + (fc / np.maximum(f, 1e-3)) ** (2 * order))
def noise(d): return rng.standard_normal(int(d * SR))
def env(d, a, r):
    t = t_(d)
    return np.clip(t / a, 0, 1) ** 1.2 * np.clip((d - t) / r, 0, 1) ** 1.2


# --- Instruments ---------------------------------------------------------------------------

def musicbox(n, d=1.8):
    f, t = hz(n), t_(d)
    s = sum(a * np.sin(2 * np.pi * f * m * t) * np.exp(-t / k) for m, a, k in [(1, 1, .55), (2, .28, .3), (3.01, .14, .16), (5.4, .06, .06)])
    return s * np.clip(t / .002, 0, 1)


def saws(f, d, count=5, spread=.006, top=14):
    """Several slightly detuned rich tones: the base of strings and brass."""
    t = t_(d)
    out = np.zeros(len(t))
    for v in range(count):
        ff = f * (1 + spread * (v - (count - 1) / 2) / max(count - 1, 1) * 2)
        ph = rng.random() * 6.28
        vib = .0025 * np.sin(2 * np.pi * (4.7 + .3 * v) * t + ph) * np.clip(t / .5, 0, 1)
        phase = 2 * np.pi * np.cumsum(ff * (1 + vib)) / SR
        for h in range(1, top + 1):
            if ff * h > 9000: break
            out += np.sin(phase * h + ph * h) / h
    return out / count


def strings(n, d, bright=2600, a=.12, r=.25):
    return spectrum(saws(hz(n), d), low(bright, 1)) * env(d, a, r)


def stac(n, bright=3200):
    d = .24
    t = t_(d)
    return spectrum(saws(hz(n), d, 4, .005, 12), low(bright, 1)) * np.clip(t / .006, 0, 1) * np.exp(-t / .075) * 1.3


def brass(n, d, power=1.0):
    """Gets brighter as it swells, like a real horn section."""
    s = saws(hz(n), d, 4, .004, 16)
    dark, light = spectrum(s, low(500, 1)), spectrum(s, low(2400, 1))
    t = t_(d)
    open_ = np.clip(t / .09, 0, 1) * (.45 + .55 * np.exp(-t / .5)) * power
    return (dark * (1 - open_ * .6) + light * open_) * env(d, .035, min(.22, d / 3))


def choir(n, d):
    f = hz(n)
    s = saws(f, d, 6, .009, 22)
    ah = lambda q: .15 * low(500)(q) + np.exp(-((q - 750) / 130) ** 2) + .7 * np.exp(-((q - 1150) / 160) ** 2) + .25 * np.exp(-((q - 2700) / 300) ** 2)
    return spectrum(s, ah) * env(d, .22, .4) * 2.2


def taiko(p=62, d=1.1, hard=1.0):
    t = t_(d)
    f = p * (1 + 1.3 * np.exp(-t / .028))
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / (.26 * d))
    skin = spectrum(noise(d), lambda q: low(900)(q) * high(120)(q)) * np.exp(-t / .035) * .9 * hard
    return np.tanh((body * 1.3 + skin) * 1.15)


def snare(d=.32):
    t = t_(d)
    return spectrum(noise(d), lambda q: low(5200)(q) * high(300)(q)) * np.exp(-t / .07) * .55 + np.sin(2 * np.pi * 190 * t) * np.exp(-t / .05) * .6


def tick():
    t = t_(.05)
    return (np.sin(2 * np.pi * 1900 * t) + .5 * np.sin(2 * np.pi * 3100 * t)) * np.exp(-t / .006)


def shaker():
    t = t_(.09)
    return spectrum(noise(.09), lambda q: high(3500)(q) * low(8000)(q)) * np.sin(np.pi * t / .09) ** 2


def cymbal(d=2.6):
    t = t_(d)
    return spectrum(noise(d), lambda q: high(2200)(q) * low(7500, 1)(q)) * np.exp(-t / (d * .28)) * np.clip(t / .004, 0, 1)


def boom(d=2.6):
    t = t_(d)
    f = 34 + 60 * np.exp(-t / .09)
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / (d * .3))
    return np.tanh(s * 1.8 + .5 * np.sin(2 * np.pi * np.cumsum(f * 2) / SR) * np.exp(-t / .3)) + spectrum(noise(d), low(420)) * np.exp(-t / .16) * 1.0


def riser(d):
    t = t_(d); x = t / d
    out = np.zeros(len(t))
    n = noise(d)
    for i in range(24):                       # noise that opens up step by step
        a, b = int(i * len(t) / 24), int((i + 1) * len(t) / 24)
        fc = 300 * 18 ** (i / 23)
        seg = spectrum(n[max(a - 600, 0):min(b + 600, len(t))], lambda q: low(fc)(q) * high(fc * .4)(q))
        w = np.ones(len(seg)); k = min(600, len(seg) // 2)
        w[:k] = np.linspace(0, 1, k); w[-k:] = np.linspace(1, 0, k)
        out[max(a - 600, 0):min(b + 600, len(t))] += seg * w
    tone = np.sin(2 * np.pi * np.cumsum(110 * 2 ** (x * 2)) / SR) * .25
    return (out * 1.2 + tone) * x ** 2.2


def whoosh(d=.5, up=True):
    t = t_(d); x = t / d
    s = spectrum(noise(d), lambda q: low(2600)(q) * high(250)(q))
    return s * np.sin(np.pi * x ** (1.6 if up else .6)) ** 2


def heart():
    t = t_(.5)
    f = 48 + 30 * np.exp(-t / .03)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / .11) * np.clip(t / .004, 0, 1)


def ratchet(at, clicks, first, last, vol):
    x = at
    for i in range(clicks):
        put("fx", x, tick(), vol, rng.uniform(-.15, .15), .15)
        x += first * (last / first) ** (i / max(clicks - 1, 1))


# --- The mix ------------------------------------------------------------------------------------------

def limit(x, ceiling):
    step = 96
    peak = np.abs(x).max(1); peak = np.pad(peak, (0, -len(peak) % step)).reshape(-1, step).max(1)
    need = np.minimum(1, ceiling / np.maximum(peak, 1e-6))
    ahead = np.array([need[i:i + 4].min() for i in range(len(need))])
    out = np.empty(len(need)); c = 1.0
    for i, w in enumerate(ahead):
        c = w if w < c else c + (w - c) * .03
        out[i] = c
    out = np.minimum(out, need)
    return x * np.interp(np.arange(len(x)), np.arange(len(out)) * step + step / 2, out)[:, None]


def finish(breaths, fade, long, gain=.60):
    """Mixes everything and writes argv[1]: quiet inside `breaths`, fading out from `fade` to `long` seconds."""
    L = int(2.4 * SR); t = np.arange(L) / SR
    hall = np.stack([rng.standard_normal(L), rng.standard_normal(L)], 1) * np.exp(-t / .55)[:, None]
    hall = spectrum(hall, lambda q: low(3800, 1)(q) * high(180)(q)); hall /= np.sqrt((hall ** 2).sum(0))
    size = N + L
    wet = np.fft.irfft(np.fft.rfft(send, size, axis=0) * np.fft.rfft(hall, size, axis=0), size, axis=0)[:N]
    # The band makes room for the drums.
    hits = np.abs(buses["drums"]).max(1) + np.abs(buses["fx"]).max(1) * .5
    hits = np.maximum.accumulate(hits.reshape(-1, 480), 1)[:, -1] if N % 480 == 0 else np.abs(hits[:N // 480 * 480]).reshape(-1, 480).max(1)
    g = np.zeros(len(hits)); cur = 0.0
    for i, h in enumerate(hits):
        cur = max(min(h, 1.0), cur * .90); g[i] = 1 - .38 * cur
    duck = np.interp(np.arange(N), np.arange(len(g)) * 480 + 240, g)[:, None]
    mix = (buses["music"] + wet * .55) * duck + buses["drums"] + buses["fx"]
    # Breaths of silence before the big moments.
    gate = np.ones(N)
    for a, b in breaths:
        i, j = int(a * SR), int(b * SR); k = int(.03 * SR)
        gate[i:j] = .04; gate[i - k:i] = np.linspace(1, .04, k)
    mix *= gate[:, None]
    # Less rumble and more tune, so it also works on a phone's speaker.
    shelf = lambda q: 1 - .32 / (1 + (q / 170) ** 4) + .42 * np.exp(-(np.log2(np.maximum(q, 1) / 1300) / 1.3) ** 2)
    mix = spectrum(mix, lambda q: high(30)(q) * low(11000, 1)(q) * shelf(q))


    mix = limit(mix * float(sys.argv[2] if len(sys.argv) > 2 else gain), .80)
    end = np.ones(N); a, b = int(fade * SR), int(long * SR)
    end[a:b] = np.linspace(1, 0, b - a) ** 1.3; end[b:] = 0
    mix = (mix * end[:, None])[:int(long * SR)]
    print("peak %.2f" % np.abs(mix).max())
    with wave.open(sys.argv[1], "wb") as f:
        f.setnchannels(2); f.setsampwidth(2); f.setframerate(SR)
        f.writeframes((np.clip(mix, -1, 1) * 32767).astype("<i2").tobytes())
