#!/usr/bin/env python3
"""Build 34: a voice of its own for every creature. Writes sfx/c_<kind>_<what>.wav for what in hurt1, hurt2, die,
alert: the ox bellows, the boars grunt and squeal, the hounds yelp and growl, the scorpions and scuttlers chitter,
the ghouls rasp, the glowhusks rasp through a ring of static, the brute roars, the stalker and the vulture screech,
the machines whine and clank. Synthesised (sources, formant filters, envelopes), so nothing to license.
    python3 tools/sfx/creaturegen.py <godot dir>
"""
import sys, os, wave
import numpy as np
from scipy import signal

SR = 22050
rng = np.random.default_rng(34)


def env(n, a=0.02, r=0.3, curve=2.0):
    t = np.linspace(0, 1, n)
    e = np.minimum(1.0, t / max(1e-4, a)) * (1.0 - t) ** curve
    return e


def osc(f, dur, kind="saw", jitter=0.0):
    """a source with a pitch track f (array or number) and some jitter (rough voice)"""
    n = int(SR * dur)
    f = np.broadcast_to(np.asarray(f, dtype=float), (n,)).copy()
    if jitter:
        f *= 1.0 + jitter * signal.lfilter([1], [1, -0.995], rng.normal(0, 1, n)) * 0.05
    ph = np.cumsum(f / SR)
    if kind == "saw":
        return 2.0 * (ph % 1.0) - 1.0
    if kind == "pulse":
        return np.where((ph % 1.0) < 0.25, 1.0, -0.3)
    return np.sin(2 * np.pi * ph)


def formants(x, fs, q=6.0):
    out = np.zeros_like(x)
    for f, g in fs:
        b, a = signal.iirpeak(f, q, SR)
        out += signal.lfilter(b, a, x) * g
    return out


def noise(dur, lo=None, hi=None):
    n = int(SR * dur)
    x = rng.normal(0, 1, n)
    if lo and hi:
        b, a = signal.butter(2, [lo, hi], "bandpass", fs=SR)
        x = signal.lfilter(b, a, x)
    elif hi:
        b, a = signal.butter(2, hi, "lowpass", fs=SR)
        x = signal.lfilter(b, a, x)
    return x


def glide(f0, f1, dur, shape=1.0):
    t = np.linspace(0, 1, int(SR * dur)) ** shape
    return f0 + (f1 - f0) * t


def norm(x, peak=0.85):
    x = x - np.mean(x)
    m = np.max(np.abs(x)) or 1.0
    return x / m * peak


def save(path, x):
    x = norm(x)
    # a short fade at both ends so nothing clicks
    k = min(len(x) // 10, 200)
    x[:k] *= np.linspace(0, 1, k)
    x[-k:] *= np.linspace(1, 0, k)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype(np.int16).tobytes())


# ---------------------------------------------------------------- voices
def bellow(dur, f0, f1, rough=0.6):
    n = int(SR * dur)
    f = glide(f0, f1, dur, 0.7) * (1 + 0.03 * np.sin(np.linspace(0, dur * 2 * np.pi * 5.0, n)))
    x = osc(f, dur, "saw", rough)
    x = formants(x, [(300, 1.0), (650, 0.8), (1100, 0.35), (2400, 0.1)], 5.0)
    x += noise(dur, 200, 1500) * 0.15
    return x * env(n, 0.08, curve=1.2)


def grunt(dur, f0, rough=1.0):
    n = int(SR * dur)
    f = glide(f0 * 1.2, f0 * 0.8, dur)
    x = osc(f, dur, "pulse", rough)
    am = 0.6 + 0.4 * np.sign(np.sin(np.cumsum(np.full(n, 28.0) / SR) * 2 * np.pi))
    x = formants(x * am, [(250, 1.0), (520, 0.7), (900, 0.3)], 4.0)
    x += noise(dur, 100, 900) * 0.4
    return x * env(n, 0.01, curve=2.2)


def squeal(dur, f0, f1):
    n = int(SR * dur)
    f = glide(f0, f1, dur, 0.5) * (1 + 0.02 * np.sin(np.linspace(0, dur * 2 * np.pi * 9.0, n)))
    x = osc(f, dur, "saw", 1.5)
    x = formants(x, [(1200, 1.0), (2600, 0.7), (3800, 0.3)], 7.0)
    x += noise(dur, 1500, 5000) * 0.25
    return x * env(n, 0.02, curve=1.5)


