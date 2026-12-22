shader_type spatial;
// The boss's shockwave ring. The mesh never changes: each point knows its direction (VERTEX), how
// far it sits from the crest (UV.x) and its share of the height (UV.y); the ring grows in here.
render_mode skip_vertex_transform, unshaded, cull_disabled, shadows_disabled;
global uniform vec3 bend_center;
global uniform float bend_amount;
uniform float radius = 1.0;
uniform float height = 0.5;
void vertex() {
	vec3 spot = VERTEX * max(radius + UV.x, 0.0);
	spot.y = UV.y < 0.0 ? 0.05 : UV.y * height;
	spot = (MODEL_MATRIX * vec4(spot, 1.0)).xyz;
	vec2 d = spot.xz - bend_center.xz;
	spot.y -= dot(d, d) * bend_amount;
	VERTEX = (VIEW_MATRIX * vec4(spot, 1.0)).xyz;
}
void fragment() { ALBEDO = COLOR.rgb; }
