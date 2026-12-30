shader_type spatial;
// Light that hangs in the air on the map of the lobby: added to what lies behind it.
render_mode unshaded, fog_disabled, blend_add, cull_disabled, shadows_disabled, depth_draw_never;
uniform vec4 tint : source_color = vec4(1.0);
uniform float strong = 1.0;
void fragment() {
	ALBEDO = tint.rgb;
	ALPHA = COLOR.a * strong;
}
