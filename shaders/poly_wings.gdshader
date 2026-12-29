shader_type spatial;
// PolyWings: each instance is one feather, rooted on the arm and bent toward the trailing
// tips. Opaque with cut-out edges, so feathers sort correctly.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/body_common.gdshaderinc"

uniform vec3 u_roots[8];         // shoulder, elbow, wrist, fingertips; left then right
uniform vec3 u_rests[8];         // where the feather tips want to be
uniform vec3 u_tips[8];          // where they are
uniform int u_feathers = 26;
uniform float u_feather_width = 0.12;
uniform float u_flutter = 0.3;
uniform float u_soft_edges = 0.5;
uniform float u_glow = 0.8;

const int LAYERS = 3;            // PolyWings.LAYERS

varying float v_layer;
varying float v_u;
varying float v_light;

void vertex() {
	int id = INSTANCE_ID;
	int side = id / (u_feathers * LAYERS);
	int layer = (id / u_feathers) % LAYERS;
	float u = (float(id % u_feathers) + 0.5 * float(layer) / float(LAYERS)) / max(float(u_feathers) - 0.5, 1.0);
	uint key = uint(id) * 7u;
	float seed = hash(key + 1u);

	float k = clamp(u, 0.0, 0.9999) * 3.0;
	int j = side * 4 + int(k);
	float f = fract(k);
	float ease = f * f * (3.0 - 2.0 * f);
	vec3 root = mix(u_roots[j], u_roots[j + 1], f);
	vec3 rest = mix(u_rests[j], u_rests[j + 1], ease) - root;
	vec3 tip = mix(u_tips[j], u_tips[j + 1], ease) - root;
	// Upper layers are shorter and cover the quills of the long ones.
	float reach = length(rest) * (layer == 0 ? 1.0 : (layer == 1 ? 0.62 : 0.36)) * (0.93 + 0.14 * seed);
	tip = normalize(tip + 1e-5) * reach;
	rest = normalize(rest + 1e-5) * reach;
	vec3 arm = normalize(u_roots[j + 1] - u_roots[j] + vec3(1e-6));
	vec3 face = normalize(cross(arm, tip) + vec3(1e-6));

	float v = VERTEX.y;
	// The quill starts along the resting direction; the end trails.
	vec3 pos = root + rest * 0.55 * 2.0 * v * (1.0 - v) + tip * v * v;
	vec3 dir = normalize(rest * 1.1 * (1.0 - 2.0 * v) + tip * 2.0 * v + 1e-6);
	float gust = sin(u_time * (3.0 + 2.0 * seed) + u * 9.0 + v * 2.5) * u_flutter * (0.35 + min(length(tip - rest) / u_scale, 1.0));
	pos += face * (gust * 0.07 * v * v * reach + (float(layer) * 0.012 + 0.004 * float(id % 2)) * u_scale * (side == 0 ? 1.0 : -1.0));

	vec3 across = normalize(cross(dir, face) + vec3(1e-6));
	float shape = pow(max(sin(PI * pow(v, 0.75)), 0.0), 0.55) * (1.0 - 0.35 * v) + 0.05;
	float width = u_feather_width * u_scale * (layer == 0 ? 1.0 : 0.85) * shape * (VERTEX.x < 0.0 ? 0.62 : 1.0);
	pos += across * VERTEX.x * width * 0.5 - face * abs(VERTEX.x) * width * 0.1;
	pos = mix(root, pos, smoothstep(0.0, 1.0, u_present));
	pos += influence_push(pos);

	v_layer = float(layer) / float(LAYERS - 1);
	v_u = u;
	vec3 to_eye = normalize(CAMERA_POSITION_WORLD - pos);
	v_light = 0.45 + 0.55 * abs(dot(normalize(face + across * VERTEX.x * 0.5), to_eye));
	VERTEX = pos;
}

void fragment() {
	float x = abs(UV.x);
	// Barbs: fine slanted lines, frayed at the edge and split near the tip.
	float barb = sin((UV.y * 34.0 - x * 5.0) * 3.0);
	float fray = u_soft_edges * (0.18 + 0.4 * UV.y) * (0.5 + 0.5 * sin((UV.y * 21.0 - x * 3.0) * 2.0));
	if (x > 1.0 - fray || u_present < 0.02) { discard; }
	vec3 col = palette(mix(0.2 + 0.6 * UV.y, 0.55 + 0.4 * (1.0 - UV.y), v_layer) + (v_u - 0.5) * 0.15);
	float quill = smoothstep(0.09, 0.02, x) * (1.0 - UV.y * 0.7);
	float edge = smoothstep(0.55, 1.0, x + fray * 0.6);
	float shade = v_light * (0.35 + 0.65 * smoothstep(0.0, 0.45, UV.y)) * (0.9 + 0.1 * barb);
	ALBEDO = col * (shade * 0.75 + (edge * 0.45 + quill * 0.5 + UV.y * UV.y * 0.35) * u_glow) * u_brightness;
}
