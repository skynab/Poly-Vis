// Where PolyStarBody's stars are; shared by its points and links.
#include "res://shaders/body_common.gdshaderinc"

uniform float u_wander = 0.35;
uniform float u_twinkle = 0.5;
uniform float u_link_distance = 0.22;
uniform float u_beat_reach_amount = 0.4;

// The first stars are the joints; the rest are scattered over the body.
bool is_joint(int id) {
	return id < u_segments;
}

vec3 star_at(int id) {
	vec3 p;
	if (is_joint(id)) {
		p = u_seg_b[id].xyz;
	} else {
		uint key = uint(id) * 7u;
		vec3 facing;
		float drift = hash(key + 1u) + u_time * 0.02 * (hash(key + 2u) - 0.5);
		p = surface_point(pick_segment(hash(key + 3u)), abs(fract(drift) * 2.0 - 1.0),
				hash(key + 4u) * TAU + u_time * 0.25 * (hash(key + 5u) - 0.5), facing);
		float out_by = 0.5 + 0.5 * sin(u_time * (0.4 + hash(key + 6u)) + float(id));
		p += facing * u_wander * 0.22 * u_scale * out_by * out_by;
	}
	return p + influence_push(p);
}

float star_light(int id) {
	return 1.0 - u_twinkle * (0.5 + 0.5 * sin(u_time * (1.5 + 3.0 * hash(uint(id) + 77u)) + float(id) * 2.4));
}

float star_tone(int id) {
	return is_joint(id) ? 0.72 : 0.25 + 0.45 * hash(uint(id) + 501u);
}
