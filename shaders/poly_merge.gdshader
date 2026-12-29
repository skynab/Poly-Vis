shader_type particles;
// Godot would move particles by VELOCITY times the NEXT frame's duration, which overshoots
// when frames are uneven; process() moves them itself.
render_mode disable_velocity;
// PolyMerge: particles that belong to one of two bodies and visit the other one while the
// two are close. CUSTOM: x seed, y 0..1 how far it has become part of the partner (colour).
#define TWO_BODIES
#include "res://shaders/body_common.gdshaderinc"

uniform float u_particle_size = 0.011;
uniform float u_exchange = 0.8;
uniform float u_color_mix = 0.7;
uniform float u_crossing_speed = 2.2;
uniform float u_swirl = 0.8;
uniform float u_beat_exchange_amount = 0.5;
uniform float u_rim_light = 0.7;
uniform vec3 u_eye;

void find_spot(uint id, int body, out vec3 spot, out vec3 facing, out vec3 velocity) {
	uint key = id * 7u + uint(body) * 104729u;
	int s = pick_segment_of(body, hash(key + 1u));
	float t = hash(key + 2u);
	float along = t;
	if (u_seg_side[s].w > 0.5) { along = 0.5 - 0.5 * cos(t * PI); }
	spot = surface_point(s, along, hash(key + 3u) * TAU, facing);
	velocity = mix(u_seg_va[s], u_seg_vb[s], along);
}

void start() {
	CUSTOM = vec4(hash(INDEX * 7u + 5u), 0.0, 0.0, 0.0);
	vec3 spot;
	vec3 facing;
	vec3 velocity;
	find_spot(INDEX, int(INDEX % 2u), spot, facing, velocity);
	TRANSFORM = mat4(vec4(0.0), vec4(0.0), vec4(0.0), vec4(spot, 1.0));
	VELOCITY = vec3(0.0);
}

void process() {
	float dt = max(DELTA, 1e-5);
	int home = int(INDEX % 2u);
	float seed = CUSTOM.x;
	// Each particle takes its own turns on the other side; closer bodies mean more of them.
	float turn = 0.5 + 0.5 * sin(u_time * (0.5 + 0.7 * hash(INDEX * 7u + 6u)) + seed * TAU);
	float level = clamp(u_closeness * (1.0 + u_beat * u_beat_exchange_amount), 0.0, 1.0) * u_exchange;
	bool away = turn < level && min(u_present, u_partner_present) > 0.5;
	int body = away ? 1 - home : home;

	vec3 spot;
	vec3 facing;
	vec3 velocity;
	find_spot(INDEX, body, spot, facing, velocity);
	spot += influence_push(spot);
	vec3 pos = TRANSFORM[3].xyz;
	vec3 gap = spot - pos;
	float distance_left = length(gap) / u_scale;
	float flying = smoothstep(0.05, 0.3, distance_left);
	// On the body: ride along. Crossing: fly over at a limited speed, curling.
	vec3 hold = velocity + (gap - velocity * dt) * (1.0 - exp(-28.0 * dt)) / dt;
	vec3 cross_over = normalize(gap + vec3(1e-6)) * u_crossing_speed * (0.6 + 0.8 * seed)
			* (1.0 + 1.5 * max(distance_left - 0.8, 0.0)) * u_scale      // stragglers hurry back
			+ flow(pos / u_scale * 2.0 + seed, u_time) * u_swirl * 0.6 * u_scale;
	VELOCITY = mix(hold, mix(VELOCITY, cross_over, 1.0 - exp(-7.0 * dt)), flying);
	TRANSFORM[3].xyz = pos + VELOCITY * dt;
	if (distance_left > 4.0) {       // the performer jumped
		TRANSFORM[3].xyz = spot;
		VELOCITY = velocity;
	}
	CUSTOM.y = mix(CUSTOM.y, away ? 1.0 : 0.0, 1.0 - exp(-1.5 * dt));

	float present = body == 0 ? u_present : u_partner_present;
	float size = u_particle_size * u_scale * (0.6 + 0.8 * hash(INDEX * 7u + 9u)) * present * (1.0 - 0.3 * flying);
	float v = length(VELOCITY) / u_scale;
	vec3 up = v > 1e-3 ? normalize(VELOCITY) : vec3(0.0, 1.0, 0.0);
	vec3 x = normalize(cross(up, abs(up.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	TRANSFORM[0].xyz = x * size;
	TRANSFORM[1].xyz = up * size * (1.0 + flying * v * 0.7);
	TRANSFORM[2].xyz = cross(x, up) * size;

	float edge = pow(1.0 - abs(dot(facing, normalize(u_eye - spot))), 1.5);
	float light = mix(mix(1.0, 0.18 + 1.9 * edge, u_rim_light), 0.9, flying);
	float tone = 0.35 + 0.3 * (seed - 0.5) + 0.35 * edge * u_rim_light + 0.1 * flying;
	// Both colours drift toward their mix as the bodies come close.
	vec3 mine = palette_of(home, tone);
	vec3 other = palette_of(1 - home, tone);
	vec3 col = mix(mine, other, clamp(CUSTOM.y * 0.35 + u_closeness * u_closeness * 0.6, 0.0, 0.5) * u_color_mix);
	COLOR = vec4(col * light * (0.6 + 0.6 * seed) * u_brightness * 1.3, 1.0);
}
