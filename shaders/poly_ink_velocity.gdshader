shader_type canvas_item;
// PolyInk pass 1 - advect the velocity field and add forces.
//
// Reads last step's projected velocity (u_velocity: xy = velocity, z = curl) and
// writes the new, not-yet-divergence-free velocity. Velocity is in field heights per
// second, so the look doesn't depend on the grid resolution.
// blend_disabled: these targets hold data, not colour, so nothing may alpha-blend.
render_mode unshaded, blend_disabled;

const int MAX_BRUSHES = 11;   // 8 influences + 3 idle stirrers (PolyInk.MAX_BRUSHES)

uniform sampler2D u_velocity : filter_linear, repeat_disable;
uniform vec2 u_texel = vec2(0.005, 0.005);
uniform float u_aspect = 1.0;      // field width / height
uniform float u_dt = 0.0166667;
uniform float u_drag = 0.3;
uniform float u_swirl = 0.3;
uniform bool u_reset = false;

// Brushes live in "height space": x in 0..aspect, y in 0..1.
uniform int u_brush_count = 0;
uniform vec4 u_brush_path[11];     // xy = previous position, zw = current
uniform vec4 u_brush_motion[11];   // xy = velocity, z = radius, w = signed weight

float segment_distance(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 1e-8), 0.0, 1.0);
	return distance(p, a + ab * t);
}

void fragment() {
	if (u_reset) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	} else {
		vec2 inv_aspect = vec2(1.0 / u_aspect, 1.0);
		vec2 here = texture(u_velocity, UV).xy;
		vec2 vel = texture(u_velocity, UV - here * inv_aspect * u_dt).xy;
		vel *= exp(-u_drag * u_dt);

		// Vorticity confinement: push around each eddy's centre, restoring the small
		// swirls that the advection step blurs away.
		float curl = texture(u_velocity, UV).z;
		float cl = abs(texture(u_velocity, UV - vec2(u_texel.x, 0.0)).z);
		float cr = abs(texture(u_velocity, UV + vec2(u_texel.x, 0.0)).z);
		float cd = abs(texture(u_velocity, UV - vec2(0.0, u_texel.y)).z);
		float cu = abs(texture(u_velocity, UV + vec2(0.0, u_texel.y)).z);
		vec2 grad = vec2(cr - cl, cu - cd);
		grad /= length(grad) + 1e-4;
		vel += vec2(grad.y, -grad.x) * curl * u_swirl;

		vec2 p = vec2(UV.x * u_aspect, UV.y);
		for (int i = 0; i < u_brush_count; i++) {
			vec4 path = u_brush_path[i];
			vec4 motion = u_brush_motion[i];
			float r = max(motion.z, 1e-4);
			float d = segment_distance(p, path.xy, path.zw) / r;
			float fall = exp(-d * d * 3.0) * min(abs(motion.w), 1.0);
			// Drag the fluid along with the brush, in proportion to how fast it moves.
			float moving = smoothstep(0.0, 0.05, length(motion.xy));
			vel = mix(vel, motion.xy, fall * moving * 0.6);
			// Repellers also blow the fluid outward.
			if (motion.w < 0.0) {
				vec2 away = p - path.zw;
				vel += away / (length(away) + 1e-4) * fall * min(d, 1.0) * 6.0 * u_dt;
			}
		}

		// Closed container: no flow through the walls.
		vec2 edge = min(UV, 1.0 - UV) / u_texel;
		vel *= step(vec2(1.0), edge);

		COLOR = vec4(clamp(vel, vec2(-8.0), vec2(8.0)), 0.0, 1.0);
	}
}
