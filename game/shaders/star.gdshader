shader_type spatial;
// Cartoon impact star that always faces the camera.
render_mode unshaded, cull_disabled, shadows_disabled, depth_test_disabled;
uniform vec4 tint : source_color = vec4(1.0, 0.8, 0.2, 1.0);
uniform float points = 8.0;
uniform float strength = 1.0;     // below 1 you see through it, its middle most of all
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a = atan(p.y, p.x) / TAU * points;
	float r = mix(0.95, 0.48, abs(fract(a) * 2.0 - 1.0));
	float l = length(p);
	if (l > r) discard;
	ALBEDO = l > r * 0.82 ? vec3(0.17, 0.08, 0.20) : (l < r * 0.5 ? vec3(1.0, 0.98, 0.9) : tint.rgb);
	ALPHA = strength * mix(1.0, smoothstep(0.0, r, l), step(strength, 0.99) * 0.5);
}
