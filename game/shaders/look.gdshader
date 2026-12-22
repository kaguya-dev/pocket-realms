shader_type spatial;
// A whole toy in one mesh. Each corner knows its own colour and which dye may replace it.
render_mode world_vertex_coords, cull_disabled;
global uniform vec3 bend_center;
global uniform float bend_amount;
uniform vec4 dyes[11] : source_color;   // see LookParts slots; a = 0 keeps the original colour
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec3 drag = vec3(0.0);          // where loose cloth is blown to, in the world
uniform float bend = 1.0;
uniform float rim = 0.55;
uniform float glow = 0.0;
varying float gloss;

#include "look_cloth.gdshaderinc"

void vertex() {
	VERTEX = blow(VERTEX, UV2.y, drag, TIME);
	vec2 d = VERTEX.xz - bend_center.xz;
	VERTEX.y -= dot(d, d) * bend_amount * bend;
	vec3 own = pow(COLOR.rgb, vec3(2.2));
	vec4 dye = dyes[int(COLOR.a * 255.0 + 0.5)];
	COLOR.rgb = mix(own, dye.rgb * pow(UV.x, 2.2), step(0.5, dye.a));
	gloss = UV.y;
}

void fragment() {
	ALBEDO = mix(COLOR.rgb, flash.rgb, flash.a);
	EMISSION = COLOR.rgb * (glow + max(gloss - 1.0, 0.0)) + flash.rgb * flash.a * 0.7;
	ROUGHNESS = 0.9;
	SPECULAR = 0.2;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.12, 0.45, facing);
	DIFFUSE_LIGHT += lit * ATTENUATION * LIGHT_COLOR / PI;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	float shine = max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0);
	float sheen = pow(shine, 24.0) * 0.12 + smoothstep(0.93, 0.965, shine) * min(gloss, 1.0) * 0.9;
	SPECULAR_LIGHT += (edge * rim * smoothstep(-0.3, 0.5, facing) + sheen) * ATTENUATION * LIGHT_COLOR / PI;
}
