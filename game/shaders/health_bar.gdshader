shader_type spatial;
// The bar over a toy's head, one material for all of them; what differs is in instance uniforms.
// kind 0: an enemy: long, square ends, red. kind 1: a friend: short, round ends, its own colour, a pale trail and glass on top.
// patterns (the setting for eyes that mix up colours): enemies get slanted stripes like their marks on the floor, friends a row of beads.
render_mode unshaded, depth_test_disabled, shadows_disabled;
global uniform vec3 bend_center;
global uniform float bend_amount;
uniform float patterns = 0.0;
instance uniform float kind = 0.0;
instance uniform vec4 tint : source_color = vec4(1.0);
instance uniform vec4 parts = vec4(1.0, 1.0, 0.0, 0.0);       // health, trail, own shield, a trick's shield
const vec3 INK = vec3(0.012, 0.005, 0.03);
void vertex() {
	vec4 origin = MODEL_MATRIX[3];
	vec2 d = origin.xz - bend_center.xz;
	origin.y -= dot(d, d) * bend_amount;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], origin);
}
float pill(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.4, 0.4);       // metres, y down
	if (kind < 0.5) {
		float edge = pill(p, vec2(0.69, 0.115), 0.02);
		if (edge > 0.0) discard;
		vec3 bar = vec3(0.13, 0.07, 0.13);
		if (p.x < -0.64 + parts.x * 1.28) {
			bar = p.y < -0.01 ? vec3(1.0, 0.13, 0.11) : vec3(0.74, 0.04, 0.06);
			if (patterns > 0.5 && fract((p.x + p.y) * 6.0) < 0.42) bar = vec3(1.0, 0.86, 0.72);
		}
		ALBEDO = edge > -0.05 ? INK : bar;
	} else {
		vec2 tube = p - vec2(0.0, 0.05);
		float edge = pill(tube, vec2(0.52, 0.115), 0.115);
		vec2 strip = p + vec2(0.0, 0.098);
		bool shield = max(parts.z, parts.w) > 0.01;
		float top = shield ? pill(strip, vec2(0.42, 0.075), 0.06) : 1.0;
		if (min(edge, top) > 0.0) discard;
		vec3 paint = INK;
		if (edge < -0.042) {
			float x = -0.478 + 0.956 * parts.x;
			paint = tube.x < x ? tint.rgb * (tube.y < 0.02 ? 1.0 : 0.62) : tube.x < -0.478 + 0.956 * parts.y ? vec3(1.0, 0.9, 0.68) : vec3(0.07, 0.025, 0.08);
			if (patterns > 0.5 && tube.x < x && length(vec2((fract(tube.x * 7.0) - 0.5) / 7.0, tube.y)) < 0.036) paint = vec3(1.0);
		} else if (edge > -0.01 && top < -0.032) {
			float x = (strip.x + 0.388) / 0.776;
			paint = x < parts.w ? vec3(0.12, 0.74, 0.35) : x < parts.z ? vec3(0.6, 0.9, 1.0) : vec3(0.07, 0.025, 0.08);
		}
		ALBEDO = paint;
	}
}
