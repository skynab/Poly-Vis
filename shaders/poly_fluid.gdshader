shader_type spatial;
// Display surface for PolyFluid.gd - a flat quad showing the reaction-diffusion
// field simulated in the SubViewport (poly_fluid_sim.gdshader). This shader only
// reads the state texture's V channel (the dye) and maps it through the shared
// GradientColormap, following the mesh/cloth colormap + posterize + contrast
// conventions so the field reads as part of the same visual family.
render_mode unshaded, cull_disabled, shadows_disabled;

// Simulation state (R=U, G=V). The SubViewport's ViewportTexture, set by PolyFluid.
uniform sampler2D u_state : filter_linear;
// World size of the quad, so the vertex stage can derive a 0..1 UV from VERTEX.xy
// that matches the CPU influence mapping exactly (no reliance on QuadMesh UVs).
uniform float u_size = 6.0;

uniform sampler2D u_colormap : source_color, filter_linear;
uniform bool u_use_colormap = true;
uniform vec3 u_base_color : source_color = vec3(0.02, 0.02, 0.05);
uniform float u_brightness : hint_range(0.0, 4.0) = 1.0;
uniform float u_contrast : hint_range(0.0, 2.0) = 1.0;
uniform bool u_posterize = false;
uniform float u_posterize_steps : hint_range(1.0, 32.0) = 5.0;
// Lifts the (often small) V value into a visible range before the colormap.
uniform float u_gain : hint_range(0.1, 8.0) = 2.5;

varying vec2 v_uv;

void vertex() {
	v_uv = VERTEX.xy / u_size + 0.5;
}

void fragment() {
	float val = texture(u_state, clamp(v_uv, 0.0, 1.0)).g;   // G = dye (V)
	val = clamp(val * u_gain, 0.0, 1.0);
	val = pow(val, 1.0 / max(u_contrast, 0.0001));
	if (u_posterize) {
		val = floor(val * u_posterize_steps) / max(u_posterize_steps - 1.0, 1.0);
	}
	val = clamp(val, 0.0, 1.0);

	vec3 col = u_use_colormap
		? texture(u_colormap, vec2(val, 0.5)).rgb
		: mix(u_base_color, vec3(1.0), val);

	// Unshaded: ALBEDO is the final color; push brightness > 1 so bright dye blooms.
	ALBEDO = col * u_brightness;
}
