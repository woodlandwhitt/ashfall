#!/usr/bin/env python3
# (build 56: "the Pip picks up a radio") WMRD's records and the bandstand's band, made here from public-domain
# scores in music21's corpus (all published before 1929): Scott Joplin's "Maple Leaf Rag" (1899), Irving Berlin's
# "Alexander's Ragtime Band" (1911), Stephen Foster's "Jeanie with the Light Brown Hair" (1854), Lili'uokalani's
# "Aloha 'Oe" (1878), "The Butcher's March" from Ryan's Mammoth Collection (1883), and one tune of ours, "The Halcyon
# Waltz" (the lullaby on Addie's music box). Played by synthesised instruments (a slightly out-of-tune upright, a
# cornet, a trombone, a clarinet, a fiddle, a tuba, a banjo, a steel guitar and ukulele, brushes and a bass drum),
# then put through a gramophone: band-limited, a little saturated, wow and flutter, surface hiss and crackle.
#   pip install music21 scipy numpy; python3 tools/dream/music.py OUT_DIR   (writes OUT_DIR/*.ogg with ffmpeg)
import os, sys, subprocess, math
import numpy as np
from scipy import signal
from music21 import corpus, harmony, key as m21key, chord as m21chord, note as m21note

SR = 22050
OUT = sys.argv[1] if len(sys.argv) > 1 else "music"
RNG = np.random.default_rng(1923)

def mtof(m):
    return 440.0 * 2.0 ** ((m - 69) / 12.0)

def env_adsr(n, a, d, s, r, sr=SR):
    a = max(1, int(a * sr)); d = max(1, int(d * sr)); r = max(1, int(r * sr))
    e = np.full(n, s, dtype=np.float32)
    e[:min(a, n)] = np.linspace(0, 1, a)[:min(a, n)]
    if a < n:
        k = min(d, n - a)
        e[a:a + k] = np.linspace(1, s, d)[:k]
    if r < n:
        e[-r:] *= np.linspace(1, 0, r)
    return e

# ---------------------------------------------------------------- instruments: (freq, dur seconds, velocity 0..1) -> samples
def piano(f, dur, vel, detune=0.0045):
    n = int((dur + 1.2) * SR)
    t = np.arange(n) / SR
    out = np.zeros(n, np.float32)
    B = 0.00035
    for s, dt in ((1, -detune), (1, detune), (0.6, 0.0)):
        for k in range(1, 11):
            fk = k * f * (1 + dt) * math.sqrt(1 + B * k * k)
            if fk > SR * 0.45:
                break
            amp = s * (1.0 / k ** 1.15) * (0.5 + 0.5 * vel) ** (k * 0.25)
            out += (amp * np.sin(2 * np.pi * fk * t + RNG.random() * 6.28) * np.exp(-t * (0.9 + 0.55 * k + f / 900.0))).astype(np.float32)
    # the hammer
    h = int(0.006 * SR)
    out[:h] += (RNG.standard_normal(h) * np.linspace(0.25, 0, h) * vel).astype(np.float32)
    # the damper comes down at the note's end
    off = int(dur * SR)
    if off < n:
        out[off:] *= np.exp(-np.arange(n - off) / (0.07 * SR)).astype(np.float32)
    return out * 0.16 * vel

def bowed(f, dur, vel, harm=14, odd=False, vib=0.004, att=0.05, bright=1.0):
    n = int((dur + 0.12) * SR)
    t = np.arange(n) / SR
    vibr = 1 + vib * np.sin(2 * np.pi * 5.6 * t) * np.clip((t - 0.15) / 0.2, 0, 1)
    ph = 2 * np.pi * f * np.cumsum(vibr) / SR
    out = np.zeros(n, np.float32)
    for k in range(1, harm + 1):
        if odd and k % 2 == 0:
            continue
        if k * f > SR * 0.45:
            break
        out += (np.sin(k * ph) / k ** (1.0 / bright)).astype(np.float32)
    return out * env_adsr(n, att, 0.1, 0.8, 0.1) * 0.09 * vel

def fiddle(f, dur, vel):
    return bowed(f, dur, vel, 14, False, 0.005, 0.04, 1.1)

