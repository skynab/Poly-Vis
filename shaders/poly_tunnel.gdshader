shader_type canvas_item;
// PolyTunnel - raymarches an endlessly repeating space flown through by the viewer.
//
// Runs on a ColorRect in a SubViewport, at a fraction of the window's resolution;
// poly_tunnel_display puts the result behind the scene. The ray starts from the screen
// position in VIEW space, so the tunnel stays straight ahead wherever the camera points.
//
// Everything along Z repeats every PERIOD units, so PolyTunnel can wrap the travel
// distance without a visible jump (and without losing float precision over hours).
render_mode unshaded, blend_disabled;

const float PERIOD = 96.0;        // must match PolyTunnel.PERIOD
const float K = TAU / PERIOD;

uniform int u_style = 0;          // 0 neon rings, 1 organic, 2 fractal
uniform vec2 u_lens = vec2(1.0, 0.6);   // tangent of the half view angle, x and y
uniform float u_travel = 0.0;     // 0..PERIOD
uniform float u_roll = 0.0;       // radians
uniform float u_time = 0.0;
uniform float u_curve = 1.0;
uniform float u_twist = 0.1;      // radians per unit of depth
uniform int u_steps = 64;
uniform float u_view_distance = 24.0;

uniform sampler2D u_colormap : source_color, filter_linear, repeat_disable;
uniform vec3 u_base_color : source_color = vec3(0.01, 0.01, 0.03);
uniform float u_color_shift = 0.0;
uniform float u_glow = 1.0;
uniform float u_brightness = 1.2;
uniform float u_contrast = 1.0;

uniform int u_influence_count = 0;
uniform vec4 u_influence[8];        // xy = direction (x/z, y/z), w = radius per unit of depth
uniform float u_influence_strength[8];
uniform vec3 u_influence_color[8];

varying flat vec3 v_origin;
varying flat mat3 v_basis;
varying flat float v_step_scale;
varying flat vec4 v_spot[8];        // where each influence touches the wall, w = radius

mat2 rot(float a) {
	float s = sin(a), c = cos(a);
	return mat2(vec2(c, s), vec2(-s, c));
}

