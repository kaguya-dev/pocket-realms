// Eyes, brows, a mouth and warm cheeks, painted onto the front of the head. p = the spot on the
// face in the model's own size. Everything is a soft-edged shape, so it stays crisp at any size.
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

const vec3 INK = vec3(0.023, 0.010, 0.036);
const vec3 WHITE = vec3(1.0, 0.955, 0.87);
#ifdef HANDMADE
// A cartoon face: big eyes close together, all kinds around the same middle, thick brows and a mouth that reads from afar.
// The numbers of LookLife.FACES stay the same.
uniform vec3 eye_plan = vec3(0.150, 1.525, 1.18);                // middle x, y; size. See LookStyle
const vec2 DOT_EYE = vec2(0.066, 0.094);
const vec2 ROUND_EYE = vec2(0.098, 0.116);
const vec2 CHEEK = vec2(0.305, 1.405);
const vec2 NOSE = vec2(0.0, 1.452);
const float BROW_DOWN = 0.045;
const float BROW_THIN = 1.30;
const float BROW_IN = 0.030;
const float MOUTH_DOWN = 0.030;
const float MOUTH_SMALL = 1.10;
const float MOUTH_BENT = 1.9;
const float MOUTH_LINE = 0.0145;
const float PUPIL_OUT = -0.008;
#define EYE_AT eye_plan.xy
#define EYE_SIZE eye_plan.z
#else
const vec2 EYE = vec2(0.185, 1.625);
const vec2 DOT_EYE = vec2(0.062, 0.088);
const vec2 ROUND_EYE = vec2(0.105, 0.115);
const vec2 CHEEK = vec2(0.300, 1.485);
const vec2 NOSE = vec2(0.0, 1.500);
const float BROW_DOWN = 0.0;
const float BROW_THIN = 1.0;
const float MOUTH_DOWN = 0.0;
const float MOUTH_SMALL = 1.0;
const float MOUTH_BENT = 1.0;
const float BROW_IN = 0.0;
const float MOUTH_LINE = 0.0095;
const float PUPIL_OUT = 0.014;
#define EYE_AT EYE
#define EYE_SIZE 1.0
#endif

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
	vec2 r = DOT_EYE;
	if (eye_kind == 1) r = ROUND_EYE;
	else if (eye_kind == 2) r = vec2(0.080, 0.082);
	else if (eye_kind == 3) r = vec2(0.092, 0.076);
	else if (eye_kind == 4) r = vec2(0.094, 0.115);
	else if (eye_kind == 5) r = vec2(0.096, 0.096);
	bool white = eye_kind == 1 || eye_kind == 3;
	vec2 look = gaze.xy * (white ? vec2(0.034, 0.030) : vec2(0.016, 0.014));
	if (!white) q -= look * step(eye_kind != 5 ? 0.0 : 1.0, 0.5);
	float d = egg(q, r);
	vec3 e = INK;
	vec2 glint = vec2(0.020, 0.034);
	if (white) {
		vec2 at = q - look + vec2(side * PUPIL_OUT, 0.004);
		e = WHITE * mix(1.0, 0.72, smoothstep(0.2, 1.0, q.y / r.y));       // the lid's shade
		vec2 size = (eye_kind == 1 ? vec2(0.058, 0.068) : vec2(0.046, 0.062)) * gaze.z;
		e = mix(e, INK, cover(egg(at, size), aa));
		e = mix(e, vec3(0.13, 0.06, 0.10), 0.7 * cover(egg(at + vec2(0.0, size.y * 0.45), size * vec2(0.62, 0.36)), aa * 4.0));
		e = mix(e, vec3(1.0), cover(egg(at - glint * 0.9, vec2(0.020, 0.023)), aa));
	} else if (eye_kind == 4) {
		float iris = cover(egg(q + vec2(0.0, 0.020), vec2(0.074, 0.082)), aa);
		vec3 blue = mix(vec3(0.16, 0.72, 0.92), vec3(0.02, 0.17, 0.42), smoothstep(-0.09, 0.05, q.y));
		e = mix(e, blue, iris);
		e = mix(e, INK, cover(egg(q + vec2(0.0, 0.006), vec2(0.036, 0.046) * gaze.z), aa));
		e = mix(e, vec3(1.0), cover(egg(q - vec2(0.030, 0.042), vec2(0.030, 0.034)), aa));
		e = mix(e, vec3(1.0), 0.9 * cover(egg(q + vec2(0.034, 0.050), vec2(0.014, 0.015)), aa));
	} else if (eye_kind == 5) {
		float far = length(q);
		float light_ = dot(q / max(far, 0.001), vec2(0.5, 0.86));
		vec3 ring = vec3(0.115, 0.055, 0.17) * (1.0 + 0.9 * light_);
		e = mix(vec3(0.050, 0.024, 0.090) * (1.0 - 0.45 * light_), ring, smoothstep(0.066 - aa, 0.066 + aa, far));
		vec2 hole = abs(q) - 0.030;
		float thread = min(line_to(q, vec2(-0.03), vec2(0.03)), line_to(q, vec2(-0.03, 0.03), vec2(0.03, -0.03)));
		e = mix(e, INK * 0.5, cover(length(hole) - 0.015, aa));
		e = mix(e, vec3(0.93, 0.78, 0.53), cover(thread - 0.0095, aa));
		e = mix(e, vec3(1.0), 0.75 * cover(egg(q - vec2(0.038, 0.068), vec2(0.020, 0.010)), aa * 1.5));
	} else {
		e = mix(e, vec3(0.10, 0.045, 0.12), 0.8 * cover(egg(q + vec2(0.0, r.y * 0.52), r * vec2(0.62, 0.34)), aa * 5.0));
		e = mix(e, vec3(1.0), cover(egg(q - glint * (eye_kind == 2 ? vec2(1.1, -0.75) : vec2(1.0)), vec2(0.022, 0.026)), aa));
		e = mix(e, vec3(1.0), 0.55 * cover(egg(q + vec2(0.024, 0.044), vec2(0.010, 0.011)), aa));
	}
	// The lids: skin that slides over the eye, with a dark lash line on its edge.
	float across = clamp(q.x / r.x, -1.0, 1.0);
	float bow = 1.0 - across * across;
	float top = mix(r.y * 1.12, -r.y * 0.42, shut) + bow * r.y * mix(0.22, -0.30, shut) + lids.w * across * side * r.y * (1.0 - shut);
	float low = mix(-r.y * 1.25, r.y * 0.14, lids.z) + bow * r.y * 0.62 * lids.z;
	top = max(top, low + 0.004);
	float eye = cover(d, aa);
	float open = eye * cover(q.y - top, aa) * cover(low - q.y, aa);
	vec3 lid = skin * vec3(0.95, 0.89, 0.90);
	float rim_ = eye_kind == 5 || eye_kind == 0 ? 0.0 : cover(d - 0.007, aa);
	c = mix(c, INK, rim_ * (white ? 1.0 - smoothstep(0.3, 0.8, max(shut, lids.z)) : 0.0));
	c = mix(c, lid, cover(d - 0.004, aa * 2.0));
	c = mix(c, e, open);
	float lash = abs(q.y - top) - 0.0105 * (0.45 + 0.55 * bow);
	float seen = smoothstep(0.02, 0.18, shut) + (eye_kind == 3 ? 1.0 : 0.0);
	c = mix(c, INK, min(seen, 1.0) * cover(max(lash, abs(q.x) - r.x * 1.06), aa));
	float under = max(abs(q.y - low) - 0.0105 * (0.45 + 0.55 * bow), abs(q.x) - r.x * 1.02);
	c = mix(c, INK, smoothstep(0.35, 0.75, lids.z) * cover(under, aa));
	if (eye_kind == 3) {
		vec2 tip = vec2(side * r.x, top);
		c = mix(c, INK, cover(line_to(q, tip * vec2(0.82, 1.0), tip + vec2(side * 0.038, 0.022)) - 0.0085, aa));
	} else if (eye_kind == 4) {
		float lift = mix(1.0, -0.5, shut);
		c = mix(c, INK, cover(min(line_to(q, vec2(side * 0.080, 0.060 * lift), vec2(side * 0.122, 0.088 * lift)), line_to(q, vec2(side * 0.062, 0.090 * lift), vec2(side * 0.096, 0.122 * lift))) - 0.0075, aa) * (1.0 - smoothstep(0.3, 0.8, max(shut, lids.z))));
	}
	return open;
}

