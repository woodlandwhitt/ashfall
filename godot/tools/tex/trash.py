#!/usr/bin/env python3
"""Build 110: what blows about a settlement (ground_cover.gd, in place of leaves), eight pictures four by two, 512 each, seven
tenths of a metre across: newspaper, flattened tins, a torn box, laths and bits of board | smokes, stones, a rag, bottles.
The things are Poly Haven's scans (CC0) photographed by plant_shots.gd; the paper and the rag are drawn here.   trash.py SHOTS WOOD OUT"""
import sys, cv2, numpy as np
S, WOOD, OUT = sys.argv[1:4]; H = 512; M = H / .7; R = np.random.default_rng(110)
def noise(w, h, s):
	n = cv2.resize(R.random((max(2, int(h / s)) + 1, max(2, int(w / s)) + 1)).astype(np.float32), (w, h), interpolation=cv2.INTER_CUBIC); return n
def get(n):
	i = cv2.imread(f'{S}/{n}.png', -1).astype(np.float32) / 255; ys, xs = np.where(i[..., 3] > .5); return i[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
def dirty(i, k=.5):
	h, w = i.shape[:2]; g = i[..., :3] @ np.float32([.11, .59, .3]); q = max(h, w); n = noise(w, h, q / 2.2) * .5 + noise(w, h, q / 9) * .3 + noise(w, h, q / 40) * .2; m = np.clip((n - .2) * 1.3, 0, 1)[..., None] * k
	c = i[..., :3] * .62 + g[..., None] * .38; i = i.copy(); i[..., :3] = (c * (1 - m) + np.float32([.12, .19, .27]) * m) * .8; return i
def squash(i, k):       # trodden flat: its outline pushed about
	h, w = i.shape[:2]; p = 24; q = cv2.copyMakeBorder(i, p, p, p, p, cv2.BORDER_CONSTANT); h, w = q.shape[:2]; y, x = np.mgrid[0:h, 0:w].astype(np.float32); z = max(h, w) / 5; k *= max(h, w) / 700; a, b = (noise(w, h, z) - .5) * k, (noise(w, h, z) - .5) * k
	o = cv2.remap(q, x + a, y + b, cv2.INTER_LINEAR); s = 1 + (cv2.Sobel(a, cv2.CV_32F, 1, 0) + cv2.Sobel(b, cv2.CV_32F, 0, 1)) * .11; o[..., :3] *= np.clip(s, .68, 1.22)[..., None]; return o
def lay(C, i, x, y, size, deg):   # size: metres along its longer side
	k = size * M / max(i.shape[:2]); p = i.copy(); p[..., :3] *= p[..., 3:]; p = cv2.resize(p, None, fx=k, fy=k, interpolation=cv2.INTER_AREA if k < 1 else cv2.INTER_LINEAR); h, w = p.shape[:2]
	A = cv2.getRotationMatrix2D((w / 2, h / 2), deg, 1); A[:, 2] += [x * H - w / 2, y * H - h / 2]; p = cv2.warpAffine(p, A, (H, H), flags=cv2.INTER_LINEAR)
	sh = cv2.GaussianBlur(p[..., 3], (0, 0), 4) * .0; C[:] = C * (1 - p[..., 3:]) + p; return C
def news(w=420, h=300):
	i = np.ones((h, w, 4), np.float32); i[..., :3] = (.58, .68, .73)
	for c in range(4):
		x0 = 14 + c * (w - 20) // 4; x1 = x0 + (w - 20) // 4 - 10; y = 62
		if c == 1: i[70:150, x0:x1, :3] *= (.35 + .5 * noise(x1 - x0, 80, 14))[..., None]; y = 158
		while y < h - 12:
			if R.random() < .93: i[y:y + 2, x0:x0 + int((x1 - x0) * (1 if R.random() < .85 else R.random())), :3] *= .55
			y += 5
	x = 14
	while x < w - 40:
		q = int(R.integers(16, 46)); i[16:46, x:min(x + q, w - 14), :3] *= .18; x += q + 9
	i[52:54, 12:w - 12, :3] *= .4; f = np.ones((h, w), np.float32)
	for t, s in ((w // 2, .7), (w // 4, .88)): f *= 1 - (1 - s) * np.exp(-((np.arange(w) - t) / 3.0) ** 2)[None]
	f *= .82 + .36 * noise(w, h, 34); i[..., :3] *= f[..., None]; e = noise(w, h, 22); b = np.minimum.reduce([np.arange(w)[None].repeat(h, 0), np.arange(w)[::-1][None].repeat(h, 0), np.arange(h)[:, None].repeat(w, 1), np.arange(h)[::-1][:, None].repeat(w, 1)])
	i[..., 3] = (b > e * 16 - 4).astype(np.float32); return i
def rag(w=360, h=260, hue=(.24, .3, .4)):
	y, x = np.mgrid[0:h, 0:w].astype(np.float32); f = noise(w, h, 70); fold = (np.sin(x * .055 + f * 9 + y * .02) * .5 + .5) * .6 + (np.sin(x * .02 + noise(w, h, 40) * 11 - y * .08) * .5 + .5) * .4; i = np.ones((h, w, 4), np.float32); i[..., :3] = np.float32(hue) * (.45 + .8 * fold + .12 * noise(w, h, 2))[..., None]
	r = np.hypot((x - w / 2) / (w / 2), (y - h / 2) / (h / 2)); i[..., 3] = (r < .66 + .3 * noise(w, h, 60) + .16 * noise(w, h, 12)).astype(np.float32); return i
wd = cv2.imread(WOOD).astype(np.float32) / 255
def lath(w, h):
	a = R.integers(0, max(1, wd.shape[0] - h)); b = R.integers(0, max(1, wd.shape[1] - w)); i = np.ones((h, w, 4), np.float32); i[..., :3] = wd[a:a + h, b:b + w] * R.uniform(.7, 1.1); e = (noise(w, h, 5) * 14).astype(int); x = np.arange(w)[None]
	i[..., 3] = ((x > e[:, :1]) & (x < w - e[:, -1:] * 2)).astype(np.float32); i[:2, :, :3] *= 1.3; i[-3:, :, :3] *= .45; return i
cells = []
C = np.zeros((H, H, 4), np.float32); lay(C, dirty(squash(news(), 26), .55), .5, .4, .52, 24); lay(C, dirty(squash(news(260, 300), 34), .5), .56, .66, .36, -58); cells.append(C)
C = np.zeros((H, H, 4), np.float32); lay(C, dirty(squash(get('can_rusted_side_0'), 60), .35), .32, .36, .13, 30); lay(C, dirty(squash(get('russian_food_cans_01_side_1'), 60), .7), .66, .55, .1, -70); lay(C, dirty(get('can_rusted_top_0'), .5), .55, .3, .08, 0); lay(C, dirty(squash(get('russian_food_cans_01_side_2'), 40), .6), .36, .72, .11, 200); lay(C, dirty(squash(get('oil_tin_side_0'), 50), .5), .76, .8, .16, 110); cells.append(C)
C = np.zeros((H, H, 4), np.float32); lay(C, dirty(squash(get('cardboard_box_01_top_0'), 40), .45), .45, .5, .5, 14); lay(C, dirty(squash(get('cardboard_box_01_side_0')[:, :500], 50), .6), .74, .3, .2, 66); cells.append(C)
C = np.zeros((H, H, 4), np.float32)
for x, y, s, a in ((.45, .5, .6, 20), (.6, .42, .44, -48), (.35, .66, .3, 80), (.72, .72, .22, 8), (.22, .3, .16, -20)): lay(C, lath(512, int(46 + 20 * R.random())), x, y, s, a)
cells.append(C)
C = np.zeros((H, H, 4), np.float32); lay(C, dirty(squash(get('cigarette_pack_side_0'), 26), .45), .5, .42, .095, 200); lay(C, dirty(squash(get('cigarette_pack_side_1'), 40), .3), .3, .62, .08, 50)
for k in range(9): lay(C, dirty(get('cigarette_pack_side_3'), .4), *(.2 + .6 * R.random(2)), .034 + .03 * R.random(), R.random() * 360)
cells.append(C)
C = np.zeros((H, H, 4), np.float32); st = get('can_rusted_top_0')[220:820, 220:820]
for k in range(46):
	q = int(R.integers(60, 200)); a, b = R.integers(0, st.shape[0] - q), R.integers(0, st.shape[1] - q); i = st[a:a + q, b:b + q].copy(); y, x = np.mgrid[0:q, 0:q] / q * 2 - 1; r = np.hypot(x, y * 1.2); i[..., 3] = (r < .6 + .3 * noise(q, q, q / 3)).astype(np.float32); i[..., :3] *= (np.clip(.95 - y * .5, .4, 1.4) * R.uniform(.7, 1.2))[..., None]
	p = .5 + R.normal(0, .17, 2); lay(C, i, *np.clip(p, .06, .94), .02 + .05 * R.random() ** 2, R.random() * 360)
cells.append(C)
C = np.zeros((H, H, 4), np.float32); lay(C, dirty(rag(), .35), .5, .5, .5, 30); cells.append(C)
C = np.zeros((H, H, 4), np.float32); lay(C, dirty(squash(get('plastic_bottle_gallon_side_0'), 40), .6), .42, .4, .27, 60); lay(C, dirty(squash(get('bleach_bottle_side_0'), 26), .6), .7, .7, .22, -30); lay(C, dirty(squash(get('cleaner_tin_01_side_0'), 60), .6), .3, .76, .13, 14); cells.append(C)
sheet = np.zeros((2 * H, 4 * H, 4), np.float32)
for n, C in enumerate(cells):
	a = C[..., 3]; c = C[..., :3] / np.maximum(a, 1e-3)[..., None]; m = a > .5; w = m.astype(np.float32); r = c * w[..., None]; have = m.copy()
	for s in (1.5, 4, 12, 40, 160):
		bw = cv2.GaussianBlur(w, (0, 0), s); f = ~have & (bw > 1e-3); r[f] = (cv2.GaussianBlur(c * w[..., None], (0, 0), s)[f] / bw[f][:, None]); have |= f
	y, x = n // 4 * H, n % 4 * H; sheet[y:y + H, x:x + H, :3] = r; sheet[y:y + H, x:x + H, 3] = a
cv2.imwrite(OUT, (sheet * 255).clip(0, 255).astype(np.uint8))
