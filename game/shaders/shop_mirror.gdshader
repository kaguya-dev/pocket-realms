shader_type spatial;
// The glass of the shop's mirror: an oval, flipped picture with a cool tint and a slanted shine.
render_mode unshaded, cull_back, shadows_disabled;
uniform sampler2D picture : source_color, filter_linear;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	if (dot(p, p) > 1.0) discard;
	vec3 c = texture(picture, vec2(1.0 - UV.x, UV.y)).rgb;
	float shine = smoothstep(0.03, 0.0, abs(p.x + p.y * 0.35 + 0.42) - 0.10) + smoothstep(0.02, 0.0, abs(p.x + p.y * 0.35 + 0.68) - 0.03);
	c = mix(c * vec3(0.93, 0.99, 1.02), vec3(1.0), 0.05 + 0.13 * shine);
	ALBEDO = c * (1.0 - 0.25 * smoothstep(0.75, 1.0, dot(p, p)));
}
