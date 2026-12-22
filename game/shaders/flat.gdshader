shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, shadows_disabled, depth_draw_never;
global uniform vec3 bend_center;
global uniform float bend_amount;
uniform vec4 tint : source_color = vec4(1.0);
void vertex() {
	vec2 d = VERTEX.xz - bend_center.xz;
	VERTEX.y -= dot(d, d) * bend_amount;
}
void fragment() { ALBEDO = tint.rgb * COLOR.rgb; ALPHA = tint.a * COLOR.a; }