def yelp(dur, f0, f1):
    n = int(SR * dur)
    x = osc(glide(f0, f1, dur, 0.6), dur, "saw", 0.8)
    x = formants(x, [(900, 1.0), (1800, 0.6), (3000, 0.25)], 6.0)
    return x * env(n, 0.005, curve=2.5)


def growl(dur, f0):
    n = int(SR * dur)
    x = osc(glide(f0, f0 * 0.85, dur), dur, "pulse", 2.5)
    am = 0.5 + 0.5 * np.abs(np.sin(np.cumsum(np.full(n, 22.0) / SR) * np.pi))
    x = formants(x * am, [(350, 1.0), (800, 0.6), (1700, 0.2)], 3.5) + noise(dur, 150, 1200) * 0.5 * am
    return x * env(n, 0.06, curve=1.0)


def chitter(dur, rate, f):
    n = int(SR * dur)
    x = np.zeros(n)
    t = 0
    while t < n:
        k = int(SR * rng.uniform(0.004, 0.012))
        burst = noise(k / SR, f * 0.7, min(f * 1.6, SR / 2 - 100))
        burst = burst * np.exp(-np.linspace(0, 6, len(burst)))
        k = len(burst)
        x[t:t + k] += burst[: max(0, min(k, n - t))]
        t += int(SR / rate * rng.uniform(0.6, 1.4))
    x = formants(x, [(f, 1.0), (f * 1.9, 0.5)], 8.0) + x * 0.3
    return x * env(n, 0.01, curve=1.0)


def rasp(dur, f0, vowel=(700, 1150, 2600)):
    n = int(SR * dur)
    src = noise(dur) * 0.7 + osc(glide(f0, f0 * 0.75, dur), dur, "saw", 3.0) * 0.5
    rattle = 0.55 + 0.45 * np.abs(np.sin(np.cumsum(np.full(n, 31.0) / SR) * np.pi))
    x = formants(src * rattle, [(vowel[0], 1.0), (vowel[1], 0.7), (vowel[2], 0.3)], 5.0)
    return x * env(n, 0.04, curve=1.3)


def screech(dur, f0, f1):
    n = int(SR * dur)
    x = osc(glide(f0, f1, dur, 0.4), dur, "saw", 2.0) * 0.6 + noise(dur, 2000, 7000) * 0.5
    x = formants(x, [(2200, 1.0), (3500, 0.8), (5200, 0.3)], 5.0)
    return x * env(n, 0.01, curve=1.6)


def roar(dur, f0):
    n = int(SR * dur)
    x = osc(glide(f0 * 1.1, f0 * 0.8, dur), dur, "saw", 3.5) + noise(dur, 80, 1800) * 0.8
    x = formants(x, [(220, 1.0), (480, 0.9), (950, 0.5), (2100, 0.15)], 3.0)
    x = np.tanh(x * 2.5)
    return x * env(n, 0.05, curve=1.1)


def machine(dur, f0, f1, clank=True):
    n = int(SR * dur)
    x = osc(glide(f0, f1, dur, 0.5), dur, "pulse") * 0.5 + osc(glide(f0 * 2.01, f1 * 2.01, dur), dur, "sin") * 0.3
    if clank:
        k = int(SR * 0.09)
        c = noise(0.09, 1500, 6000)
        c = c * np.exp(-np.linspace(0, 9, len(c)))
        k = len(c)
        x[:k] += c * 2.0
    x += noise(dur, 3000, 8000) * 0.08
    return x * env(n, 0.005, curve=1.2)


def ringmod(x, f):
    return x * np.sin(2 * np.pi * f * np.arange(len(x)) / SR) * 0.6 + x * 0.4


