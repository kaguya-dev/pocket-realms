// The face of a handmade toy, after tools/craft/eyes.py: small, simple eyes far apart, a thin lid, thin brows, a small smile.
// The same settings as look_face.gdshaderinc, so LookLife moves both. A mood changes how far the eyes are open, the brows and
// the mouth; size and place of the eyes stay. p = the spot on the face in the model's own size.
uniform int eye_kind = 0;                                        // dots, round, sleepy, sharp, sparkle, button
uniform vec4 lids = vec4(0.0);                                   // upper left, upper right (0 = open, 1 = shut), lower, slant
uniform vec4 gaze = vec4(0.0, 0.0, 1.0, 0.0);                    // where the pupils go: x, y; their size; free
uniform vec4 brow_l = vec4(1.775, 1.765, 0.022, 0.020);          // height inside, height outside, arch, thickness
uniform vec4 brow_r = vec4(1.775, 1.765, 0.022, 0.020);
uniform vec4 mouth = vec4(0.0, 1.386, 0.085, 0.012);             // middle x, y, half width, curve
uniform vec4 lips = vec4(0.0);                                   // open up, open down, slant, tongue out
uniform float blush = 0.25;
uniform float stubble = 0.0;
uniform vec4 glass : source_color = vec4(0.0);                   // the tint of glasses; a = 1 round, 2 square, 3 one round glass, 4 small and round, 5 a diving mask
uniform vec2 face_lift = vec2(0.035, 0.060);                     // eyes and mouth slide up this far when seen from above, where the head turns them away

const vec3 INK = vec3(0.0242, 0.0091, 0.0296);
const vec3 WHITE = vec3(1.0, 0.939, 0.838);
const vec2 EYE = vec2(0.190, 1.545);
//                         half size, how open, slant
const vec4 EYES[6] = {vec4(0.054, 0.076, 1.30, 0.0), vec4(0.059, 0.069, 0.76, 0.0), vec4(0.062, 0.064, 0.16, -0.04), vec4(0.066, 0.057, 0.52, 0.34), vec4(0.061, 0.079, 0.82, 0.05), vec4(0.064, 0.064, 1.30, 0.0)};
const vec2 PUPILS[6] = {vec2(0.0), vec2(0.043, 0.054), vec2(0.040, 0.050), vec2(0.037, 0.049), vec2(0.048, 0.066), vec2(0.0)};

float cover(float d, float aa) { return clamp(0.5 - d / aa, 0.0, 1.0); }

float egg(vec2 p, vec2 r) {
	float k = length(p / r);
	return k * (k - 1.0) / max(length(p / (r * r)), 0.001);
}

float line_to(vec2 p, vec2 a, vec2 b) {
	vec2 along = b - a;
	return length(p - a - along * clamp(dot(p - a, along) / dot(along, along), 0.0, 1.0));
}

