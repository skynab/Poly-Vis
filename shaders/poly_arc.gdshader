shader_type spatial;
// Lightning-arc ribbons for PolyArc.gd.
//
// The bolt geometry (jagged, camera-facing ribbon strips between influences, rebuilt
// and re-randomized every frame on the CPU) is built by PolyArc.gd; this shader only
// colors it, following the same colormap + influence conventions as poly_plexus /
// poly_trails so the arcs read as part of the same visual family. The per-vertex
// color parameter t is baked into UV.x and the ribbon alpha into UV.y by the builder.
render_mode cull_disabled, unshaded, blend_mix, depth_draw_never, shadows_disabled;

// --- colormap (shared with the mesh / cloth / trails / plexus) -------------
uniform sampler2D u_colormap : source_color, filter_linear;
uniform bool u_use_colormap = true;
uniform vec3 u_base_color : source_color = vec3(0.6, 0.8, 1.0);
// Overall brightness - push above 1 to bloom on a dark scene (lightning glow).
uniform float u_brightness : hint_range(0.0, 6.0) = 2.0;
// Master opacity; per-fragment alpha also carries any ribbon fade (UV.y).
uniform float u_opacity : hint_range(0.0, 1.0) = 1.0;

// --- influence fields (shared fixed-size convention) -----------------------
uniform int u_influence_count = 0;
uniform vec3 u_influence_pos[8];
uniform float u_influence_radius[8];
uniform float u_influence_strength[8];   // signed; only magnitude tints here
uniform vec3 u_influence_color[8];
// How strongly bolt fragments near an influence adopt its color (arc endpoints).
uniform float u_influence_tint : hint_range(0.0, 1.0) = 0.6;

varying float v_t;
varying float v_alpha;
varying vec3 v_world_pos;

void vertex() {
	v_t = UV.x;
	v_alpha = UV.y;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 col = u_use_colormap ? texture(u_colormap, vec2(clamp(v_t, 0.0, 1.0), 0.5)).rgb : u_base_color;

	// Influence tint: fragments near an active influence (the bolt endpoints) pick up
	// its color, mirroring poly_plexus' weighted-influence mix.
	float amt = 0.0;
	vec3 icol = vec3(0.0);
	float wsum = 0.0;
	for (int i = 0; i < u_influence_count; i++) {
		float d = distance(v_world_pos, u_influence_pos[i]);
		float fall = 1.0 - smoothstep(0.0, max(u_influence_radius[i], 0.0001), d);
		amt = max(amt, fall);
		icol += u_influence_color[i] * fall;
		wsum += fall;
	}
	if (wsum > 0.0001) {
		col = mix(col, icol / wsum, clamp(amt, 0.0, 1.0) * u_influence_tint);
	}

	ALBEDO = col * u_brightness;
	ALPHA = clamp(v_alpha, 0.0, 1.0) * u_opacity;
}