VOICES = {
    "ox": {"hurt1": lambda: bellow(0.55, 140, 110), "hurt2": lambda: bellow(0.45, 160, 120, 1.0),
           "die": lambda: bellow(1.4, 125, 70, 1.2), "alert": lambda: bellow(1.0, 105, 95, 0.4)},
    "boar": {"hurt1": lambda: squeal(0.35, 700, 1050), "hurt2": lambda: grunt(0.25, 95),
             "die": lambda: np.concatenate([squeal(0.5, 900, 500), grunt(0.4, 70)]), "alert": lambda: grunt(0.5, 85)},
    "tusker": {"hurt1": lambda: squeal(0.4, 480, 760), "hurt2": lambda: grunt(0.3, 65),
               "die": lambda: np.concatenate([squeal(0.6, 600, 300), grunt(0.6, 50)]), "alert": lambda: roar(0.7, 75)},
    "hound": {"hurt1": lambda: yelp(0.18, 1100, 650), "hurt2": lambda: yelp(0.22, 950, 520),
              "die": lambda: np.concatenate([yelp(0.3, 900, 400), yelp(0.45, 600, 300) * 0.6]), "alert": lambda: growl(0.8, 85)},
    "stalker": {"hurt1": lambda: screech(0.3, 900, 1300), "hurt2": lambda: growl(0.35, 70),
                "die": lambda: screech(0.9, 1100, 500), "alert": lambda: growl(1.0, 60)},
    "scuttler": {"hurt1": lambda: chitter(0.25, 60, 3200), "hurt2": lambda: chitter(0.2, 90, 4000),
                 "die": lambda: chitter(0.7, 45, 2600), "alert": lambda: chitter(0.5, 35, 3000)},
    "radscorp": {"hurt1": lambda: chitter(0.35, 40, 1800) + rasp(0.35, 60) * 0.4, "hurt2": lambda: chitter(0.3, 55, 2200),
                 "die": lambda: chitter(1.0, 30, 1500) + rasp(1.0, 50) * 0.3, "alert": lambda: chitter(0.8, 25, 1600)},
    "vulture": {"hurt1": lambda: screech(0.25, 1400, 1900), "hurt2": lambda: screech(0.2, 1600, 1200),
                "die": lambda: screech(0.7, 1500, 600), "alert": lambda: screech(0.5, 1200, 1500)},
    "ghoul": {"hurt1": lambda: rasp(0.35, 110), "hurt2": lambda: rasp(0.3, 130, (500, 900, 2400)),
              "die": lambda: rasp(1.1, 90, (600, 1000, 2500)), "alert": lambda: rasp(0.9, 80, (450, 800, 2300))},
    "glowhusk": {"hurt1": lambda: ringmod(rasp(0.4, 100), 47), "hurt2": lambda: ringmod(rasp(0.3, 120, (500, 900, 2400)), 61),
                 "die": lambda: ringmod(rasp(1.2, 80), 39), "alert": lambda: ringmod(rasp(1.0, 70, (450, 800, 2300)), 33)},
    "brute": {"hurt1": lambda: roar(0.5, 85), "hurt2": lambda: roar(0.4, 100),
              "die": lambda: roar(1.5, 65), "alert": lambda: roar(1.1, 70)},
    "sentry": {"hurt1": lambda: machine(0.25, 900, 600), "hurt2": lambda: machine(0.2, 1200, 800),
               "die": lambda: machine(1.2, 600, 80, False), "alert": lambda: machine(0.6, 400, 1200, False)},
    "scavdrone": {"hurt1": lambda: machine(0.2, 1500, 1100), "hurt2": lambda: machine(0.18, 1800, 1300),
                  "die": lambda: machine(1.0, 1400, 120, False), "alert": lambda: machine(0.5, 900, 1800, False)},
}


# ---------------------------------------------------------------- build 66: hisses, rattles, snaps and clicks
# Ian: "snakes and scuttlers bark". A creature's attack and its bite used the dog's bark for every animal, and the snake
# had no voice at all (so it fell back to the bark too). Each now has an attack cry and a bite of its own.
def hiss(dur, lo=2600, hi=9000, swell=0.25):
    n = int(SR * dur)
    x = noise(dur, lo, min(hi, SR / 2 - 200))
    # a breathy rise and a long tail, with the slight flutter of air past a tongue
    e = env(n, swell, curve=1.4)
    flutter = 1.0 + 0.18 * np.sin(2 * np.pi * 23.0 * np.arange(n) / SR)
    return formants(x, [(4200, 1.0), (6500, 0.6)], 2.5) * e * flutter