// q = from the middle of the eye. side: -1 or 1. Paints over c and says how much of it is eye.
float paint_eye(inout vec3 c, vec3 skin, vec2 q, float side, float shut, float aa) {
	vec4 kind = EYES[eye_kind];
	vec2 r = kind.xy;
	bool white = eye_kind > 0 && eye_kind < 5;
	float across = q.x / r.x;
	float bow = 1.0 - min(across * across, 1.0);
	float top = r.y * (mix(kind.z, -0.62, smoothstep(0.0, 0.9, shut)) + (kind.w + lids.w) * across * side * (1.0 - shut) + 0.16 * bow * (1.0 - 0.6 * shut));
	float low = r.y * (-1.3 + 1.15 * lids.z);
	float happy = smoothstep(0.55, 0.85, lids.z);
	float open = (1.0 - smoothstep(0.72, 0.92, shut)) * (1.0 - happy);
	float seen = cover(egg(q, r), aa) * cover(q.y - top, aa) * cover(low - q.y, aa);
	vec3 e = INK;
	vec2 look = gaze.xy * (white ? vec2(0.013, 0.009) : vec2(0.004, 0.003));
	if (white) {
		vec2 pupil = PUPILS[eye_kind] * mix(1.0, gaze.z, 0.4);
		vec2 at = q - look + vec2(side * 0.005, eye_kind == 2 ? 0.010 : 0.003);
		e = mix(WHITE, INK, cover(egg(at, pupil), aa));
		if (eye_kind == 4) {
			e = mix(e, vec3(0.047, 0.275, 0.552), cover(egg(at + vec2(0.0, 0.012), pupil * vec2(0.80, 0.72)), aa));
			e = mix(e, INK, cover(egg(at, pupil * vec2(0.44, 0.46)), aa));
			e = mix(e, vec3(1.0), cover(egg(at + vec2(0.017, 0.032), vec2(0.008, 0.009)), aa));
		}
		e = mix(e, vec3(1.0), cover(egg(at - vec2(0.014, min(0.024, top - 0.021)), vec2(0.0148, 0.0168)), aa));
	} else if (eye_kind == 0) {
		e = mix(e, vec3(1.0), cover(egg(q - look - vec2(0.017, 0.031), vec2(0.017, 0.021)), aa));
		e = mix(e, vec3(0.584, 0.386, 0.434), cover(egg(q - look + vec2(0.019, 0.036), vec2(0.008, 0.010)), aa));
	} else {
		// A brown button; on dark skin a lighter one with a light rim, or nobody would see it.
		float dark = 1.0 - smoothstep(0.27, 0.33, dot(skin, vec3(0.3, 0.59, 0.11)));
		e = mix(INK, vec3(0.86, 0.60, 0.32), dark);
		e = mix(e, mix(vec3(0.195, 0.069, 0.033), vec3(0.50, 0.215, 0.080), dark), cover(egg(q - vec2(0.0, 0.002), vec2(mix(0.055, 0.057, dark))), aa));
		e = mix(e, mix(vec3(0.112, 0.037, 0.019), vec3(0.30, 0.110, 0.040), dark), cover(egg(q, vec2(0.039)), aa));
		float thread = min(line_to(q, vec2(-0.0175), vec2(0.0175)), line_to(q, vec2(-0.0175, 0.0175), vec2(0.0175, -0.0175)));
		e = mix(e, vec3(0.922, 0.760, 0.479), cover(thread - 0.0062, aa));
		e = mix(e, vec3(0.807, 0.584, 0.397), cover(egg(q - vec2(0.025, 0.042), vec2(0.012, 0.006)), aa));
	}
	c = mix(c, e, seen * open);
	// The lid: one thin line on top, and a small flick at the outer end of sharp and sparkling eyes.
	float thin = 0.0085 * (0.45 + 0.55 * bow);
	float lid = max(abs(q.y - top) - thin, abs(q.x) - r.x);
	float drawn_ = white ? 1.0 : smoothstep(0.08, 0.25, shut);
	if (eye_kind == 3 || eye_kind == 4) {
		float corner = r.y * (mix(kind.z, -0.62, smoothstep(0.0, 0.9, shut)) + (kind.w + lids.w) * (1.0 - shut));
		vec2 from = vec2(side * (r.x - 0.006), corner);
		vec2 way = q - from;
		float far = clamp(dot(way, vec2(side * 0.030, 0.018)) / 0.001224, 0.0, 1.0);
		lid = min(lid, length(way - vec2(side * 0.030, 0.018) * far) - 0.0065 * (1.0 - far * 0.85));
	}
	c = mix(c, INK, drawn_ * open * cover(lid, aa));
	// Shut: one soft curve, downwards asleep and upwards when happy.
	float curve = q.y + 0.012 - (happy > 0.5 ? 0.030 * bow - 0.008 : 0.012 - 0.024 * bow);
	c = mix(c, INK, (1.0 - open) * cover(max(abs(curve) * 0.86 - thin * 1.05, abs(q.x) - r.x), aa));
	return seen * open;
}

float paint_brow(vec2 p, vec4 brow, float aa) {
	float t = clamp((abs(p.x) - 0.135) / 0.115, 0.0, 1.0);
	float middle = 2.0 * t - 1.0;
	float y = mix(1.700 + (brow.x - 1.775) * 0.75, 1.704 + (brow.y - 1.765) * 0.75, t) + (0.018 + (brow.z - 0.022) * 0.45) * (1.0 - middle * middle) - (eye_kind == 2 ? 0.022 : 0.0);
	return cover(length(vec2(abs(p.x) - 0.135 - t * 0.115, p.y - y)) - 0.56 * brow.w * (0.55 + 0.45 * (1.0 - middle * middle)), aa);
}

