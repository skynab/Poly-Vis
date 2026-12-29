shader_type spatial;
// PolyArmor: crystal shards that sit on the limbs and fly out as u_burst rises.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/body_common.gdshaderinc"

uniform float u_burst[32];
uniform float u_shard_size = 0.055;
uniform float u_ruffle = 0.25;
uniform float u_burst_distance = 0.45;
uniform float u_metallic = 0.6;
uniform float u_roughness = 0.22;
uniform float u_glow = 1.0;

varying vec3 v_at;
varying float v_tone;
varying float v_out;

mat3 turn(vec3 axis, float angle) {
	float c = cos(angle);
	float s = sin(angle);
	vec3 t = axis * (1.0 - c);
	return mat3(t * axis.x + vec3(c, s * axis.z, -s * axis.y),
			t * axis.y + vec3(-s * axis.z, c, s * axis.x),
			t * axis.z + vec3(s * axis.y, -s * axis.x, c));
}

void vertex() {
	uint id = uint(INSTANCE_ID) * 11u;
	int s = pick_segment(hash(id + 1u));
	float seed = hash(id + 2u);
	vec3 facing;
	float t = hash(id + 3u);
	if (u_seg_side[s].w > 0.5) { t = 0.5 - 0.5 * cos(t * PI); }
	vec3 spot = surface_point(s, t, hash(id + 4u) * TAU, facing);

	// Lie along the limb, the point lifted off the skin like a scale.
	vec3 along = segment_frame(s)[1];
	along = normalize(along - facing * dot(along, facing) + vec3(1e-5, 0.0, 0.0));
	float lift = u_ruffle * (0.3 + seed);
	vec3 up = normalize(along + facing * lift);
	vec3 out_dir = normalize(facing - along * lift);
	mat3 pose = mat3(cross(up, out_dir), up, out_dir);

	float burst = u_burst[s] * (0.35 + 0.65 * hash(id + 5u));
	vec3 fling = normalize(facing + (vec3(hash(id + 6u), hash(id + 7u), hash(id + 8u)) - 0.5) * 1.2);
	pose = turn(fling, burst * (seed - 0.5) * 9.0) * turn(pose[0], burst * seed * 5.0) * pose;
	spot += fling * burst * u_burst_distance * u_scale;
	spot += influence_push(spot);

	float size = u_shard_size * u_scale * (0.55 + 0.9 * hash(id + 9u)) * smoothstep(seed * 0.6, seed * 0.6 + 0.4, u_present);
	v_at = spot + pose * VERTEX * size;
	v_tone = hash(id + 10u);
	v_out = burst;
	VERTEX = v_at;
	NORMAL = pose * vec3(0.0, 0.0, sign(VERTEX.z + 1e-5));
}

void fragment() {
	// Flat facets: the normal of the triangle itself.
	vec3 n = normalize(cross(dFdy(VERTEX), dFdx(VERTEX)));
	n = dot(n, VIEW) < 0.0 ? -n : n;
	NORMAL = n;
	float edge = pow(1.0 - max(dot(n, VIEW), 0.0), 2.0);
	vec3 col = palette(0.25 + 0.65 * v_tone);
	ALBEDO = col;
	METALLIC = u_metallic;
	ROUGHNESS = u_roughness;
	// A fake sky per facet, so the crystals sparkle in dark rooms too.
	vec3 mirror = reflect(-VIEW, n);
	float spark = pow(max(dot(mirror, normalize(vec3(-0.45, 0.7, 0.55))), 0.0), 14.0);
	EMISSION = (col * (0.1 + 0.35 * edge + v_out * 1.6) * u_glow
			+ mix(col, vec3(1.0), 0.6) * spark * 0.9) * u_brightness;
}
