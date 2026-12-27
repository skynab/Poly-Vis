shader_type canvas_item;
// PolyInk pass 2 - solve for the pressure that cancels the velocity's divergence.
//
// Run as a chain of viewports. The first link (u_first) measures the divergence and
// starts from last step's pressure; every later link does two Jacobi iterations
// folded into one 13-tap kernel. R = pressure, G = divergence (carried along).
render_mode unshaded, blend_disabled;

uniform sampler2D u_pressure : filter_nearest, repeat_disable;
uniform sampler2D u_velocity : filter_nearest, repeat_disable;
uniform vec2 u_texel = vec2(0.005, 0.005);
uniform bool u_first = false;
uniform bool u_reset = false;

vec2 pd(vec2 uv, float x, float y) {
	return texture(u_pressure, uv + vec2(x, y) * u_texel).rg;
}

void fragment() {
	if (u_reset) {
		COLOR = vec4(0.0, 0.0, 0.0, 1.0);
	} else if (u_first) {
		float l = texture(u_velocity, UV - vec2(u_texel.x, 0.0)).x;
		float r = texture(u_velocity, UV + vec2(u_texel.x, 0.0)).x;
		float d = texture(u_velocity, UV - vec2(0.0, u_texel.y)).y;
		float u = texture(u_velocity, UV + vec2(0.0, u_texel.y)).y;
		COLOR = vec4(texture(u_pressure, UV).r, 0.5 * (r - l + u - d), 0.0, 1.0);
	} else {
		vec2 c = pd(UV, 0.0, 0.0);
		float far = pd(UV, 2.0, 0.0).r + pd(UV, -2.0, 0.0).r
				+ pd(UV, 0.0, 2.0).r + pd(UV, 0.0, -2.0).r;
		float diag = pd(UV, 1.0, 1.0).r + pd(UV, 1.0, -1.0).r
				+ pd(UV, -1.0, 1.0).r + pd(UV, -1.0, -1.0).r;
		float div_near = pd(UV, 1.0, 0.0).g + pd(UV, -1.0, 0.0).g
				+ pd(UV, 0.0, 1.0).g + pd(UV, 0.0, -1.0).g;
		float p = (far + 2.0 * diag + 4.0 * c.r - div_near - 4.0 * c.g) / 16.0;
		COLOR = vec4(p, c.g, 0.0, 1.0);
	}
}
