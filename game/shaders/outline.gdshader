shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_front, shadows_disabled;
global uniform vec3 bend_center;
global uniform float bend_amount;
uniform vec4 color : source_color = vec4(0.17, 0.08, 0.20, 1.0);
uniform float width = 0.028;
uniform float bend = 1.0;
void vertex() {
	VERTEX += normalize(NORMAL) * width;
	vec2 d = VERTEX.xz - bend_center.xz;
	VERTEX.y -= dot(d, d) * bend_amount * bend;
}
void fragment() { ALBEDO = color.rgb; }