// slide: how far the face moves up, 0..1. Returns how much of the spot is eye.
float paint_face(inout vec3 c, vec3 hair, vec2 spot, float slide, float aa) {
	vec3 skin = c;
	vec2 p = spot - vec2(0.0, slide * face_lift.x);
	float side = p.x < 0.0 ? -1.0 : 1.0;
	vec2 cheek = (vec2(abs(p.x), p.y) - vec2(0.285, 1.415)) / vec2(0.074, 0.050);
	c = mix(c, skin * vec3(0.97, 0.56, 0.60), clamp(exp(-dot(cheek, cheek)) * (0.25 + blush), 0.0, 0.75));
	c = mix(c, skin * vec3(0.77, 0.46, 0.44), 0.8 * cover(egg(p - vec2(0.0, 1.468), vec2(0.024, 0.017)), max(aa, 0.008)));
	if (stubble > 0.0) {
		float jaw = smoothstep(0.035, -0.035, p.y - 1.425 - max(abs(p.x) - 0.24, 0.0) * 0.75) * smoothstep(0.7, 1.25, length((p - vec2(0.0, 1.375)) / vec2(0.105, 0.045)));
		vec2 grid = p * 62.0 + vec2(0.5 * floor(p.y * 62.0), 0.0);
		vec2 off = fract(grid) - 0.5 + 0.22 * sin(floor(grid).yx * 7.3 + floor(grid) * 3.1);
		c = mix(c, hair, jaw * stubble * (0.30 + 0.45 * cover(length(off) - 0.20, aa * 62.0)));
	}
	// The mouth: a thin smile that opens into a small round one.
	float gap = lips.x + lips.y;
	float small = mix(0.71, 0.50, smoothstep(0.0, 0.06, gap));
	vec2 m = (spot - vec2(mouth.x, 1.371 + (mouth.y - 1.384) * 0.6 + slide * face_lift.y)) / small;
	float ma = aa / small;
	float t = clamp(m.x / mouth.z, -1.0, 1.0);
	float round_ = sqrt(max(1.0 - t * t, 0.0));
	float line = mouth.w * 1.8 * t * t + lips.z * t;
	float up = line + lips.x * round_;
	float down = line - lips.y * round_;
	float d = max(m.y - up, down - m.y);
	d = abs(m.x) > mouth.z ? length(vec2(abs(m.x) - mouth.z, m.y - line)) : d;
	vec3 inside = vec3(0.147, 0.016, 0.030);
	inside = mix(inside, vec3(0.855, 0.212, 0.238), cover(egg(m - vec2(0.0, down - 0.004), vec2(mouth.z * 0.58, gap * 0.40)), ma));
	inside = mix(inside, WHITE, step(0.055, gap) * step(lips.x, 0.03) * cover(up - 0.018 - m.y, ma) * cover(abs(m.x) - mouth.z * 0.80, ma));
	c = mix(c, skin * vec3(0.235, 0.093, 0.120), cover(d - 0.0098 * (0.7 + 0.3 * round_), ma));
	c = mix(c, inside, smoothstep(0.012, 0.030, gap) * cover(d + 0.002, ma));
	if (lips.w > 0.01) {
		vec2 q = m - vec2(0.030, -0.014 - 0.022 * lips.w);
		float tongue = max(egg(q, vec2(0.036, 0.042)), m.y - line);
		c = mix(c, skin * vec3(0.235, 0.093, 0.120), lips.w * cover(tongue - 0.007, ma));
		c = mix(c, vec3(0.855, 0.212, 0.238), lips.w * cover(tongue, ma));
	}
	float eye = paint_eye(c, skin, p - vec2(EYE.x * side, EYE.y), side, side < 0.0 ? lids.x : lids.y, aa);
	c = mix(c, hair, paint_brow(p, side < 0.0 ? brow_l : brow_r, aa));
	int shape = int(glass.a + 0.5);
	if (shape > 0 && (shape != 3 || side > 0.0)) {
		// Tinted glass, lighter toward the bottom.
		vec2 q = p - (shape == 5 ? vec2(0.0, EYE.y) : vec2(EYE.x * side, EYE.y));
		vec2 box = pow(abs(q) / (shape == 5 ? vec2(0.345, 0.150) : vec2(0.132, 0.108)), vec2(5.0));
		float pane = shape == 2 || shape == 5 ? (pow(box.x + box.y, 0.2) - 1.0) * 0.11 : egg(q, shape == 4 ? vec2(0.098) : vec2(0.128, 0.132));
		c = mix(c, glass.rgb, cover(pane, aa) * mix(0.34, 0.56, smoothstep(-0.12, 0.12, q.y)));
	}
	return eye;
}
