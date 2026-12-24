shader_type spatial;
// The boss's shockwave ring. The mesh never changes: each point knows its direction (VERTEX), how
// far it sits from the crest (UV.x) and its share of the height (UV.y); the ring grows in here.
render_mode skip_vertex_transform, unshaded, cull_disabled, shadows_disabled;
global uniform vec3 bend_center;
global uniform float bend_amount;
uniform float radius = 1.0;
uniform float height = 0.5;
uniform float stripes = 0.0;          // ink bars across the ridge, for players who can't tell the colours apart
varying float turn;
void vertex() {
	turn = atan(VERTEX.x, VERTEX.z);
	vec3 spot = VERTEX * max(radius + UV.x, 0.0);
	spot.y = UV.y < 0.0 ? 0.05 : UV.y * height;
	spot = (MODEL_MATRIX * vec4(spot, 1.0)).xyz;
	vec2 d = spot.xz - bend_center.xz;
	spot.y -= dot(d, d) * bend_amount;
	VERTEX = (VIEW_MATRIX * vec4(spot, 1.0)).xyz;
}
void fragment() {
	float band = step(0.7, fract(turn * max(floor(radius * 3.0), 6.0) / 6.2831853));
	ALBEDO = mix(COLOR.rgb, vec3(0.04, 0.015, 0.05), band * stripes);
}
