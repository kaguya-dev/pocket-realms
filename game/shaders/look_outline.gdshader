shader_type spatial;
// The ink line around a toy, tinted by what it surrounds. Tiny details ask for a thinner one.
// TANGENT holds normals that are shared by all corners on one spot, so the line never tears.
render_mode world_vertex_coords, unshaded, cull_front, shadows_disabled;
global uniform vec3 bend_center;
global uniform float bend_amount;
uniform vec4 dyes[11] : source_color;
uniform vec4 color : source_color = vec4(0.17, 0.08, 0.20, 1.0);
uniform vec3 drag = vec3(0.0);
uniform float width = 0.026;
uniform float bend = 1.0;

#include "look_cloth.gdshaderinc"

void vertex() {
	VERTEX = blow(VERTEX, UV2.y, drag, TIME);
	vec3 away = VERTEX - CAMERA_POSITION_WORLD;
	float size = length(away) / PROJECTION_MATRIX[1][1];
	float thick = width * clamp(size / 5.5, 0.42, 1.0) * UV2.x;        // finer when the camera is near
	// A little further from the camera too, so the line hides where two parts touch.
	VERTEX += normalize(TANGENT) * thick + normalize(away) * thick * 0.9;
	vec2 d = VERTEX.xz - bend_center.xz;
	VERTEX.y -= dot(d, d) * bend_amount * bend;
	int slot = int(COLOR.a * 255.0 + 0.5);
	vec4 dye = dyes[slot == 11 ? 1 : slot];
	COLOR.rgb = mix(color.rgb, mix(pow(COLOR.rgb, vec3(2.2)), dye.rgb, step(0.5, dye.a)) * 0.22, 0.45);
}

void fragment() { ALBEDO = COLOR.rgb; }
