class_name DreamHats
# 1923's hats. (build 62) made for the day; (build 107) turned on the same lathe as the valley's (hats.gd), smooth, in felt
# and straw and ribbon, and fitted to the heads people have now. This picks what goes with whom.
const KINDS := ["fedora", "bowler", "boater", "flatcap", "peaked", "cloche", "sunhat"]
const RIBBONS := [Color(0.05, 0.06, 0.14), Color(0.3, 0.03, 0.04), Color(0.03, 0.03, 0.03), Color(0.06, 0.18, 0.12), Color(0.24, 0.16, 0.08)]

static func kind_of(kind: String, fem: bool) -> String:
	if kind == "cap":
		return "peaked"
	if fem and not kind in ["cloche", "sunhat"]:
		return "cloche"
	if not fem and kind in ["cloche", "sunhat"] or not kind in KINDS:
		return "cloche" if fem else "fedora"
	return kind

static func add(root: Node3D, kind0: String, col: Color) -> MeshInstance3D:
	var skel := root.find_child("Skeleton3D", true, false) as Skeleton3D
	if skel == null or kind0 == "":
		return null
	var hb := skel.find_bone("Head")
	if hb < 0:
		return null
	var fem := skel.get_bone_global_rest(hb).origin.y < 1.58
	var kind := kind_of(kind0, fem)
	var trim: Color = RIBBONS[absi(hash(col.to_html())) % RIBBONS.size()]
	if kind in ["boater", "sunhat"]:
		col = Color(0.72, 0.58, 0.33) if kind == "boater" else Color(0.66, 0.55, 0.37)
	elif kind == "cloche":
		trim = col.darkened(0.5) if col.get_luminance() > 0.1 else col.lightened(0.3)
	var ba := BoneAttachment3D.new()
	ba.bone_name = "Head"
	skel.add_child(ba)
	var mi := MeshInstance3D.new()
	mi.name = "Hat"
	mi.mesh = Hats.mesh(kind)
	mi.transform = Hats.fit(kind, fem)
	mi.material_override = Hats.material(kind, col, trim, true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ba.add_child(mi)
	return mi
