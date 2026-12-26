shader_type spatial;
// The line around a toy that stands behind something. See hidden_line.gd.
// Drawn up to three times per toy, one size larger each time: first the toy itself (a hint of colour), then the line, then its
// dark edge. The stencil lets every spot be painted once, so the first keeps the line off the toy: an arm before a belly gives none.
render_mode world_vertex_coords, unshaded, cull_disabled, shadows_disabled, depth_draw_never, depth_test_disabled;
stencil_mode read, write, compare_not_equal, 1;
global uniform vec3 bend_center;
global uniform float bend_amount;
uniform vec4 paint : source_color = vec4(1.0);
uniform float grow = 0.0;                // how far outside the toy, in 720ths of the picture's height
uniform vec2 gap = vec2(0.5, 0.9);       // metres: what is nearer than this to the toy hides nothing (grass, its own sword)
uniform vec3 spot = vec3(0.0);           // where the toy stands
uniform float tall = 2.0;
uniform int make = 0;                    // how the mesh stores things: 0 plain, 1 LookParts with an ink line, 2 handmade LookParts
uniform vec3 drag = vec3(0.0);           // the wind in its clothes, as the toy's own shader has it
varying flat float hidden;

#include "look_cloth.gdshaderinc"
#include "behind.gdshaderinc"

float drop(vec3 at) {
	vec2 d = at.xz - bend_center.xz;
	return dot(d, d) * bend_amount;
}

// How much of the toy is covered. The line grows with it, so a twig in passing doesn't make it blink.
float covered(mat4 view, mat4 lens, mat4 back) {
	vec3 side = vec3(view[0][0], view[1][0], view[2][0]) * 0.34;
	float sum = 0.0;
	for (int i = 0; i < 8; i++) {
		vec3 at = spot + vec3(0.0, tall * (0.1 + 0.26 * float(i >> 1)), 0.0) + side * ((i & 1) == 0 ? -1.0 : 1.0);
		at.y -= drop(at);
		vec4 seen = view * vec4(at, 1.0);
		vec4 p = lens * seen;
		sum += smoothstep(0.6, 1.0, in_front(p.xy / p.w * 0.5 + 0.5, seen.z, back));
	}
	return smoothstep(0.06, 0.45, sum / 8.0);
}

void vertex() {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	hidden = 1.0;      // OpenGL has no depth here, so fragment() asks
#else
	hidden = covered(VIEW_MATRIX, PROJECTION_MATRIX, INV_PROJECTION_MATRIX);
#endif
	if (make > 0) VERTEX = blow(VERTEX, make == 1 ? UV2.y : UV.y, drag, TIME);
	VERTEX.y -= drop(VERTEX);
	vec4 p = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(VERTEX, 1.0));
	vec3 away = NORMAL;
#if CURRENT_RENDERER != RENDERER_COMPATIBILITY
	if (make == 1) away = TANGENT;           // the smooth normals of the ink line; OpenGL hands them over turned
#endif
	vec2 out_ = (VIEW_MATRIX * vec4(away, 0.0)).xy;
	out_ /= max(length(out_), 0.0001);
	p.xy += out_ * vec2(VIEWPORT_SIZE.y / VIEWPORT_SIZE.x, sign(PROJECTION_MATRIX[1][1])) * grow / 360.0 * p.w;
	POSITION = hidden > 0.0 ? p : vec4(2.0, 2.0, 2.0, 1.0);      // nothing covers it: nothing to draw
}

void fragment() {
	float shown = hidden;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	shown = covered(VIEW_MATRIX, PROJECTION_MATRIX, INV_PROJECTION_MATRIX);
#endif
	ALBEDO = paint.rgb;
	ALPHA = paint.a * shown * smoothstep(gap.x, gap.y, in_front(SCREEN_UV, VERTEX.z, INV_PROJECTION_MATRIX));
}
