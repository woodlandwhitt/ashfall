#!/usr/bin/env python3
"""Build 111: every item's picture (Critic --only=icons) cut out, sized alike, given a dark edge and put on one sheet.
  icons.py SHOTS_DIR tex/icons.webp data/icons.json"""
import sys, glob, os, json, cv2, numpy as np
D, OUT, J = sys.argv[1:4]; C, COLS = 96, 20; ids = sorted(os.path.basename(f)[:-4] for f in glob.glob(D + '/*.png')); R = (len(ids) + 1 + COLS - 1) // COLS; S = np.zeros((R * C, COLS * C, 4), np.uint8); at = {}
def put(i, im):
	im = im.astype(np.float32); a = im[..., 3:] / 255; ys, xs = np.where(a[..., 0] > .06)
	if len(ys) < 12: return False
	im = im[ys.min():ys.max() + 1, xs.min():xs.max() + 1]; a = im[..., 3:] / 255; h, w = a.shape[:2]; k = (C - 12) / max(h, w); k = min(k, 2.2); pm = cv2.resize(np.dstack([im[..., :3] * a, a[..., 0]]), (max(1, int(w * k)), max(1, int(h * k))), interpolation=cv2.INTER_AREA if k < 1 else cv2.INTER_CUBIC); h, w = pm.shape[:2]; f = np.zeros((C, C, 4), np.float32); y, x = (C - h) // 2, (C - w) // 2; f[y:y + h, x:x + w] = pm
	al = np.clip(f[..., 3], 0, 1); col = f[..., :3] / np.maximum(al, 1e-3)[..., None]; m = al > .5; lum = col[m].mean() if m.any() else 128; g = np.clip(120 / max(lum, 1), .85, 1.9); col = np.clip(255 * (col / 255 * g) ** .95, 0, 255)          # (dark things lifted: they're seen on near black)
	e = cv2.GaussianBlur(cv2.dilate(al, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (5, 5))), (0, 0), 1.0); A = al + (1 - al) * e * .85; rgb = (col * al[..., None] + np.array([10, 22, 14]) * ((1 - al) * e * .85)[..., None]) / np.maximum(A, 1e-3)[..., None]
	S[(i // COLS) * C:(i // COLS + 1) * C, (i % COLS) * C:(i % COLS + 1) * C] = np.dstack([rgb, A * 255]).clip(0, 255).astype(np.uint8); return True
n = 0
for d in ids:
	if put(n, cv2.imread(f'{D}/{d}.png', -1)): at[d] = n; n += 1
if 'caps' not in at:          # a chit: a stamped disc
	c = np.zeros((192, 192, 4), np.uint8)
	for o in (22, 8, -6): cv2.ellipse(c, (96, 100 + o), (74, 40), 0, 0, 360, (40, 82, 120, 255), -1, cv2.LINE_AA); cv2.ellipse(c, (96, 94 + o), (74, 40), 0, 0, 360, (84, 160, 214, 255), -1, cv2.LINE_AA)
	cv2.ellipse(c, (96, 88), (58, 30), 0, 0, 360, (50, 104, 150, 255), 5, cv2.LINE_AA); cv2.putText(c, 'M', (74, 102), cv2.FONT_HERSHEY_DUPLEX, 1.5, (44, 92, 136, 255), 5, cv2.LINE_AA); put(n, c); at['caps'] = n; n += 1
cv2.imwrite(OUT, S, [cv2.IMWRITE_WEBP_QUALITY, 88]); json.dump(at, open(J, 'w'), separators=(',', ':')); print(n, 'pictures', S.shape, os.path.getsize(OUT) // 1024, 'k')