def clarinet(f, dur, vel):
    return bowed(f, dur, vel, 11, True, 0.002, 0.03, 1.3) * 1.2

def brass(f, dur, vel, bright=1.0):
    n = int((dur + 0.1) * SR)
    t = np.arange(n) / SR
    out = np.zeros(n, np.float32)
    # brighter as it sounds, and louder: a cornet's bloom
    bl = np.clip(t / 0.06, 0, 1) * (0.6 + 0.4 * vel) * bright
    vibr = 1 + 0.003 * np.sin(2 * np.pi * 5.2 * t) * np.clip((t - 0.25) / 0.2, 0, 1)
    ph = 2 * np.pi * f * np.cumsum(vibr) / SR
    for k in range(1, 12):
        if k * f > SR * 0.45:
            break
        out += (np.sin(k * ph) * (bl ** (k * 0.35)) / k ** 0.9).astype(np.float32)
    return out * env_adsr(n, 0.03, 0.08, 0.85, 0.07) * 0.075 * vel

def tuba(f, dur, vel):
    return brass(f, dur, vel, 0.7) * 1.6

def pluck(f, dur, vel, decay=0.996, bright=0.5):
    # Karplus-Strong
    n = int((dur + 0.6) * SR)
    p = max(2, int(SR / f))
    buf = (RNG.random(p) * 2 - 1).astype(np.float32)
    out = np.zeros(n, np.float32)
    idx = 0
    for i in range(n):
        v = buf[idx]
        out[i] = v
        nxt = buf[(idx + 1) % p]
        buf[idx] = decay * (bright * v + (1 - bright) * nxt) if True else 0
        idx = (idx + 1) % p
    return out * 0.12 * vel

def pluck_fast(f, dur, vel, decay=0.993):
    # a vectorised stand-in for the Karplus-Strong string (a banjo's twang, a ukulele's plunk): decaying harmonics with
    # a bright attack
    n = int((dur + 0.5) * SR)
    t = np.arange(n) / SR
    out = np.zeros(n, np.float32)
    for k in range(1, 9):
        if k * f > SR * 0.45:
            break
        out += (np.sin(2 * np.pi * k * f * t) * np.exp(-t * (3.0 + 2.2 * k)) / k).astype(np.float32)
    h = int(0.004 * SR)
    out[:h] += (RNG.standard_normal(h) * 0.3).astype(np.float32)
    return out * 0.13 * vel

def steel(f, dur, vel):
    # a Hawaiian steel guitar: a sliding, singing pluck, each note slid into from a little below
    n = int((dur + 0.4) * SR)
    t = np.arange(n) / SR
    glide = 1 - 0.035 * np.exp(-t / 0.06)
    vibr = 1 + 0.006 * np.sin(2 * np.pi * 6.0 * t) * np.clip((t - 0.2) / 0.3, 0, 1)
    ph = 2 * np.pi * f * np.cumsum(glide * vibr) / SR
    out = np.zeros(n, np.float32)
    for k in range(1, 8):
        out += (np.sin(k * ph) * np.exp(-t * (0.7 + 0.6 * k)) / k ** 1.2).astype(np.float32)
    return out * env_adsr(n, 0.015, 0.1, 0.9, 0.15) * 0.14 * vel

def musicbox(f, dur, vel):
    n = int(1.6 * SR)
    t = np.arange(n) / SR
    out = (np.sin(2 * np.pi * f * t) * np.exp(-t * 2.2) + 0.35 * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 9.0)
           + 0.15 * np.sin(2 * np.pi * f * 2.0 * t) * np.exp(-t * 4.0)).astype(np.float32)
    return out * 0.12 * vel

def noise_hit(dur, lp, hp, decay, vel):
    n = int(dur * SR)
    x = RNG.standard_normal(n).astype(np.float32)
    b, a = signal.butter(2, [hp / (SR / 2), lp / (SR / 2)], 'band')
    x = signal.lfilter(b, a, x).astype(np.float32)
    return x * np.exp(-np.arange(n) / (decay * SR)).astype(np.float32) * vel

def brush(vel):
    return noise_hit(0.22, 6000, 1500, 0.05, 0.06 * vel)

