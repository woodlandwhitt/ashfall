#!/usr/bin/env python3
# (build 52) Meridian, 1923: the dream's area files. The city itself is built by scripts/dream.gd; this writes what
# the engine loads for an area: the ground's heights (level streets, the harbour falling away to the south, and past
# the edge of the dream, nothing: a drop into white), the region (its bounds, where you arrive, the people), and an
# empty world file (the dream's points are put in by dream.gd).   python3 tools/dream/gen.py
import json, math, os, random, struct
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "../../data/dream")
X0, X1, Z0, Z1 = 3700.0, 4300.0, -300.0, 300.0
CX, CZ = 4000.0, 0.0
W = int(X1 - X0) + 1
D = int(Z1 - Z0) + 1
def height(x, z):
    # the dream reaches about 200 m from the clock tower; past it the ground falls away into the white
    r = max(abs(x - CX) / 175.0, (z - CZ) / 205.0 if z > CZ else (CZ - z) / 205.0)
    if r > 1.0:
        return -40.0 * min(1.0, (r - 1.0) * 6.0)
    # the harbour: the wharf's edge at z 150, the water beyond
    if z > 152.0:
        return -3.5
    return floor_at(x, z)
# (build 107) what's laid on the ground: pavements a kerb high, the plaza, its lawns, the wharf's timbers, the floors of
# Market Street's shops, the station. It was all level with the road, so everyone walked ankle deep in the pavements.
# (On the very edge of a kerb, half: the grid's a metre, and a slope half in and half out of the stone shows least.)
AVES = [3880.0, 3920.0, 3960.0, 4000.0, 4040.0, 4080.0, 4120.0]
ROWS = [(-114, -86), (-74, -46), (-34, 34), (46, 74), (86, 114)]
RECTS = [(3964.0, 4036.0, -36.0, 36.0, 0.2), (3900.0, 4100.0, 130.0, 151.0, 0.25), (3955.0, 4045.0, -160.0, -128.0, 0.1), (3940.0, 4060.0, -178.0, -160.0, 0.1)]
for i in range(6):
    for a, b in ROWS:
        if not (abs((AVES[i] + AVES[i + 1]) / 2 - CX) < 40 and a == -34):
            RECTS.append((AVES[i] + 4.0, AVES[i + 1] - 4.0, a - 2.0, b + 2.0, 0.145))
LAWNS = [(CX + sx * 20 - 11, CX + sx * 20 + 11, sz * 20 - 11, sz * 20 + 11, 0.25) for sx in (-1, 1) for sz in (-1, 1)]
SHOPS = [(a, b, 46.0, 60.0, 0.25) for a, b in ((3926, 3939), (3940, 3954), (3966, 3978.5), (3980, 3994), (4006, 4022), (4023, 4034))] + [(3966, 3994, 60.0, 74.0, 0.25)]
def floor_at(x, z):
    h = 0.0
    for L in (RECTS, LAWNS, SHOPS):
        for x0, x1, z0, z1, y in L:
            if x0 <= x <= x1 and z0 <= z <= z1:
                h = (h + y) / 2 if x in (x0, x1) or z in (z0, z1) else y
    return h
hs = bytearray()
for iz in range(D):
    for ix in range(W):
        hs += struct.pack("<f", height(X0 + ix, Z0 + iz))
open(os.path.join(OUT, "height.f32"), "wb").write(hs)

rng = random.Random(1923)
SUITS = ["#3a3a40", "#4a3f36", "#2e3440", "#5a4a3a", "#44443c", "#3c4038", "#5c5048"]
DRESSES = ["#8a4a4a", "#4a6a8a", "#c8b48a", "#6a8a6a", "#8a7a5a", "#5a4a6a", "#b89a7a"]
SKINS = ["#c8a088", "#a07860", "#e0b8a0", "#7a5a44", "#d0a890", "#5a4030"]
def look(fem, hat=None, body=None, coat=None, bulk=1.0):
    l = {"body": body or rng.choice(DRESSES if fem else SUITS), "skin": rng.choice(SKINS), "fem": fem, "bulk": bulk}
    if hat:
        l["hat"] = hat
    if coat:
        l["coat"] = coat
    return l
