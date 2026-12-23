#!/usr/bin/env python3
# Build 101: bakes noise.gdshaderinc's gradient noise into a tiling picture (tex/gnoise.png), 128 of its cells a side,
# 16 pixels a cell: the same hash, the same curve, the lattice wrapped at 128. gn(p) is then texture(gfx_noise, p/128).
# And the sums of five octaves of each (tex/gfbm.png), 16 cells a side, 128 pixels a cell: each octave turned and
# 2.24 times finer by a whole-number matrix, so the sum still tiles. gfbm(p) is then one look at it.
#   python3 gnoise.py gnoise.png gfbm.png
import sys, numpy as np
from PIL import Image
N, C = 2048, 128
def fr(x): return x - np.floor(x)
def h2(ix, iy):
    ix, iy = ix % C, iy % C
    p = np.stack([fr(ix * .1031), fr(iy * .1030), fr(ix * .0973)], -1)
    yzx = np.stack([p[..., 1], p[..., 2], p[..., 0]], -1) + 33.33
    p = p + (p * yzx).sum(-1, keepdims=True)
    return fr((p[..., 0] + p[..., 1]) * p[..., 2]) * 2 - 1, fr((p[..., 0] + p[..., 2]) * p[..., 1]) * 2 - 1
g = (np.arange(N) + .5) * C / N
X, Y = np.meshgrid(g, g)
ix, iy = np.floor(X), np.floor(Y); fx, fy = X - ix, Y - iy
u, v = [t * t * t * (t * (t * 6 - 15) + 10) for t in (fx, fy)]
def d(ox, oy):
    a, b = h2(ix + ox, iy + oy); return a * (fx - ox) + b * (fy - oy)
n = ((d(0, 0) * (1 - u) + d(1, 0) * u) * (1 - v) + (d(0, 1) * (1 - u) + d(1, 1) * u) * v) * .75 + .5
print('range', n.min(), n.max(), 'mean', n.mean(), 'sd', n.std())
# the second channel: value noise (a random number at each corner, smoothed between), the clouds', skin's and water's
def h1(ix, iy):
    ix, iy = ix % C, iy % C
    p = np.stack([fr(ix * .1031), fr(iy * .1031), fr(ix * .1031)], -1)
    yzx = np.stack([p[..., 1], p[..., 2], p[..., 0]], -1) + 33.33
    p = p + (p * yzx).sum(-1, keepdims=True)
    return fr((p[..., 0] + p[..., 1]) * p[..., 2])
u, v = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
w = (h1(ix, iy) * (1 - u) + h1(ix + 1, iy) * u) * (1 - v) + (h1(ix, iy + 1) * (1 - u) + h1(ix + 1, iy + 1) * u) * v
print('value mean', w.mean(), 'sd', w.std())
b = lambda q: (q.clip(0, 1) * 255 + .5).astype(np.uint8)
Image.fromarray(np.stack([b(n), b(w)], -1), 'LA').save(sys.argv[1])

def grad(X, Y, W, o):
    ix, iy = np.floor(X), np.floor(Y); fx, fy = X - ix, Y - iy
    q = lambda t: t * t * t * (t * (t * 6 - 15) + 10)
    def d(a, b):
        jx, jy = (ix + a) % W + 37.0 * o, (iy + b) % W + 91.0 * o
        p = np.stack([fr(jx * .1031), fr(jy * .1030), fr(jx * .0973)], -1)
        yzx = np.stack([p[..., 1], p[..., 2], p[..., 0]], -1) + 33.33
        p = p + (p * yzx).sum(-1, keepdims=True)
        return (fr((p[..., 0] + p[..., 1]) * p[..., 2]) * 2 - 1) * (fx - a) + (fr((p[..., 0] + p[..., 2]) * p[..., 1]) * 2 - 1) * (fy - b)
    u, v = q(fx), q(fy)
    return ((d(0, 0) * (1 - u) + d(1, 0) * u) * (1 - v) + (d(0, 1) * (1 - u) + d(1, 1) * u) * v) * .75 + .5
def val(X, Y, W, o):
    ix, iy = np.floor(X), np.floor(Y); fx, fy = X - ix, Y - iy
    def d(a, b):
        jx, jy = (ix + a) % W + 53.0 * o, (iy + b) % W + 29.0 * o
        p = np.stack([fr(jx * .1031), fr(jy * .1031), fr(jx * .1031)], -1)
        yzx = np.stack([p[..., 1], p[..., 2], p[..., 0]], -1) + 33.33
        p = p + (p * yzx).sum(-1, keepdims=True)
        return fr((p[..., 0] + p[..., 1]) * p[..., 2])
    u, v = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
    return (d(0, 0) * (1 - u) + d(1, 0) * u) * (1 - v) + (d(0, 1) * (1 - u) + d(1, 1) * u) * v
W = 16
g = (np.arange(N) + .5) * W / N
X, Y = np.meshgrid(g, g)
F = 0; G = 0; a = .5; t = 0
for o in range(5):
    F = F + a * grad(X, Y, W, o); G = G + a * val(X, Y, W, o); t += a; a *= .5
    X, Y = 2 * X + Y + 3, -X + 2 * Y + 5
F /= t; G /= t
print('fbm mean', F.mean(), 'sd', F.std(), '| value fbm mean', G.mean(), 'sd', G.std())
Image.fromarray(np.stack([b(F), b(G)], -1), 'LA').save(sys.argv[2])