def kick(vel):
    n = int(0.35 * SR)
    t = np.arange(n) / SR
    return (np.sin(2 * np.pi * (55 + 60 * np.exp(-t * 30)) * t) * np.exp(-t * 9)).astype(np.float32) * 0.22 * vel

def cymbal(vel):
    return noise_hit(1.0, 9000, 4000, 0.3, 0.035 * vel)

# ---------------------------------------------------------------- scores to notes
def notes_of(part, transpose=0):
    out = []
    for n in part.flatten().stripTies().notes:
        if isinstance(n, harmony.ChordSymbol):
            continue
        ps = [p.midi for p in n.pitches] if isinstance(n, m21chord.Chord) else [n.pitch.midi]
        v = 0.75
        if n.volume is not None and n.volume.velocity:
            v = n.volume.velocity / 127.0
        for m in ps:
            out.append((float(n.offset), float(n.quarterLength), m + transpose, v))
    return out

def chords_of(score, total):
    cs = [(float(c.offset), [p.midi % 12 for p in c.pitches], c.root().midi % 12) for c in score.flatten().getElementsByClass(harmony.ChordSymbol)]
    out = []
    for i, (o, pcs, r) in enumerate(cs):
        e = cs[i + 1][0] if i + 1 < len(cs) else total
        out.append((o, e, pcs, r))
    return out

def guess_chords(melody, k, total, step):
    # a tune without chords: on each step (half a bar), the triad of I, IV, V7, vi, ii that holds most of the melody
    sc = k.getScale()
    degs = {1: 0.25, 5: 0.15, 4: 0.1, 6: 0.0, 2: -0.05}
    cands = []
    for d, bias in degs.items():
        root = sc.pitchFromDegree(d).midi % 12
        third = sc.pitchFromDegree((d + 1) % 7 + 1).midi % 12
        fifth = sc.pitchFromDegree((d + 3) % 7 + 1).midi % 12
        pcs = [root, third, fifth]
        if d == 5:
            pcs.append(sc.pitchFromDegree(4).midi % 12)
        cands.append((pcs, root, bias))
    out = []
    t = 0.0
    while t < total - 1e-6:
        w = {}
        for (o, d, m, v) in melody:
            ov = min(o + d, t + step) - max(o, t)
            if ov > 0:
                w[m % 12] = w.get(m % 12, 0) + ov * (1.5 if abs(o - t) < 1e-6 else 1.0)
        best = max(cands, key=lambda c: sum(w.get(p, 0) for p in c[0]) + c[2] * step)
        out.append((t, t + step, best[0], best[1]))
        t += step
    return out

def at(buf, x, i):
    if i < 0:
        x = x[-i:]
        i = 0
    if i >= len(buf):
        return
    m = min(len(x), len(buf) - i)
    buf[i:i + m] += x[:m]

# ---------------------------------------------------------------- arrangements
def render(events, total_s):
    # events: (start_s, dur_s, func, freq, vel) or (start_s, 'kick'/'brush'/'cym', vel)
    buf = np.zeros(int((total_s + 3) * SR), np.float32)
    for e in events:
        if e[1] == 'kick':
            at(buf, kick(e[2]), int(e[0] * SR))
        elif e[1] == 'brush':
            at(buf, brush(e[2]), int(e[0] * SR))
        elif e[1] == 'cym':
            at(buf, cymbal(e[2]), int(e[0] * SR))
        else:
            s, d, fn, f, v = e
            at(buf, fn(f, d, v), int(s * SR))
    return buf