def rattle(dur, rate=55.0):
    """a rattlesnake's buzz: dry clicks of the tail's segments, too fast to count"""
    n = int(SR * dur)
    x = np.zeros(n)
    t = 0
    while t < n:
        c = noise(0.004, 3000, 9500)
        c = c * np.exp(-np.linspace(0, 8, len(c)))
        k = min(len(c), n - t)
        x[t:t + k] += c[:k] * rng.uniform(0.6, 1.0)
        t += int(SR / (rate * rng.uniform(0.9, 1.1)))
    return x * env(n, 0.05, curve=0.6)


def snap(f=2400, dur=0.06):
    """a hard click: mandibles, a pincer, teeth meeting"""
    n = int(SR * dur)
    x = noise(dur, f * 0.5, min(f * 2.5, SR / 2 - 200)) * np.exp(-np.linspace(0, 12, n))
    return x + osc(f * 0.35, dur, "sin") * np.exp(-np.linspace(0, 18, n)) * 0.6


def snarl(dur, f0):
    n = int(SR * dur)
    x = growl(dur, f0) + noise(dur, 900, 3500) * env(n, 0.02, curve=1.5) * 0.6
    return x


def strike(dur=0.35):
    """a snake's strike: a sharp hiss cut off by the snap of the jaws"""
    h = hiss(dur * 0.8, 3000, 9500, 0.05)
    return np.concatenate([h, snap(1800, dur * 0.2)])


def chomp(f0=180):
    return np.concatenate([snap(1400, 0.05), grunt(0.12, f0) * 0.5])


VOICES["snake"] = {"hurt1": lambda: hiss(0.35, 2400, 8000, 0.02), "hurt2": lambda: hiss(0.25, 2800, 9000, 0.02),
                   "die": lambda: np.concatenate([hiss(0.6, 2200, 7000, 0.05), rattle(0.6, 40) * 0.5]),
                   "alert": lambda: rattle(1.2, 58) + hiss(1.2, 3000, 9000, 0.3) * 0.35,
                   "attack": lambda: strike(0.38), "bite": lambda: snap(1600, 0.08)}
VOICES["scuttler"]["attack"] = lambda: np.concatenate([chitter(0.18, 110, 3600), snap(3000, 0.05), snap(2600, 0.05)])
VOICES["scuttler"]["bite"] = lambda: np.concatenate([snap(2800, 0.05), snap(2400, 0.06)])
VOICES["radscorp"]["attack"] = lambda: np.concatenate([chitter(0.2, 60, 1900), snap(1500, 0.07)])
VOICES["radscorp"]["bite"] = lambda: snap(1300, 0.09) + rasp(0.09, 70) * 0.2
VOICES["hound"]["attack"] = lambda: snarl(0.35, 120)
VOICES["hound"]["bite"] = lambda: chomp(220)
VOICES["stalker"]["attack"] = lambda: np.concatenate([snarl(0.2, 80), screech(0.2, 1000, 1400)])
VOICES["stalker"]["bite"] = lambda: chomp(140)
VOICES["boar"]["attack"] = lambda: np.concatenate([grunt(0.14, 110), grunt(0.18, 95)])
VOICES["boar"]["bite"] = lambda: grunt(0.15, 120) + snap(900, 0.15) * 0.4
VOICES["tusker"]["attack"] = lambda: roar(0.45, 80)
VOICES["tusker"]["bite"] = lambda: grunt(0.2, 70) + snap(700, 0.2) * 0.4
VOICES["ox"]["attack"] = lambda: np.concatenate([noise(0.25, 200, 1400) * env(int(SR * 0.25), 0.02), bellow(0.3, 150, 120, 1.0)])
VOICES["ox"]["bite"] = lambda: grunt(0.2, 80)
VOICES["vulture"]["attack"] = lambda: screech(0.3, 1700, 1300)
VOICES["vulture"]["bite"] = lambda: snap(2000, 0.06) + screech(0.06, 1500, 1500) * 0.3

if __name__ == "__main__":
    out = os.path.join(sys.argv[1] if len(sys.argv) > 1 else ".", "sfx")
    for kind, vs in VOICES.items():
        for what, fn in vs.items():
            save(os.path.join(out, "c_%s_%s.wav" % (kind, what)), fn())
    print("wrote", sum(len(v) for v in VOICES.values()), "sounds")
