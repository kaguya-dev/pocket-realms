shader_type spatial;
render_mode diffuse_lambert_wrap, specular_schlick_ggx, cull_disabled;
// Felt, wool and yarn: soft light, fuzzy edges, fibres that fade out with distance.
uniform float fuzz = 0.6;
uniform float fibre = 0.12;
uniform float scale = 70.0;
uniform float glow_through = 0.0;
varying vec3 rest;
varying vec3 rest_n;
float h(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float noise(vec3 x) { vec3 i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h(i), h(i + vec3(1,0,0)), f.x), mix(h(i + vec3(0,1,0)), h(i + vec3(1,1,0)), f.x), f.y), mix(mix(h(i + vec3(0,0,1)), h(i + vec3(1,0,1)), f.x), mix(h(i + vec3(0,1,1)), h(i + vec3(1,1,1)), f.x), f.y), f.z); }
void vertex() { rest = CUSTOM0.xyz; }
void fragment() {
	float close = clamp(1.6 - length(fwidth(rest)) * scale * 0.9, 0.0, 1.0);
	float n = noise(rest * scale * vec3(1.0, 0.35, 1.0)) * 0.5 + noise(rest.zxy * scale * vec3(0.4, 1.3, 1.0)) * 0.5;
	float big = noise(rest * scale * 0.09);
	vec3 c = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	c *= 1.0 + close * fibre * (n - 0.5) * 3.2 + (big - 0.5) * 0.16;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	ALBEDO = mix(c, c * 1.5 + 0.05, edge * fuzz);
	NORMAL = normalize(NORMAL + close * (vec3(n, noise(rest.yzx * scale), noise(rest.zxy * scale)) - 0.5) * fibre * 2.4);
	AO = COLOR.a; AO_LIGHT_AFFECT = 0.45;
	ROUGHNESS = 1.0; SPECULAR = 0.12;
	BACKLIGHT = c * glow_through;
}
