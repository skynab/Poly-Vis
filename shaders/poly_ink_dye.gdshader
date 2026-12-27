shader_type canvas_item;
// PolyInk pass 4 - carry the ink along the velocity field and let brushes add
// (attract) or wash away (repel) ink. RGB = premultiplied linear colour, A = coverage.
render_mode unshaded, blend_disabled;

uniform sampler2D u_dye : filter_linear, repeat_disable;
uniform sampler2D u_velocity : filter_linear, repeat_disable;
uniform float u_aspect = 1.0;
uniform float u_dt = 0.0166667;
uniform float u_fade = 0.2;
uniform bool u_reset = false;

uniform int u_brush_count = 0;
uniform vec4 u_brush_path[11];     // xy = previous position, zw = current
uniform vec4 u_brush_motion[11];   // xy = velocity, z = radius, w = signed weight
uniform vec4 u_brush_ink[11];      // rgb = linear colour, a = ink laid down this step

float segment_distance(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-8), 0.0, 1.0);
	return distance(p, a + ab * t);
}

void fragment() {
	if (u_reset) {
		COLOR = vec4(0.0);
	} else {
		vec2 vel = texture(u_velocity, UV).xy;
		vec4 dye = texture(u_dye, UV - vel * vec2(1.0 / u_aspect, 1.0) * u_dt);
		dye *= exp(-u_fade * u_dt);

		vec2 p = vec2(UV.x * u_aspect, UV.y);
		for (int i = 0; i < u_brush_count; i++) {
			vec4 path = u_brush_path[i];
			vec4 ink = u_brush_ink[i];
			float d = segment_distance(p, path.xy, path.zw) / max(u_brush_motion[i].z, 1e-4);
			float amount = clamp(exp(-d * d * 6.0) * ink.a, 0.0, 1.0);
			vec4 target = u_brush_motion[i].w >= 0.0 ? vec4(ink.rgb, 1.0) : vec4(0.0);
			dye = mix(dye, target, amount);
		}
		COLOR = max(dye, vec4(0.0));
	}
}
