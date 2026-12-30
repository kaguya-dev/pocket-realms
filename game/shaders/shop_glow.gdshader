shader_type spatial;
// Light bursting out of the crate: soft rays around a bright middle, always facing you.
render_mode unshaded, fog_disabled, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec4 tint : source_color = vec4(1.0);
uniform float power = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	float rays = 0.55 + 0.45 * sin(a * 9.0 + TIME * 0.7) * sin(a * 5.0 - TIME * 0.4);
	float glow = exp(-r * 3.2) * 1.3 + rays * smoothstep(1.0, 0.1, r) * 0.55;
	ALBEDO = tint.rgb;
	ALPHA = clamp(glow * power * smoothstep(1.0, 0.8, r), 0.0, 1.0);
}
