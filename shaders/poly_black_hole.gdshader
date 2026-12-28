shader_type spatial;
// PolyBlackHole's lens: bends the rendered scene around a black hole and draws its disc.
//
// Drawn on a sphere (back faces, so it still works with the camera inside). Each pixel's
// light ray is stepped through the hole's gravity: it falls in (black), crosses the
// glowing disc, or leaves in a new direction, which picks the scene pixel to show.
// Distances inside the march are in horizon radii.
//
// Only opaque objects can be bent: the screen texture is taken before transparent ones
// are drawn. Depth is tested by hand, so whatever is in front of the hole stays put.
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D u_screen : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D u_depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D u_colormap : source_color, filter_linear, repeat_disable;

uniform vec3 u_center;
uniform float u_size = 0.5;         // horizon radius, metres
uniform float u_reach = 7.0;        // lens radius, in horizon radii
uniform float u_bend = 1.0;
uniform float u_backdrop = 12.0;    // how far behind the hole the bent scene is, metres
uniform int u_steps = 56;
uniform mat3 u_to_disc;             // world direction -> disc space (disc lies in XZ)

uniform float u_disc_inner = 2.4;
uniform float u_disc_outer = 5.5;
uniform float u_disc_density = 1.0;
uniform float u_disc_detail = 1.0;
uniform float u_disc_time;
uniform float u_doppler = 0.6;
uniform float u_brightness = 1.5;
uniform float u_ring_glow = 0.6;

uniform int u_influence_count = 0;
uniform vec3 u_influence_pos[8];    // disc space, horizon radii
uniform float u_influence_radius[8];
uniform float u_influence_strength[8];
uniform vec3 u_influence_color[8];

// The swirl is restarted every CYCLE seconds (two copies crossfade) because the inner
// disc turns faster and would otherwise wind up into ever thinner lines.
const float CYCLE = 8.0;            // u_disc_time wraps at CYCLE * 16; match PolyBlackHole.gd

varying vec3 v_world;

void vertex() {
	v_world = u_center + VERTEX * u_size * u_reach * 1.06;   // the mesh is a unit sphere
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(v_world, 1.0));
}

float hash3(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x),
			mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x),
			mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float swirl(vec2 p, float r, float t, float seed) {
	float a = t * 2.2 / (r * sqrt(r));
	vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p / r;
	// Stretched along the orbit: fine across the radius, coarse around it.
	vec3 s = vec3(q * 2.2, r * 2.6 * u_disc_detail + seed * 17.0);
	return noise3(s) * 0.6 + noise3(s * vec3(2.0, 2.0, 2.7) + 9.0) * 0.4;
}

// Colour (rgb) and opacity (a) of the disc where a ray moving along d crosses it.
vec4 disc(vec3 p, vec3 d) {
	float r = length(p.xz);
	float edge = smoothstep(u_disc_inner, u_disc_inner * 1.12, r)
			* (1.0 - smoothstep(u_disc_outer * 0.55, u_disc_outer, r));
	if (edge <= 0.0) { return vec4(0.0); }

	float c0 = u_disc_time / CYCLE;
	float c1 = c0 + 0.5;
	float n0 = swirl(p.xz, r, (fract(c0) - 0.5) * CYCLE, mod(floor(c0), 16.0));
	float n1 = swirl(p.xz, r, (fract(c1) - 0.5) * CYCLE, mod(floor(c1), 16.0) + 0.5);
	float n = mix(n0, n1, abs(fract(c0) * 2.0 - 1.0));
	float gas = smoothstep(0.22, 0.75, n);

	float heat = 1.0 - clamp((r - u_disc_inner) / max(u_disc_outer - u_disc_inner, 0.01), 0.0, 1.0);
	vec3 col = texture(u_colormap, vec2(clamp(heat * 0.85 + gas * 0.15, 0.0, 1.0), 0.5)).rgb;
	col *= (0.25 + 1.5 * gas) * (0.35 + 1.6 * heat * heat);

	// The side turning toward the viewer is brighter.
	vec3 orbit = vec3(-p.z, 0.0, p.x) / r;
	float toward = dot(orbit, -d) * u_doppler * 0.9 / sqrt(r);
	col *= pow(1.0 / max(1.0 - toward, 0.2), 3.0);

	float dens = edge * (0.25 + 0.75 * gas) * u_disc_density;
	for (int i = 0; i < u_influence_count; i++) {
		float fall = 1.0 - smoothstep(0.0, u_influence_radius[i], distance(p, u_influence_pos[i]));
		float s = u_influence_strength[i];
		if (s > 0.0) {
			col += u_influence_color[i] * fall * s * (0.4 + gas);   // attract: heats the gas
		} else {
			dens *= clamp(1.0 + fall * s * 1.5, 0.0, 1.0);          // repel: blows a gap
		}
	}
	return vec4(col * u_brightness, clamp(dens, 0.0, 1.0));
}

