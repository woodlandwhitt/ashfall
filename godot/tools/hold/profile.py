# side profiles of each gun model with a centimetre grid (u = forward = -z, y up), for marking where the hands go
import numpy as np, json, sys
from PIL import Image, ImageDraw, ImageFont
D = sys.argv[1]; OUT = sys.argv[2]
ix = json.load(open(D + '/guns.json'))
seen = {}
for wid, v in sorted(ix.items()):
    if v.get('file') and v['file'] not in seen:
        seen[v['file']] = (wid, v)
S = 900  # px per metre
font = ImageFont.load_default()
for f, (wid, v) in sorted(seen.items(), key=lambda x: x[1][0]):
    T = np.fromfile(D + '/' + f, dtype=np.float32).reshape(-1, 3, 3)
    P = T.reshape(-1, 3)
    u0 = np.floor(-P[:, 2].max() * 100) / 100 - 0.02; u1 = np.ceil(-P[:, 2].min() * 100) / 100 + 0.02
    y0 = np.floor(P[:, 1].min() * 100) / 100 - 0.02; y1 = np.ceil(P[:, 1].max() * 100) / 100 + 0.02
    W = int((u1 - u0) * S); H = int((y1 - y0) * S)
    im = Image.new('RGB', (W, H + 14), (255, 255, 255)); d = ImageDraw.Draw(im)
    X = lambda u: (u - u0) * S
    Y = lambda y: (y1 - y) * S + 14
    # sort triangles by x so the near (right) side draws last, shaded by depth
    order = np.argsort(T[:, :, 0].mean(1))
    xr = (P[:, 0].min(), P[:, 0].max())
    for t in T[order]:
        k = (t[:, 0].mean() - xr[0]) / max(1e-6, xr[1] - xr[0])
        c = int(40 + 120 * (1 - k))
        d.polygon([(X(-p[2]), Y(p[1])) for p in t], fill=(c, c, c + 20))
    for cu in range(int(round(u0 * 100)), int(round(u1 * 100)) + 1):
        col = (255, 80, 80) if cu % 5 == 0 else (255, 200, 200)
        d.line([(X(cu / 100), 14), (X(cu / 100), H + 14)], fill=col, width=1)
        if cu % 5 == 0:
            d.text((X(cu / 100) + 1, 1), str(cu), fill=(200, 0, 0), font=font)
    for cy in range(int(round(y0 * 100)), int(round(y1 * 100)) + 1):
        col = (80, 80, 255) if cy % 5 == 0 else (200, 200, 255)
        d.line([(0, Y(cy / 100)), (W, Y(cy / 100))], fill=col, width=1)
        if cy % 5 == 0:
            d.text((2, Y(cy / 100) - 11), str(cy), fill=(0, 0, 200), font=font)
    im = Image.blend(im, im, 1)
    d.text((W // 2, 1), wid + ' ' + v['glb'], fill=(0, 120, 0), font=font)
    im.save(OUT + '/' + wid + '.png')
    print(wid, v['glb'], 'u %.2f..%.2f y %.2f..%.2f x %.3f..%.3f' % (u0, u1, y0, y1, P[:, 0].min(), P[:, 0].max()))
