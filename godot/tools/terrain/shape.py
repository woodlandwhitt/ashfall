# Build 56: the shape of the land itself. Until now the valley's ground was smooth noise and hand-cut basins: the dry
# washes and the rock shelves were only painted on by the ground shader. This carves them into the heightmap:
#
#   Washes:  dry stream beds where the rain would run. Water is routed down the (smoothed) ground, and where enough of
#            it gathers on gentle ground a channel is cut: a flat sandy bed and steep banks, deeper and wider the more
#            ground drains into it (0.4 to 1.4 m deep, 4 to 11 m across), fading out at its head and where it meets
#            anything built.
#   Shelves: the steep ground (the region walls, the passes' sides, the hills) laid down in beds of rock a few metres
#            thick, each a gentler tread under a steep riser, the beds tilted and broken up so they don't follow the
#            contours in rings. The ground shader already draws rock on anything steep, so the risers read as ledges.
#   Gullies: erosion down the steep faces: rills cut straight down the slope, a few metres apart.
#
# Nothing changes near anything built or placed: every settlement piece, place, person, spawn, story point, pool,
# the lake, the roads, the old map's cut grids and the carved spots (data from `-- --placedump`, see main.gd) keeps
# the ground it had, and the change fades in over the next 20 to 30 m. The original 1 km square (x < 500, z > -500,
# where the WebView build's buildings and props stand on the ground as it was) only has its steep walls shaped.
#
#   godot --headless --path . -- --placedump=/tmp/place.json      (where everything stands)
#   python3 tools/terrain/shape.py /tmp/place.json [--report] [--dry]
#
# Then rebake the Pip map: godot --headless --path . -- --mapbake=res://data/map_detail.png
#
# Writes data/height.f32 and the washes' sandy beds into data/mask.png's dirt channel. The unshaped heightmap is kept
# as tools/terrain/base55/height.f32, and the tool always starts from it, so it can be re-run as it's tuned.
import json, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage

X0, X1, Z0, Z1 = -500, 1500, -1012, 500
W, D = X1 - X0 + 1, Z1 - Z0 + 1
BASE = "tools/terrain/base55/"
args = [a for a in sys.argv[1:] if not a.startswith("--")]
REPORT = "--report" in sys.argv
DRY = "--dry" in sys.argv
if not args:
	sys.exit("usage: shape.py PLACE.json [--report] [--dry]")
place = json.load(open(args[0]))

os.makedirs(BASE, exist_ok=True)
if not os.path.exists(BASE + "height.f32"):
	np.fromfile("data/height.f32", dtype=np.float32).tofile(BASE + "height.f32")
	Image.open("data/mask.png").save(BASE + "mask.png")
h0 = np.fromfile(BASE + "height.f32", dtype=np.float32).reshape(D, W).astype(np.float64)
mask = np.array(Image.open(BASE + "mask.png").convert("RGB"))
zz, xx = np.mgrid[Z0:Z1 + 1, X0:X1 + 1].astype(np.float64)

