shader_type spatial;
// The performer as a plain solid figure (BodyVisual._add_figure): one capsule per limb.
render_mode unshaded, cull_disabled, shadows_disabled;
#include "res://shaders/body_common.gdshaderinc"

uniform vec4 u_body_color : source_color = vec4(0.02, 0.02, 0.03, 1.0);
uniform float u_body_rim = 0.4;

varying vec3 v_normal;
varying vec3 v_at;

void vertex() {
	int s = min(INSTANCE_ID, MAX_SEG - 1);
	mat3 f = segment_frame(s);
	vec3 n = f * VERTEX;
	vec4 a;
	vec4 b;
	capsule_ends(s, a, b);
	vec4 end = mix(a, b, UV.x);
	float r = end.w * smoothstep(0.0, 1.0, u_present);
	v_at = end.xyz + n * r;
	v_at += influence_push(end.xyz);   // whole limb ends move, so the surface never tears
	v_normal = n;
	POSITION = s < u_segments ? PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_at, 1.0) : vec4(0.0, 0.0, 0.0, 1.0);
	VERTEX = (VIEW_MATRIX * vec4(v_at, 1.0)).xyz;
}

void fragment() {
	float edge = pow(1.0 - abs(dot(normalize(v_normal), normalize(CAMERA_POSITION_WORLD - v_at))), 2.5);
	if (u_present < 0.01) { discard; }
	ALBEDO = u_body_color.rgb + palette(0.75) * edge * u_body_rim * u_brightness;
}
