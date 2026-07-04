shader_type spatial;
// Display surface for PolyRipple.gd - a lit, subdivided horizontal plane whose
// vertices are displaced along Y by the wave height-field simulated in the
// SubViewport (poly_ripple_sim.gdshader). The vertex stage samples the height
// texture (vertex texture fetch) to lift each vertex and derives the surface normal
// from the height gradient, so the two scene lights catch the ripples like water.
// Color follows the shared GradientColormap (by height) + rim conventions.
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D u_state : filter_linear;   // R = height
uniform vec2 u_texel = vec2(0.00390625, 0.00390625);
uniform float u_size = 8.0;            // world size of the plane (for VERTEX.xz -> UV)
uniform float u_height_scale = 0.6;    // world displacement per unit height

uniform sampler2D u_colormap : source_color, filter_linear;
uniform bool u_use_colormap = true;
uniform vec3 u_base_color : source_color = vec3(0.1, 0.4, 0.7);
uniform float u_color_range : hint_range(0.0, 4.0) = 0.7;   // maps height -> 0..1
uniform float u_brightness : hint_range(0.0, 4.0) = 1.0;
uniform float u_roughness : hint_range(0.0, 1.0) = 0.12;
uniform float u_metallic : hint_range(0.0, 1.0) = 0.5;
uniform float u_rim_strength : hint_range(0.0, 2.0) = 0.3;
uniform float u_rim_power : hint_range(0.5, 8.0) = 3.0;
uniform vec3 u_rim_color : source_color = vec3(1.0);

varying float v_height;

void vertex() {
	vec2 uv = VERTEX.xz / u_size + 0.5;
	float h = texture(u_state, uv).r;
	v_height = h;
	VERTEX.y += h * u_height_scale;

	// Surface normal from the height gradient (central differences), in local space -
	// Godot transforms it to view space for lighting.
	float hl = texture(u_state, uv - vec2(u_texel.x, 0.0)).r;
	float hr = texture(u_state, uv + vec2(u_texel.x, 0.0)).r;
	float hd = texture(u_state, uv - vec2(0.0, u_texel.y)).r;
	float hu = texture(u_state, uv + vec2(0.0, u_texel.y)).r;
	float world_step = max(2.0 * u_texel.x * u_size, 0.0001);
	float sx = (hr - hl) * u_height_scale / world_step;
	float sz = (hu - hd) * u_height_scale / world_step;
	NORMAL = normalize(vec3(-sx, 1.0, -sz));
}

void fragment() {
	float t = clamp(v_height * u_color_range + 0.5, 0.0, 1.0);
	vec3 col = u_use_colormap ? texture(u_colormap, vec2(t, 0.5)).rgb : u_base_color;
	ALBEDO = col * u_brightness;
	ROUGHNESS = u_roughness;
	METALLIC = u_metallic;

	// Fresnel-ish rim for a wet sheen on the wave slopes.
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), u_rim_power);
	EMISSION += u_rim_color * rim * u_rim_strength;
}
