shader_type canvas_item;
// Gray-Scott reaction-diffusion simulation step for PolyFluid.gd.
//
// Runs inside a SubViewport on a full-rect ColorRect. It samples the SubViewport's
// OWN texture from the previous frame (u_state, a self-feedback ViewportTexture set
// in PolyFluid._ensure_setup) and writes the next state: R = chemical U, G = chemical
// V (the visible "dye"). Influences splat/erase V where they hover over the field.
// The whole field is a torus - neighbour sampling wraps via fract(), so patterns flow
// off one edge and back on the opposite one with no seam.
render_mode unshaded;

// Previous state (R=U, G=V). A ViewportTexture pointing at this shader's own
// SubViewport, so it holds last frame's output.
uniform sampler2D u_state : filter_linear;
uniform vec2 u_texel = vec2(0.00390625, 0.00390625);   // 1 / resolution, the neighbour step

// Gray-Scott coefficients (see PolyFluid's pattern presets).
uniform float u_du = 1.0;      // U diffusion
uniform float u_dv = 0.5;      // V diffusion
uniform float u_feed = 0.055;  // feed rate
uniform float u_kill = 0.062;  // kill rate
uniform float u_dt = 1.0;      // timestep (evolution speed)

// One-frame init pulse: fill U=1, V=0 with a central seed blob so a pattern grows.
uniform bool u_reset = false;
uniform float u_seed_radius = 0.06;

// Influence injection (field-space UV centres, mapped on the CPU by set_influences).
uniform int u_inject_count = 0;
uniform vec2 u_inject_pos[8];
uniform float u_inject_radius[8];
uniform float u_inject_strength[8];   // signed: + splats dye (V), - erases it
uniform float u_inject_amount = 0.9;

vec2 st(vec2 uv) {
	return texture(u_state, fract(uv)).rg;   // fract -> toroidal wrap
}

void fragment() {
	vec2 uv = UV;

	if (u_reset) {
		// One-frame init: U=1, V=0 with a central seed blob (no early return —
		// Godot's fragment processor disallows it).
		float d = distance(uv, vec2(0.5));
		float vseed = smoothstep(u_seed_radius, u_seed_radius * 0.5, d); // 1 inside -> 0 outside
		COLOR = vec4(1.0, vseed, 0.0, 1.0);
	} else {
		vec2 c = st(uv);
		float u = c.r;
		float v = c.g;

		// 9-tap Laplacian (orthogonal 0.2, diagonal 0.05, centre -1) on both channels.
		vec2 tx = vec2(u_texel.x, 0.0);
		vec2 ty = vec2(0.0, u_texel.y);
		vec2 lap = vec2(0.0);
		lap += (st(uv + tx) - c) * 0.2;
		lap += (st(uv - tx) - c) * 0.2;
		lap += (st(uv + ty) - c) * 0.2;
		lap += (st(uv - ty) - c) * 0.2;
		lap += (st(uv + tx + ty) - c) * 0.05;
		lap += (st(uv + tx - ty) - c) * 0.05;
		lap += (st(uv - tx + ty) - c) * 0.05;
		lap += (st(uv - tx - ty) - c) * 0.05;

		float uvv = u * v * v;
		float nu = u + (u_du * lap.r - uvv + u_feed * (1.0 - u)) * u_dt;
		float nv = v + (u_dv * lap.g + uvv - (u_feed + u_kill) * v) * u_dt;

		// Influence injection: add (attract) or remove (repel) dye near each influence.
		for (int i = 0; i < u_inject_count; i++) {
			float d = distance(uv, u_inject_pos[i]);
			float fall = 1.0 - smoothstep(0.0, max(u_inject_radius[i], 0.0001), d);
			if (u_inject_strength[i] >= 0.0) {
				nv += fall * u_inject_amount;
			} else {
				nv -= fall * u_inject_amount;
				nu += fall * u_inject_amount * 0.6;
			}
		}

		COLOR = vec4(clamp(nu, 0.0, 1.0), clamp(nv, 0.0, 1.0), 0.0, 1.0);
	}
}
