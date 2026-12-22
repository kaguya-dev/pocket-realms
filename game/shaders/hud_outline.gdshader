shader_type canvas_item;
// Draws a thick ink line around a photographed model and lifts its colours.
uniform vec4 ink : source_color = vec4(0.23, 0.13, 0.25, 1.0);
uniform float width = 0.028;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float edge = c.a;
	for (int i = 0; i < 24; i++) {
		float a = TAU * float(i) / 24.0;
		edge = max(edge, texture(TEXTURE, UV + vec2(cos(a), sin(a)) * width).a);
	}
	vec3 lit = pow(clamp(c.rgb / max(c.a, 0.01), 0.0, 1.0), vec3(0.72)) * 1.12;
	COLOR = vec4(mix(ink.rgb, lit, c.a), edge);
}
