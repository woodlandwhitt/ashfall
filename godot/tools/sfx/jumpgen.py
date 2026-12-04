#!/usr/bin/env python3
"""Build 30: jump and landing sounds, made from scratch (no samples), by the surface underfoot.

  jump_<surf><n>.wav   pushing off: the boot's scuff on the ground, the clothes and kit shifting
  land_<surf><n>.wav   coming down: two boots one after the other, the body's weight in them, the kit settling

surf: dirt (gravel and grit crunching under the sole), wood (a hollow floor's thump and the boards' knock),
stone (concrete: a short dead slap), metal (deck plate: a clank and its ring).

python3 tools/sfx/jumpgen.py godot/sfx
"""
import sys, os, wave
import numpy as np
from scipy.signal import butter, lfilter

SR = 22050
rng = np.random.default_rng(30)

def bp(x, lo, hi, order=2):
    b, a = butter(order, [lo / (SR / 2), min(hi / (SR / 2), 0.99)], btype='band')
    return lfilter(b, a, x)

def lp(x, f, order=2):
    b, a = butter(order, f / (SR / 2), btype='low')
    return lfilter(b, a, x)

def hp(x, f, order=2):
    b, a = butter(order, f / (SR / 2), btype='high')
    return lfilter(b, a, x)

def env(n, att, dec, curve=3.0):
    t = np.arange(n) / SR
    e = np.where(t < att, t / max(att, 1e-4), np.exp(-(t - att) / max(dec, 1e-4) * curve / 3.0))
    return e

def secs(s):
    return int(s * SR)

def thump(dur, f0, f1, dec, amp):
    """the body's weight: a low sine falling in pitch, gone in a moment"""
    n = secs(dur)
    t = np.arange(n) / SR
    f = f1 + (f0 - f1) * np.exp(-t / 0.03)
    ph = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(ph) * env(n, 0.002, dec) * amp

def crunch(dur, grains, lo, hi, amp, spread=1.0):
    """grit under a sole: many tiny clicks of stone on stone, packed close at first and thinning out"""
    n = secs(dur)
    x = np.zeros(n)
    for _ in range(grains):
        # most of the grains go off early, as the weight comes on
        at = int(min(n - 200, abs(rng.normal(0, 0.25 * spread)) * n))
        g = rng.uniform(0.2, 1.0)
        ln = rng.integers(30, 160)
        click = rng.normal(0, 1, ln) * np.exp(-np.arange(ln) / (ln / 4)) * g
        x[at:at + ln] += click[:max(0, min(ln, n - at))]
    x = bp(x, lo, hi)
    return x * amp

