# (build 104) the painted roads that ran up over Haven 12's berm now go round it, either side, and the glowing pool's
# burnt ring moves with the pool (scripts/haven_door.gd POOL). Run from godot/: python3 tools/terrain/haven_roads.py
import numpy as np
from PIL import Image, ImageDraw
X0, Z0 = -500, -1012
im = np.array(Image.open('data/mask.png').convert('RGB')).astype(np.float32)
R, G, B = im[..., 0], im[..., 1], im[..., 2]
H, W = R.shape
zz, xx = np.mgrid[0:H, 0:W]
wx, wz = xx + X0, zz + Z0
def line(pts, r):
    S = 4
    x0, z0 = -90, 170
    d = Image.new('L', (180 * S, 180 * S))
    dr = ImageDraw.Draw(d)
    q = [((x - x0) * S, (z - z0) * S) for x, z in pts]
    dr.line(q, fill=255, width=int(2 * r * S), joint='curve')
    for x, z in q:
        dr.ellipse([x - r * S, z - r * S, x + r * S, z + r * S], fill=255)
    a = np.zeros((H, W), np.float32)
    a[z0 - Z0:z0 - Z0 + 180, x0 - X0:x0 - X0 + 180] = np.array(d.resize((180, 180), Image.BOX))
    return a
def smooth(pts, n=12):
    P = [np.array(p, float) for p in pts]; out = []
    for i in range(len(P) - 1):
        a, b, c, e = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
        for k in range(n):
            t = k / n
            out.append(tuple(0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - e) * t * t + (3 * b - a - 3 * c + e) * t ** 3)))
    return out + [tuple(P[-1])]
# the old southern arms, out of the ground under and behind the door as far as where the new ones leave them
old = np.maximum(line([(0, 236), (-41, 288)], 5.5), line([(0, 236), (46, 282)], 5.5)) > 20
old &= wz > 231
R[old] = 0
# (what lay under it filled in from the ground either side, and roughened as the rest is)
import cv2
z0, x0 = 170 - Z0, -90 - X0
win = (slice(z0, z0 + 180), slice(x0, x0 + 180))
g8 = G[win].astype(np.uint8)
hole = cv2.dilate(old[win].astype(np.uint8), np.ones((3, 3), np.uint8))
g2 = cv2.GaussianBlur(cv2.inpaint(g8, hole, 9, cv2.INPAINT_TELEA), (0, 0), 1.6).astype(np.float32)
G[win] = np.where(hole > 0, g2 + 26 * np.sin(wx[win] * 0.9 + 2 * np.sin(wz[win] * 0.31)) * np.cos(wz[win] * 0.7), G[win])
for pts in ([(-22, 209), (-29, 222), (-33, 238), (-34, 256), (-38, 274), (-46, 293)], [(28, 220), (32, 229), (34, 243), (36, 258), (44, 276), (58, 295)]):
    m = line(smooth(pts), 3.0)
    R[:] = np.maximum(R, m)
    e = line(smooth(pts), 4.6) / 255
    G[:] = G * (1 - e)
# the pool's ring
ring = (np.hypot(wx + 8.65, wz - 262.9) < 18)
val = B.copy(); B[ring] = 0
dx, dz = 4.65, 37.1
for z in range(238, 288):
    for x in range(-28, 12):
        v = val[z - Z0, x - X0]
        if v > 0 and np.hypot(x + 8.65, z - 262.9) < 18:
            B[int(z + dz) - Z0, int(x + dx) - X0] = max(B[int(z + dz) - Z0, int(x + dx) - X0], v)
Image.fromarray(np.clip(np.stack([R, G, B], -1), 0, 255).astype(np.uint8)).save('data/mask.png')
