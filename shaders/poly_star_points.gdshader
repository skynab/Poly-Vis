shader_type spatial;
// PolyStarBody's stars: camera-facing glows.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/star_body.gdshaderinc"

uniform float u_star_size = 0.018;

varying vec3 v_col;

void vertex() {
	int id = INSTANCE_ID;
	float size = u_star_size * u_scale * (is_joint(id) ? 2.0 : 0.7 + hash(uint(id) + 9u)) * (1.0 + u_beat * 0.6);
	v_col = palette(star_tone(id)) * star_light(id) * u_brightness * u_present;
	vec4 view = VIEW_MATRIX * vec4(star_at(id), 1.0);
	view.xy += VERTEX.xy * size * 2.0;      // the glow reaches past the star
	POSITION = PROJECTION_MATRIX * view;
}

void fragment() {
	float d = length(UV);
	float core = smoothstep(0.32, 0.12, d);
	float halo = pow(max(1.0 - d, 0.0), 3.0);
	ALBEDO = v_col * (halo * 0.45 + core);
}
