shader_type spatial;
// A whole handmade toy in one mesh and one draw. Colours and dyes as in look.gdshader, stuffs as in craft_stuff.gdshaderinc.
render_mode world_vertex_coords, cull_back;        // see craft.gdshader
uniform vec4 dyes[15] : source_color;   // see LookPlan.palette(); a = 0 keeps the original colour
uniform vec3 drag = vec3(0.0);          // where loose cloth is blown to, in the world
varying flat vec3 brow_color;
varying flat int face;
varying flat float from_above;           // 0 = seen from the front, 1 = from where the game looks

#include "craft_stuff.gdshaderinc"
#include "look_cloth.gdshaderinc"
#include "craft_face.gdshaderinc"

void vertex() {
	VERTEX = blow(VERTEX, UV.y, drag, TIME);
	vec2 d = VERTEX.xz - bend_center.xz;
	VERTEX.y -= dot(d, d) * bend_amount * bend;
	int slot = int(COLOR.a * 255.0 + 0.5);
	face = slot == 11 ? 1 : 0;
	from_above = smoothstep(0.22, 0.62, normalize(CAMERA_POSITION_WORLD - NODE_POSITION_WORLD).y);
	vec4 dye = dyes[slot == 11 ? 1 : slot];
	COLOR.rgb = mix(pow(COLOR.rgb, vec3(2.2)), dye.rgb * pow(UV.x, 2.2), step(0.5, dye.a));
	brow_color = dyes[2].rgb * 0.62;
	KNOW_STUFF
	soft_shadow = pow(UV.x, 2.2);
}

void fragment() {
	vec3 c = COLOR.rgb;
	show_picture(c);
	vec3 smooth_ = NORMAL;
	vec3 n = smooth_;
	feel_stuff(c, n, VERTEX);
	NORMAL = n;
	if (face == 1 && rest.z > 0.12 && rest.y > 1.15 && rest.y < 1.96) {
		vec3 size = fwidth(rest);
		float eye = paint_face(c, brow_color, rest.xy, from_above, max(max(size.x, size.y), 0.0004) * 1.3);
		NORMAL = normalize(mix(n, smooth_, eye));        // eyes are smooth beads, not cloth
	}
	if (finish.x > 0.5) c = mirror(c, (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).y);
	ALBEDO = mix(c, flash.rgb, flash.a);
	EMISSION = c * (glow + (stuff == 14 ? 1.3 : 0.0)) + flash.rgb * flash.a * 0.7;
	SPECULAR = 0.2;
	ROUGHNESS = 0.9;
	METALLIC = 0.0;
	AO = CALM;
	AO_LIGHT_AFFECT = 0.0;
}
