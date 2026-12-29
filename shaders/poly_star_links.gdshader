shader_type spatial;
// PolyStarBody's lines: one quad for every pair of stars, folded away when they are too far
// apart (layout in PolyStarBody._build_links).
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/star_body.gdshaderinc"

uniform float u_link_width = 0.0035;
uniform float u_link_brightness = 0.8;
uniform float u_pulse = 0.8;

varying vec3 v_col;
varying float v_run;

void vertex() {
	int i = int(VERTEX.x + 0.5);
	int j = int(VERTEX.y + 0.5);
	vec3 a = star_at(i);
	vec3 b = star_at(j);
	float reach = u_link_distance * u_scale * (1.0 + u_beat * u_beat_reach_amount);
	if (is_joint(i) && is_joint(j)) { reach *= 1.3; }
	float close = 1.0 - length(a - b) / reach;
	v_col = vec3(0.0);
	v_run = 0.0;
	POSITION = vec4(0.0, 0.0, 0.0, 1.0);
	if (close > 0.0) {
		vec3 va = (VIEW_MATRIX * vec4(a, 1.0)).xyz;
		vec3 vb = (VIEW_MATRIX * vec4(b, 1.0)).xyz;
		vec3 at = mix(va, vb, UV.x);
		vec3 across = normalize(cross(vb - va, at) + vec3(1e-7));
		POSITION = PROJECTION_MATRIX * vec4(at + across * VERTEX.z * u_link_width * u_scale * 0.5 * (0.6 + close), 1.0);
		v_col = palette(mix(star_tone(i), star_tone(j), UV.x)) * smoothstep(0.0, 0.5, close) * u_present;
		v_run = UV.x + hash(uint(i * 241 + j)) * 9.0;
	}
}

void fragment() {
	float spark = pow(0.5 + 0.5 * cos((v_run - u_time * 0.7) * TAU), 24.0) * u_pulse;
	ALBEDO = v_col * (u_link_brightness * 0.6 + spark * 2.0) * u_brightness;
}
