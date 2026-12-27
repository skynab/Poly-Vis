shader_type spatial;
// Display surface for PolyInk.gd - lays the simulated ink over the base colour.
// The dye already carries its own colour, so there is no colormap lookup here.
render_mode unshaded, cull_disabled, shadows_disabled;

// The dye ping-pongs between two viewports; u_show_b picks the one written last.
uniform sampler2D u_dye_a : filter_linear, repeat_disable;
uniform sampler2D u_dye_b : filter_linear, repeat_disable;
uniform bool u_show_b = false;
uniform vec2 u_size = vec2(10.0, 6.0);
uniform vec2 u_dye_texel = vec2(0.001, 0.001);

uniform vec3 u_base_color : source_color = vec3(0.01, 0.01, 0.02);
uniform float u_brightness : hint_range(0.0, 4.0) = 1.2;
uniform float u_contrast : hint_range(0.0, 2.0) = 1.0;
uniform float u_relief : hint_range(0.0, 1.0) = 0.3;

varying vec2 v_uv;

vec4 dye_at(vec2 uv) {
	return u_show_b ? texture(u_dye_b, uv) : texture(u_dye_a, uv);
}

void vertex() {
	v_uv = VERTEX.xy / u_size + 0.5;   // same mapping as PolyInk._to_field()
}

void fragment() {
	vec4 dye = dye_at(v_uv);
	float cover = clamp(dye.a, 0.0, 1.0);
	vec3 ink = dye.rgb / max(dye.a, 1e-4);
	cover = pow(cover, max(u_contrast, 0.0001));

	// Fake a wet surface: treat coverage as height and light it from the top left.
	if (u_relief > 0.0) {
		vec2 e = u_dye_texel * 1.5;
		vec2 slope = vec2(dye_at(v_uv + vec2(e.x, 0.0)).a - dye_at(v_uv - vec2(e.x, 0.0)).a,
				dye_at(v_uv + vec2(0.0, e.y)).a - dye_at(v_uv - vec2(0.0, e.y)).a);
		vec3 n = normalize(vec3(-slope * 8.0, 1.0));
		float light = dot(n, normalize(vec3(-0.5, 0.6, 0.8))) / 0.7155;   // 1 when flat
		ink *= mix(1.0, clamp(light, 0.2, 2.0), u_relief);
	}

	ALBEDO = mix(u_base_color, ink * u_brightness, cover);
}
