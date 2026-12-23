#!/usr/bin/env python3
"""1923's harbour (build 107), made from scratch: usage python3 harbour.py OUTDIR
  d_ship  the Constance's whistle: two reeds a fifth and a bit apart, breath in them, and the city giving it back
  d_noon  the clock tower: one stroke of a big bell, its partials a bell's and not a scale's, beating slowly
  d_lap   water under the wharf, 14 s, a loop: slaps and gurgles, never the same two together
  d_gull1, d_gull2  gulls
"""
import sys, os, subprocess, io
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
from scipy.io import wavfile
SR = 44100; r = np.random.default_rng(107)
def bp(x, lo, hi, o=2): return sosfilt(butter(o, [lo/(SR/2), min(hi/(SR/2), .99)], 'band', output='sos'), x)
def lp(x, f, o=2): return sosfilt(butter(o, f/(SR/2), 'low', output='sos'), x)
def T(d): return np.arange(int(d*SR))/SR
def room(x, d, bright, wet, pre=0.0):
    n = int(d*SR); L = []
    for c in range(2):
        t = np.arange(n)/SR; h = r.standard_normal(n)*np.exp(-6.9*t/d); h = lp(h, bright)
        for k in range(5): h[int(SR*(0.04+pre+r.random()*.5))] += r.uniform(6, 14)*.6**k
        L.append(fftconvolve(x, h/np.sqrt((h**2).sum()))[:len(x)+n])
    dry = np.pad(x, (0, n)); L = [np.pad(q, (0, len(dry)))[:len(dry)] for q in L]; return np.stack([dry*(1-wet)+q*wet for q in L], 1)
def save(name, x, ch2=True):
    x = x/np.abs(x).max()*.89; b = io.BytesIO(); wavfile.write(b, SR, (x*32767).astype(np.int16))
    subprocess.run(['ffmpeg','-loglevel','error','-y','-i','pipe:0','-c:a','libvorbis','-q:a','5',os.path.join(sys.argv[1], name+'.ogg')], input=b.getvalue(), check=True)
# ---- the whistle
def whistle(d):
    t = T(d); e = np.clip(t/.35, 0, 1)**1.5*np.clip((d-t)/.45, 0, 1); y = np.zeros_like(t)
    for f0, a in ((87.3, 1.0), (131.6, .8), (174.9, .35)):
        sag = 1 - .05*np.exp(-t/.12) - .02*np.clip((t-(d-.4))/.4, 0, 1); ph = 2*np.pi*np.cumsum(f0*sag*(1+.0025*np.sin(2*np.pi*4.3*t+f0)))/SR
        for h in range(1, 13): y += a*np.sin(h*ph+r.random()*6)*(1/h**1.05)*(1.25 if h % 2 else .8)
    br = bp(r.standard_normal(len(t)), 300, 3200)*.55 + bp(r.standard_normal(len(t)), 60, 260)*.5
    y = np.tanh(y*.55)*1.0 + br*(.5+.5*np.clip(y, 0, 1)); return lp(y*e, 2600)
save('d_ship', room(whistle(4.6), 4.2, 1500, .42, .1))
# ---- the bell
t = T(9.0); y = np.zeros_like(t); f = 98.0
for k, a, d in ((.5, .55, 9), (1, 1, 6.5), (1.19, .75, 5), (1.5, .4, 4), (2, .85, 4.2), (2.52, .35, 2.4), (2.67, .3, 2.2), (3.01, .45, 1.9), (4.1, .32, 1.2), (5.4, .24, .8), (6.8, .16, .5), (8.2, .1, .3)):
    for det in (-.35, .4): y += a*np.sin(2*np.pi*(f*k+det)*t+r.random()*6)*np.exp(-t/d*2.6)*.5
y += bp(r.standard_normal(len(t)), 900, 5000)*np.exp(-t/.018)*1.3; y *= np.clip(t/.002, 0, 1)
save('d_noon', room(y, 5.0, 2200, .3, .05))
# ---- the water: gulps (a rising blip each, a bubble), slaps (a burst of filtered noise), and the wash under them
D = 14.0; n = int(D*SR); out = np.zeros((n, 2))
def add(x, at, pan, g):
    i = (int(at*SR)+np.arange(len(x))) % n; out[i, 0] += x*g*np.cos(pan*np.pi/2); out[i, 1] += x*g*np.sin(pan*np.pi/2)
for k in range(150):
    d = r.uniform(.03, .11); t = T(d); f0 = r.uniform(220, 900); add(np.sin(2*np.pi*(f0*t+f0*r.uniform(1.5, 5)*t*t))*np.exp(-t/d*4)*np.clip(t/.003, 0, 1), r.random()*D, r.random(), r.uniform(.05, .3)*min(1, 350/f0))
for k in range(17):
    d = r.uniform(.35, .9); t = T(d); x = bp(r.standard_normal(len(t)), r.uniform(150, 350), r.uniform(1100, 2600))*np.clip(t/r.uniform(.02, .09), 0, 1)*np.exp(-t/d*3.6); add(x, k*D/17+r.uniform(-.3, .3), r.uniform(.15, .85), r.uniform(.35, .85))
for c in range(2):
    w = bp(np.tile(r.standard_normal(n), 2), 90, 900)[n//2:n//2+n]; X = np.fft.rfft(r.standard_normal(n)); fr = np.fft.rfftfreq(n, 1/SR); X *= (fr > 90)*(fr < 1400)/np.maximum(fr, 90)**.8; w = np.fft.irfft(X, n); w /= w.std()
    tt = np.arange(n)/n; out[:, c] += w*.05*(1+.6*np.sin(2*np.pi*(3*tt+c*.2))+.4*np.sin(2*np.pi*(7*tt+c*.5)))
save('d_lap', out)
# ---- gulls: a cry that breaks upward and falls, three or four of them running together
def gull(n_, f, sp):
    y = np.zeros(int(SR*(n_*sp+.6)))
    for k in range(n_):
        d = r.uniform(.24, .42) if k else .55; t = T(d); u = t/d; fr = f*(1+.35*np.sin(np.pi*np.clip(u*1.25, 0, 1))**1.4-.25*u)*(1-.03*k); ph = 2*np.pi*np.cumsum(fr)/SR
        x = sum(np.sin(h*ph)*a for h, a in ((1, .5), (2, 1), (3, .7), (4, .35), (5, .2)))*(1+.4*np.sin(2*np.pi*63*t)); x *= np.clip(t/.03, 0, 1)*np.clip((d-t)/.09, 0, 1)*(.75+.25*r.random()); i = int(k*sp*SR); y[i:i+len(x)] += x
    return bp(y, 700, 6500)
save('d_gull1', room(gull(5, 760, .36), 1.6, 3000, .3)); save('d_gull2', room(gull(3, 880, .5), 1.6, 3000, .35))
