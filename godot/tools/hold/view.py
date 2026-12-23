# little software renders (z-buffered, flat shaded) of a gun and the hands on it, for checking holds by eye
import ctypes, numpy as np
from PIL import Image, ImageDraw
_z = ctypes.CDLL('/home/claude/wk/libzr.so')
_z.raster.argtypes = [ctypes.c_int, ctypes.c_void_p, ctypes.c_void_p, ctypes.c_int, ctypes.c_int, ctypes.c_void_p, ctypes.c_void_p]

def look(eye, at, up=(0, 1, 0)):
    eye = np.asarray(eye, float); at = np.asarray(at, float)
    f = at - eye; f /= np.linalg.norm(f)
    r = np.cross(f, up); r /= np.linalg.norm(r)
    u = np.cross(r, f)
    return eye, r, u, f

def render(parts, cam, W=480, H=480, fov=40.0, ortho=None, bg=(235, 235, 240)):
    """parts: [(T (n,3,3), rgb)], cam: (eye, r, u, f). ortho: half-height in metres for an orthographic view"""
    eye, r, u, f = cam
    allP = []; allC = []
    L = -f + 0.6 * u + 0.3 * r; L /= np.linalg.norm(L)
    k = (H / 2) / np.tan(np.radians(fov) / 2)
    for T, col in parts:
        if len(T) == 0:
            continue
        T = np.asarray(T, float)
        n = np.cross(T[:, 1] - T[:, 0], T[:, 2] - T[:, 0])
        nl = np.linalg.norm(n, axis=1, keepdims=True); n = n / np.maximum(nl, 1e-12)
        # (either winding: light the side facing the camera)
        cen = T.mean(1)
        facing = np.sign(np.einsum('ij,ij->i', n, eye - cen))
        n = n * facing[:, None]
        sh = 0.35 + 0.65 * np.clip(n @ L, 0, 1)
        C = (np.array(col)[None, :] * sh[:, None]).clip(0, 255).astype(np.uint8)
        rel = T - eye
        x = rel @ r; y = rel @ u; z = rel @ f
        if ortho:
            s = (H / 2) / ortho
            sx = W / 2 + x * s; sy = H / 2 - y * s; depth = z + 10.0
        else:
            sx = W / 2 + k * x / np.maximum(z, 1e-6); sy = H / 2 - k * y / np.maximum(z, 1e-6); depth = z
        allP.append(np.stack([sx, sy, depth], -1)); allC.append(C)
    P = np.ascontiguousarray(np.concatenate(allP), dtype=np.float64)
    C = np.ascontiguousarray(np.concatenate(allC), dtype=np.uint8)
    img = np.zeros((H, W, 3), np.uint8); img[:] = bg
    zb = np.full(H * W, 1e9)
    _z.raster(len(P), P.ctypes.data, C.ctypes.data, W, H, img.ctypes.data, zb.ctypes.data)
    return Image.fromarray(img)

def sheet(imgs, cols=2, labels=None):
    W = imgs[0].width; H = imgs[0].height
    rows = (len(imgs) + cols - 1) // cols
    out = Image.new('RGB', (W * cols, H * rows), (0, 0, 0))
    d = ImageDraw.Draw(out)
    for i, im in enumerate(imgs):
        out.paste(im, ((i % cols) * W, (i // cols) * H))
        if labels:
            d.text(((i % cols) * W + 4, (i // cols) * H + 4), labels[i], fill=(180, 0, 0))
    return out
