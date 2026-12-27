shader_type canvas_item;
// PolyPhysarum pass 2b - draw every agent as one additive pixel on the trail map.
// The mesh is just N points; positions come from the agent texture via VERTEX_ID.
render_mode unshaded, blend_add;

uniform sampler2D u_agents : filter_nearest, repeat_disable;
uniform int u_species = 1;
uniform float u_deposit = 0.1;

varying flat vec3 v_mark;

void vertex() {
	int w = textureSize(u_agents, 0).x;
	ivec2 cell = ivec2(VERTEX_ID % w, VERTEX_ID / w);
	VERTEX = floor(texelFetch(u_agents, cell, 0).xy) + 0.5;
	POINT_SIZE = 1.0;
	v_mark = vec3(0.0);
	v_mark[cell.x % u_species] = u_deposit;
}

void fragment() {
	COLOR = vec4(v_mark, 1.0);
}
