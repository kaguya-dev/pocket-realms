shader_type spatial;
// The ink line around handmade toys and enemies: dark brown violet, a little of the colour it surrounds. It lies a little
// further from the camera than the toy, so it hides where two parts only touch.
// TANGENT holds normals shared by all corners on one spot, so the line never tears.
render_mode world_vertex_coords, unshaded, cull_front, shadows_disabled;
global uniform vec3 bend_center;
global uniform float bend_amount;
uniform vec4 dyes[15] : source_color;
uniform vec4 color : source_color = vec4(0.23, 0.12, 0.20, 1.0);
uniform vec3 drag = vec3(0.0);
uniform float width = 0.02;
uniform float bend = 1.0;

#include "look_cloth.gdshaderinc"

void vertex() {
	VERTEX = blow(VERTEX, UV.y, drag, TIME);
	vec3 away = VERTEX - CAMERA_POSITION_WORLD;
	float size = length(away) / PROJECTION_MATRIX[1][1];
	float fine = float(int(CUSTOM1.w * 127.0 + 0.5) / 16 + 1) / 8.0;       // small things ask for a thinner line
	bool hair = (int(CUSTOM1.w * 127.0 + 0.5) & 15) == 1;                  // no lines inside its folds
	float thick = width * clamp(size / 5.0, 0.40, 1.25) * mix(fine, 1.0, 0.5);
	VERTEX += normalize(TANGENT) * thick + normalize(away) * (thick * 0.9 + (hair ? 0.10 : 0.012));
	vec2 d = VERTEX.xz - bend_center.xz;
	VERTEX.y -= dot(d, d) * bend_amount * bend;
	vec4 dye = dyes[int(COLOR.a * 255.0 + 0.5) == 11 ? 1 : int(COLOR.a * 255.0 + 0.5)];
	COLOR.rgb = mix(color.rgb, mix(pow(COLOR.rgb, vec3(2.2)), dye.rgb, step(0.5, dye.a)) * 0.20, 0.35);
}

void fragment() { ALBEDO = COLOR.rgb; }
