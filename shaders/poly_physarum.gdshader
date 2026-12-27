shader_type spatial;
// Display surface for PolyPhysarum.gd - colours the trail map.
render_mode unshaded, cull_disabled, shadows_disabled;

// The trail ping-pongs between two viewports; u_show_b picks the one written last.
uniform sampler2D u_trail_a : filter_linear, repeat_enable;
uniform sampler2D u_trail_b : filter_linear, repeat_enable;
uniform bool u_show_b = false;
uniform vec2 u_size = vec2(10.0, 6.0);

uniform sampler2D u_colormap : source_color, filter_linear, repeat_disable;
uniform int u_species = 1;
uniform float u_gain = 1.0;
uniform float u_contrast : hint_range(0.0, 2.0) = 1.0;
uniform float u_brightness : hint_range(0.0, 4.0) = 1.2;
uniform vec3 u_base_color : source_color = vec3(0.01, 0.01, 0.02);

varying vec2 v_uv;

float level(float v) {
	return pow(1.0 - exp(-v * u_gain * 0.35), max(u_contrast, 0.0001));
}

void vertex() {
	v_uv = VERTEX.xy / u_size + 0.5;   // same mapping as PolyPhysarum._to_field()
}

void fragment() {
	vec3 trail = u_show_b ? texture(u_trail_b, v_uv).rgb : texture(u_trail_a, v_uv).rgb;
	vec3 col;
	if (u_species == 1) {
		// One species: density runs along the colormap.
		float v = level(trail.r);
		col = mix(u_base_color, texture(u_colormap, vec2(v, 0.5)).rgb * u_brightness,
				smoothstep(0.0, 0.25, v));
	} else {
		// Several: each takes its own colour, spaced along the colormap.
		vec3 light = vec3(0.0);
		float cover = 0.0;
		for (int i = 0; i < u_species; i++) {
			float v = level(trail[i] * float(u_species));
			light += texture(u_colormap, vec2((float(i) + 0.5) / float(u_species), 0.5)).rgb * v;
			cover = max(cover, v);
		}
		col = u_base_color * (1.0 - cover) + light * u_brightness;
	}
	ALBEDO = col;
}
