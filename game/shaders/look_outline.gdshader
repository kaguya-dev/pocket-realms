shader_type spatial;
// The ink line around a toy; tiny details (faces, buttons) ask for a thinner one.
render_mode world_vertex_coords, unshaded, cull_front, shadows_disabled;
global uniform vec3 bend_center;
global uniform float bend_amount;
uniform vec4 color : source_color = vec4(0.17, 0.08, 0.20, 1.0);
uniform vec3 drag = vec3(0.0);
uniform float width = 0.026;
uniform float bend = 1.0;

#include "look_cloth.gdshaderinc"

void vertex() {
	VERTEX = blow(VERTEX, UV2.y, drag, TIME) + normalize(NORMAL) * width * UV2.x;
	vec2 d = VERTEX.xz - bend_center.xz;
	VERTEX.y -= dot(d, d) * bend_amount * bend;
}
void fragment() { ALBEDO = color.rgb; }
