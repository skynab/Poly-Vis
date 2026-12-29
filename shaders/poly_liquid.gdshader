shader_type spatial;
// PolyLiquid: the limbs and droplets blended into one raymarched surface.
render_mode unshaded, cull_disabled, depth_draw_always, shadows_disabled, fog_disabled;
#include "res://shaders/body_common.gdshaderinc"

uniform int u_drop_count = 0;
uniform vec4 u_drops[14];
uniform float u_blend = 0.07;
uniform float u_ripple = 0.35;
uniform float u_beat_ripple_amount = 1.0;
uniform float u_metal = 1.0;
uniform float u_tint = 0.35;
uniform int u_quality = 48;

const vec2 TILES = vec2(80.0, 45.0);     // PolyLiquid.TILES

varying flat uint v_limbs;         // which limbs and droplets this tile can see
varying flat uint v_drops;
varying flat vec2 v_range;         // where along the ray they are

float smin(float a, float b, float k) {
	float h = max(k - abs(a - b), 0.0) / k;
	return min(a, b) - h * h * k * 0.25;
}

// Distance to the surface, looking only at the limbs and droplets whose bit is set.
float map(vec3 p, uint limbs, uint drops, float wave) {
	float k = max(u_blend * u_scale, 1e-4);
	float d = 1e5;
	while (limbs != 0u) {
		int s = int(findLSB(limbs));
		limbs &= limbs - 1u;
		vec4 a;
		vec4 b;
		capsule_ends(s, a, b);
		vec3 ab = b.xyz - a.xyz;
		float h = clamp(dot(p - a.xyz, ab) / max(dot(ab, ab), 1e-8), 0.0, 1.0);
		d = smin(d, length(p - a.xyz - ab * h) - mix(a.w, b.w, h) * u_present, k);
	}
	while (drops != 0u) {
		int s = int(findLSB(drops));
		drops &= drops - 1u;
		d = smin(d, length(p - u_drops[s].xyz) - u_drops[s].w, k);
	}
	for (int i = 0; i < u_influence_count; i++) {
		float push = clamp(u_influence_strength[i] * 0.2 * u_influence_response, -1.0, 1.0);
		float r = length(p - u_influence_pos[i]);
		if (push > 0.0) { d = smin(d, r - u_influence_radius[i] * 0.3 * push, k * 3.0); }
		else if (push < 0.0) { d = -smin(-d, r + u_influence_radius[i] * 0.55 * push, k); }
	}
	if (d < 0.05 * u_scale) {
		vec3 q = p / u_scale;
		d += (sin(q.x * 17.0 + u_time * 2.1 + sin(q.y * 9.0)) * sin(q.y * 15.0 - u_time * 2.7)
				* sin(q.z * 16.0 + u_time * 1.9)) * wave * u_scale;
	}
	return d;
}

// Whether a round piece from a to b (relative to the eye) can touch a tile, seen as a cone
// around dir that widens by spread. Extends range to contain it.
bool in_tile(vec3 a, vec3 ab, float radius, vec3 dir, float spread, inout vec2 range) {
	float da = dot(a, dir);
	float db = da + dot(ab, dir);
	vec3 a2 = a - dir * da;                  // flattened along the ray
	vec3 ab2 = ab - dir * (db - da);
	float gap = length(a2 + ab2 * clamp(-dot(a2, ab2) / max(dot(ab2, ab2), 1e-8), 0.0, 1.0));
	float far = max(da, db) + radius;
	if (far < 0.0 || gap > radius + far * spread) { return false; }
	range = vec2(min(range.x, min(da, db) - radius), max(range.y, far));
	return true;
}