def band(melody, chords, beats_per_bar, qpm, lead, total_q, waltz=False, stride=True, banjo=False, uke=False, drums=True, bass_fn=None,
         lead2=None, lead_oct=0, reps=1, piano_fill=True, swing=0.0, harmony_lead=None):
    spq = 60.0 / qpm
    ev = []
    tot = total_q * reps
    for rep in range(reps):
        base = rep * total_q
        ld = lead if (rep % 2 == 0 or lead2 is None) else lead2
        for (o, d, m, v) in melody:
            oo = o
            if swing and (o * 2) % 2 == 1:
                oo = o + swing
            ev.append(((base + oo) * spq, d * spq * 0.95, ld, mtof(m + lead_oct), 0.55 + 0.45 * v))
            if harmony_lead is not None:
                # a third below, in the key (near enough: the chord's nearest tone below)
                ch = [c for c in chords if c[0] <= o < c[1]]
                if ch:
                    pcs = ch[0][2]
                    hm = m - 1
                    while hm % 12 not in pcs and hm > m - 7:
                        hm -= 1
                    ev.append(((base + oo) * spq, d * spq * 0.95, harmony_lead, mtof(hm + lead_oct - 12), 0.45 + 0.4 * v))
        for (o, e, pcs, root) in chords:
            b = o
            while b < e - 1e-6:
                beat = int(round(b)) % beats_per_bar if not waltz else int(round(b)) % 3
                strong = beat == 0 or (beats_per_bar == 4 and beat == 2) or (beats_per_bar == 6 and beat == 3)
                t0 = (base + b) * spq
                bass_root = 36 + root if 36 + root >= 40 else 48 + root
                if waltz:
                    if beat == 0:
                        ev.append((t0, spq * 0.9, bass_fn or piano, mtof(bass_root), 0.7))
                    else:
                        for p in pcs[:3]:
                            ev.append((t0, spq * 0.6, piano, mtof(60 + p if 60 + p < 70 else 48 + p), 0.4))
                elif beats_per_bar == 6:
                    if beat in (0, 3):
                        ev.append((t0, spq * 0.9, bass_fn or piano, mtof(bass_root + (7 if beat == 3 else 0) - (12 if bass_root + 7 > 52 and beat == 3 else 0)), 0.7))
                        if drums:
                            ev.append((t0, 'kick', 0.8 if beat == 0 else 0.6))
                    if beat in (2, 5):
                        for p in pcs[:3]:
                            ev.append((t0, spq * 0.5, piano, mtof(60 + p if 60 + p < 70 else 48 + p), 0.38))
                        if drums:
                            ev.append((t0, 'brush', 0.9))
                else:
                    if strong:
                        alt = 7 if (beats_per_bar == 4 and beat == 2) or (beats_per_bar == 2 and int(round(b)) % 4 == 2) else 0
                        bn = bass_root + alt
                        if bn > 54:
                            bn -= 12
                        if stride:
                            ev.append((t0, spq * 0.85, piano, mtof(bn), 0.7))
                        if bass_fn:
                            ev.append((t0, spq * 0.85, bass_fn, mtof(bn - 12), 0.75))
                        if drums:
                            ev.append((t0, 'kick', 0.7))
                    else:
                        if stride:
                            for p in pcs[:4]:
                                ev.append((t0, spq * 0.5, piano, mtof(60 + p if 60 + p < 70 else 48 + p), 0.42))
                        if drums:
                            ev.append((t0, 'brush', 1.0))
                    if banjo:
                        for k, p in enumerate(pcs[:3]):
                            ev.append((t0 + spq * 0.5 + k * 0.012, spq * 0.4, pluck_fast, mtof(55 + p if 55 + p < 67 else 43 + p), 0.5))
                    if uke:
                        for k, p in enumerate(pcs[:4]):
                            ev.append((t0 + k * 0.018, spq * 0.4, pluck_fast, mtof(60 + p if 60 + p < 72 else 48 + p), 0.4))
                            ev.append((t0 + spq * 0.5 + k * 0.012, spq * 0.3, pluck_fast, mtof(60 + p if 60 + p < 72 else 48 + p), 0.28))
                b += 1.0
    return render(ev, tot * spq), tot * spq

