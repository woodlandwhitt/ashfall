#!/usr/bin/env python3
"""Build 105: the scanned surfaces, made into the two sets the shaders read (tex/ground_a, ground_n, wall_a, wall_n).

Real places photographed and measured (Poly Haven and ambientCG, both CC0), got through two CC0 collections on GitHub:
  petroulacl/fps-asset-kit                 2K pictures of 24 ambientCG surfaces    -> K2/<set>/<Map>.jpg
  Papyszoo/cc0-public-domain-textures      512 px KTX2 of some thousand surfaces   -> K1/<set>/*.png (converted by Godot)
Every set is one square picture 1024 across with the surfaces side by side, which Godot slices into an array:
  *_a  colour, the hollows a little darker already (its occlusion); the ground's alpha is height, for blending
  *_n  the surface's slope in red and green, its roughness in blue
The 512 px ones are doubled and given finer grain taken from themselves, so there's something to see close by.
Usage: scans.py K1 K2 OUT
"""
import sys, os, glob
import numpy as np, cv2
K1, K2, OUT = sys.argv[1:4]
PREV = os.path.join(os.path.dirname(K1.rstrip('/')), 'prev')
S = 1024

# name of set, saturation kept, brightness aimed for (mean, sRGB 0..1), slope strength
GROUND = [
	('dry_ground_rocks', 0.62, 0.50, 1.0),            # 0 stony earth, the wastes' own ground
	('mud_cracked_dry_riverbed_002', 0.8, 0.50, 1.0), # 1 cracked mud
	('Ground103', 0.8, 0.36, 1.0),                    # 2 trodden dirt
	('Ground054', 0.75, 0.54, 1.0),                   # 3 sand
	('rocky_trail', 0.7, 0.47, 1.0),                  # 4 gravel and stones
	('rock_face_03', 0.7, 0.45, 1.2),                 # 5 rock
	('cliff_side', 0.5, 0.44, 1.2),                   # 6 bedded sandstone
	('asphalt_02', 0.6, 0.36, 1.0),                   # 7 the road, cracked
	('Gravel022', 0.8, 0.40, 1.0),                    # 8 the road's gravel
	('withered_grass', 0.8, 0.47, 1.0),               # 9 dry turf
	('Ground048', 0.8, 0.24, 1.0),                    # 10 pine litter
	('leaves_forest_ground', 0.85, 0.33, 1.3),        # 11 fallen leaves (build 106; rubble before, which nothing used)
]
WALL = [
	('weathered_brown_planks', 0.85, 0.37, 1.0),      # 0 boards laid flat
	('old_planks_02', 0.8, 0.36, 1.0),                # 1 boards standing
	('CorrugatedSteel007B', 1.0, 0.0, 1.0),           # 2 profiled sheet, its paint made pale grey, its rust kept
	('hessian_230', 0.0, 0.62, 1.0),                  # 3 canvas (coloured by the shader)
	('bark_brown_01', 0.6, 0.34, 1.0),                # 4 bark
	('concrete_wall_006', 0.45, 0.46, 1.0),           # 5 cast concrete, stained
	('damaged_concrete_floor', 0.6, 0.38, 1.0),       # 6 concrete floor
	('damaged_plaster', 0.75, 0.58, 1.0),             # 7 plaster fallen off its brick
	('Bricks097', 0.8, 0.40, 1.0),                    # 8 brick
	('PaintedMetal013', 0.0, 0.0, 1.0),               # 9 worn paint (pale; coloured by the shader)
	('Rust002', 0.8, 0.27, 1.0),                      # 10 rust
	('wood_floor_worn', 0.6, 0.38, 1.0),              # 11 a wooden floor
	('sandstone_blocks_05', 0.6, 0.58, 1.0),          # 12 dressed stone
	('Tiles107', 0.3, 0.70, 1.0),                     # 13 white tiles
	('WoodSiding010', 0.5, 0.36, 1.0),                # 14 shingles
	('pine_bark', 0.7, 0.30, 1.3),                    # 15 the plated bark of a pine (build 106; painted boards before)
	('PaintedPlaster015', 0.2, 0.60, 1.0),            # 16 painted plaster, chipped
	('decrepit_wallpaper', 0.8, 0.46, 1.0),           # 17 wallpaper
	('metal_plate', 0.45, 0.34, 1.0),                 # 18 tread plate
	('tiled_floor_001', 0.6, 0.42, 1.0),              # 19 floor tiles
]

