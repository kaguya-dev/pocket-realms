shader_type spatial;
// Curtain folds you can see through: only their edges and hems stay clear. Colours come from the vertices.
render_mode world_vertex_coords, blend_mix, depth_draw_never, cull_back, unshaded, shadows_disabled;
global uniform vec3 bend_center;
global uniform float bend_amount;
uniform float clear = 0.0;       // 0 = solid cloth, 1 = a veil
void vertex() {
	vec2 d = VERTEX.xz - bend_center.xz;
	VERTEX.y -= dot(d, d) * bend_amount;
}
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2)) * (0.75 + rim * 0.5);
	ALPHA = mix(1.0, 0.16 + rim * 0.5, clear);
}
