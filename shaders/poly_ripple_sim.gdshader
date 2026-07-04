shader_type canvas_item;
// Wave height-field simulation step for PolyRipple.gd.
//
// Runs inside one of two ping-pong SubViewports on a full-rect ColorRect, stepping
// the 2D wave equation every frame. State packs two heights: R = height at time t,
// G = height at time t-1 (needed for the second-order time integration). Each step
// reads the OTHER viewport's texture (Godot's Vulkan backend forbids a viewport
// reading its own render target). Influences push the surface up/down where they
// hover, radiating ripples. The field is a torus - neighbour sampling wraps via
// fract(), and use_hdr_2d gives a signed float target so heights can go negative.
render_mode unshaded;

uniform sampler2D u_state : filter_linear;   // R=h(t), G=h(t-1)
uniform vec2 u_texel = vec2(0.00390625, 0.00390625);
uniform float u_propagation = 0.4;   // c^2 - keep < 0.5 (CFL) for stability
uniform float u_damping = 0.997;     // per-step amplitude decay (ripples fade)
uniform bool u_reset = false;        // one-frame pulse: flatten to calm water

// Influence injection (field-space UV centres, mapped on the CPU by set_influences).
uniform int u_inject_count = 0;
uniform vec2 u_inject_pos[8];
uniform float u_inject_radius[8];
uniform float u_inject_strength[8];   // signed: + pushes the surface up, - down
uniform float u_inject_amount = 0.5;

float ht(vec2 uv) {
	return texture(u_state, fract(uv)).r;   // fract -> toroidal wrap
}

void fragment() {
	vec2 uv = UV;

	if (u_reset) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);   // flat, calm water
	} else {
		vec2 c = texture(u_state, uv).rg;
		float h = c.r;    // current height
		float hp = c.g;   // previous height

		// 5-point Laplacian of the current height field.
		vec2 tx = vec2(u_texel.x, 0.0);
		vec2 ty = vec2(0.0, u_texel.y);
		float lap = ht(uv + tx) + ht(uv - tx) + ht(uv + ty) + ht(uv - ty) - 4.0 * h;

		// Second-order wave step, damped.
		float hn = (2.0 * h - hp + u_propagation * lap) * u_damping;

		// Influence injection: drive the surface up (attract) or down (repel).
		for (int i = 0; i < u_inject_count; i++) {
			float d = distance(uv, u_inject_pos[i]);
			float fall = 1.0 - smoothstep(0.0, max(u_inject_radius[i], 0.0001), d);
			hn += fall * u_inject_amount * sign(u_inject_strength[i]);
		}

		// New height in R, the just-current height becomes previous (G).
		COLOR = vec4(hn, h, 0.0, 1.0);
	}
}