def scuff(dur, lo, hi, amp):
    """a sole dragged a little on the push-off: noise swept down as it slows"""
    n = secs(dur)
    x = rng.normal(0, 1, n)
    a = bp(x[: n // 2], lo * 1.3, hi)
    b = bp(x[n // 2:], lo, hi * 0.6)
    y = np.concatenate([a, b])
    e = np.sin(np.linspace(0, np.pi, n)) ** 1.5
    return y * e * amp

def modes(dur, freqs, decays, amp, strike=0.004):
    """struck plate or board: a handful of resonances, each dying at its own rate"""
    n = secs(dur)
    t = np.arange(n) / SR
    y = np.zeros(n)
    for f, d in zip(freqs, decays):
        y += np.sin(2 * np.pi * f * t + rng.uniform(0, 6.28)) * np.exp(-t / d) * rng.uniform(0.6, 1.0)
    hit = rng.normal(0, 1, n) * np.exp(-t / strike)
    return (y * 0.6 + bp(hit, 800, 6000) * 0.5) * amp

def kit(dur, amp):
    """the kit on you settling: a strap's creak of cloth, a buckle, the gun's sling swivel"""
    n = secs(dur)
    y = np.zeros(n)
    cloth = bp(rng.normal(0, 1, n), 900, 5000) * env(n, 0.03, 0.12) * 0.35
    y += cloth
    for _ in range(rng.integers(2, 4)):
        at = secs(rng.uniform(0.01, dur * 0.5))
        ln = secs(0.05)
        t = np.arange(ln) / SR
        f = rng.uniform(2600, 4800)
        j = np.sin(2 * np.pi * f * t) * np.exp(-t / 0.012) + np.sin(2 * np.pi * f * 1.47 * t) * np.exp(-t / 0.008) * 0.6
        y[at:at + ln] += j[: max(0, min(ln, n - at))] * rng.uniform(0.15, 0.35)
    return y * amp

def mix(*xs):
    n = max(len(x) for x in xs)
    y = np.zeros(n)
    for x in xs:
        y[:len(x)] += x
    return y

def place(buf, x, at):
    i = secs(at)
    m = min(len(x), len(buf) - i)
    if m > 0:
        buf[i:i + m] += x[:m]

def boot(surf, weight):
    """one boot coming down on the surface, weight 0..1"""
    if surf == 'dirt':
        return mix(thump(0.16, 110, 55, 0.05, 0.55 * weight), crunch(0.22, int(60 + 80 * weight), 1400, 7000, 1.1 * (0.6 + weight * 0.5)),
            lp(rng.normal(0, 1, secs(0.12)) * env(secs(0.12), 0.002, 0.03), 900) * 0.35 * weight)
    if surf == 'wood':
        return mix(thump(0.2, 140, 80, 0.06, 0.6 * weight), modes(0.22, [190, 310, 520, 880], [0.06, 0.05, 0.03, 0.02], 0.35 * (0.5 + weight)),
            crunch(0.06, 10, 2500, 7000, 0.25))
    if surf == 'metal':
        return mix(thump(0.15, 120, 70, 0.04, 0.45 * weight), modes(0.5, [410, 980, 1530, 2470, 3320], [0.18, 0.12, 0.09, 0.06, 0.04], 0.28 * (0.5 + weight), 0.003))
    # stone / concrete: dead and short, a slap of rubber and a little grit
    return mix(thump(0.12, 130, 70, 0.035, 0.55 * weight), bp(rng.normal(0, 1, secs(0.08)) * env(secs(0.08), 0.001, 0.015), 600, 4000) * 0.6,
        crunch(0.1, 18, 3000, 8000, 0.35))

def norm(y, peak):
    y = hp(y, 40)
    m = np.max(np.abs(y)) + 1e-9
    y = y / m * peak
    # a few ms fade at each end
    f = secs(0.004)
    y[:f] *= np.linspace(0, 1, f)
    y[-f * 4:] *= np.linspace(1, 0, f * 4)
    return y

def jump(surf):
    n = secs(0.45)
    y = np.zeros(n)
    # the push: weight into the ground, then the sole leaving it
    if surf == 'dirt':
        place(y, mix(crunch(0.14, 40, 1500, 7500, 0.9), thump(0.1, 90, 60, 0.04, 0.25)), 0.0)
        place(y, scuff(0.16, 1200, 6000, 0.35), 0.04)
    elif surf == 'metal':
        place(y, mix(modes(0.3, [430, 1010, 1610, 2550], [0.12, 0.09, 0.06, 0.04], 0.16, 0.003), thump(0.1, 100, 60, 0.03, 0.2)), 0.0)
        place(y, scuff(0.1, 2000, 7000, 0.12), 0.05)
    elif surf == 'wood':
        place(y, mix(modes(0.16, [200, 330, 560], [0.05, 0.04, 0.025], 0.2), thump(0.12, 120, 70, 0.04, 0.3)), 0.0)
        place(y, scuff(0.12, 1500, 6000, 0.14), 0.05)
    else:
        place(y, mix(thump(0.1, 110, 70, 0.03, 0.3), crunch(0.08, 14, 3000, 8000, 0.3)), 0.0)
        place(y, scuff(0.13, 1500, 7000, 0.2), 0.04)
    place(y, kit(0.3, 0.5), 0.05)
    return norm(y, 0.55)

def land(surf, heavy):
    n = secs(0.7)
    y = np.zeros(n)
    w = 0.7 + 0.3 * heavy
    # the two boots a few hundredths apart, the first a little harder
    gap = rng.uniform(0.025, 0.055)
    place(y, boot(surf, w), 0.0)
    place(y, boot(surf, w * 0.75), gap)
    place(y, kit(0.4, 0.7 + 0.4 * heavy), 0.02)
    # a knee taking it: the cloth stretched, a breath of effort when it's a big drop (no voice: just air)
    if heavy > 0.5:
        place(y, bp(rng.normal(0, 1, secs(0.25)), 300, 1800) * env(secs(0.25), 0.03, 0.08) * 0.12, 0.08)
    return norm(y, 0.7 + 0.2 * heavy)

def write(path, y):
    d = (np.clip(y, -1, 1) * 32767).astype(np.int16)
    with wave.open(path, 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(d.tobytes())

if __name__ == '__main__':
    out = sys.argv[1] if len(sys.argv) > 1 else 'sfx'
    os.makedirs(out, exist_ok=True)
    for surf in ['dirt', 'wood', 'stone', 'metal']:
        for i in range(2):
            write(os.path.join(out, 'jump_%s%d.wav' % (surf, i + 1)), jump(surf))
        for i in range(3):
            write(os.path.join(out, 'land_%s%d.wav' % (surf, i + 1)), land(surf, 0.25 * i))
        write(os.path.join(out, 'land_%sh.wav' % surf), land(surf, 1.0))
    print('ok')
