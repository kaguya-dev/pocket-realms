shader_type spatial;
// A line of stitches that sews itself along the ground. UV.x = how far along the seam, UV.y = 1 for thread, 0 for its dark edge.
render_mode world_vertex_coords, unshaded, cull_disabled, shadows_disabled, depth_draw_never;
global uniform vec3 bend_center;
global uniform float bend_amount;
uniform vec4 thread : source_color = vec4(1.0);
uniform vec4 edge : source_color = vec4(0.23, 0.13, 0.25, 0.95);
uniform float sewn = 1.0;        // 0..1, the part that is there already
uniform float cut = 0.0;         // 0..1, the part that is gone again
uniform float strength = 1.0;
void vertex() {
	vec2 d = VERTEX.xz - bend_center.xz;
	VERTEX.y -= dot(d, d) * bend_amount;
}
void fragment() {
	if (UV.x > sewn || UV.x < cut) discard;
	vec4 c = mix(edge, thread, UV.y);
	ALBEDO = c.rgb;
	ALPHA = c.a * strength * mix(strength * strength, 1.0, UV.y);      // a friend's edge fades first, or only the dark would be left
}
