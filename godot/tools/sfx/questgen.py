#!/usr/bin/env python3
"""Quest stingers for Ashfall: Meridian (build 32), made from scratch.

A worn steel-string guitar plucked (Karplus-Strong), a touch of slide, a low drone under it, heard through a little
spring reverb and a band-limited "old radio" colour, with a breath of tape hiss. Three cues:

  q_new.wav       a new quest: a rising open-fifth figure, D A d, the last note let ring with a slide up into it
  q_update.wav    a quest moves on: two soft notes, A then d
  q_done.wav      a quest finished: D F# A d, ringing out over the drone

Usage: python3 questgen.py OUTDIR
"""
import sys, os
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, lfilter

SR = 44100
rng = np.random.default_rng(32)


def ks(freq, dur, bright=0.5, decay=0.996, slide_from=None, slide_t=0.06):
    """Karplus-Strong pluck; optional slide from another pitch over slide_t seconds."""
    n = int(dur * SR)
    p0 = SR / (slide_from or freq)
    p1 = SR / freq
    P = int(p0) + 2
    burst = rng.uniform(-1, 1, P)
    # a darker pick: smooth the burst
    for _ in range(int((1 - bright) * 4) + 1):
        burst = 0.5 * (burst + np.roll(burst, 1))
    y = np.zeros(n + P)
    y[:P] = burst
    for i in range(P, n + P):
        t = (i - P) / SR
        per = p1 if not slide_from or t > slide_t else p0 + (p1 - p0) * (t / slide_t)
        r = i - per
        r0 = int(r)
        fr = r - r0
        s0 = y[r0] * (1 - fr) + y[r0 + 1] * fr if r0 + 1 < i else y[r0]
        s1 = y[r0 - 1] * (1 - fr) + y[r0] * fr
        y[i] = decay * 0.5 * (s0 + s1)
    return y[P:]


def bandpass(x, lo, hi, order=2):
    b, a = butter(order, [lo / (SR / 2), hi / (SR / 2)], btype="band")
    return lfilter(b, a, x)


def spring(x, wet=0.28):
    """A small spring reverb: a few dispersive comb taps with a metallic flutter."""
    y = np.copy(x)
    for d, g in [(0.029, 0.5), (0.037, 0.42), (0.043, 0.35), (0.061, 0.28), (0.079, 0.2)]:
        k = int(d * SR)
        fb = np.zeros(len(x) + k * 8)
        fb[:len(x)] += x
        for i in range(k, len(fb)):
            fb[i] += g * fb[i - k]
        y += wet * fb[:len(x)] * 0.35
    return y


def drone(freq, dur, vol=0.12):
    t = np.arange(int(dur * SR)) / SR
    env = np.minimum(1.0, t / 0.25) * np.exp(-t * 1.1)
    s = np.sin(2 * np.pi * freq * t) + 0.35 * np.sin(2 * np.pi * freq * 2.003 * t) + 0.12 * np.sin(2 * np.pi * freq * 3.01 * t)
    return vol * env * s


def mix(notes, dur, drone_f=None, drone_v=0.1):
    out = np.zeros(int(dur * SR))
    for (t0, f, v, kw) in notes:
        s = ks(f, dur - t0, **kw) * v
        i0 = int(t0 * SR)
        out[i0:i0 + len(s)] += s[:len(out) - i0]
    if drone_f:
        out += drone(drone_f, dur, drone_v)
    return out


def finish(x, path, tail=0.0):
    b, a = butter(2, 45 / (SR / 2), btype="high")
    x = lfilter(b, a, x)
    x = spring(x)
    # the old-radio colour, a little of it, and tape hiss under all of it
    radio = bandpass(x, 300, 3800)
    x = 0.7 * x + 0.45 * radio
    hiss = bandpass(rng.normal(0, 1, len(x)), 2000, 9000) * 0.006
    x = x + hiss * np.minimum(1, np.arange(len(x)) / (0.05 * SR))
    # fade the end
    f = int(0.35 * SR)
    x[-f:] *= np.linspace(1, 0, f) ** 2
    x = np.tanh(x * 1.6) / np.tanh(1.6)
    x = x / max(1e-6, np.max(np.abs(x))) * 0.8
    wavfile.write(path, SR, (x * 32767).astype(np.int16))


D3, Fs3, A3, D4, Fs4, A4 = 146.83, 185.0, 220.0, 293.66, 369.99, 440.0

if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(out, exist_ok=True)
    # new quest: D, A, then a slide up into the octave d, let ring
    finish(mix([(0.0, D3, 0.9, {"bright": 0.6}), (0.16, A3, 0.8, {"bright": 0.55}),
                (0.34, D4, 0.95, {"bright": 0.7, "slide_from": 277.18, "slide_t": 0.09, "decay": 0.998})],
               2.0, drone_f=73.42, drone_v=0.035), os.path.join(out, "q_new.wav"))
    # update: two soft notes
    finish(mix([(0.0, A3, 0.6, {"bright": 0.4}), (0.14, D4, 0.55, {"bright": 0.4, "decay": 0.997})],
               1.1), os.path.join(out, "q_update.wav"))
    # done: D F# A d over the drone, the top note with a slide
    finish(mix([(0.0, D3, 0.85, {"bright": 0.6}), (0.13, Fs3, 0.75, {"bright": 0.6}), (0.26, A3, 0.8, {"bright": 0.6}),
                (0.42, D4, 0.95, {"bright": 0.75, "decay": 0.9985, "slide_from": 277.18, "slide_t": 0.07}),
                (0.42, Fs4, 0.35, {"bright": 0.5, "decay": 0.998})],
               2.6, drone_f=73.42, drone_v=0.045), os.path.join(out, "q_done.wav"))
    print("ok")
