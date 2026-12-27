shader_type canvas_item;
// PolyPhysarum pass 2a - blur and evaporate the trail map. RGB = one trail per species.
// The agents are then drawn on top in the same viewport (poly_physarum_deposit).
render_mode unshaded, blend_disabled;

uniform sampler2D u_trail : filter_nearest, repeat_enable;
uniform vec2 u_field = vec2(1280.0, 720.0);
uniform float u_keep = 0.95;     // fraction left after this step
uniform float u_blur = 0.3;      // 0 = none, 1 = full 3x3 average
uniform bool u_reset = false;

uniform int u_influence_count = 0;
uniform vec4 u_influence[8];     // xy = pixel, z = radius, w = signed pull

void fragment() {
	vec3 sum = vec3(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			sum += texture(u_trail, UV + vec2(float(x), float(y)) / u_field).rgb;
		}
	}
	vec3 trail = mix(texture(u_trail, UV).rgb, sum / 9.0, u_blur) * u_keep;
	// Poison dissolves the trail so the hole opens at once.
	for (int i = 0; i < u_influence_count; i++) {
		vec4 f = u_influence[i];
		if (f.w < 0.0) {
			float d = distance(UV * u_field, f.xy) / max(f.z, 1.0);
			trail *= mix(1.0, 0.85, (1.0 - smoothstep(0.7, 1.0, d)) * -f.w);
		}
	}
	COLOR = u_reset ? vec4(0.0, 0.0, 0.0, 1.0) : vec4(trail, 1.0);
}
