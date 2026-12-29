shader_type spatial;
// PolyBond: glowing strands between two performers. Instance = bond * strands + strand.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
#define TWO_BODIES
#include "res://shaders/body_common.gdshaderinc"

uniform vec4 u_from[8];          // on the first performer; w = strength 0..1
uniform vec3 u_to[8];            // on the partner
uniform int u_strands = 4;
uniform float u_line_width = 0.011;
uniform float u_jagged = 0.7;
uniform float u_spread = 0.35;
uniform float u_sag = 0.0;
uniform float u_flicker = 0.5;
uniform float u_speed = 1.0;
uniform float u_beat_power_amount = 1.0;

varying float v_power;
varying float v_run;

float wobble(float x, uint seed) {   // smooth noise, -1..1
	float i = floor(x);
	float f = fract(x);
	return mix(hash(uint(int(i) + 4096) * 31u + seed), hash(uint(int(i) + 4097) * 31u + seed), f * f * (3.0 - 2.0 * f)) * 2.0 - 1.0;
}

float zigzag(float x, uint seed) {   // the same with sharp corners
	float i = floor(x);
	return mix(hash(uint(int(i) + 4096) * 31u + seed), hash(uint(int(i) + 4097) * 31u + seed), fract(x)) * 2.0 - 1.0;
}

vec3 strand(vec3 a, vec3 b, float t, uint seed) {
	vec3 gap = b - a;
	vec3 along = normalize(gap + vec3(1e-6));
	vec3 x = normalize(cross(along, abs(along.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0)));
	vec3 y = cross(along, x);
	float bell = sin(t * PI);
	float time = u_time * u_speed;
	// Lightning holds a shape for a moment, then jumps to the next; threads sway.
	uint shot = seed + uint(floor(time * 13.0 + hash(seed) * 5.0)) * 977u;
	vec2 bolt = vec2(zigzag(t * 7.0, shot), zigzag(t * 7.0, shot + 5u)) + 0.45 * vec2(zigzag(t * 19.0, shot + 9u), zigzag(t * 19.0, shot + 13u));
	vec2 sway = vec2(wobble(t * 2.0 + time * 0.5, seed), wobble(t * 2.0 - time * 0.4, seed + 3u))
			+ (vec2(hash(seed + 7u), hash(seed + 8u)) * 2.0 - 1.0) * 0.8;
	vec2 off = mix(sway, bolt, u_jagged) * u_spread * 0.35 * bell;
	vec3 p = a + gap * t + (x * off.x + y * off.y) * length(gap);
	p.y -= u_sag * bell * (0.5 + hash(seed + 11u)) * 0.45 * length(gap);
	return p + influence_push(p);
}

void vertex() {
	int bond = INSTANCE_ID / u_strands;
	uint seed = uint(INSTANCE_ID) * 101u + 17u;
	vec4 from = u_from[min(bond, 7)];
	float t = VERTEX.x;
	vec3 p = strand(from.xyz, u_to[min(bond, 7)], t, seed);
	vec3 q = strand(from.xyz, u_to[min(bond, 7)], t + 0.012, seed);
	vec3 view = (VIEW_MATRIX * vec4(p, 1.0)).xyz;
	vec3 ahead = (VIEW_MATRIX * vec4(q, 1.0)).xyz;
	vec3 across = normalize(cross(ahead - view, view) + vec3(1e-7));
	float blink = 1.0 - u_flicker * hash(seed + uint(u_time * 17.0) * 13u);
	// Weak bonds start with few strands.
	float order = float(INSTANCE_ID % u_strands) / float(u_strands);
	v_power = smoothstep(order * 0.6, order * 0.6 + 0.35, from.w) * blink * (1.0 + u_beat * u_beat_power_amount);
	v_run = t;
	float width = u_line_width * u_scale * (0.6 + 0.9 * from.w) * 2.5;
	POSITION = v_power > 0.001 ? PROJECTION_MATRIX * vec4(view + across * VERTEX.y * width, 1.0) : vec4(0.0, 0.0, 0.0, 1.0);
}

void fragment() {
	float d = abs(UV.y);
	float core = smoothstep(0.35, 0.1, d);
	float halo = pow(max(1.0 - d, 0.0), 2.5) * 0.5;
	vec3 col = mix(palette_of(0, 0.6), palette_of(1, 0.6), smoothstep(0.25, 0.75, v_run));
	ALBEDO = (col * halo + mix(col, vec3(1.0), 0.45) * core) * v_power * u_brightness;
}