def rd(p): return cv2.imread(p, cv2.IMREAD_COLOR)
def find(name, *keys):
	d2 = f'{K2}/{name}'
	if os.path.isdir(d2):
		m = {'col': 'Color', 'nor': 'NormalGL', 'rou': 'Roughness', 'ao': 'AmbientOcclusion', 'hgt': 'Displacement'}[keys[0]]
		p = f'{d2}/{m}.jpg'
		return (rd(p) if os.path.exists(p) and os.path.getsize(p) > 0 else None), True
	pats = {'col': ['albedo', 'Color'], 'nor': ['normal', 'NormalGL'], 'rou': ['rough', 'Rough'], 'ao': ['_ao.', 'AmbientOcc'], 'hgt': ['height', 'Displac']}[keys[0]]
	for f in sorted(glob.glob(f'{K1}/{name}/*.png')):
		if any(q in os.path.basename(f) for q in pats): return rd(f), False
	return None, False

def up(im, grain):
	"""to 1024; what was 512 gets finer grain from its own, tiled at half size"""
	if im.shape[0] != im.shape[1]: im = cv2.resize(im, (max(im.shape[:2]),) * 2, interpolation=cv2.INTER_AREA)
	h = im.shape[0]
	if h == S: return im
	if h > S: return cv2.resize(im, (S, S), interpolation=cv2.INTER_AREA)
	pad = 8
	t = cv2.copyMakeBorder(im, pad, pad, pad, pad, cv2.BORDER_WRAP)
	b = cv2.resize(t, None, fx=2, fy=2, interpolation=cv2.INTER_CUBIC)[pad*2:-pad*2, pad*2:-pad*2]
	if grain <= 0: return b
	im2 = np.roll(np.tile(im, (2, 2, 1)) if im.ndim == 3 else np.tile(im, (2, 2)), (211, 137), (0, 1)).astype(np.float32)
	w = cv2.copyMakeBorder(im2, 16, 16, 16, 16, cv2.BORDER_WRAP)
	hi = im2 - cv2.GaussianBlur(w, (0, 0), 1.6)[16:-16, 16:-16]
	return np.clip(b.astype(np.float32) + hi * grain, 0, 255).astype(np.uint8)

