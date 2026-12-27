shader_type spatial;
// Shows PolyTunnel's picture as a full-screen backdrop behind every other object.
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D u_picture : filter_linear, repeat_disable;

void vertex() {
	// Just short of the far plane (Godot's depth is reversed: 0 = infinitely far).
	POSITION = vec4(VERTEX.xy, 0.00001, 1.0);
}

void fragment() {
	ALBEDO = texture(u_picture, SCREEN_UV).rgb;
}
