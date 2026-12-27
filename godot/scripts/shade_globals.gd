# (build 101) What build 101 keeps in the project's settings, set from here as well: a game updated over an older APK
# (patcher.gd) has the new scripts and pictures but the APK's own settings, and a shader asking for a picture that isn't
# listed there doesn't draw at all. The first script after the patch goes on calls this, before any shader is read.
extends RefCounted

static var _registered := false
static var _keep: Array = []

static func ensure() -> void:
	# The rendering server's global list is editor-only. Exported games have
	# the declarations in their installed project settings, including when
	# they run newer scripts from a patch pack.
	if _registered:
		return
	_registered = true
	var pics := {"gfx_noise": "res://tex/gnoise.png", "gfx_fbm": "res://tex/gfbm.png"}
	for k in pics:
		if not ProjectSettings.has_setting("shader_globals/" + k):
			var t: Texture2D = load(pics[k])
			print("SHADEGLOBALS added ", k)
			_keep.append(t)
			RenderingServer.global_shader_parameter_add(k, RenderingServer.GLOBAL_VAR_TYPE_SAMPLER2D, t)
	# (build 105) the scanned surfaces' four sets
	var sets := {"scan_wa": "res://tex/wall_a.jpg", "scan_wn": "res://tex/wall_n.jpg", "scan_ga": "res://tex/ground_a.webp", "scan_gn": "res://tex/ground_n.jpg"}
	for k in sets:
		if not ProjectSettings.has_setting("shader_globals/" + k):
			var a = load(sets[k])
			print("SHADEGLOBALS added ", k)
			_keep.append(a)
			RenderingServer.global_shader_parameter_add(k, RenderingServer.GLOBAL_VAR_TYPE_SAMPLER2DARRAY, a)
	# (build 106) the room you're in, corner to corner (room_light.gd)
	for k in ["room_lo", "room_hi"]:
		if not ProjectSettings.has_setting("shader_globals/" + k):
			RenderingServer.global_shader_parameter_add(k, RenderingServer.GLOBAL_VAR_TYPE_VEC3, Vector3.ZERO)
	# a slow frame is caught up on by at most four of the sixty steps a second, not eight (each one makes the next frame
	# slower still); and the steps keep to the clock, since the view goes smoothly between them (player._smooth_off)
	Engine.max_physics_steps_per_frame = 4
	Engine.physics_jitter_fix = 0.0
