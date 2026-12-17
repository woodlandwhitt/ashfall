# (build 62: "An actual picture frame, not just random markers. And make it a part of a quest rather than just being
# there.") The photograph on the nightstand upstairs in the Calloway house, Dustwell, is a real thing now: a tin frame
# standing on the nightstand with the picture in it (three girls on a porch rail, bleached nearly white), and the
# quest it starts, The Well Knows Us (tools/story/story62.mjs). Taking it lifts the frame off the nightstand; it's in
# your pack after that, and lies or stands where you drop it like anything else (ItemModels builds the same frame).
class_name Calloway

static var _tex: ImageTexture

# the frame stands where the nightstand's top is (Frontier._calloway: the nightstand is a kit 0.5 m long at local
# (2.6, -3.5) on the upper floor, and the house is turned half round)
static func place(main: Node) -> void:
	if Game.area != "world" or Game.flags.has("cal_photo_taken") or Game.count("cal_photo") > 0:
		return
	var c := Frontier.CALLOWAY
	var d0 := {"k": "townhouse", "x": c.x, "z": c.y, "r": 2, "w": 10.0, "d": 8.0}
	var ab := Furniture.aabb("ClassicNightstand_01")
	var sc := 0.5 / maxf(0.1, maxf(ab.size.x, ab.size.z))
	var mid := ab.get_center() * sc
	var at := Vector3(c.x - 2.6 + mid.x, Frontier.townhouse_floor2(d0) + ab.end.y * sc, c.y + 3.5 + mid.z)
	var n := frame()
	n.name = "Prop_cal_photo"
	main.add_child(n)
	# facing into the room (the house's front is world north), turned a little toward the bed
	n.global_position = at + Vector3(0, 0.002, 0.04)
	n.rotation.y = PI + 0.35

# a tin frame on a back leg, the picture behind a scratched pane; its front faces +z
static func frame() -> Node3D:
	var root := Node3D.new()
	var tin := StandardMaterial3D.new()
	tin.albedo_color = Color(0.58, 0.56, 0.5)
	tin.metallic = 0.55
	tin.roughness = 0.5
	var w := 0.16
	var h := 0.21
	var b := 0.018
	var lean := Basis(Vector3.RIGHT, -0.18)
	var face := Node3D.new()
	face.basis = lean
	face.position = Vector3(0, 0.0, 0.0)
	root.add_child(face)
	# the four sides of the frame, raised a little proud of the picture
	for e in [[Vector3(0, h - b * 0.5, 0), Vector3(w, b, 0.014)], [Vector3(0, b * 0.5, 0), Vector3(w, b, 0.014)],
			[Vector3(-w * 0.5 + b * 0.5, h * 0.5, 0), Vector3(b, h, 0.014)], [Vector3(w * 0.5 - b * 0.5, h * 0.5, 0), Vector3(b, h, 0.014)]]:
		face.add_child(_box(e[1], e[0], tin))
	# the backing board
	var board := StandardMaterial3D.new()
	board.albedo_color = Color(0.3, 0.22, 0.14)
	board.roughness = 0.9
	face.add_child(_box(Vector3(w - 0.004, h - 0.004, 0.004), Vector3(0, h * 0.5, -0.006), board))
	# the photograph itself
	var pic := StandardMaterial3D.new()
	pic.albedo_texture = picture()
	pic.roughness = 0.8
	pic.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(w - b * 2.0 + 0.004, h - b * 2.0 + 0.004)
	q.mesh = qm
	q.material_override = pic
	q.position = Vector3(0, h * 0.5, -0.0025)
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face.add_child(q)
	# the leg at the back
	var leg := _box(Vector3(0.02, h * 0.8, 0.006), Vector3(0, h * 0.4, -0.05), board)
	leg.basis = Basis(Vector3.RIGHT, 0.3)
	root.add_child(leg)
	return root

static func _box(s: Vector3, at: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = s
	mi.mesh = bm
	mi.material_override = m
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

# three girls on a porch rail, squinting into the sun, the picture bleached nearly white: drawn once, 48 x 64
static func picture() -> ImageTexture:
	if _tex != null:
		return _tex
	var W := 48
	var H := 64
	var img := Image.create(W, H, false, Image.FORMAT_RGB8)
	var paper := Color(0.86, 0.8, 0.66)
	var ink := Color(0.46, 0.38, 0.28)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1923
	for y in H:
		for x in W:
			# the sky pale at the top, the porch boards darker under the rail, a little grain all over
			var t := float(y) / H
			var c := paper.lerp(Color(0.74, 0.66, 0.52), smoothstep(0.62, 0.8, t) * 0.8)
			c = c.lerp(Color(0.95, 0.92, 0.84), clampf(1.0 - (Vector2(x, y) - Vector2(10, 6)).length() / 40.0, 0.0, 1.0) * 0.6)
			c *= 0.96 + rng.randf() * 0.06
			img.set_pixel(x, y, c)
	# the rail and its posts
	for x in W:
		for y in [40, 41]:
			img.set_pixel(x, y, ink.lerp(paper, 0.35))
	for px in [3, 24, 44]:
		for y in range(40, 52):
			img.set_pixel(px, y, ink.lerp(paper, 0.4))
	# the girls: a head and a dress each, tallest to smallest (June, Pearl, Dot)
	for g in [[12, 17, 3.2], [24, 21, 3.0], [35, 25, 2.7]]:
		var gx: int = g[0]
		var top: int = g[1]
		var hr: float = g[2]
		for y in range(top - 4, 52):
			for x in range(gx - 8, gx + 9):
				if x < 0 or x >= W:
					continue
				var a := 0.0
				var hc := Vector2(gx, top)
				if Vector2(x, y).distance_to(hc) < hr:
					a = 0.8
				elif y > top + hr and y < 43:
					var hw := 1.5 + (y - top - hr) * 0.32
					if absf(x - gx) < hw:
						a = 0.7
				elif y >= 43 and y < 50 and (absi(x - gx + 2) < 1 or absi(x - gx - 2) < 1):
					a = 0.55
				if a > 0.0:
					img.set_pixel(x, y, img.get_pixel(x, y).lerp(ink, a))
	img.generate_mipmaps()
	_tex = ImageTexture.create_from_image(img)
	return _tex
