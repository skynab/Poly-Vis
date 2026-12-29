shader_type spatial;
// PolyLightPaint's strokes. The mesh only says where along a stroke each vertex sits
// (VERTEX: x samples back from the brush, y side, z brush); the path is read from
// u_strokes, whose layout is described in PolyLightPaint.gd.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

const int POINTS = 768;   // must match PolyLightPaint.POINTS

uniform sampler2D u_strokes : filter_nearest, repeat_disable;
uniform int u_heads[8];   // newest sample of each brush
uniform float u_now;
uniform float u_hang_time = 9.0;
uniform float u_scale = 1.0;
uniform float u_drift = 0.15;
uniform float u_rise = 0.0;
uniform float u_nib = 0.0;

uniform sampler2D u_colormap : source_color, filter_linear, repeat_disable;
uniform float u_brightness = 1.8;
uniform float u_softness = 0.5;
uniform float u_hot_core = 0.6;
uniform float u_additive = 0.7;
uniform float u_opacity = 1.0;

uniform float u_response = 1.0;
uniform int u_influence_count = 0;
uniform vec3 u_influence_pos[8];
uniform float u_influence_radius[8];
uniform float u_influence_strength[8];

varying float v_side;
varying float v_fade;
varying float v_tone;

ivec2 cell(int brush, int back, int row) {
	return ivec2((u_heads[brush] - back + POINTS) % POINTS, brush * 2 + row);
}

bool alive(vec4 p) {
	return p.w > 0.0 && u_now - p.w < u_hang_time;
}

// Where a painted point is now: old light wavers, floats, and makes way for influences.
vec3 settle(vec4 painted) {
	float age = u_now - painted.w;
	vec3 p = painted.xyz;
	vec3 q = p / u_scale * 2.3;
	float t = u_now * 0.35;
	vec3 wave = vec3(sin(q.y + t) + sin(q.z * 1.7 - t * 1.3), sin(q.z + t * 0.8) + sin(q.x * 1.6 + t),
			sin(q.x - t * 0.9) + sin(q.y * 1.8 + t * 1.1));
	p += (wave * u_drift * 0.03 * age + vec3(0.0, u_rise * age, 0.0)) * u_scale;
	vec3 push = vec3(0.0);
	for (int i = 0; i < u_influence_count; i++) {
		vec3 to = u_influence_pos[i] - p;
		float d = length(to) + 1e-4;
		float r = max(u_influence_radius[i], 1e-3);
		float move = clamp(u_influence_strength[i] * 0.2 * u_response, -1.0, 1.0) * (1.0 - smoothstep(0.0, r, d)) * r;
		push += to / d * min(move, d * 0.85);
	}
	return p + push;
}

// 1 where a stroke runs on, down to 0 where it doubles back. Ribbons are narrowed there,
// since a wide one would fold over itself.
float straightness(vec3 from, vec3 at, vec3 to) {
	vec3 u = at - from;
	vec3 v = to - at;
	return smoothstep(-0.9, 0.5, dot(u, v) / max(length(u) * length(v), 1e-9));
}

