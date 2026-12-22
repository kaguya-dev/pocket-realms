shader_type spatial;
render_mode unshaded, depth_test_disabled, shadows_disabled;
global uniform vec3 bend_center;
global uniform float bend_amount;
uniform float fill = 1.0;
void vertex() {
	vec4 origin = MODEL_MATRIX[3];
	vec2 d = origin.xz - bend_center.xz;
	origin.y -= dot(d, d) * bend_amount;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], origin);
}
float pill(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	return length(max(q, 0.0)) - r;
}
void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.4, 0.3);
	if (pill(p, vec2(0.7, 0.15), 0.15) > 0.0) discard;
	float inside = step(pill(p, vec2(0.645, 0.095), 0.095), 0.0);
	vec3 bar = UV.x < 0.04 + fill * 0.92 ? (UV.y < 0.45 ? vec3(1.0, 0.45, 0.35) : vec3(0.92, 0.24, 0.26)) : vec3(0.42, 0.30, 0.42);
	ALBEDO = mix(vec3(0.17, 0.08, 0.20) * 0.4, bar, inside);
}
