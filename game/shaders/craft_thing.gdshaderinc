// Everything handmade that is no toy of a player: scenery, enemies, weapons on a wall. See Toy.craft().
global uniform vec3 hero_pos;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 leaves : source_color = vec4(0.0);   // colours leaves and petals (points with a dye, see PACKING.md) while a > 0; in a MultiMesh its custom data does
uniform vec4 glow_tint : source_color = vec4(0.0);    // the colour of the lamps (glow), and how much of their own colour it takes away
uniform bool vertex_tint = true;         // false: all of it in the tint, as a golden champion
uniform float sway = 0.0;               // leaves and grass in the wind: how far the top moves

#include "craft_stuff.gdshaderinc"

void vertex() {
	if (sway > 0.0) {
		float h = max(CUSTOM0.y, 0.0);
		VERTEX.xz += vec2(sin(TIME * 1.7 + VERTEX.x * 0.6), cos(TIME * 1.3 + VERTEX.z * 0.7)) * h * h * 0.12 * sway;
		vec2 away = VERTEX.xz - hero_pos.xz;        // grass makes way for your toy
		VERTEX.xz += normalize(away + 0.001) * smoothstep(1.3, 0.2, length(away)) * min(h, 0.5) * 0.9 * sway;
	}
	vec2 d = VERTEX.xz - bend_center.xz;
	VERTEX.y -= dot(d, d) * bend_amount * bend;
	vec4 leaf = INSTANCE_CUSTOM.a > 0.0 ? vec4(pow(INSTANCE_CUSTOM.rgb, vec3(2.2)), 1.0) : leaves;
	COLOR.rgb = pow(COLOR.rgb, vec3(2.2)) * tint.rgb;
	if (!vertex_tint) COLOR.rgb = tint.rgb * (0.35 + 0.9 * dot(pow(max(COLOR.rgb / max(tint.rgb, vec3(0.02)), 0.0), vec3(0.4545)), vec3(0.3, 0.59, 0.11)));
	if (leaf.a > 0.0 && COLOR.a * 255.0 > 0.5) COLOR.rgb *= leaf.rgb;
	KNOW_STUFF
	if (stuff == 14) COLOR.rgb = mix(COLOR.rgb, glow_tint.rgb, glow_tint.a);
	soft_shadow = pow(UV.x, 2.2);
}

void fragment() {
	vec3 c = COLOR.rgb;
	show_picture(c);
	vec3 n = NORMAL;
	feel_stuff(c, n, VERTEX);
	NORMAL = sway >= 1.0 ? normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz) : n;         // grass is lit like the ground
	if (finish.x > 0.5) c = mirror(c, (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).y);
	ALBEDO = mix(c, flash.rgb, flash.a);
	EMISSION = c * (glow + (stuff == 14 ? 1.3 : 0.0)) + flash.rgb * flash.a * 0.7;
	SPECULAR = 0.2;
	ROUGHNESS = 0.9;
	METALLIC = 0.0;
	AO = CALM;
	AO_LIGHT_AFFECT = 0.0;
}