float paint_brow(vec2 p, vec4 brow, float aa) {
	float across = abs(p.x) - 0.110 + BROW_IN;
	float t = clamp(across / 0.165, 0.0, 1.0);
	float middle = 2.0 * t - 1.0;
	float y = mix(brow.x, brow.y, t) + brow.z * (1.0 - middle * middle) - BROW_DOWN;
	vec2 off = vec2(across - t * 0.165, p.y - y);
	return cover(length(off) - brow.w * BROW_THIN * (1.0 - 0.45 * t), aa);
}

// Returns how glossy the spot is.
float paint_face(inout vec3 c, vec3 hair, vec2 p, float aa) {
	vec3 skin = c;
	float side = p.x < 0.0 ? -1.0 : 1.0;
	// Cheeks and nose glow softly.
	float cheek = exp(-dot((vec2(abs(p.x), p.y) - CHEEK) / vec2(0.088, 0.060), (vec2(abs(p.x), p.y) - CHEEK) / vec2(0.088, 0.060)));
	float nose = exp(-dot((p - NOSE) / vec2(0.075, 0.055), (p - NOSE) / vec2(0.075, 0.055)));
	vec3 warm = skin * vec3(1.08, 0.62, 0.60) + vec3(0.05, 0.0, 0.01);
	c = mix(c, warm, clamp(cheek * blush * 1.5 + nose * 0.22, 0.0, 0.85));
#ifdef HANDMADE
	c = mix(c, skin * vec3(0.80, 0.42, 0.38), 0.75 * cover(egg(p - NOSE, vec2(0.026, 0.018)), aa * 1.5));
#endif
	if (stubble > 0.0) {
		float jaw = smoothstep(0.035, -0.035, p.y - 1.425 - max(abs(p.x) - 0.24, 0.0) * 0.75) * smoothstep(0.7, 1.25, length((p - vec2(0.0, 1.385)) / vec2(0.125, 0.052)));
		vec2 grid = p * 62.0 + vec2(0.5 * floor(p.y * 62.0), 0.0);
		vec2 off = fract(grid) - 0.5 + 0.22 * sin(floor(grid).yx * 7.3 + floor(grid) * 3.1);
		float bristle = cover(length(off) - 0.20, aa * 62.0);
		c = mix(c, hair, jaw * stubble * (0.30 + 0.45 * bristle));
	}
	// The mouth: a pen line that opens into a real mouth.
	vec2 m = (p - mouth.xy + vec2(0.0, MOUTH_DOWN)) / MOUTH_SMALL;
	float ma = aa / MOUTH_SMALL;
	float t = clamp(m.x / mouth.z, -1.0, 1.0);
	float round_ = sqrt(max(1.0 - t * t, 0.0));
	float line = mouth.w * MOUTH_BENT * t * t + lips.z * t;
	float up = line + lips.x * round_;
	float down = line - lips.y * round_;
	float past = max(abs(m.x) - mouth.z, 0.0);
	float gap = lips.x + lips.y;
	float d = max(m.y - up, down - m.y);
	d = past > 0.0 ? length(vec2(past, m.y - line)) : d;
	vec3 inside = vec3(0.21, 0.018, 0.040);
	inside = mix(inside, vec3(1.0, 0.25, 0.30), cover(egg(m - vec2(0.0, down - 0.004 + 0.0 * t), vec2(mouth.z * 0.62, gap * 0.42)), ma));
	inside = mix(inside, WHITE, step(0.055, gap) * step(lips.x, 0.03) * cover(up - 0.022 - m.y, ma) * cover(abs(m.x) - mouth.z * 0.84, ma));
	c = mix(c, vec3(0.255, 0.043, 0.060), cover(d - MOUTH_LINE * (1.0 - 0.35 * t * t), ma));
	c = mix(c, inside, smoothstep(0.012, 0.030, gap) * cover(d + 0.002, ma));
	if (lips.w > 0.01) {
		vec2 q = m - vec2(0.030, -0.014 - 0.022 * lips.w);
		float tongue = max(egg(q, vec2(0.036, 0.042)), m.y - line);
		vec3 pink = mix(vec3(1.0, 0.22, 0.28), vec3(0.75, 0.10, 0.16), cover(abs(q.x) - 0.002, aa * 2.0) * step(-0.018, q.y));
		c = mix(c, INK, lips.w * cover(tongue - 0.006, aa) * 0.8);
		c = mix(c, pink, lips.w * cover(tongue, aa));
	}
	float eye = paint_eye(c, skin, (p - vec2(EYE_AT.x * side, EYE_AT.y)) / EYE_SIZE, side, side < 0.0 ? lids.x : lids.y, aa / EYE_SIZE);
	c = mix(c, hair, paint_brow(p, side < 0.0 ? brow_l : brow_r, aa));
	int shape = int(glass.a + 0.5);
	if (shape > 0 && (shape != 3 || side > 0.0)) {
		// Tinted glass, lighter toward the bottom.
		vec2 q = p - (shape == 5 ? vec2(0.0, EYE_AT.y) : vec2(EYE_AT.x * side, EYE_AT.y));
		vec2 box = pow(abs(q) / (shape == 5 ? vec2(0.345, 0.150) : vec2(0.132, 0.108)), vec2(5.0));
		float pane = shape == 2 || shape == 5 ? (pow(box.x + box.y, 0.2) - 1.0) * 0.11 : egg(q, shape == 4 ? vec2(0.098) : vec2(0.128, 0.132));
		c = mix(c, glass.rgb, cover(pane, aa) * mix(0.34, 0.56, smoothstep(-0.12, 0.12, q.y)));
	}
	return eye;
}