vec3 scene_at(vec2 uv) {
	uv = 1.0 - abs(1.0 - mod(uv, 2.0));   // mirror past the screen edges
	return textureLod(u_screen, uv, 0.0).rgb;
}

// Straight-line distance from the camera to the scene at a pixel.
float scene_distance(vec2 uv, mat4 inv_proj) {
	float z = max(textureLod(u_depth, uv, 0.0).r, 1e-7);
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, z, 1.0);
	return length(v.xyz / v.w);
}

void fragment() {
	vec3 cam = CAMERA_POSITION_WORLD;
	vec3 dir = normalize(v_world - cam);
	vec3 rel = (cam - u_center) / u_size;
	float b = dot(rel, dir);
	float disc2 = b * b - dot(rel, rel) + u_reach * u_reach;
	if (disc2 <= 0.0) { discard; }
	float enter = max(-b - sqrt(disc2), 0.0);
	float leave = -b + sqrt(disc2);

	float wall = scene_distance(SCREEN_UV, INV_PROJECTION_MATRIX) / u_size;
	if (wall < enter || leave < 0.0) { discard; }
	bool in_front = wall < -b;   // something solid stands before the hole here

	vec3 p = u_to_disc * (rel + dir * enter);
	vec3 d = u_to_disc * dir;
	vec3 h = cross(p, d);
	float h2 = dot(h, h);
	float travelled = enter;
	float nearest = length(p);
	bool swallowed = false;
	vec4 light = vec4(0.0);      // premultiplied, front to back

	for (int i = 0; i < u_steps; i++) {
		float r = length(p);
		nearest = min(nearest, r);
		if (r < 1.0) { swallowed = true; break; }
		if (r > u_reach && dot(p, d) > 0.0) { break; }
		float dt = clamp(r * 0.13, 0.06, 1.2);
		float r2 = r * r;
		// Light bending around a non-spinning black hole, faded out toward the lens
		// edge so the picture joins the unbent scene without a seam.
		float pull = 1.5 * h2 / (r2 * r2 * r) * u_bend * (1.0 - smoothstep(u_reach * 0.45, u_reach, r));
		d -= p * pull * dt;
		vec3 next = p + d * dt;
		travelled += dt;
		if (in_front && travelled > wall) { break; }
		if (p.y * next.y < 0.0) {
			vec3 hit = mix(p, next, p.y / (p.y - next.y));
			vec4 g = disc(hit, normalize(d));
			light.rgb += (1.0 - light.a) * g.a * g.rgb;
			light.a += (1.0 - light.a) * g.a;
			if (light.a > 0.99) { break; }
		}
		p = next;
	}

	vec3 behind = vec3(0.0);
	if (in_front) {
		behind = scene_at(SCREEN_UV);
	} else if (!swallowed) {
		// Follow the outgoing ray to the backdrop and look up where that is on screen.
		vec3 out_dir = normalize(transpose(u_to_disc) * d);
		vec3 out_pos = u_center + transpose(u_to_disc) * p * u_size;
		vec3 v = (VIEW_MATRIX * vec4(out_pos + out_dir * u_backdrop, 1.0)).xyz;
		// Rays flung sideways or back at the viewer have no pixel: hold them at 80 degrees.
		float side = length(v.xy);
		float slope = tan(min(atan(side, -v.z), 1.4));
		vec2 lens = vec2(1.0 / PROJECTION_MATRIX[0][0], 1.0 / PROJECTION_MATRIX[1][1]);
		vec2 ndc = v.xy / max(side, 1e-5) * slope / lens;
		vec2 uv = ndc * 0.5 + 0.5;
		// Never smear something that stands in front of the hole.
		vec2 fold = 1.0 - abs(1.0 - mod(uv, 2.0));
		behind = scene_at(scene_distance(fold, INV_PROJECTION_MATRIX) / u_size < -b ? SCREEN_UV : uv);
		// Light that nearly orbits the hole piles up into a thin bright ring.
		float ring = exp(-pow((nearest - 1.5) * 7.0, 2.0)) * min(u_bend, 1.0);
		behind += texture(u_colormap, vec2(0.9, 0.5)).rgb * ring * u_ring_glow * u_brightness;
	}
	ALBEDO = behind * (1.0 - light.a) + light.rgb;
}