void vertex() {
	int brush = int(VERTEX.z + 0.5);
	int back = min(int(VERTEX.x + 0.001), POINTS - 2);
	float f = VERTEX.x - float(back);           // 0 at the newer sample, 1 at the older
	vec4 p1 = texelFetch(u_strokes, cell(brush, back, 0), 0);
	vec4 p2 = texelFetch(u_strokes, cell(brush, back + 1, 0), 0);
	vec4 i1 = texelFetch(u_strokes, cell(brush, back, 1), 0);
	vec4 i2 = texelFetch(u_strokes, cell(brush, back + 1, 1), 0);
	v_side = VERTEX.y;
	v_fade = 0.0;
	v_tone = 0.0;
	POSITION = vec4(0.0, 0.0, 0.0, 1.0);        // collapsed: nothing is drawn

	// The ring buffer wraps, so the oldest slot must not join up with the newest.
	bool here = alive(p1) && back < POINTS - 2;
	bool joined = here && alive(p2) && i1.z < 0.5 && p2.w <= p1.w;
	// f = 0 also ends the piece before it, so it stays put even where the stroke stops.
	if (here && (joined || f < 0.01)) {
		vec3 a = settle(p1);
		vec3 b = joined ? settle(p2) : a;
		vec4 p0 = back > 0 ? texelFetch(u_strokes, cell(brush, back - 1, 0), 0) : p1;
		vec4 i0 = back > 0 ? texelFetch(u_strokes, cell(brush, back - 1, 1), 0) : vec4(0.0, 0.0, 1.0, 0.0);
		vec4 p3 = texelFetch(u_strokes, cell(brush, back + 2, 0), 0);
		bool has0 = back > 0 && i0.z < 0.5;
		bool has3 = joined && back < POINTS - 3 && i2.z < 0.5 && alive(p3) && p3.w <= p2.w;
		vec3 before = has0 ? settle(p0) : a * 2.0 - b;
		vec3 after = has3 ? settle(p3) : b * 2.0 - a;

		// Catmull-Rom curve through the samples, and its direction.
		vec3 m1 = (b - before) * 0.5;
		vec3 m2 = (after - a) * 0.5;
		float f2 = f * f;
		float f3 = f2 * f;
		vec3 pos = a * (2.0 * f3 - 3.0 * f2 + 1.0) + m1 * (f3 - 2.0 * f2 + f)
				+ b * (3.0 * f2 - 2.0 * f3) + m2 * (f3 - f2);
		vec3 dir = a * (6.0 * f2 - 6.0 * f) + m1 * (3.0 * f2 - 4.0 * f + 1.0)
				+ b * (6.0 * f - 6.0 * f2) + m2 * (3.0 * f2 - 2.0 * f);

		vec3 view = (VIEW_MATRIX * vec4(pos, 1.0)).xyz;
		vec3 along = (VIEW_MATRIX * vec4(dir, 0.0)).xyz;
		vec3 across = cross(along, normalize(view));
		float len = length(across);
		across = len > 1e-7 ? across / len : vec3(0.0, 1.0, 0.0);

		float age = clamp((u_now - (joined ? mix(p1.w, p2.w, f) : p1.w)) / u_hang_time, 0.0, 1.0);
		float width = joined ? mix(i1.x, i2.x, f) : i1.x;
		// A flat pen held at 45 degrees: thin when drawn along its edge.
		width *= mix(1.0, 0.1 + 1.2 * abs(dot(across.xy, vec2(0.707, -0.707))), u_nib);
		// Strokes taper to a point at both ends and thin out as they fade.
		float ends = (has0 || back == 0 || f > 0.01 ? 1.0 : 0.0) * (joined || f > 0.01 ? 1.0 : 0.0);
		if (joined && i2.z > 0.5) { ends *= 1.0 - f; }
		if (joined && !has0 && back > 0) { ends *= f; }
		if (joined) { width *= mix(straightness(before, a, b), straightness(a, b, after), f); }
		ends *= sqrt(clamp(VERTEX.x / 4.0, 0.0, 1.0));   // rounded tip at the brush
		width *= ends * (1.0 - age * age * 0.6);
		v_fade = 1.0 - smoothstep(0.35, 1.0, age);
		v_tone = joined ? mix(i1.y, i2.y, f) : i1.y;
		POSITION = PROJECTION_MATRIX * vec4(view + across * v_side * width * 0.5, 1.0);
	}
}

void fragment() {
	float d = abs(v_side);
	float soft = pow(max(1.0 - d * d, 0.0), 0.5 + 3.0 * u_softness);
	float crisp = smoothstep(1.0, 1.0 - max(fwidth(v_side) * 1.5, 0.05), d);
	float cover = mix(crisp, soft, u_softness) * v_fade * u_opacity;
	vec3 col = texture(u_colormap, vec2(clamp(v_tone, 0.0, 1.0), 0.5)).rgb;
	float core = smoothstep(0.55, 0.0, d) * u_hot_core;
	col = mix(col, vec3(1.0), core * 0.85) * (1.0 + core);
	ALBEDO = col * u_brightness * cover;
	ALPHA = cover * (1.0 - u_additive);
	PREMUL_ALPHA_FACTOR = 1.0;
}
