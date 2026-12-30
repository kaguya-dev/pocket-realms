shader_type spatial;
// The ink line around handmade toys, enemies and things: dark warm brown, a touch of the colour it surrounds. As wide on the
// screen for a boss as for a doll: about 5 dots of 1080, at the game camera as close up. It lies a little
// further from the camera than the toy, so it hides where two parts only touch.
// Glasses and masks lie so close to the skin that a line further back would sink into it and leave crumbs: theirs stays (UV.y below 0).
// TANGENT holds normals shared by all corners on one spot, so the line never tears.
render_mode world_vertex_coords, unshaded, cull_front, shadows_disabled;
global uniform vec3 bend_center;
global uniform float bend_amount;
uniform vec4 dyes[15] : source_color;
uniform vec4 color : source_color = vec4(0.19, 0.08, 0.13, 1.0);
uniform vec3 drag = vec3(0.0);
uniform float width = 0.02;
uniform float bend = 1.0;

#include "look_cloth.gdshaderinc"

void vertex() {
	VERTEX = blow(VERTEX, UV.y, drag, TIME);
	vec3 away = VERTEX - CAMERA_POSITION_WORLD;
	float size = (PROJECTION_MATRIX[3][3] > 0.5 ? 1.0 : length(away)) / abs(PROJECTION_MATRIX[1][1]);      // half the height of the picture there, metres; Vulkan has it upside down, below 0
	float fine = float(int(CUSTOM1.w * 127.0 + 0.5) / 16 + 1) / 8.0;       // small things ask for a thinner line
	bool hair = (int(CUSTOM1.w * 127.0 + 0.5) & 15) == 1;                  // no lines inside its folds
	float thick = width * (0.06 + 0.43 * min(size, 9.0)) * mix(fine, 1.0, 0.85);
	// Outwards on the screen, not in the world: so it is as wide on a round cheek as at the corner of a crate.
	vec3 ray = normalize(away);
	vec3 side = normalize(TANGENT);
	side -= ray * dot(side, ray);
	VERTEX += side / max(length(side), 0.45) * thick + ray * (UV.y < -0.5 ? 0.002 : thick * 1.1 + (hair ? 0.10 : 0.022));
	vec2 d = VERTEX.xz - bend_center.xz;
	VERTEX.y -= dot(d, d) * bend_amount * bend;
	if (CUSTOM1.w < 0.0) VERTEX = CAMERA_POSITION_WORLD;       // the second side of a sleeve or a leaf (CraftBacks) has no line: all in one point
	vec4 dye = dyes[int(COLOR.a * 255.0 + 0.5) == 11 ? 1 : int(COLOR.a * 255.0 + 0.5)];
	COLOR.rgb = mix(color.rgb, mix(pow(COLOR.rgb, vec3(2.2)), dye.rgb, step(0.5, dye.a)) * 0.20, 0.22);
}

void fragment() { ALBEDO = COLOR.rgb; }
