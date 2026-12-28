shader_type spatial;
// Invisible stand-in for PolyBlackHole's dark centre. It only writes depth, so ribbons
// and other transparent objects behind the hole are hidden by it.
render_mode unshaded, depth_draw_always, shadows_disabled, fog_disabled;

void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}