# ---------------------------------------------------------------- the gramophone
def gramophone(x, wow=0.003, hiss=0.012, crackle=6.0, lo=220.0, hi=4200.0):
    x = x / (np.max(np.abs(x)) + 1e-9) * 0.8
    n = len(x)
    t = np.arange(n) / SR
    # wow and flutter: read the record at a slightly wandering speed
    rate = 1 + wow * np.sin(2 * np.pi * 0.55 * t) + wow * 0.3 * np.sin(2 * np.pi * 7.1 * t)
    pos = np.cumsum(rate)
    pos = pos[pos < n - 1]
    x = np.interp(pos, np.arange(n), x).astype(np.float32)
    b, a = signal.butter(2, [lo / (SR / 2), hi / (SR / 2)], 'band')
    x = signal.lfilter(b, a, x).astype(np.float32)
    x = np.tanh(x * 1.6) / np.tanh(1.6)
    m = len(x)
    h = RNG.standard_normal(m).astype(np.float32)
    bh, ah = signal.butter(2, [1200 / (SR / 2), 5000 / (SR / 2)], 'band')
    x += signal.lfilter(bh, ah, h).astype(np.float32) * hiss
    # crackle: little clicks, and every revolution (78 rpm) a soft tick
    clicks = RNG.random(m) < crackle / SR
    x[clicks] += (RNG.random(clicks.sum()) * 2 - 1).astype(np.float32) * 0.35
    rev = int(SR * 60 / 78)
    x[::rev] += 0.08
    fade = int(0.5 * SR)
    x[:fade] *= np.linspace(0, 1, fade)
    x[-fade:] *= np.linspace(1, 0, fade)
    return x / (np.max(np.abs(x)) + 1e-9) * 0.9

def plain(x):
    x = x / (np.max(np.abs(x)) + 1e-9) * 0.85
    fade = int(0.4 * SR)
    x[:fade] *= np.linspace(0, 1, fade)
    x[-fade:] *= np.linspace(1, 0, fade)
    return x

def write(name, x, q=3):
    os.makedirs(OUT, exist_ok=True)
    wav = os.path.join("/tmp", name + ".f32")
    x.astype(np.float32).tofile(wav)
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", wav, "-c:a", "libvorbis", "-q:a", str(q),
                    os.path.join(OUT, name + ".ogg")], check=True)
    os.remove(wav)
    print(name, "%.1f s" % (len(x) / SR))

# ---------------------------------------------------------------- the records
def maple_leaf():
    s = corpus.parse('joplin/maple_leaf_rag')
    try:
        s = s.expandRepeats()
    except Exception:
        pass
    qpm = 96.0
    spq = 60 / qpm
    ev = []
    for i, pt in enumerate(s.parts):
        for (o, d, m, v) in notes_of(pt):
            ev.append((o * spq, d * spq, lambda f, dd, vv: piano(f, dd, vv, 0.006), mtof(m), 0.6 + 0.3 * v + (0.1 if i == 0 else 0.0)))
    tot = float(s.highestTime) * spq
    return gramophone(render(ev, tot))

def alexander(brassband=False):
    s = corpus.parse('leadSheet/berlinAlexandersRagtime')
    total = float(s.highestTime)
    mel = notes_of(s.parts[0])
    ch = chords_of(s, total)
    if brassband:
        x, _ = band(mel, ch, 4, 118, brass, total, stride=False, bass_fn=tuba, drums=True, reps=2, harmony_lead=lambda f, d, v: brass(f, d, v, 0.8))
        return plain(x)
    x, _ = band(mel, ch, 4, 124, brass, total, stride=True, banjo=True, bass_fn=tuba, lead2=clarinet, reps=2, swing=0.08)
    return gramophone(x)

def jeanie():
    s = corpus.parse('leadSheet/fosterBrownHair')
    total = float(s.highestTime)
    x, _ = band(notes_of(s.parts[0]), chords_of(s, total), 4, 76, fiddle, total, stride=True, drums=False, reps=1)
    return gramophone(x, hiss=0.015)

def aloha():
    s = corpus.parse('liliuokalani/aloha_oe')
    total = float(s.highestTime)
    parts = list(s.parts)
    mel = notes_of(parts[0])
    # the harmony from the accompaniment's notes, a beat at a time
    k = s.analyze('key')
    acc = []
    for pt in parts[1:]:
        acc += notes_of(pt)
    chs = guess_chords(mel + acc, k, total, 2.0)
    x, _ = band(mel, chs, 4, 66, steel, total, stride=False, uke=True, drums=False, reps=2, bass_fn=lambda f, d, v: pluck_fast(f, d, v) * 1.4)
    return gramophone(x)