def noise(cell, seed):
	"""smooth value noise in 0..1, one value per cell metres, bicubic-ish (zoom order 3)"""
	r = np.random.default_rng(seed)
	g = r.random((D // cell + 4, W // cell + 4))
	n = ndimage.zoom(g, cell, order=3)[:D, :W]
	return np.clip(n, 0, 1)

def smooth01(e0, e1, v):
	t = np.clip((v - e0) / (e1 - e0), 0, 1)
	return t * t * (3 - 2 * t)

# ---------------------------------------------------------------- what to keep clear of
# "keep" is 1 where the ground must stay as it is, falling to 0 over each thing's margin
def dist_to(points):
	"""distance in metres from every cell to the nearest of the marked cells"""
	m = np.ones((D, W), bool)
	for (x, z) in points:
		ix, iz = int(round(x - X0)), int(round(z - Z0))
		if 0 <= ix < W and 0 <= iz < D:
			m[iz, ix] = False
	return ndimage.distance_transform_edt(m)

keep = np.zeros((D, W))
def keep_disc(cx, cz, r_full, fade):
	"""1 inside r_full, easing to 0 at r_full + fade; drawn into keep with max"""
	x0, x1 = int(cx - r_full - fade - X0) - 1, int(cx + r_full + fade - X0) + 2
	z0, z1 = int(cz - r_full - fade - Z0) - 1, int(cz + r_full + fade - Z0) + 2
	x0, z0, x1, z1 = max(x0, 0), max(z0, 0), min(x1, W), min(z1, D)
	if x0 >= x1 or z0 >= z1:
		return
	d = np.hypot(xx[z0:z1, x0:x1] - cx, zz[z0:z1, x0:x1] - cz)
	keep[z0:z1, x0:x1] = np.maximum(keep[z0:z1, x0:x1], 1.0 - smooth01(r_full, r_full + fade, d))

for x, z, r, why in place["items"]:
	kind = why.split(":")[0]
	if kind in ("site", "loc", "flat", "haven_door", "haven7"):
		keep_disc(x, z, r + 10.0, 30.0)
	elif kind == "frontier":
		keep_disc(x, z, r + 8.0, 22.0)
	elif kind == "pools":
		keep_disc(x, z, r + 8.0, 20.0)
	else:                                   # people, spawns, points, props, lamps
		keep_disc(x, z, r + 3.0, 10.0)
for p in json.load(open("tools/terrain/north_sites.json")).get("pools", []):
	keep_disc(p["x"], p["z"], p["r"] + 8.0, 20.0)
for x0r, z0r, x1r, z1r, _ in place.get("rects", []):
	sel = (xx >= x0r - 10) & (xx <= x1r + 10) & (zz >= z0r - 10) & (zz <= z1r + 10)
	keep[sel] = 1.0
# the reservoir (an ellipse) and its shore
L = place.get("lake") or {}
if L:
	e = np.hypot((xx - L["x"]) / L["rx"], (zz - L["z"]) / L["rz"])
	keep = np.maximum(keep, 1.0 - smooth01(1.15, 1.45, e))
# the roads: their beds and banks, and a margin
road_pts = []
for line in json.load(open("data/roads.json"))["roads"]:
	for a, b in zip(line[:-1], line[1:]):
		n = max(1, int(np.hypot(b[0] - a[0], b[1] - a[1])))
		for t in np.linspace(0, 1, n + 1):
			road_pts.append((a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t))
rd = dist_to(road_pts)
keep = np.maximum(keep, 1.0 - smooth01(14.0, 30.0, rd))
# anything the old ground mask paints as road (the original square's roads have no lines)
rm = ndimage.distance_transform_edt(mask[:, :, 0] < 90)
keep = np.maximum(keep, 1.0 - smooth01(12.0, 28.0, rm))
# the old map's cut grids (props there follow a stored offset)
reg = json.load(open("data/region.json"))
for c in reg.get("cuts", []):
	sel = (xx >= c["x0"] - 8) & (xx <= c["x0"] + c["w"] * c["step"] + 8) & (zz >= c["z0"] - 8) & (zz <= c["z0"] + c["d"] * c["step"] + 8)
	keep[sel] = 1.0
# the map's own edge
edge = np.minimum.reduce([xx - X0, X1 - xx, zz - Z0, Z1 - zz])
keep = np.maximum(keep, 1.0 - smooth01(4.0, 16.0, edge))

hs = ndimage.gaussian_filter(h0, 4.0)
gz, gx = np.gradient(hs)
slope = np.degrees(np.arctan(np.hypot(gx, gz)))
# the original square: only its steep walls, well away from its flat ground (where its buildings and props stand)
old = (xx < 500) & (zz > -500)
gentle_old = old & (slope < 24.0)
far_from_gentle = smooth01(18.0, 40.0, ndimage.distance_transform_edt(~gentle_old))
keep = np.where(old, np.maximum(keep, 1.0 - far_from_gentle), keep)
free = 1.0 - np.clip(keep, 0, 1)

# ---------------------------------------------------------------- washes
# The valley's ground is rolling noise full of closed hollows, so water routed over it never gathers into streams of
# any length. The washes are traced instead: from seed points on sloping ground a line runs downhill over the ground
# smoothed broadly (so it follows the lie of the land, not every bump), keeping some of its heading and wandering a
# little, until the ground flattens out, it meets another wash or anything kept. Its bed only ever goes down, it grows
# deeper and wider along its length, and it fans out shallow where it ends.
h16 = ndimage.gaussian_filter(h0, 14.0)
g16z, g16x = np.gradient(h16)
s16 = np.degrees(np.arctan(np.hypot(g16x, g16z)))
wig = noise(40, 571) - 0.5
rng = np.random.default_rng(57)
def at(a, x, z):
	"""bilinear sample of a map array at world x, z"""
	fx, fz = x - X0, z - Z0
	i, j = int(fz), int(fx)
	if i < 0 or j < 0 or i >= D - 1 or j >= W - 1:
		return None
	u, v = fx - j, fz - i
	return (a[i, j] * (1 - u) + a[i, j + 1] * u) * (1 - v) + (a[i + 1, j] * (1 - u) + a[i + 1, j + 1] * u) * v
taken = np.zeros((D, W), bool)
traces = []
seeds = [(x + rng.uniform(-25, 25), z + rng.uniform(-25, 25)) for z in range(Z0 + 40, Z1 - 40, 55) for x in range(X0 + 40, X1 - 40, 55)]
rng.shuffle(seeds)
for sx, sz in seeds:
	f, sl = at(free, sx, sz), at(s16, sx, sz)
	if f is None or f < 0.7 or not (4.0 < sl < 26.0):
		continue
	x, z, dx, dz = sx, sz, 0.0, 0.0
	pts, flat = [], 0
	for step in range(500):
		gx_, gz_ = at(g16x, x, z), at(g16z, x, z)
		if gx_ is None:
			break
		gl = np.hypot(gx_, gz_) + 1e-9
		ddx, ddz = -gx_ / gl, -gz_ / gl
		w = at(wig, x, z) * 1.4
		ddx, ddz = ddx * np.cos(w) - ddz * np.sin(w), ddx * np.sin(w) + ddz * np.cos(w)
		if step:
			ddx, ddz = dx * 0.75 + ddx * 0.25, dz * 0.75 + ddz * 0.25
		l = np.hypot(ddx, ddz) + 1e-9
		dx, dz = ddx / l, ddz / l
		x, z = x + dx, z + dz
		f = at(free, x, z)
		if f is None or f < 0.3:
			break
		ix, iz = int(round(x - X0)), int(round(z - Z0))
		if step > 6 and taken[max(iz - 3, 0):iz + 4, max(ix - 3, 0):ix + 4].any():
			pts.append((x, z))
			break
		# circling in a hollow: stop where it comes back near itself
		if len(pts) > 12 and min(np.hypot(px - x, pz - z) for px, pz in pts[:-10]) < 3.0:
			break
		# climbing out of a hollow: the smoothed ground no longer falls along it
		if len(pts) > 20 and at(h16, x, z) > at(h16, *pts[-20]) + 0.3:
			break
		pts.append((x, z))
		flat = flat + 1 if at(s16, x, z) < 1.5 else 0
		if flat > 18:
			break
	if len(pts) < 70:
		continue
	for (x, z) in pts:
		taken[int(round(z - Z0)), int(round(x - X0))] = True
	traces.append(pts)
chan = np.zeros((D, W), bool)
depth_c = np.zeros((D, W))
half_c = np.ones((D, W))
bed_c = np.zeros((D, W))
for pts in traces:
	n = len(pts)
	bed = 1e9
	for k, (x, z) in enumerate(pts):
		s_ = k / 230.0
		end = min(1.0, (n - 1 - k) / 30.0)                  # the last 30 m: shallower and wider, a fan
		dep = (0.4 + 1.0 * min(s_, 1.0)) * (0.4 + 0.6 * end) * min(1.0, k / 15.0 + 0.25)
		hw = (1.8 + 3.6 * min(s_, 1.0)) * (1.0 + (1.0 - end) * 0.8)
		gy = at(hs, x, z)
		bed = min(bed, gy - dep)
		bed = max(bed, gy - 3.0)
		ix, iz = int(round(x - X0)), int(round(z - Z0))
		chan[iz, ix] = True
		depth_c[iz, ix] = gy - bed
		half_c[iz, ix] = hw
		bed_c[iz, ix] = bed
print("washes traced: %d, %.1f km" % (len(traces), sum(len(t) for t in traces) / 1000.0))
# each cell takes the nearest channel cell's size and bed
dch, (iz, ix) = ndimage.distance_transform_edt(~chan, return_indices=True)
half = half_c[iz, ix]
dep = depth_c[iz, ix] * free[iz, ix]
bedy = hs[iz, ix] - dep                    # the traced bed (it only goes down), eased off where the ground is kept
u = dch / half
# the cross-section: a flat bed to 45% of the half width, a steep bank, a soft lip back to the ground
bank = np.where(u < 0.45, 0.0, smooth01(0.45, 1.0, u) * dep)
target = bedy + bank
inwash = (u < 1.6) & (dep > 0.05)
lip = smooth01(1.0, 1.6, u)
washed = np.where(inwash, np.minimum(h0, target) * (1.0 - lip) + h0 * lip, h0)
washed = h0 + (washed - h0) * free
wash_bed = np.where(inwash, (1.0 - smooth01(0.45, 0.9, u)) * np.clip(dep / 0.8, 0, 1) * free, 0.0)

# ---------------------------------------------------------------- shelves and gullies on the steep ground
steep = smooth01(20.0, 34.0, slope)
patch = smooth01(0.3, 0.6, noise(48, 561))                # where the beds show (broken up, not everywhere)
band = 2.8 + 2.4 * noise(90, 562)                          # bed thickness 2.8..5.2 m, changing across the map
# the beds dip: a few centimetres a metre, toward a heading that turns slowly across the map, and warp
dip = noise(300, 568) * 2.0 * np.pi
tilt = 0.035 * (xx * np.cos(dip) + zz * np.sin(dip)) + (noise(160, 563) - 0.5) * 14.0 + (noise(40, 564) - 0.5) * 3.0
t = (washed + tilt) / band
fl = np.floor(t)
fr = t - fl
# each bed: a tread that keeps 30% of the slope, then a riser over the last 30% of the bed
prof = fr * 0.3 + 0.7 * smooth01(0.7, 0.97, fr)
terr = (fl + prof) * band - tilt
shelf_w = steep * patch * free * 0.85
shelved = washed + (terr - washed) * shelf_w
# gullies: rills straight down the steep faces, 5 to 9 m apart, a metre deep at most, broken along their length
nx, nz = -gx, -gz
nl = np.hypot(nx, nz) + 1e-6
ax_, az_ = -nz / nl, nx / nl                               # across the slope
across = xx * ax_ + zz * az_
period = 5.0 + 4.0 * noise(70, 565)
ph = across / period + noise(25, 566) * 1.5
rill = np.clip(1.0 - np.abs((ph - np.floor(ph)) - 0.5) * 4.0, 0, 1) ** 2
gully = rill * smooth01(26.0, 40.0, slope) * smooth01(0.35, 0.65, noise(30, 567)) * free * 0.9
shaped = shelved - gully
shaped = np.where(np.isfinite(shaped), shaped, h0)

dh = shaped - h0
print("cells changed > 5 cm: %.1f%%  > 50 cm: %.1f%%   deepest cut %.2f m, highest raise %.2f m" % (
	(np.abs(dh) > 0.05).mean() * 100, (np.abs(dh) > 0.5).mean() * 100, -dh.min(), dh.max()))
print("wash cells %d (%.2f km of bed at ~1 m), shelves on %.1f%% of the map, gullies on %.1f%%" % (
	chan.sum(), chan.sum() / 1000.0, (shelf_w > 0.2).mean() * 100, (gully > 0.2).mean() * 100))
kept_changed = (np.abs(dh) > 0.02) & (keep > 0.999)
print("cells kept that changed: %d" % kept_changed.sum())
if REPORT:
	np.save("/tmp/shape_dh.npy", dh.astype(np.float32))
	np.save("/tmp/shape_keep.npy", keep.astype(np.float32))
if DRY:
	sys.exit(0)
shaped.astype(np.float32).tofile("data/height.f32")
m2 = mask.copy()
m2[:, :, 1] = np.maximum(m2[:, :, 1], (np.clip(wash_bed * 0.75, 0, 1) * 255).astype(np.uint8))
Image.fromarray(m2).save("data/mask.png")
print("wrote data/height.f32 and data/mask.png")
