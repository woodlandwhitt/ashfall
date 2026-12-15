# Meridian, 1923 (build 57): the city's sounds, made here so they need no licence. A steam whistle, the tram's bell,
# a motorcar's horn, hooves on cobbles, a locomotive standing and breathing. numpy only; ffmpeg writes the Ogg Vorbis.
#   python3 dreamgen.py GODOT_DIR/sfx
import os, subprocess, sys
import numpy as np

SR = 44100
OUT = sys.argv[1] if len(sys.argv) > 1 else "sfx"
rng = np.random.default_rng(1923)

def t_(sec):
    return np.arange(int(SR * sec)) / SR

def env(n, a, r):
    e = np.ones(n)
    na = max(1, int(SR * a))
    nr = max(1, int(SR * r))
    e[:na] = np.linspace(0, 1, na)
    e[-nr:] *= np.linspace(1, 0, nr)
    return e

def lowpass(x, fc):
    # one-pole, run twice
    a = np.exp(-2 * np.pi * fc / SR)
    for _ in range(2):
        y = np.empty_like(x)
        acc = 0.0
        for i in range(len(x)):
            acc = (1 - a) * x[i] + a * acc
            y[i] = acc
        x = y
    return x

def bandnoise(n, lo, hi):
    f = np.fft.rfft(rng.normal(0, 1, n))
    fr = np.fft.rfftfreq(n, 1 / SR)
    f[(fr < lo) | (fr > hi)] = 0
    y = np.fft.irfft(f, n)
    return y / (np.abs(y).max() + 1e-9)

def write(name, x, q=4):
    x = x / (np.abs(x).max() + 1e-9) * 0.89
    raw = (x * 32767).astype(np.int16).tobytes()
    p = os.path.join(OUT, name + ".ogg")
    subprocess.run(["ffmpeg", "-hide_banner", "-v", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "1", "-i", "-",
        "-c:a", "libvorbis", "-q:a", str(q), p], input=raw, check=True)
    print(name, round(len(x) / SR, 2), "s")

# a chime whistle: three pipes sounding a chord, reedy, with the breath of the steam under it; a short toot, a long one
def whistle_note(sec, base):
    t = t_(sec)
    x = np.zeros_like(t)
    vib = 1 + 0.004 * np.sin(2 * np.pi * 5.2 * t)
    for f, g in [(base, 1.0), (base * 1.26, 0.8), (base * 1.5, 0.7)]:
        ph = 2 * np.pi * f * np.cumsum(vib) / SR
        for h in range(1, 7):
            x += g * np.sin(ph * h) / h ** 1.3
    x *= env(len(t), 0.12, 0.35)
    x += bandnoise(len(t), 1500, 6000) * 0.12 * env(len(t), 0.05, 0.5)
    return x

w = np.concatenate([whistle_note(0.55, 330.0), np.zeros(int(SR * 0.18)), whistle_note(2.2, 330.0), np.zeros(int(SR * 0.4))])
write("d_whistle", w)

# the tram's bell, struck twice: a bell's partials, not a tone's
def ding(sec, f):
    t = t_(sec)
    x = np.zeros_like(t)
    for m, g, d in [(1.0, 1.0, 1.6), (2.76, 0.5, 2.4), (5.4, 0.3, 4.0), (8.93, 0.15, 6.0), (0.56, 0.3, 1.0)]:
        x += g * np.sin(2 * np.pi * f * m * t) * np.exp(-t * d)
    x[: int(SR * 0.004)] *= np.linspace(0, 1, int(SR * 0.004))
    return x
b = np.zeros(int(SR * 2.2))
for at in [0.0, 0.32]:
    s = ding(1.8, 1240.0)
    i = int(SR * at)
    b[i:i + len(s)] += s[: len(b) - i]
write("d_tram_bell", b)

# a motorcar's horn: the bulb kind, a honk with a little squeeze in it, twice
def honk(sec, f0, f1):
    t = t_(sec)
    f = np.linspace(f0, f1, len(t))
    ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.sign(np.sin(ph)) * 0.5 + np.sin(ph * 2) * 0.3 + np.sin(ph * 3) * 0.2
    x = lowpass(x, 2200.0)
    return x * env(len(t), 0.02, 0.06)
h = np.concatenate([honk(0.28, 380, 360), np.zeros(int(SR * 0.08)), honk(0.42, 370, 330), np.zeros(int(SR * 0.2))])
write("d_horn", h)

# hooves on cobbles: a walk, four beats a stride, looped
def clop(f):
    n = int(SR * 0.09)
    t = np.arange(n) / SR
    knock = np.sin(2 * np.pi * f * t) * np.exp(-t * 60)
    click = bandnoise(n, 1800, 7000) * np.exp(-t * 140) * 0.7
    return knock + click
loopn = int(SR * 2.0)
c = np.zeros(loopn)
for i, at in enumerate([0.0, 0.27, 0.5, 0.77, 1.0, 1.27, 1.5, 1.77]):
    s = clop(rng.uniform(260, 420)) * rng.uniform(0.6, 1.0)
    j = int(SR * at)
    c[j:j + len(s)] += s
write("d_clop", c)

# the engine standing at the platform: a slow breath of steam from the cocks and the safety valve
n = int(SR * 3.0)
t = np.arange(n) / SR
hiss = bandnoise(n, 900, 9000)
breath = 0.25 + 0.75 * np.clip(np.sin(2 * np.pi * t / 3.0) ** 2, 0, 1)
pant = np.zeros(n)
for at in [0.4, 1.9]:
    j = int(SR * at)
    m = int(SR * 0.5)
    pant[j:j + m] += bandnoise(m, 150, 1200) * np.exp(-np.arange(m) / SR * 7)
write("d_chuff", hiss * breath * 0.5 + pant)
