shader_type spatial;
// Where a blow will land: like flat.gdshader, with stripes for players who can't tell the colours apart.
render_mode world_vertex_coords, unshaded, cull_disabled, shadows_disabled, depth_draw_never;
global uniform vec3 bend_center;
global uniform float bend_amount;
uniform vec4 tint : source_color = vec4(1.0);
uniform float stripes = 0.0;          // 0 = plain, 1 = striped
uniform vec4 stripe : source_color = vec4(1.0);
varying vec2 spot;
void vertex() {
	spot = VERTEX.xz;
	vec2 d = VERTEX.xz - bend_center.xz;
	VERTEX.y -= dot(d, d) * bend_amount;
}
void fragment() {
	vec4 paint = tint * COLOR;
	// Only the red parts: the ink and cream edges stay as they are.
	float red = step(paint.g * 1.6, paint.r) * step(0.35, paint.r);
	float band = fract((spot.x + spot.y) * 0.75);
	float edge = fwidth(band) + 0.0001;
	float on = smoothstep(0.0, edge, band) * (1.0 - smoothstep(0.42, 0.42 + edge, band));
	paint = mix(paint, vec4(stripe.rgb, max(paint.a, stripe.a)), on * red * stripes);
	ALBEDO = paint.rgb;
	ALPHA = paint.a;
}
