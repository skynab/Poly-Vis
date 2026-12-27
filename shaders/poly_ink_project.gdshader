shader_type canvas_item;
// PolyInk pass 3 - subtract the pressure gradient, leaving a divergence-free
// (incompressible) velocity in XY. Z = curl, for the next step's swirl force.
render_mode unshaded, blend_disabled;

uniform sampler2D u_velocity : filter_nearest, repeat_disable;
uniform sampler2D u_pressure : filter_nearest, repeat_disable;
uniform vec2 u_texel = vec2(0.005, 0.005);
uniform bool u_reset = false;

void fragment() {
	if (u_reset) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	} else {
		vec2 dx = vec2(u_texel.x, 0.0);
		vec2 dy = vec2(0.0, u_texel.y);
		vec2 grad = 0.5 * vec2(
				texture(u_pressure, UV + dx).r - texture(u_pressure, UV - dx).r,
				texture(u_pressure, UV + dy).r - texture(u_pressure, UV - dy).r);
		// A gradient has no curl, so measuring it before the subtraction is exact.
		float curl = 0.5 * (texture(u_velocity, UV + dx).y - texture(u_velocity, UV - dx).y
				- texture(u_velocity, UV + dy).x + texture(u_velocity, UV - dy).x);
		COLOR = vec4(texture(u_velocity, UV).xy - grad, curl, 1.0);
	}
}
