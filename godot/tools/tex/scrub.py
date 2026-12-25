#!/usr/bin/env python3
"""Build 110: weeds and scrub from Poly Haven's scanned plants (CC0), photographed from the side by tools/tex/plant_shots.gd.
scrub.py SHOTS OUT.png   sixteen pictures, four by four, 512 each: two rows of bushes, a row of weeds, a row of low things
(the last two seen from above). Dried out: this is a valley with no rain in it to speak of. Colour bled under the edges."""
import sys, cv2, numpy as np
S, OUT = sys.argv[1:3]; H = 512
# picture, how far gone to straw, straw's colour (r, g, b), light
P = [('searsia_lucida_side_0', .35, (.42, .40, .24), 1.0), ('searsia_lucida_side_2', .62, (.50, .42, .25), 1.0), ('searsia_lucida_side_4', .3, (.40, .40, .25), 1.0), ('wild_rooibos_bush_side_0', .45, (.50, .37, .20), 1.15),
     ('wild_rooibos_bush_side_1', .25, (.42, .40, .24), 1.1), ('othonna_cerarioides_side_4', .3, (.40, .42, .33), 1.05), ('didelta_spinosa_side_1', .75, (.56, .45, .27), .8), ('shrub_02_side_0', .5, (.45, .38, .22), 1.05),
     ('shrub_03_side_0', .55, (.55, .43, .24), .95), ('shrub_03_side_1', .3, (.46, .42, .24), .95), ('flower_heliophila_side_1', .6, (.60, .52, .33), 1.0), (('nettle_plant_side_0', 'nettle_plant_side_4', 'nettle_plant_side_5'), .4, (.38, .36, .20), 1.0),
     ('flower_stinkkruid_side_1', .35, (.38, .38, .24), 1.0), ('dandelion_01_side_0', .3, (.40, .38, .20), .9), ('weed_plant_02_top_0', .45, (.42, .36, .20), .9), ('dandelion_01_top_0', .35, (.40, .38, .20), .9)]
def get(n):
	i = cv2.imread(f'{S}/{n}.png', -1).astype(np.float32) / 255; a = i[..., 3]; ys, xs = np.where(a > .3)
	return i[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
def fit(i, w, h):
	k = min(w / i.shape[1], h / i.shape[0]); p = i.copy(); p[..., :3] *= p[..., 3:]
	return cv2.resize(p, (max(2, int(i.shape[1] * k)), max(2, int(i.shape[0] * k))), interpolation=cv2.INTER_AREA)
def lay(C, i, x, y):          # premultiplied, middle bottom at x, y
	h, w = i.shape[:2]; x0 = max(0, min(H - w, int(x - w / 2))); y0 = max(0, int(y - h)); s = C[y0:y0 + h, x0:x0 + w]; i = i[:s.shape[0], :s.shape[1]]; s[:] = s * (1 - i[..., 3:]) + i
sheet = np.zeros((4 * H, 4 * H, 4), np.float32)
for n, (nm, k, hue, b) in enumerate(P):
	C = np.zeros((H, H, 4), np.float32); top = n >= 14
	if isinstance(nm, tuple):
		for j, (x, hh) in enumerate([(150, 440), (360, 400), (262, 500), (90, 280), (430, 270)]): lay(C, fit(get(nm[j % 3])[:, ::(-1 if j > 2 else 1)], 300, hh), x, H - 2)
	else: lay(C, fit(get(nm), H - 10, H - 6), H / 2, H - 5 if top else H - 1)
	a = C[..., 3]; c = C[..., :3] / np.maximum(a, 1e-3)[..., None]
	g = c @ np.float32([.11, .59, .3]); m = a > .5; t = np.float32(hue)[::-1]
	c = np.clip((c * (1 - k) + (g / max(.05, g[m].mean()))[..., None] * t * k) * b, 0, 1)
	w = m.astype(np.float32); r = c * w[..., None]; have = m.copy()
	for s in (1.5, 4, 12, 40, 120):
		bw = cv2.GaussianBlur(w, (0, 0), s); f = ~have & (bw > 1e-3); r[f] = (cv2.GaussianBlur(c * w[..., None], (0, 0), s)[f] / bw[f][:, None]); have |= f
	y, x = n // 4 * H, n % 4 * H; sheet[y:y + H, x:x + H, :3] = r; sheet[y:y + H, x:x + H, 3] = a
cv2.imwrite(OUT, (sheet * 255).clip(0, 255).astype(np.uint8))
