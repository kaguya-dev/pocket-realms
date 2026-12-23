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
varying vec3 rest;                      // the spot on the model before anything moved
varying flat int stuff;                 // 0 cloth and other plain things, 1 skin, 2 hair, 3 face
varying flat vec3 brow_color;
varying float gloss_out;                // from fragment() to light()
varying vec3 up_view;

#include "look_cloth.gdshaderinc"
#include "look_face.gdshaderinc"

void vertex() {
	VERTEX = blow(VERTEX, UV2.y, drag, TIME);
	vec2 d = VERTEX.xz - bend_center.xz;
	VERTEX.y -= dot(d, d) * bend_amount * bend;
	int slot = int(COLOR.a * 255.0 + 0.5);
	stuff = slot == 11 ? 3 : (slot == 1 || slot == 2 ? slot : 0);
	vec3 own = pow(COLOR.rgb, vec3(2.2));
	vec4 dye = dyes[slot == 11 ? 1 : slot];
	COLOR.rgb = mix(own, dye.rgb * pow(UV.x, 2.2), step(0.5, dye.a));
	brow_color = dyes[2].rgb * 0.62;
	gloss = UV.y;
	rest = CUSTOM0.xyz;
}

void fragment() {
	vec3 c = COLOR.rgb;
	vec3 size = fwidth(rest);
	float dot_size = max(max(size.x, size.y), 0.0004);
	float close = clamp(1.4 - dot_size * 260.0, 0.0, 1.0);       // fine patterns fade before they flicker
	float shiny = gloss;
	if (stuff == 3) {
		if (rest.z > 0.12 && rest.y > 1.2 && rest.y < 1.95) shiny = 0.12 * paint_face(c, brow_color, rest.xy, dot_size * 1.3);
	} else if (stuff == 2) {
		float around = atan(rest.x, rest.z + 0.05);
		c *= 1.0 + close * 0.028 * (sin(around * 61.0 + sin(rest.y * 7.0) * 2.0) + sin(around * 97.0 + rest.y * 5.0));
	} else if (stuff == 0 && gloss < 0.2) {
		c *= 1.0 + close * 0.035 * sin(rest.y * 330.0) * sin((rest.x + rest.z) * 330.0);     // a woven look
	} else if (stuff == 0 && gloss <= 1.0) {
		// Metal and varnish mirror a bright sky and a warm floor.
		float up = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).y;
		c *= mix(1.0, 0.76 + 0.46 * smoothstep(-0.15, 0.55, up), min(gloss, 1.0));
	}
	ALBEDO = mix(c, flash.rgb, flash.a);
	EMISSION = c * (glow + max(gloss - 1.0, 0.0)) + flash.rgb * flash.a * 0.7;
	SPECULAR = 0.2;
	ROUGHNESS = 0.9;
	METALLIC = 0.0;
	gloss_out = min(shiny, 1.0);
	up_view = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
}

void light() {
	float facing = dot(NORMAL, LIGHT);
	float shade = ATTENUATION;
	// Hard shadow streaks from hair and brims look like dirt on a face.
	if (stuff == 3 && LIGHT_IS_DIRECTIONAL) shade = mix(shade, 1.0, 0.45);
	float lit = smoothstep(-0.12, 0.45, facing);
	vec3 soft = vec3(lit);
	if (stuff == 1 || stuff == 3) soft += vec3(0.16, 0.035, 0.02) * smoothstep(-0.45, 0.05, facing) * (1.0 - lit);   // light glows through skin
	DIFFUSE_LIGHT += soft * shade * LIGHT_COLOR / PI;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 between = normalize(LIGHT + VIEW);
	float shine = max(dot(NORMAL, between), 0.0);
	vec3 sheen = vec3(pow(shine, 24.0) * 0.12 + smoothstep(0.93, 0.965, shine) * gloss_out * 0.9);
	if (stuff == 2) {
		// A soft band of light across the hair.
		vec3 along = normalize(up_view - NORMAL * dot(up_view, NORMAL) + 0.0001);
		float across = dot(normalize(along + NORMAL * 0.25), between);
		sheen += (ALBEDO * 1.3 + 0.10) * pow(1.0 - across * across, 26.0) * 0.55 * lit;
	} else if (stuff == 0) {
		sheen += ALBEDO * edge * 0.6 * (1.0 - gloss_out) * lit;       // the fuzz of felt and cotton
	}
	SPECULAR_LIGHT += (edge * rim * smoothstep(-0.3, 0.5, facing) + sheen) * shade * LIGHT_COLOR / PI;
}