def layer(name, sat, aim, slope):
	c, k2 = find(name, 'col'); n, _ = find(name, 'nor'); r, _ = find(name, 'rou'); a, _ = find(name, 'ao'); h, _ = find(name, 'hgt')
	f = c.astype(np.float32) / 255
	if not k2: f = np.where(f <= 0.0031308, f * 12.92, 1.055 * np.power(np.maximum(f, 1e-6), 1 / 2.4) - 0.055)  # stored as light, not as sRGB
	f = up(np.clip(f * 255 + np.random.default_rng(1).uniform(-0.5, 0.5, f.shape), 0, 255).astype(np.uint8), 0.55).astype(np.float32) / 255
	if name == 'CorrugatedSteel007B':
		# paint: bluish; rust: reddish. The paint goes to a pale grey the shader colours, the rust stays rust
		pm = np.clip((f[..., 0] - f[..., 2]) * 5 + 0.5, 0, 1)[..., None]
		g = f.mean(2, keepdims=True); g = g / max(1e-3, float((g * pm).sum() / pm.sum())) * 0.66
		rs = f * np.array([1.0, 1.05, 1.1], np.float32) * 1.25
		f = g * pm + rs * (1 - pm)
	elif name == 'PaintedMetal013':
		g = f.mean(2, keepdims=True); f = np.repeat(g / g.mean() * 0.62, 3, 2)
	else:
		g = (f @ np.array([0.11, 0.59, 0.30], np.float32))[..., None]
		f = g + (f - g) * sat
		f = f * (aim / f.mean())
	if a is not None:
		ao = up(a, 0)[..., :1].astype(np.float32) / 255
		f = f * (0.45 + 0.55 * ao)
	if name == 'Tiles107':   # years of dirt in the joints and over the glaze
		gr = up(find('PaintedPlaster015', 'col')[0], 0).astype(np.float32).mean(2, keepdims=True)
		gr = gr / gr.mean(); f = f * np.clip(0.55 + 0.45 * gr, 0.5, 1.08) * np.array([0.9, 0.97, 1.0], np.float32)
	n = up(n, 0.5).astype(np.float32) / 255
	xy = np.clip((n[..., [2, 1]] - 0.5) * slope + 0.5, 0, 1)
	ro = up(r, 0.3)[..., :1].astype(np.float32) / 255
	hh = up(h, 0)[..., 0].astype(np.float32) if h is not None else up(cv2.cvtColor(c, cv2.COLOR_BGR2GRAY), 0).astype(np.float32)
	lo, hi = np.percentile(hh, [2, 98]); hh = np.clip((hh - lo) / max(1, hi - lo), 0, 1)
	print(f'{name:32s} mean {f.mean():.2f} rough {ro.mean():.2f} {"2K" if k2 else "512"}')
	return np.clip(f * 255, 0, 255).astype(np.uint8), np.concatenate([np.clip(ro, 0, 1), xy[..., 1:2], xy[..., 0:1]], 2), hh

MEANS = {}
def build(tag, L, cols, alpha):
	MEANS[tag] = []
	rows = -(-len(L) // cols)
	A = np.zeros((rows * S, cols * S, 4 if alpha else 3), np.uint8); N = np.zeros((rows * S, cols * S, 3), np.uint8)
	for i, l in enumerate(L):
		c, n, h = layer(*l); y, x = i // cols * S, i % cols * S
		lin = (c.astype(np.float32) / 255) ** 2.2; MEANS[tag].append(lin.reshape(-1, 3).mean(0)[::-1])
		A[y:y+S, x:x+S, :3] = c; N[y:y+S, x:x+S] = np.clip(n * 255 + 0.5, 0, 255)
		if alpha: A[y:y+S, x:x+S, 3] = np.clip(h * 255, 1, 255)
	if alpha: cv2.imwrite(f'{OUT}/{tag}_a.webp', A, [cv2.IMWRITE_WEBP_QUALITY, 93])
	else: cv2.imwrite(f'{OUT}/{tag}_a.jpg', A, [cv2.IMWRITE_JPEG_QUALITY, 93])
	cv2.imwrite(f'{OUT}/{tag}_n.jpg', N, [cv2.IMWRITE_JPEG_QUALITY, 92, cv2.IMWRITE_JPEG_SAMPLING_FACTOR, cv2.IMWRITE_JPEG_SAMPLING_FACTOR_444])

build('ground', GROUND, 4, True)
build('wall', WALL, 5, False)

# each surface's average colour (as light), so a shader can colour it: picture / average * the colour wanted
with open(f'{OUT}/../scripts/surf_means.gdshaderinc', 'w') as f:
	f.write('// made by tools/tex/scans.py: the average colour of each scanned surface\n')
	for t, n in (('wall', 'WALL_MEAN'), ('ground', 'GROUND_MEAN')):
		m = MEANS[t]
		f.write(f'const vec3 {n}[{len(m)}] = vec3[{len(m)}](' + ', '.join(f'vec3({r:.3f}, {g:.3f}, {b:.3f})' for r, g, b in m) + ');\n')
