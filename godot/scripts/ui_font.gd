class_name UIFont
# Build 111: the game's own lettering. Everything had been set in the engine's stand-in font. The wrist computer, the screens
# and the numbers are in Share Tech (cut a little larger: tools/tex/uifont.py), the titles in Bebas Neue (both SIL Open Font License); what neither has (arrows, ticks,
# other alphabets) still comes from the engine's.
static var _done := false
static var head: Font

static func apply() -> void:
	if _done:
		return
	_done = true
	var old := ThemeDB.fallback_font
	for e in [["res://fonts/ashfall-tech.woff2", true], ["res://fonts/bebas-neue.woff2", false]]:
		if not ResourceLoader.exists(e[0]):
			continue
		var f := load(e[0]) as FontFile
		if f == null:
			continue
		f.fallbacks = [old]
		if e[1]:
			ThemeDB.fallback_font = f
			ThemeDB.get_default_theme().default_font = f
		else:
			head = f

static func title(l: Control, size := 0) -> void:
	if head:
		l.add_theme_font_override("font", head)
	if size > 0:
		l.add_theme_font_size_override("font_size", size)
