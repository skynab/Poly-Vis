shader_type spatial;
// PolyEchoes: frozen copies of the performer, aged by their time stamp (see PolyEchoes.gd).
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;
#include "res://shaders/body_common.gdshaderinc"

uniform vec3 u_drift;
uniform float u_hang_time = 3.6;
uniform float u_grow = 0.03;
uniform float u_melt = 0.25;
uniform float u_outline = 0.75;

varying vec3 v_normal;
varying vec3 v_at;
varying float v_age;

void vertex() {
	float age = (u_time - INSTANCE_CUSTOM.z) / u_hang_time;
	v_age = age;
	vec3 along = normalize(MODEL_MATRIX[1].xyz + vec3(0.0, 1e-6, 0.0));
	vec3 n = MODEL_MATRIX[0].xyz * VERTEX.x + along * VERTEX.y + MODEL_MATRIX[2].xyz * VERTEX.z;
	vec3 centre = MODEL_MATRIX[3].xyz + MODEL_MATRIX[1].xyz * UV.x;
	float r = mix(INSTANCE_CUSTOM.x, INSTANCE_CUSTOM.y, UV.x);
	v_at = centre + n * max(r + u_grow * age * u_scale, 0.0) + u_drift * age * u_hang_time;
	v_at += flow(v_at / u_scale * 1.2, u_time) * u_melt * age * age * 0.35 * u_scale;
	v_at += influence_push(centre);   // whole limb ends move, so the surface never tears
	v_normal = n;
	bool live = INSTANCE_CUSTOM.w > 0.5 && age >= 0.0 && age < 1.0;
	POSITION = live ? PROJECTION_MATRIX * VIEW_MATRIX * vec4(v_at, 1.0) : vec4(0.0, 0.0, 0.0, 1.0);
}

void fragment() {
	float facing = abs(dot(normalize(v_normal), normalize(CAMERA_POSITION_WORLD - v_at)));
	float shape = mix(0.35, pow(1.0 - facing, 2.0) * 1.3, u_outline);
	float fade = smoothstep(0.0, 0.06, v_age) * pow(1.0 - v_age, 1.6);
	ALBEDO = palette(v_age) * shape * fade * u_brightness;
}
