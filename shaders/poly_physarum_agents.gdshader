shader_type canvas_item;
// PolyPhysarum pass 1 - move every agent. One pixel = one agent.
//
// The targets are 16-bit floats, too coarse to hold a position directly, so it is
// split: R, G = whole trail pixel, A = sub-pixel fraction (5 bits per axis packed into
// one integer), B = heading in radians. Whole numbers up to 2048 are exact.
render_mode unshaded, blend_disabled;

uniform sampler2D u_agents : filter_nearest, repeat_disable;
uniform sampler2D u_trail : filter_linear, repeat_enable;
uniform vec2 u_field = vec2(1280.0, 720.0);   // trail size in pixels
uniform int u_species = 1;
uniform float u_frames = 1.0;                 // elapsed time in 1/60 s
uniform float u_time = 0.0;
uniform float u_seed = 0.0;                   // changes every step
uniform bool u_reset = false;
uniform int u_start_shape = 0;                // 0 ring, 1 disc, 2 everywhere

uniform float u_speed = 1.0;                  // pixels per 1/60 s
uniform float u_sensor_distance = 12.0;       // pixels
uniform float u_sensor_angle = 0.5;           // radians
uniform float u_turn = 0.4;                   // radians per 1/60 s
uniform float u_rivalry = 1.0;
uniform float u_restless = 0.4;
uniform float u_renewal = 0.001;

uniform int u_influence_count = 0;
uniform vec4 u_influence[8];                  // xy = pixel, z = radius, w = signed pull

vec3 hash3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

float sense(vec2 p, vec4 like) {
	return dot(texture(u_trail, p / u_field), like);
}

vec4 pack_agent(vec2 p, float heading, vec2 dither) {
	p = mod(p + (dither - 0.5) / 32.0, u_field);
	vec2 whole = min(floor(p), u_field - 1.0);
	vec2 part = min(floor((p - whole) * 32.0), 31.0);
	return vec4(whole, mod(heading, TAU), part.x + part.y * 32.0);
}

void fragment() {
	vec2 cell = floor(FRAGCOORD.xy);
	vec3 rnd = hash3(vec3(cell, u_seed));
	vec3 rnd2 = hash3(vec3(cell.yx + 57.0, u_seed + 11.0));

	if (u_reset) {
		float a = rnd.x * TAU;
		vec2 p = rnd.yz * u_field;
		if (u_start_shape == 0) {
			p = u_field * 0.5 + vec2(cos(a), sin(a)) * u_field.y * (0.3 + 0.03 * rnd.y);
		} else if (u_start_shape == 1) {
			p = u_field * 0.5 + vec2(cos(a), sin(a)) * u_field.y * 0.25 * sqrt(rnd.y);
		}
		COLOR = pack_agent(p, rnd2.x * TAU, rnd2.yz);
	} else {
		vec4 s = texelFetch(u_agents, ivec2(cell), 0);
		vec2 p = s.xy + (vec2(mod(s.a, 32.0), floor(s.a / 32.0)) + 0.5) / 32.0;
		float heading = s.b;

		// Follow your own species' trail, avoid the others'.
		int kind = int(cell.x) % u_species;
		vec4 like = vec4(vec3(-u_rivalry), 0.0);
		like[kind] = 1.0;

		// Let the habits drift over space and time so the network never settles.
		vec2 q = p / u_field.y;
		float drift_a = sin(q.x * 5.0 + u_time * 0.21) * sin(q.y * 4.0 - u_time * 0.17);
		float drift_b = sin(q.x * 3.0 - u_time * 0.13 + 2.0) * sin(q.y * 6.0 + u_time * 0.19);
		float reach = u_sensor_distance * (1.0 + 0.7 * u_restless * drift_a);
		float spread = u_sensor_angle * (1.0 + 0.6 * u_restless * drift_b);

		float ahead = sense(p + reach * vec2(cos(heading), sin(heading)), like);
		float left = sense(p + reach * vec2(cos(heading - spread), sin(heading - spread)), like);
		float right = sense(p + reach * vec2(cos(heading + spread), sin(heading + spread)), like);
		float turn = u_turn * u_frames;
		if (ahead < left && ahead < right) {
			heading += rnd.x < 0.5 ? -turn : turn;
		} else if (left > ahead || right > ahead) {
			heading += left > right ? -turn : turn;
		}

		// Influences: + is food to crawl toward, - is poison to flee.
		float hurry = 1.0;
		for (int i = 0; i < u_influence_count; i++) {
			vec4 f = u_influence[i];
			vec2 to = f.xy - p;
			float d = length(to) / max(f.z, 1.0);
			float want = atan(to.y, to.x);
			if (f.w > 0.0) {
				// Reaches well past the radius, and lets go near the centre so agents
				// stream through it instead of piling up on one spot.
				float pull = f.w * exp(-d * d * 0.35) * smoothstep(0.15, 0.6, d);
				float diff = mod(want - heading + PI, TAU) - PI;
				heading += clamp(diff, -turn, turn) * pull;
			} else if (d < 1.2) {
				heading = want + PI + (rnd.y - 0.5);
				hurry = 1.0 + 2.0 * -f.w;
			}
		}

		p += vec2(cos(heading), sin(heading)) * u_speed * u_frames * hurry;

		// A few agents start over somewhere else, seeding fresh veins.
		if (rnd.z < u_renewal * u_frames) {
			p = rnd2.xy * u_field;
			heading = rnd2.z * TAU;
		}
		COLOR = pack_agent(p, heading, rnd2.xy);
	}
}
