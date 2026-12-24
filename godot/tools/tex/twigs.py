# Build 109: litter.png's sticks lay side by side in a row, as they were photographed, and every heap of twigs in the valley
# was the same six in the same order; the pine needles had the same row laid in the middle of them. This drops them as they'd
# fall. Run once, after plants.py:   python3 tools/tex/twigs.py   (from godot/)
import random, numpy as np
from PIL import Image
from scipy import ndimage
P = 'tex/litter.png'
im = Image.open(P).convert('RGBA'); T = 512
def tile(i): return im.crop((i % 4 * T, i // 4 * T, i % 4 * T + T, i // 4 * T + T))
def put(i, t): im.paste(t, (i % 4 * T, i // 4 * T))
rnd = random.Random(9)
s = np.array(tile(3)); lab, n = ndimage.label(ndimage.binary_dilation(s[..., 3] > 100, iterations=2))
sticks = []
for k, sl in enumerate(ndimage.find_objects(lab), 1):
    if (lab == k).sum() < 900: continue
    c = s[sl].copy(); c[..., 3] = np.where(lab[sl] == k, c[..., 3], 0); sticks.append(Image.fromarray(c))
print(len(sticks), 'sticks')
def drop(t, many, lo, hi, r):
    for i in range(many):
        q = sticks[i % len(sticks)]; f = rnd.uniform(lo, hi)
        q = q.resize((max(8, int(q.width * f)), max(6, int(q.height * f))), Image.LANCZOS)
        if rnd.random() < .5: q = q.transpose(Image.FLIP_LEFT_RIGHT)
        q = q.rotate(rnd.uniform(0, 360), Image.BICUBIC, expand=True)
        for _ in range(40):
            a, d = rnd.uniform(0, 6.283), r * rnd.random() ** .7
            x = int(256 + np.cos(a) * d - q.width / 2); y = int(256 + np.sin(a) * d - q.height / 2)
            if 10 <= x and 10 <= y and x + q.width <= 502 and y + q.height <= 502: t.alpha_composite(q, (x, y)); break
    return t
rnd.shuffle(sticks)
put(3, drop(Image.new('RGBA', (T, T), (70, 52, 40, 0)), 9, .3, .72, 190))
# the needles: the middle filled from the ring round it, turned
n = tile(6); a = np.array(n); yy, xx = np.mgrid[0:T, 0:T]; mid = np.hypot(xx - 285, yy - 250) < 125
ring = a.copy(); ring[mid] = 0; base = Image.fromarray(ring)
for dx, dy, turn in ((150, 30, 40), (-120, 90, 200), (40, -140, 110)):
    q = base.rotate(turn, Image.BICUBIC, center=(256, 256)); sh = Image.new('RGBA', (T, T)); sh.paste(q, (dx, dy)); b = np.array(sh); b[~mid] = 0; base.alpha_composite(Image.fromarray(b))
put(6, drop(base, 2, .25, .4, 120))
im.save(P)
