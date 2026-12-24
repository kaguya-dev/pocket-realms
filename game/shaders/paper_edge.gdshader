shader_type spatial;
// The light rim of a flat paper toy. It lies a little behind the paper, or the two would flicker into each other.
render_mode world_vertex_coords, unshaded, cull_disabled, shadows_disabled;
global uniform vec3 bend_center;
global uniform float bend_amount;
uniform vec4 color : source_color = vec4(0.91, 0.86, 1.0, 1.0);
uniform float width = 0.05;
void vertex() {
	VERTEX += normalize(NORMAL) * width;
	VERTEX += normalize(VERTEX - CAMERA_POSITION_WORLD) * 0.3;
	vec2 d = VERTEX.xz - bend_center.xz;
	VERTEX.y -= dot(d, d) * bend_amount;
}
void fragment() { ALBEDO = color.rgb; }