npcs = []
def N(id, name, x, z, rot, lk, wander=None, scale=1.0):
    npcs.append({"id": id, "name": name, "x": x, "z": z, "y": 0.0, "rot": rot, "wander": {"r": wander} if wander else None, "scale": scale, "look": lk})
# the people of the story
N("tommy", "Tommy Quill", 4007.0, -112.0, 0.0, look(False, "flatcap", "#5a4a3a"), scale=0.82)
N("dr_conductor", "The Conductor", 4000.0, -152.0, 0.0, look(False, "cap", "#2a2e44"))
N("nick", "Nick Arden", 3978.5, 69.5, 1.57, look(False, None, "#2a2a30"))
N("rosa", "Rosa Vance", 3986.0, 70.5, -1.57, look(True, None, "#6a1a2a"))
N("sal", "Sal Marconi", 3971.5, 53.0, 3.14, look(False, None, "#e0dcd0"))
N("hester_gold", "Hester Gold", 3987.0, 55.5, 3.14, look(True, None, "#3a3a3a"))
N("pruitt", "Mr. Pruitt", 4014.0, 54.5, 3.14, look(False, None, "#3a2a2a"))
N("rhodes", "Lemuel Rhodes", 4028.5, 55.0, 3.14, look(False, None, "#4a4038"))
N("otto", "Otto Pell", 3947.0, 55.0, 3.14, look(False, None, "#6a5a40"))
N("bright", "Ezra Bright", 3932.5, 55.0, 3.14, look(False, None, "#3a3a44"))
N("kelly", "Officer Kelly", 3967.0, 36.5, 0.8, look(False, "cap", "#1e2440"))
N("dutch", "Dutch Mahoney", 4041.0, 131.0, -2.4, look(False, "flatcap", "#4a4036", bulk=1.15))
N("sam", "Sam Okoye", 4062.0, -38.5, 0.3, look(False, "flatcap", "#4a5a6a"))
N("addie", "Addie", 4006.0, 12.0, 2.6, look(True, None, "#e8c858"), scale=0.78)
# the crowd: walking the avenue and the plaza, at the shop windows, waiting at the station, on the wharf
spots = [(4000, -100, 18), (3990, -60, 20), (4010, 20, 24), (3985, -10, 22), (4020, -20, 20), (3940, 40, 18), (4060, 40, 18),
    (3960, -80, 16), (4040, -80, 16), (4000, 90, 22), (3990, 130, 16), (4030, 128, 12), (3920, 0, 14), (4080, 0, 14)]
for i in range(30):
    sx, sz, r = spots[i % len(spots)]
    fem = rng.random() < 0.45
    hat = rng.choice(["cloche", "cloche", None]) if fem else rng.choice(["fedora", "fedora", "bowler", "flatcap", None])
    N("dr_folk%d" % i, "Passer-by", sx + rng.uniform(-6, 6), sz + rng.uniform(-6, 6), rng.uniform(-3.1, 3.1), look(fem, hat), wander=r)
# (build 107) the master of the Constance, at the foot of the gangway (after the crowd, so nobody in it changes)
N("dr_captain", "Captain Solheim", 3985.2, 142.6, 3.0, {"body": "#141a2c", "skin": "#b98c6c", "fem": False, "bulk": 1.05, "hat": "cap", "cut": "uniform", "coat": "#141a2c", "hair": "#d8d4c8", "beard": True, "brass": 0.8})
region = {"region": {"x0": X0, "x1": X1, "z0": Z0, "z1": Z1}, "chunk": 64, "heightSize": [W, D], "solids": [], "pools": [], "points": [],
    "locs": {}, "npcs": npcs, "enemies": [], "etypes": {}, "lamps": [], "start": {"x": 4000.0, "z": -168.0}, "dialogue": {}}
json.dump(region, open(os.path.join(OUT, "region.json"), "w"))
json.dump({"spawns": [], "chests": [], "pickups": [], "terminals": [], "benches": [], "points": []}, open(os.path.join(OUT, "world.json"), "w"))
print("dream: %dx%d heights, %d people" % (W, D, len(npcs)))
