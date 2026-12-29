shader_type particles;
// Godot would move particles by VELOCITY times the NEXT frame's duration, which overshoots
// when frames are uneven; process() moves them itself.
render_mode disable_velocity;
// PolyBody's particles. Each one owns a fixed spot on one limb (picked from its seed) and
// is in one of three states:
//   held   - rides the limb, moving with it
//   loose  - let go because the performer is still; drifts, fades, then starts over
//   spark  - thrown off a fast limb; flies free for u_spark_life, then starts over
// CUSTOM: x seed, y spark life left (0 = not a spark), z heat 0..1, w size 0..1 (regrowth)

uniform int u_segments = 0;
uniform vec4 u_seg_a[32];        // start, radius
uniform vec4 u_seg_b[32];        // end, radius
uniform vec4 u_seg_side[32];     // axis across the limb; w = 1 for a rounded shape (head)
uniform vec3 u_seg_va[32];       // velocity of each end
uniform vec3 u_seg_vb[32];
uniform float u_seg_share[32];   // running total of particle shares

uniform float u_scale = 1.0;     // world metres per performer metre
uniform float u_present = 1.0;   // 0 = no skeleton
uniform float u_dissolve = 0.0;
uniform float u_size = 0.01;
uniform float u_fill = 0.35;
uniform float u_flutter = 0.25;
uniform float u_spark_amount = 1.5;
uniform float u_spark_speed = 1.6;
uniform float u_spark_life = 1.1;
uniform float u_spark_gravity = 1.2;
uniform float u_spark_stretch = 0.35;
uniform float u_drift = 0.35;
uniform float u_reform = 5.0;

uniform sampler2D u_colormap : source_color, filter_linear, repeat_disable;
uniform float u_rest_color = 0.35;
uniform float u_brightness = 1.3;
uniform float u_spark_brightness = 2.5;
uniform float u_rim = 0.75;
uniform vec3 u_eye;

uniform float u_response = 1.0;
uniform int u_influence_count = 0;
uniform vec3 u_influence_pos[8];
uniform float u_influence_radius[8];
uniform float u_influence_strength[8];
uniform vec3 u_influence_color[8];

float hash(uint x) {
	x ^= x >> 16u;
	x *= 0x7feb352du;
	x ^= x >> 15u;
	x *= 0x846ca68bu;
	x ^= x >> 16u;
	return float(x >> 8u) / 16777216.0;
}

// Cheap swirling flow (sums of sines whose divergence is zero, so nothing bunches up).
vec3 flow(vec3 p, float t) {
	vec3 q = p * 1.7 + vec3(t * 0.31, t * 0.23, -t * 0.27);
	vec3 r = p.zxy * 4.1 + vec3(-t * 0.5, t * 0.41, t * 0.37);
	return vec3(sin(q.z) + cos(q.y), sin(q.x) + cos(q.z), sin(q.y) + cos(q.x)) * 0.6
			+ vec3(sin(r.x) + cos(r.z), sin(r.y) + cos(r.x), sin(r.z) + cos(r.y)) * 0.3;
}

// This particle's place on the body, and how fast that place moves.
void find_spot(uint id, out vec3 spot, out vec3 spot_velocity, out vec3 facing) {
	float pick = hash(id * 7u + 1u);
	int s = 0;
	while (s < u_segments - 1 && u_seg_share[s] < pick) { s++; }
	float t = hash(id * 7u + 2u);
	float angle = hash(id * 7u + 3u) * TAU;
	vec3 along = normalize(u_seg_b[s].xyz - u_seg_a[s].xyz + vec3(0.0, 1e-6, 0.0));
	vec3 side = u_seg_side[s].xyz;
	vec3 other = cross(along, side);
	float radius = mix(u_seg_a[s].w, u_seg_b[s].w, t);
	facing = side * cos(angle) + other * sin(angle);   // points out of the body
	vec3 egg = vec3(0.0);
	float egg_ring = 1.0;
	if (u_seg_side[s].w > 0.5) {
		t = 0.5 - 0.5 * cos(t * PI);   // even cover on an egg shape
		float ring = sqrt(max(1.0 - pow(t * 2.0 - 1.0, 2.0), 0.0));
		radius *= ring;
		egg = along * (t * 2.0 - 1.0);
		egg_ring = ring;
	}
	radius *= mix(1.0, sqrt(hash(id * 7u + 4u)), u_fill);
	spot = mix(u_seg_a[s].xyz, u_seg_b[s].xyz, t) + facing * radius;
	facing = facing * egg_ring + egg;
	spot_velocity = mix(u_seg_va[s], u_seg_vb[s], t);
}

void start() {
	CUSTOM = vec4(hash(INDEX * 7u + 5u), 0.0, 0.0, 0.0);
	vec3 spot;
	vec3 spot_velocity;
	vec3 facing;
	find_spot(INDEX, spot, spot_velocity, facing);
	TRANSFORM = mat4(1.0);
	TRANSFORM[3].xyz = spot;
	TRANSFORM[0].xyz *= 0.0;
	TRANSFORM[1].xyz *= 0.0;
	TRANSFORM[2].xyz *= 0.0;
	VELOCITY = vec3(0.0);
}

