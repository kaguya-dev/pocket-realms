shader_type spatial;
// A soft four-pointed glint that faces the camera.
render_mode unshaded, fog_disabled, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}
void fragment() {
	vec2 p = abs(UV * 2.0 - 1.0);
	float star = 1.0 - smoothstep(0.75, 1.0, sqrt(p.x) + sqrt(p.y));
	ALBEDO = vec3(1.0, 0.92, 0.62) * star;
	ALPHA = star;
}
