shader_type spatial;
// What hurts, seen through whatever hides it: bosses and houses are solid, but nobody is hit by something they could not see.
// Faint on purpose: the line around a mark, a breath of its red, the dots of the bolts. For next_pass, see FoeFx.seen_through().
render_mode world_vertex_coords, unshaded, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled;
global uniform vec3 bend_center;
global uniform float bend_amount;
uniform vec4 tint : source_color = vec4(1.0);
uniform float strength = 0.45;
uniform float inside = 0.3;              // the same for the red inside of a mark on the floor
uniform vec2 gap = vec2(3.2, 4.2);       // metres: only what is this much nearer is looked through, so no toy standing on a mark is
uniform float radius = -1.0;             // from 0 on it is a shockwave, with the shape of wave.gdshader
uniform float height = 0.5;

#include "behind.gdshaderinc"

void vertex() {
	if (radius >= 0.0) {
		vec3 way = VERTEX - MODEL_MATRIX[3].xyz;
		VERTEX = MODEL_MATRIX[3].xyz + way * max(radius + UV.x, 0.0) + vec3(0.0, UV.y < 0.0 ? 0.05 : UV.y * height, 0.0);
	}
	vec2 d = VERTEX.xz - bend_center.xz;
	VERTEX.y -= dot(d, d) * bend_amount;
}

void fragment() {
	vec4 paint = tint * COLOR;
	bool red = radius < 0.0 && paint.g * 1.6 < paint.r && paint.r > 0.35;
	ALBEDO = paint.rgb;
	ALPHA = paint.a * (red ? inside : strength) * smoothstep(gap.x, gap.y, in_front(SCREEN_UV, VERTEX.z, INV_PROJECTION_MATRIX));
}
