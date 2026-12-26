// What stands in front of something? For materials that are drawn after every solid thing (they need ALPHA).
uniform sampler2D solid_depth : hint_depth_texture, repeat_disable, filter_nearest;

// How many metres nearer to the camera the solid picture is at this place of the screen than `z` (a depth in view space).
float in_front(vec2 at, float z, mat4 back) {
	float depth = textureLod(solid_depth, at, 0.0).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 p = back * vec4(vec3(at, depth) * 2.0 - 1.0, 1.0);
#else
	vec4 p = back * vec4(at * 2.0 - 1.0, depth, 1.0);
#endif
	return p.z / p.w - z;
}
