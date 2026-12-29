shader_type spatial;
// PolyGrowth: vine pieces, leaves and flowers (u_part 0, 1, 2) placed on the limbs, or
// falling off the shape a limb had when it broke (u_falling).
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/body_common.gdshaderinc"

uniform int u_part = 0;
uniform bool u_falling = false;
uniform float u_grown[32];
uniform float u_since[32];
uniform int u_vines = 110;
uniform float u_vine_width = 0.011;
uniform float u_leaf_size = 0.05;
uniform float u_flower_size = 0.045;
uniform float u_fall_gravity = 3.0;
uniform float u_beat_bloom_amount = 0.5;
uniform vec4 u_flower_color : source_color = vec4(1.0, 0.35, 0.6, 1.0);
uniform float u_glow = 0.5;

const int PIECES = 6;            // PolyGrowth.PIECES_PER_VINE

varying float v_tone;
varying float v_tip;

// A point on a vine, winding around limb s from its start (t = 0) to its end.
vec3 vine_at(int s, uint vine, float t, out vec3 facing) {
	float turn = (hash(vine * 13u + 2u) - 0.5) * 9.0;
	float angle = hash(vine * 13u + 3u) * TAU + turn * t + sin(t * 9.0 + hash(vine * 13u + 4u) * TAU) * 0.35;
	return surface_point(s, clamp(t, 0.0, 1.0), angle, facing);
}

void vertex() {
	uint id = uint(INSTANCE_ID);
	uint vine = u_part == 0 ? id / uint(PIECES) : uint(hash(id * 5u + uint(u_part)) * float(u_vines));
	int s = pick_segment(hash(vine * 13u + 1u));
	float grown = u_grown[s] * 1.15;
	uint key = id * 17u + uint(u_part) * 7919u;
	float seed = hash(key + 1u);
	vec3 facing;
	vec3 root;                   // the piece turns around this point when it falls
	vec3 at;
	vec3 normal;
	v_tone = hash(vine * 13u + 5u) * 0.3;
	v_tip = VERTEX.y;
	if (u_part == 0) {
		float first = float(id % uint(PIECES)) / float(PIECES);
		root = vine_at(s, vine, first + 0.5 / float(PIECES), facing);
		float t = first + VERTEX.y / float(PIECES);
		vec3 here = vine_at(s, vine, t, facing);
		vec3 skip;
		vec3 along = normalize(vine_at(s, vine, t + 0.03, skip) - vine_at(s, vine, t - 0.03, skip) + vec3(0.0, 1e-6, 0.0));
		vec3 side = normalize(cross(along, facing));
		normal = side * VERTEX.x + cross(side, along) * VERTEX.z;
		float width = u_vine_width * (0.5 + hash(vine * 13u + 6u)) * smoothstep(t, t + 0.3, grown);
		at = here + normal * width * u_scale;
	} else {
		float t = hash(key + 2u);
		root = vine_at(s, vine, t, facing);
		float open = smoothstep(t + 0.02, t + 0.35, grown);
		mat3 limb = segment_frame(s);
		float spin = hash(key + 3u) * TAU;
		vec3 across = normalize(cross(facing, limb[1]) + vec3(1e-6));
		vec3 lean = normalize(cross(across, facing)) * cos(spin) + across * sin(spin);
		vec3 up;
		float size;
		vec3 shape = VERTEX;
		if (u_part == 1) {
			up = normalize(lean + facing * (0.35 + 0.8 * seed) + flow(root / u_scale * 2.0, u_time) * 0.12);
			size = u_leaf_size * (0.5 + seed);
		} else {
			up = normalize(facing + lean * 0.3);
			size = u_flower_size * (0.6 + 0.7 * seed) * (1.0 + u_beat * u_beat_bloom_amount * 0.6);
			shape.y *= 1.6 - open;
		}
		vec3 x = normalize(cross(up, facing + lean * 0.01) + vec3(1e-6));
		mat3 pose = mat3(x, up, cross(x, up));
		at = root + pose * shape * size * open * u_scale;
		normal = u_part == 1 ? normalize(cross(x, up)) : up;
	}

	if (u_falling) {
		// Tumble, fall and shrink away.
		float age = u_since[s];
		vec3 axis = normalize(vec3(hash(key + 4u), hash(key + 5u), hash(key + 6u)) - 0.5 + vec3(1e-4));
		float angle = age * (2.0 + 6.0 * seed);
		vec3 v = (at - root) * (1.0 - smoothstep(1.2, 2.6, age + seed * 0.6));
		v = v * cos(angle) + cross(axis, v) * sin(angle) + axis * dot(axis, v) * (1.0 - cos(angle));
		vec3 fling = mix(u_seg_va[s], u_seg_vb[s], hash(key + 7u)) * 0.35 + facing * u_scale * 0.5 * hash(key + 8u);
		float drag = (1.0 - exp(-1.5 * age)) / 1.5;
		at = root + v + fling * drag + vec3(0.0, -u_fall_gravity * u_scale * 0.5 * age * drag, 0.0)
				+ flow(root / u_scale * 2.0, age) * age * 0.06 * u_scale;
	} else {
		at = root + (at - root) * u_present;
	}
	at += influence_push(at) * (u_part == 0 ? 0.5 : 1.0);
	VERTEX = at;
	NORMAL = normal;
}

void fragment() {
	vec3 col = u_part == 2 ? mix(u_flower_color.rgb, vec3(1.0, 0.85, 0.4), smoothstep(0.35, 0.0, UV.y))
			: palette(u_part == 0 ? 0.08 + v_tone * 0.5 : 0.35 + v_tone + v_tip * 0.3);
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
	float edge = pow(1.0 - max(dot(normalize(NORMAL), VIEW), 0.0), 2.0);
	ALBEDO = col;
	ROUGHNESS = 0.55;
	BACKLIGHT = col * 0.4;
	EMISSION = col * (0.25 + edge * 0.4 + (u_part == 2 ? 0.6 : 0.0)) * u_glow * u_brightness;
}