void process() {
	float dt = max(DELTA, 1e-5);
	vec3 pos = TRANSFORM[3].xyz;
	vec3 spot;
	vec3 spot_velocity;
	vec3 facing;
	find_spot(INDEX, spot, spot_velocity, facing);
	float limb_speed = length(spot_velocity) / u_scale;
	float seed = CUSTOM.x;
	uint tick = uint(TIME * 1000.0);
	vec3 swirl = flow(pos / u_scale * 1.5 + seed * 0.4, TIME);

	// Influences push held light off its spot and tint it.
	vec3 push = vec3(0.0);
	vec3 tint = vec3(0.0);
	float tint_amount = 0.0;
	for (int i = 0; i < u_influence_count; i++) {
		vec3 to = u_influence_pos[i] - spot;
		float d = length(to) + 1e-4;
		float fall = (1.0 - smoothstep(0.0, max(u_influence_radius[i], 1e-3), d)) * min(u_response, 1.0);
		float move = clamp(u_influence_strength[i] * 0.2 * u_response, -2.0, 2.0) * fall;
		// Attract stops short of the influence's centre; repel stops at its edge.
		push += to / d * clamp(move * u_influence_radius[i] * (0.4 + 0.6 * seed), -u_influence_radius[i], d * 0.85);
		tint += u_influence_color[i] * fall;
		tint_amount += fall;
	}

	bool restart = false;
	float fade = 1.0;
	if (CUSTOM.y > 0.0) {
		// Spark
		CUSTOM.y -= dt / (u_spark_life * (0.5 + seed));
		VELOCITY *= exp(-1.4 * dt);
		VELOCITY += (vec3(0.0, -u_spark_gravity, 0.0) + swirl * 1.2) * u_scale * dt;
		fade = smoothstep(0.0, 0.5, CUSTOM.y);
		restart = CUSTOM.y <= 0.0;
	} else {
		vec3 goal = spot + push + swirl * u_flutter * 0.06 * u_scale;
		vec3 gap = goal - pos;
		float away = length(gap) / u_scale;
		// Each particle lets go at its own level of stillness.
		float loose = smoothstep(0.0, 0.2, u_dissolve * 1.2 - hash(INDEX * 7u + 6u));
		float grip = mix(30.0, u_reform, smoothstep(0.05, 0.4, away));
		vec3 hold = spot_velocity + (gap - spot_velocity * dt) * (1.0 - exp(-grip * dt)) / dt;
		vec3 wander = mix(VELOCITY, (swirl * 0.22 + vec3(0.0, u_drift, 0.0)) * u_scale, 1.0 - exp(-2.0 * dt));
		VELOCITY = mix(hold, wander, loose);
		fade = 1.0 - loose * smoothstep(0.15, 0.5 + seed * 0.7, away);
		restart = loose > 0.5 && fade < 0.02;

		float shed = smoothstep(u_spark_speed, u_spark_speed * 2.5, limb_speed) * u_spark_amount;
		if (CUSTOM.w > 0.9 && hash(INDEX * 31u + tick * 101u) < shed * dt) {
			CUSTOM.y = 1.0;
			vec3 scatter = vec3(hash(INDEX + tick * 3u), hash(INDEX + tick * 5u), hash(INDEX + tick * 7u)) * 2.0 - 1.0;
			VELOCITY = spot_velocity * (0.5 + 0.5 * seed) + scatter * 0.7 * u_scale;
		}
	}
	TRANSFORM[3].xyz = pos + VELOCITY * dt;
	CUSTOM.w = min(CUSTOM.w + dt / 0.5, 1.0);   // grow back on the body
	if (restart) {
		TRANSFORM[3].xyz = spot;
		VELOCITY = spot_velocity;
		CUSTOM.y = 0.0;
		CUSTOM.w = 0.0;
		pos = spot;
	}

	float heat = smoothstep(u_spark_speed * 0.4, u_spark_speed * 2.5, limb_speed);
	bool spark = CUSTOM.y > 0.0;
	CUSTOM.z = spark ? CUSTOM.z : mix(CUSTOM.z, heat, 1.0 - exp(-8.0 * dt));

	// Sparks point along their flight and stretch with speed.
	float size = u_size * (0.6 + 0.8 * hash(INDEX * 7u + 9u)) * fade * CUSTOM.w * u_present;
	float v = length(VELOCITY);
	vec3 up = v > 1e-3 ? VELOCITY / v : vec3(0.0, 1.0, 0.0);
	vec3 x = normalize(cross(up, abs(up.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	size *= spark ? 0.75 : 1.0;
	float stretch = spark ? 1.0 + v / u_scale * u_spark_stretch * 3.0 : 1.0;
	TRANSFORM[0].xyz = x * size;
	TRANSFORM[1].xyz = up * size * stretch;
	TRANSFORM[2].xyz = cross(x, up) * size;

	float edge = pow(1.0 - abs(dot(facing, normalize(u_eye - spot))), 1.5);
	float light = mix(1.0, 0.18 + 1.9 * edge, u_rim);
	float level = spark ? mix(0.55, 1.0, CUSTOM.y)
			: mix(u_rest_color + (seed - 0.5) * 0.3 + (edge - 0.35) * 0.5 * u_rim, 1.0, CUSTOM.z);
	vec3 col = texture(u_colormap, vec2(clamp(level, 0.0, 1.0), 0.5)).rgb;
	if (tint_amount > 1e-4 && !spark) {
		col = mix(col, tint / tint_amount, min(tint_amount, 1.0) * 0.7);
	}
	COLOR = vec4(col * (spark ? u_spark_brightness * fade : u_brightness * (0.5 + 0.7 * seed) * light * (1.0 + CUSTOM.z)), 1.0);
}
