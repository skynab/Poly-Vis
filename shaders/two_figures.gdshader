shader_type spatial;
// Both performers of a TwoBodyVisual as plain solid figures; see body_figure.gdshader.
render_mode unshaded, cull_disabled, shadows_disabled;
#define TWO_BODIES
#include "res://shaders/body_common.gdshaderinc"

uniform vec4 u_body_color : source_color = vec4(0.02, 0.02, 0.03, 1.0);
uniform float u_body_rim = 0.8;

varying vec3 v_normal;
varying vec3 v_at;
varying float v_body;

void vertex() {
	int s = min(INSTANCE_ID, MAX_SEG - 1);
	int body = s / 32;
	bool used = s - body * 32 < (body == 0 ? u_segments : u_partner_segments);
	float present = body == 0 ? u_present : u_partner_present;
	vec3 n = segment_frame(s) * VERTEX;
	vec4 a;
	vec4 b;
	capsule_ends(s, a, b);
	vec4 end = mix(a, b, UV.x);
	v_at = end.xyz + n * end.w * smoothstep(0.0, 1.0, present);
	v_at += influence_push(end.xyz);   // whole limb ends move, so the surface never tears
	v_normal = n;
	v_body = float(body);
	POSITION = used && present > 0.01 ? PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_at, 1.0) : vec4(0.0, 0.0, 0.0, 1.0);
	VERTEX = (VIEW_MATRIX * vec4(v_at, 1.0)).xyz;
}

void fragment() {
	float edge = pow(1.0 - abs(dot(normalize(v_normal), normalize(CAMERA_POSITION_WORLD - v_at))), 2.5);
	ALBEDO = u_body_color.rgb + palette_of(int(v_body + 0.5), 0.6) * edge * u_body_rim * u_brightness * (0.6 + u_closeness);
}