void vertex() {
	vec2 tile = vec2(float(INSTANCE_ID % int(TILES.x)), float(INSTANCE_ID / int(TILES.x)));
	vec2 corner = (tile + VERTEX.xy) / TILES * 2.0 - 1.0;
	vec2 middle = (tile + 0.5) / TILES * 2.0 - 1.0;
	vec2 lens = vec2(INV_PROJECTION_MATRIX[0][0], INV_PROJECTION_MATRIX[1][1]);
	vec2 shift = INV_PROJECTION_MATRIX[3].xy;
	mat3 to_world = mat3(INV_VIEW_MATRIX);
	vec3 dir = normalize(to_world * vec3(middle * lens + shift, -1.0));
	float spread = length(lens / TILES) * 1.05;
	vec3 eye = INV_VIEW_MATRIX[3].xyz;

	float reach = (u_blend + 0.012 * (u_ripple + u_beat * u_beat_ripple_amount)) * u_scale;
	vec2 range = vec2(1e5, 0.0);
	v_limbs = 0u;
	v_drops = 0u;
	for (int s = 0; s < u_segments; s++) {
		vec4 a = u_seg_a[s];
		if (in_tile(a.xyz - eye, u_seg_b[s].xyz - a.xyz, max(a.w, u_seg_b[s].w) + reach, dir, spread, range)) { v_limbs |= 1u << uint(s); }
	}
	for (int s = 0; s < u_drop_count; s++) {
		if (u_drops[s].w > 1e-4 && in_tile(u_drops[s].xyz - eye, vec3(0.0), u_drops[s].w + reach, dir, spread, range)) { v_drops |= 1u << uint(s); }
	}
	bool lifted = false;
	for (int i = 0; i < u_influence_count; i++) {
		if (u_influence_strength[i] > 0.0
				&& in_tile(u_influence_pos[i] - eye, vec3(0.0), u_influence_radius[i] * 0.3 + reach * 3.0, dir, spread, range)) { lifted = true; }
	}
	v_range = vec2(max(range.x, 0.0), range.y * 1.02);
	// The whole tile gets the depth of the nearest limb in it. Exact depths per pixel would
	// have to match between Godot's depth pre-pass and colour pass to the last bit, and
	// speckle where they don't.
	float ahead = max(range.x + reach, 0.06) * dot(dir, to_world * vec3(0.0, 0.0, -1.0));
	vec4 clip = PROJECTION_MATRIX * vec4(0.0, 0.0, -ahead, 1.0);
	POSITION = v_limbs != 0u || v_drops != 0u || lifted ? vec4(corner, clip.z / clip.w, 1.0) : vec4(2.0, 2.0, 0.5, 1.0);
}

// The room mirrored by the metal: dark, with two soft lights and a bright horizon.
vec3 room(vec3 d) {
	float sky = smoothstep(-0.2, 1.0, d.y);
	float key = smoothstep(0.86, 0.95, dot(d, normalize(vec3(-0.75, 0.6, 0.35))));
	float fill = smoothstep(0.9, 0.96, dot(d, normalize(vec3(0.95, 0.25, -0.1))));
	float strip = smoothstep(0.07, 0.0, abs(d.x - 0.15 + d.y * 0.25)) * smoothstep(0.0, 0.5, d.y);
	float horizon = exp(-abs(d.y + 0.05) * 14.0);
	return vec3(0.02, 0.025, 0.035) + vec3(0.16, 0.2, 0.28) * sky + vec3(1.7, 1.55, 1.35) * key + vec3(0.5, 0.7, 1.1) * fill
			+ vec3(0.7, 0.85, 1.1) * strip + vec3(0.35, 0.36, 0.4) * horizon;
}

void fragment() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec2 ndc = SCREEN_UV * 2.0 - 1.0;
	vec3 dir = normalize(mat3(INV_VIEW_MATRIX) * vec3(
			ndc * vec2(INV_PROJECTION_MATRIX[0][0], INV_PROJECTION_MATRIX[1][1]) + INV_PROJECTION_MATRIX[3].xy, -1.0));
	float t = v_range.x * 0.98;
	float end = v_range.y;
	float wave = 0.012 * (u_ripple + u_beat * u_beat_ripple_amount);
	uint limbs = v_limbs;
	uint drops = v_drops;

	// "discard" does not stop a pixel on every GPU, so all the work sits inside branches.
	bool hit = false;
	float close = 0.0012 * u_scale;
	for (int i = 0; i < u_quality && t < end; i++) {
		float d = map(eye + dir * t, limbs, drops, wave);
		if (d < close) { hit = true; break; }
		t += max(d * 0.95, close);
	}
	if (hit) {
		vec3 p = eye + dir * t;
		vec2 e = vec2(1.0, -1.0) * 0.003 * u_scale;
		vec3 n = normalize(e.xyy * map(p + e.xyy, limbs, drops, wave) + e.yyx * map(p + e.yyx, limbs, drops, wave)
				+ e.yxy * map(p + e.yxy, limbs, drops, wave) + e.xxx * map(p + e.xxx, limbs, drops, wave));
		float edge = pow(1.0 - max(dot(n, -dir), 0.0), 3.0);

		vec3 q = p / u_scale;
		vec3 churn = flow(q * 1.6, u_time * 0.8);
		float veins = 0.5 + 0.3 * dot(flow(q * 3.2 + churn * 0.5, u_time * 1.6), vec3(0.577));
		vec3 hue = palette(0.35 + 0.5 * veins);
		vec3 mirror = room(reflect(dir, n)) * mix(vec3(1.0), hue * 1.6, u_tint) * (0.75 + 0.6 * edge);
		// Lava: dark crust with glowing cracks where the noise crosses its middle.
		float crack = exp(-abs(veins - 0.5) * 9.0);
		vec3 lava = palette(0.2 + 0.7 * crack) * (0.18 + 1.5 * crack) + palette(0.45) * edge * 0.6;
		ALBEDO = mix(lava, mirror, u_metal) * u_brightness;
	} else {
		discard;
	}
}
