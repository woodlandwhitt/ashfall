#!/usr/bin/env python3
"""Build 106: Poly Haven's scanned models (polyhaven.com, all CC0 1.0), made light enough for a phone.
polyhaven.py SRC GLTFPACK OUT [name...]   SRC: src/<name>/ as their site gives it (gltf, 1k; api.polyhaven.com/files/<name>)
Each: fewer triangles (gltfpack; its parts kept apart), pictures no bigger than they're seen at."""
import json, os, re, subprocess as sp, sys
from PIL import Image
# name: (triangles to aim for, picture's side)
L = {
 # in your hands
 'machete': (3000, 1024), 'sledgehammer_01': (2600, 1024), 'picke_dirty_01': (4000, 1024), 'rusted_spade_01': (4500, 1024), 'wooden_axe': (3500, 1024), 
 # loose about the place
 'old_tyre': (900, 512), 'wooden_bucket_01': (1500, 512), 'can_rusted': (900, 256), 'wooden_crate_02': (1200, 512), 'wooden_crate_01': (1400, 512), 'russian_food_cans_01': (1500, 512), 'metal_jerrycan': (1400, 512), 'metal_jerrycan_green': (1400, 512),
 'Barrel_01': (1100, 512), 'Barrel_02': (1100, 512), 'barrel_03': (900, 512), 'oil_tin': (600, 256), 'trashbag': (1000, 512),
 # what you find things in
 'ammo_box': (1500, 512), 'metal_toolbox': (2000, 512), 'medical_box': (1200, 512), 'vintage_suitcase': (1800, 512), 'old_military_crate': (5400, 1024),
 # things to pick up
 'circuit_board': (4500, 512), 'alarm_clock_01': (1800, 512), 'food_apple_01': (2200, 256), 'small_oil_can_01': (1300, 256), 'Camera_01': (2600, 512),
 'vintage_pocket_watch': (1300, 256), 'mantel_clock_01': (2600, 512), 'old_gas_mask': (2600, 512),
 # standing in the world
 'tree_stump_01': (6000, 1024), 'tree_stump_02': (6000, 1024), 'dead_tree_trunk': (6000, 1024), 'dead_tree_trunk_02': (6000, 1024),
 'namaqualand_boulder_02': (3500, 1024), 'namaqualand_boulder_04': (3000, 1024), 'namaqualand_boulder_06': (3000, 1024),
 'concrete_road_barrier_02': (1500, 1024), 'covered_car': (4500, 1024), 'barrel_stove': (2600, 512), 'portable_generator': (4500, 1024), 'cardboard_box_01': (900, 512),
 # (build 110) in people's yards
 'rusted_wheel_rim_01': (900, 256), 'hand_truck': (1600, 512), 'wine_barrel_01': (900, 512), 'watering_can_metal_01': (1000, 256), 'wooden_bucket_02': (900, 512), 'small_lpg_tank': (1100, 512),
 'stone_fire_pit': (1500, 512), 'wicker_basket_01': (1500, 512), 'metal_jug': (700, 256), 'exterior_aircon_unit': (1500, 512), 'planter_box_01': (1100, 512), 'wooden_broom': (900, 256), 'hatchet': (900, 256), 'wooden_ladder': (1600, 512),
 'metal_trash_can': (3500, 512), 'propane_tank': (1200, 512), 'cement_bag': (700, 512),
}
SRC, PACK, OUT = sys.argv[1:4]
for n in sys.argv[4:] or L:
	tris, side = L[n]; d = f'{SRC}/{n}'; g = json.load(open(f'{d}/{n}.gltf')); t = f'/tmp/_ph/{n}'; os.makedirs(t, exist_ok=True)
	for im in g.get('images', []):
		f = os.path.basename(im['uri']); b = re.sub(r'_1k\.(jpg|png)$', '', f); i = Image.open(f"{d}/{im['uri']}")
		new = b + '.jpg'; i = i.convert('RGB')
		if max(i.size) > side: i = i.resize((side, side * i.size[1] // i.size[0]), Image.LANCZOS)
		i.save(f'{OUT}/{new}', quality=90); im['uri'] = new; im['mimeType'] = 'image/jpeg'
	for b in g['buffers']: b['uri'] = os.path.abspath(f"{d}/{b['uri']}")
	n0 = sum(g['accessors'][p['indices']]['count'] // 3 for m in g['meshes'] for p in m['primitives'])
	os.makedirs(t, exist_ok=True)
	for b in g['buffers']:
		q = f"{t}/{os.path.basename(b['uri'])}"; sp.run(['cp', b['uri'], q]); b['uri'] = os.path.basename(q)
	json.dump(g, open(f'{t}/{n}.gltf', 'w'))
	r = min(1.0, tris / n0); a = [PACK, '-i', f'{t}/{n}.gltf', '-o', f'{OUT}/{n}.glb', '-noq', '-tr', '-kn', '-si', f'{r:.4f}'] + (['-sa'] if r < .06 else [])
	sp.run(a, check=True, capture_output=True)
	print(n, n0, '->', tris, os.path.getsize(f'{OUT}/{n}.glb') // 1024, 'KB', len(g.get('materials', [])), 'mat')
