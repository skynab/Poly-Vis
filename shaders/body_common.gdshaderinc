// Shared by the BodyVisual shaders: the performer's limbs, influences and colour. Everything
// is in world space; the uniforms are set by BodyVisual._push().
// Define TWO_BODIES first to get a second performer's limbs at index 32 and up.
#ifdef TWO_BODIES
#define MAX_SEG 64
uniform int u_partner_segments = 0;
uniform float u_partner_present = 1.0;
uniform float u_closeness = 0.0;  // 0 = out of reach, 1 = touching
uniform sampler2D u_partner_colormap : source_color, filter_linear, repeat_disable;
#else
#define MAX_SEG 32               // SkeletonSegments.MAX
#endif

uniform int u_segments = 0;
uniform vec4 u_seg_a[MAX_SEG];   // start, radius
uniform vec4 u_seg_b[MAX_SEG];   // end, radius
uniform vec4 u_seg_side[MAX_SEG];// axis across the limb; w = 1 for a rounded shape (head)
uniform vec3 u_seg_va[MAX_SEG];  // velocity of each end
uniform vec3 u_seg_vb[MAX_SEG];
uniform float u_seg_share[MAX_SEG];   // running total of surface shares

uniform float u_scale = 1.0;     // world metres per performer metre
uniform float u_present = 1.0;   // 0 = no skeleton
uniform float u_time = 0.0;
uniform float u_beat = 0.0;
uniform float u_brightness = 1.0;
uniform sampler2D u_colormap : source_color, filter_linear, repeat_disable;

uniform float u_influence_response = 1.0;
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

vec3 palette(float t) {
	return textureLod(u_colormap, vec2(clamp(t, 0.0, 1.0), 0.5), 0.0).rgb;
}

// Cheap swirling flow.
vec3 flow(vec3 p, float t) {
	vec3 q = p * 1.7 + vec3(t * 0.31, t * 0.23, -t * 0.27);
	vec3 r = p.zxy * 4.1 + vec3(-t * 0.5, t * 0.41, t * 0.37);
	return vec3(sin(q.z) + cos(q.y), sin(q.x) + cos(q.z), sin(q.y) + cos(q.x)) * 0.6
			+ vec3(sin(r.x) + cos(r.z), sin(r.y) + cos(r.x), sin(r.z) + cos(r.y)) * 0.3;
}

// Ends of limb s as a capsule. The head is nearly a ball, so its ends move inward.
void capsule_ends(int s, out vec4 a, out vec4 b) {
	a = u_seg_a[s];
	b = u_seg_b[s];
	if (u_seg_side[s].w > 0.5) {
		vec3 gap = b.xyz - a.xyz;
		a.xyz += gap * 0.38;
		b.xyz -= gap * 0.38;
	}
}

#ifdef TWO_BODIES
vec3 palette_of(int body, float t) {
	vec2 uv = vec2(clamp(t, 0.0, 1.0), 0.5);
	return body == 0 ? textureLod(u_colormap, uv, 0.0).rgb : textureLod(u_partner_colormap, uv, 0.0).rgb;
}

int pick_segment_of(int body, float pick) {
	int first = body * 32;
	int last = first + (body == 0 ? u_segments : u_partner_segments) - 1;
	int s = first;
	while (s < last && u_seg_share[s] < pick) { s++; }
	return s;
}
#endif

int pick_segment(float pick) {
	int s = 0;
	while (s < u_segments - 1 && u_seg_share[s] < pick) { s++; }
	return s;
}

// A frame on limb s: x across, y along the limb.
mat3 segment_frame(int s) {
	vec3 along = normalize(u_seg_b[s].xyz - u_seg_a[s].xyz + vec3(0.0, 1e-6, 0.0));
	vec3 side = u_seg_side[s].xyz;
	side = normalize(side - along * dot(side, along) + vec3(1e-6, 0.0, 0.0));
	return mat3(side, along, cross(side, along));
}

// The point on limb s at t (0..1 along it) and angle, and the way out of the body there.
vec3 surface_point(int s, float t, float angle, out vec3 facing) {
	mat3 f = segment_frame(s);
	facing = f[0] * cos(angle) + f[2] * sin(angle);
	float radius = mix(u_seg_a[s].w, u_seg_b[s].w, t);
	vec3 centre = mix(u_seg_a[s].xyz, u_seg_b[s].xyz, t);
	if (u_seg_side[s].w > 0.5) {
		float y = t * 2.0 - 1.0;
		float ring = sqrt(max(1.0 - y * y, 0.0));
		vec3 ring_out = facing;
		facing = normalize(ring_out * ring + f[1] * y);
		return centre + ring_out * radius * ring;
	}
	return centre + facing * radius;
}

// How far influences move a point: attract pulls it in, repel pushes it out.
vec3 influence_push(vec3 p) {
	vec3 push = vec3(0.0);
	for (int i = 0; i < u_influence_count; i++) {
		vec3 to = u_influence_pos[i] - p;
		float d = length(to) + 1e-4;
		float r = max(u_influence_radius[i], 1e-3);
		float move = clamp(u_influence_strength[i] * 0.2 * u_influence_response, -1.0, 1.0)
				* (1.0 - smoothstep(0.0, r, d)) * r;
		push += to / d * min(move, d * 0.85);
	}
	return push;
}
