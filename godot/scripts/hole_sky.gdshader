shader_type sky;
#include "res://scripts/hole.gdshaderinc"
void sky() {
	COLOR = hole_sky(EYEDIR, TIME) + hole_stars(EYEDIR, TIME);
}