float hash1(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

// Centre line of the tunnel. Whole multiples of K keep it periodic.
vec2 path(float z) {
	return u_curve * vec2(sin(z * K * 3.0) * 1.6 + sin(z * K * 7.0) * 0.4,
			cos(z * K * 4.0) * 1.2 + sin(z * K * 5.0) * 0.5);
}

// Reshape the walls around the influences: attract swells them, repel hollows them out.
float reshape(vec3 p, float d) {
	for (int i = 0; i < u_influence_count; i++) {
		vec3 v = p - v_spot[i].xyz;
		float r = v_spot[i].w;
		float s = u_influence_strength[i];
		if (u_style == 2 && s < 0.0) {
			// The lattice has no smooth interior to dent, so cut a clean ball out of it.
			d = max(d, r * min(-s, 1.0) - length(v));
		} else {
			d -= s * r * 0.6 * exp(-dot(v, v) / (r * r));
		}
	}
	return d;
}

// Distance to the undisturbed walls. `mark` = 0..1 colour coordinate, `lit` = how much this spot glows.
float map(vec3 p, out float mark, out float lit) {
	p.xy -= path(p.z);
	p.xy = rot((p.z - v_origin.z) * u_twist) * p.xy;

	if (u_style == 0) {
		// Panelled tube: raised plates with light leaking from the seams.
		float r = length(p.xy);
		float a = atan(p.y, p.x) / TAU * 12.0;
		float seam_a = abs(fract(a) - 0.5);
		float seam_z = abs(fract(p.z) - 0.5);
		float seam = max(seam_a, seam_z);
		float ring = floor(p.z);
		float plate = floor(a) + 12.0 * mod(ring, PERIOD);
		float raise = 0.03 + 0.08 * hash1(plate);
		mark = hash1(mod(ring, PERIOD) + 3.0) * 0.6 + 0.2;
		float pulse = 0.35 + 0.65 * step(0.6, hash1(plate + 9.0 + floor(u_time * 1.5)));
		lit = smoothstep(0.42, 0.49, seam) * pulse;
		return 1.35 - r - raise * smoothstep(0.47, 0.36, seam);
	} else if (u_style == 1) {
		// Gyroid: smooth, bone-like chambers with a clear way through the middle.
		vec3 q = p * K * 24.0;
		float g = dot(sin(q), cos(q.yzx));
		float fine = dot(sin(q * 3.0), cos(q.zxy * 3.0));
		mark = 0.5 + 0.5 * sin(p.z * K * 8.0 + g);
		lit = smoothstep(0.7, 1.4, fine) * 0.6;
		float shell = (abs(g) - 0.3 - 0.06 * fine) / (K * 24.0 * 2.0);
		return max(shell, 0.6 - length(p.xy));
	}
	// Menger lattice: corridors within corridors.
	vec3 q = p / 3.0;
	float d = -1.0;
	float s = 1.0;
	mark = 0.0;
	lit = 0.0;
	for (int i = 0; i < 4; i++) {
		vec3 a = mod(q * s, 2.0) - 1.0;
		s *= 3.0;
		vec3 r = abs(1.0 - 3.0 * abs(a));
		float c = (min(max(r.x, r.y), min(max(r.y, r.z), max(r.z, r.x))) - 1.0) / s;
		// The margin stops levels that share a wall plane from flickering between colours.
		if (c > d + 0.004) {
			mark = float(i) * 0.28 + 0.08;
			lit = i == 2 ? 0.8 : 0.0;
		}
		d = max(d, c);
	}
	return d * 3.0;
}

float dist(vec3 p) {
	float m, l;
	return reshape(p, map(p, m, l));
}

vec3 palette(float t) {
	// Back and forth, since most colormaps don't loop.
	t = 1.0 - abs(fract(t * 0.5) * 2.0 - 1.0);
	return texture(u_colormap, vec2(mix(0.12, 0.95, t), 0.5)).rgb;
}

void vertex() {
	v_origin = vec3(path(u_travel), u_travel);
	vec3 ahead = normalize(vec3(path(u_travel + 2.0), u_travel + 2.0) - v_origin);
	vec3 side = normalize(cross(vec3(sin(u_roll), cos(u_roll), 0.0), ahead));
	// Columns: screen right, screen up, into the screen.
	v_basis = mat3(side, cross(ahead, side), ahead);
	// Find the wall each influence points at. Here it costs four short marches a frame.
	float stretch = 0.0;
	for (int i = 0; i < u_influence_count; i++) {
		vec3 dir = v_basis * vec3(u_influence[i].xy, 1.0);
		float len = length(dir);
		float t = 0.3;
		for (int k = 0; k < 40 && t < u_view_distance * 0.4; k++) {
			float m, l;
			float d = map(v_origin + dir / len * t, m, l);
			if (d < 0.005) {
				break;
			}
			t += d * 0.8;
		}
		v_spot[i] = vec4(v_origin + dir / len * t, max(u_influence[i].w * t / len, 0.05));
		stretch += abs(u_influence_strength[i]);
	}
	// Swelling steepens the distance field; shorten the steps to match.
	v_step_scale = (u_style == 2 ? 0.9 : 0.75) / (1.0 + 0.5 * stretch);
}

void fragment() {
	vec2 screen = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y * 2.0);
	vec3 rd = v_basis * normalize(vec3(screen * u_lens, 1.0));

	float t = 0.05;
	float mark = 0.0;
	float lit = 0.0;
	vec3 halo = vec3(0.0);
	bool hit = false;
	for (int i = 0; i < u_steps; i++) {
		vec3 at = v_origin + rd * t;
		float d = reshape(at, map(at, mark, lit));
		// Light spilling into the air around glowing spots.
		halo += palette(mark + u_color_shift) * lit * exp(-max(d, 0.0) * 14.0)
				* exp(-t * 3.0 / u_view_distance);
		if (d < 0.0012 * t) {
			hit = true;
			break;
		}
		t += max(d * v_step_scale, 0.002);
		if (t > u_view_distance) {
			break;
		}
	}

	vec3 col = vec3(0.0);
	if (hit) {
		vec3 p = v_origin + rd * t;
		vec2 e = vec2(1.0, -1.0) * max(0.0015 * t, 0.001);
		vec3 n = normalize(e.xyy * dist(p + e.xyy) + e.yyx * dist(p + e.yyx)
				+ e.yxy * dist(p + e.yxy) + e.xxx * dist(p + e.xxx));
		vec3 tint = palette(mark + u_color_shift);
		float facing = max(dot(n, -rd), 0.0);
		float edge = pow(1.0 - facing, 3.0);
		// Dark walls, so the lit parts carry the picture.
		col = tint * tint * (0.03 + 0.15 * facing / (1.0 + t * t * 0.03) + 0.2 * edge);
		col += tint * lit * 1.5 * u_glow;
		for (int i = 0; i < u_influence_count; i++) {
			vec3 v = p - v_spot[i].xyz;
			float r = v_spot[i].w;
			col += u_influence_color[i] * exp(-dot(v, v) / (r * r)) * 0.35 * (0.2 + facing);
		}
	}
	float fog = exp(-pow(t * 2.0 / u_view_distance, 2.0));
	col = hit ? col * fog : vec3(0.0);
	col += halo * 0.02 * u_glow;
	col = pow(max(col, vec3(0.0)), vec3(max(u_contrast, 0.0001)));
	COLOR = vec4(u_base_color * (hit ? 1.0 - fog : 1.0) + col * u_brightness, 1.0);
}