def butchers_march(brassband=True):
    s = corpus.parse('ryansMammoth/ButchersMarchJig')
    try:
        s = s.expandRepeats()
    except Exception:
        pass
    total = float(s.highestTime)
    mel = notes_of(s.parts[0])
    k = s.analyze('key')
    chs = guess_chords(mel, k, total, 1.5)
    if brassband:
        x, _ = band(mel, chs, 6, 200, brass, total, stride=False, bass_fn=tuba, drums=True, reps=3, harmony_lead=lambda f, d, v: brass(f, d, v, 0.8))
        return plain(x)
    x, _ = band(mel, chs, 6, 190, fiddle, total, stride=True, drums=True, reps=3)
    return gramophone(x)

# "The Halcyon Waltz": Otto Pell's tune for Addie's music box. A lullaby in D, slow enough to dance to: [degree-ish
# midi, beats] in 3/4, two eight-bar halves, the second answering the first
HALCYON = [(74, 2), (73, 1), (71, 2), (69, 1), (71, 3), (66, 3), (67, 2), (69, 1), (71, 2), (74, 1), (73, 6),
           (74, 2), (73, 1), (71, 2), (69, 1), (71, 3), (78, 3), (76, 2), (74, 1), (73, 2), (71, 1), (74, 6),
           (78, 2), (76, 1), (74, 2), (73, 1), (71, 3), (69, 3), (67, 2), (71, 1), (69, 2), (66, 1), (64, 6),
           (66, 2), (67, 1), (69, 2), (71, 1), (73, 3), (76, 3), (74, 2), (73, 1), (71, 2), (73, 1), (74, 6)]
HALCYON_CH = [(0, [2, 6, 9], 2), (6, [11, 2, 6], 11), (12, [7, 11, 2], 7), (18, [9, 1, 4, 7], 9), (24, [2, 6, 9], 2), (30, [11, 2, 6], 11),
              (36, [4, 7, 11], 4), (42, [9, 1, 4, 7], 9), (48, [11, 2, 6], 11), (54, [7, 11, 2], 7), (60, [4, 7, 11], 4), (66, [9, 1, 4], 9),
              (72, [7, 11, 2], 7), (78, [9, 1, 4, 7], 9), (84, [2, 6, 9], 2), (90, [2, 6, 9], 2)]
def halcyon(box=False):
    mel = []
    t = 0.0
    for m, d in HALCYON:
        mel.append((t, float(d), m, 0.7))
        t += d
    total = t
    ch = [(o, (HALCYON_CH[i + 1][0] if i + 1 < len(HALCYON_CH) else total), pcs, r) for i, (o, pcs, r) in enumerate(HALCYON_CH)]
    if box:
        spq = 60 / 72.0
        ev = [(o * spq, d * spq, musicbox, mtof(m + 12), 0.8) for (o, d, m, v) in mel]
        for (o, e, pcs, r) in ch:
            ev.append((o * spq, spq, musicbox, mtof(60 + r), 0.5))
        return plain(render(ev, total * spq))
    x, _ = band(mel, ch, 3, 84, lambda f, d, v: piano(f, d, v, 0.003), total, waltz=True, drums=False, reps=2)
    return gramophone(x, hiss=0.018, crackle=9.0)

if __name__ == "__main__":
    which = sys.argv[2:] or ["maple", "alexander", "jeanie", "aloha", "march", "halcyon", "band", "musicbox"]
    if "maple" in which: write("wmrd_maple_leaf_rag", maple_leaf())
    if "alexander" in which: write("wmrd_alexanders_ragtime_band", alexander())
    if "jeanie" in which: write("wmrd_jeanie", jeanie())
    if "aloha" in which: write("wmrd_aloha_oe", aloha())
    if "march" in which: write("wmrd_butchers_march", butchers_march(False))
    if "halcyon" in which: write("wmrd_halcyon_waltz", halcyon())
    if "band" in which:
        # the bandstand's set: the march, then Alexander's, as a brass band plays them on a Saturday in the park
        a = butchers_march(True)
        b = alexander(True)
        gap = np.zeros(int(2.5 * SR), np.float32)
        write("d_bandstand", np.concatenate([a, gap, b, gap]))
    if "musicbox" in which: write("d_musicbox", halcyon(True))
