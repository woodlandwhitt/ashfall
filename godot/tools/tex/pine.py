#!/usr/bin/env python3
"""Build 105: the pines' pictures (tex/pine.png, 1024 square): above, two boughs seen from over them, their stem running
left to right; below, four whole trees from the side, for the ones far off and the heart of the near ones. Drawn needle
by needle, in greys-green: each tree's own colour is the mesh's. OUT"""
import sys, math, random, numpy as np, cv2, cairocffi as c
S = 1024; sf = c.ImageSurface(c.FORMAT_ARGB32, S, S); g = c.Context(sf); random.seed(5); g.set_line_cap(c.LINE_CAP_ROUND)
def ln(x0, y0, x1, y1, w, col): g.set_source_rgba(*col, 1); g.set_line_width(w); g.move_to(x0, y0); g.line_to(x1, y1); g.stroke()
def needle_col(l): k = random.uniform(0.78, 1.18) * l; return (min(1, 0.55 * k), min(1, 0.66 * k), min(1, 0.42 * k))
def twig(x0, y0, a, L, w, l):
	x1, y1 = x0 + math.cos(a) * L, y0 + math.sin(a) * L; ln(x0, y0, x1, y1, w, (0.34 * l, 0.27 * l, 0.2 * l)); n = int(L / 2.1)
	for i in range(n):
		f = i / max(1, n - 1); px, py = x0 + (x1 - x0) * f, y0 + (y1 - y0) * f; nl = random.uniform(11, 17) * (1 - f * 0.35)
		for s in (-1, 1):
			b = a + s * random.uniform(0.55, 1.0); ln(px, py, px + math.cos(b) * nl, py + math.sin(b) * nl, 1.9, needle_col(l * random.uniform(0.75, 1.15)))
for v in range(2):
	ox, oy = v * 512, 0; g.save(); g.rectangle(ox + 2, oy + 2, 508, 508); g.clip(); cy = oy + 256
	for layer, l in ((0, 0.5), (1, 0.78), (2, 1.0)):
		N = 17
		for i in range(N):
			f = (i + 0.5 * (layer % 2)) / N; x = ox + 14 + f * 455; w = 200 * (math.sin(min(1, f * 1.5 + 0.18) * math.pi * 0.5) if f < 0.4 else 1 - (f - 0.4) / 0.6 * 0.9) * [1.0, 0.86, 0.66][layer]
			for s in (-1, 1):
				if random.random() < 0.08: continue
				a = s * random.uniform(0.75, 1.02) * (1 - 0.3 * f); twig(x, cy, a, w * random.uniform(0.78, 1.1), 3.2, l)
	twig(ox + 6, cy, random.uniform(-0.03, 0.03), 488, 7, 0.95); g.restore()
for v in range(4):
	ox, oy = v * 256, 512; g.save(); g.rectangle(ox + 1, oy + 1, 254, 511); g.clip(); cx = ox + 128
	base, wide, drop, gaps = [(0.9, 114, 0.34, 0.0), (0.95, 88, 0.5, 0.0), (0.66, 122, 0.14, 0.05), (0.84, 106, 0.36, 0.2)][v]
	ln(cx, oy + 511, cx, oy + 20, 7, (0.3, 0.24, 0.18)); B = []
	n = [230, 280, 150, 130][v]
	for i in range(n):
		f = (i + random.random()) / n; y = oy + 14 + f * 498 * base; r = wide * (f ** 0.82) * random.uniform(0.62, 1.08) * (1 if v != 2 else (0.75 + 0.35 * math.sin(f * math.pi))); B.append((random.random(), y, r + 5, random.choice((-1, 1)), f))
	B.sort()
	for z, y, r, s, f in B:
		if random.random() < gaps: continue
		l = 0.42 + 0.62 * z; r *= 0.55 + 0.5 * (1 - z * 0.45); m = max(5, int(r / 3)); px, py = cx, y
		for j in range(m):
			u = (j + 1) / m; x = cx + s * r * u; yy = y + drop * r * (u ** 1.6) - 0.10 * r * u * max(0, u - 0.7) * 2; ln(px, py, x, yy, 2.2, (0.3 * l, 0.25 * l, 0.18 * l)); px, py = x, yy
			for q in range(4):
				a = math.pi * 0.5 + random.uniform(-1.25, 1.25) - s * 0.5; nl = random.uniform(7, 15) * (1.15 - 0.4 * u); ln(x, yy, x + math.cos(a) * nl, yy + math.sin(a) * nl, 1.5, needle_col(l * (0.75 + 0.35 * u)))
	g.restore()
sf.write_to_png('/tmp/_pine.png')
a = cv2.imread('/tmp/_pine.png', -1).astype(np.float32) / 255; al = a[..., 3]; m = (al > 0.35).astype(np.float32); k = a[..., :3] / np.maximum(al, 0.35)[..., None]; w = m.copy()
for r in (1.2, 3, 8, 30, 120):
	n = cv2.GaussianBlur(a[..., :3] * m[..., None], (0, 0), r); d = cv2.GaussianBlur(al * m, (0, 0), r); f = n / np.maximum(d, 1e-5)[..., None]; q = (w < 0.5) & (d > 0.004); k[q] = f[q]; w[q] = 1
cv2.imwrite(sys.argv[1], (np.clip(np.concatenate([k, al[..., None]], 2), 0, 1) * 255).astype(np.uint8))
