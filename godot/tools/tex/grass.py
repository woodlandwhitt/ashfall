#!/usr/bin/env python3
"""Build 105: dry grass, drawn blade by blade: four tufts in one picture (tex/grass.png, 1024 square, two by two), each a
clump of old bleached stalks, some bent over, some broken, a few with seed heads. OUT"""
import sys, math, random, cairocffi as c
S = 1024; H = 512; sf = c.ImageSurface(c.FORMAT_ARGB32, S, S); g = c.Context(sf); random.seed(11); g.set_line_cap(c.LINE_CAP_ROUND)
for t in range(4):
	ox, oy = (t % 2) * H, (t // 2) * H; g.save(); g.rectangle(ox + 3, oy + 3, H - 6, H - 3); g.clip()
	n = [120, 90, 150, 70][t]; blades = []
	for i in range(n):
		r = random.gauss(0, 1); x0 = ox + H / 2 + r * [34, 26, 60, 22][t]; h = H * random.uniform(0.3, 0.97) * [1.0, 1.0, 0.62, 0.9][t] * (1 - min(0.5, abs(r) * 0.13)); lean = r * 0.22 + random.gauss(0, 0.22); blades.append((h, x0, lean))
	blades.sort(key=lambda b: -b[0])
	for h, x0, lean in blades:
		y0 = oy + H - 2; x1 = x0 + math.sin(lean) * h; droop = random.random() ** 2 * 0.35 * h; y1 = y0 - math.cos(lean) * h + droop
		cx, cy = x0 + math.sin(lean * 0.3) * h * 0.6, y0 - h * 0.62; f = random.random()
		a = [(0.50, 0.41, 0.24), (0.62, 0.53, 0.34), (0.40, 0.33, 0.20), (0.56, 0.50, 0.36), (0.44, 0.42, 0.24)][random.randrange(5)]; k = random.uniform(0.72, 1.12)
		w0 = random.uniform(2.4, 5.6); m = 16; pr = None
		for j in range(m + 1):
			u = j / m; x = (1 - u) ** 2 * x0 + 2 * u * (1 - u) * cx + u * u * x1; y = (1 - u) ** 2 * y0 + 2 * u * (1 - u) * cy + u * u * y1
			if pr:
				sh = k * (0.34 + 0.66 * min(1, u * 1.9)); g.set_source_rgba(a[0] * sh, a[1] * sh, a[2] * sh, 1); g.set_line_width(max(1.5, w0 * (1 - u * 0.75))); g.move_to(*pr); g.line_to(x, y); g.stroke()
				# the lit edge of the blade
				g.set_source_rgba(min(1, a[0] * sh * 1.35), min(1, a[1] * sh * 1.33), min(1, a[2] * sh * 1.25), 0.8); g.set_line_width(max(0.7, w0 * 0.3 * (1 - u))); g.move_to(pr[0] - w0 * 0.22 * (1 - u), pr[1]); g.line_to(x - w0 * 0.22 * (1 - u), y); g.stroke()
			pr = (x, y)
		if f > 0.86 and h > H * 0.5:
			for q in range(14):
				g.set_source_rgba(a[0] * 0.95, a[1] * 0.85, a[2] * 0.7, 1); g.set_line_width(2.6); d = q * 3.0; px, py = x1 - math.sin(lean) * d, y1 + math.cos(lean) * d; s = (1 if q % 2 else -1) * (3 + 3 * math.sin(q / 14 * math.pi)); g.move_to(px, py); g.line_to(px + s, py - 5); g.stroke()
	g.restore()
sf.write_to_png('/tmp/_grass.png')
import numpy as np, cv2
a = cv2.imread('/tmp/_grass.png', -1).astype(np.float32) / 255; al = a[..., 3:4]
# the colour carried out past the edges, so nothing pale or dark bleeds in as it shrinks: near a blade the blade's, further off the tuft's
k = a[..., :3] / np.maximum(al, 0.35); w = (al[..., 0] > 0.35).astype(np.float32)
for r in (1.2, 3, 8, 30, 120):
	n = cv2.GaussianBlur(a[..., :3] * (al > 0.35), (0, 0), r); d = cv2.GaussianBlur(al * (al > 0.35), (0, 0), r)[..., None] if al.ndim == 2 else cv2.GaussianBlur((al * (al > 0.35))[..., 0], (0, 0), r)[..., None]
	f = n / np.maximum(d, 1e-5); m = (w < 0.5) & (d[..., 0] > 0.004); k[m] = f[m]; w[m] = 1
cv2.imwrite(sys.argv[1], (np.clip(np.concatenate([k, al], 2), 0, 1) * 255).astype(np.uint8))
