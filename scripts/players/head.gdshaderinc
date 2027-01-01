// The shape of a man's head, worked out from his dials. The mesh is only a
// grid: UV.x is the way round him from the middle of his face (-PI to PI) and
// UV.y the way down from the crown to the collar, and sculpt() says where that
// is. The face, the hair and the beard all go by it, so they always fit.
//
// Everything here is in centimetres: x across, y up, z the way he faces.

// The dials, in the order of PlayerLook.FACE.
const int HEAD_WIDTH = 0; const int HEAD_LENGTH = 1; const int HEAD_DEPTH = 2; const int FOREHEAD_HEIGHT = 3;
const int FOREHEAD_SLOPE = 4; const int FACE_WIDTH = 5; const int TEMPLES = 6; const int CHEEKBONE_HEIGHT = 7;
const int CHEEKBONE_WIDTH = 8; const int CHEEK_FULLNESS = 9; const int JAW_WIDTH = 10; const int JAW_SQUARE = 11;
const int JAW_HEIGHT = 12; const int CHIN_WIDTH = 13; const int CHIN_LENGTH = 14; const int CHIN_FORWARD = 15;
const int CHIN_CLEFT = 16; const int DOUBLE_CHIN = 17; const int CROOK = 18; const int EYE_SIZE = 19;
const int EYE_WIDTH = 20; const int EYE_HEIGHT = 21; const int EYE_SPACING = 22; const int EYE_DEPTH = 23;
const int EYE_TILT = 24; const int EYE_OPEN = 25; const int LID_FOLD = 26; const int EYE_BAGS = 27;
const int IRIS_SIZE = 28; const int BROW_RIDGE = 29; const int BROW_HEIGHT = 30; const int BROW_TILT = 31;
const int BROW_THICKNESS = 32; const int BROW_SPACING = 33; const int BROW_LENGTH = 34; const int NOSE_LENGTH = 35;
const int NOSE_WIDTH = 36; const int NOSE_BRIDGE_WIDTH = 37; const int NOSE_BRIDGE_HEIGHT = 38; const int NOSE_FORWARD = 39;
const int NOSE_HUMP = 40; const int NOSE_TIP_SIZE = 41; const int NOSE_TIP_LIFT = 42; const int NOSE_CROOKED = 43;
const int NOSTRIL_SIZE = 44; const int MOUTH_WIDTH = 45; const int MOUTH_HEIGHT = 46; const int UPPER_LIP = 47;
const int LOWER_LIP = 48; const int LIP_FORWARD = 49; const int CUPIDS_BOW = 50; const int MOUTH_CORNERS = 51;
const int PHILTRUM = 52; const int EAR_SIZE = 53; const int EAR_OUT = 54; const int EAR_HEIGHT = 55;
const int EAR_LOBES = 56; const int AGE_LINES = 57; const int PORES = 58; const int FRECKLES = 59;
const int BLUSH = 60; const int BLEMISHES = 61; const int VITILIGO = 62; const int SHINE = 63;
const int HAIR_LENGTH = 64; const int HAIRLINE = 65; const int HAIR_GREY = 66; const int HAIR_MESSY = 67;
const int BEARD_LENGTH = 68; const int BEARD_DENSITY = 69; const int BEARD_GREY = 70; const int NECK = 71;

uniform float dial[72];
// smile, furrow, squint (below 0 is wide-eyed), brows up
uniform vec4 mood = vec4(0.0);
// how far the lips are apart, how much the eyes wander, which man, unused
uniform vec4 life = vec4(0.0);

const float CM = 1.0 / 91.44;
const float JAW = 0.78;       // how far down UV.y the jaw line is
const float EYEBALL = 1.22;

// Half the width, the front and the back, every 2 cm down from y = 12.
const float WIDE[13] = {7.9, 7.9, 7.9, 7.85, 7.8, 7.7, 7.5, 7.25, 6.85, 6.35, 5.6, 4.4, 3.0};
const float FRONT[13] = {8.9, 9.1, 9.3, 9.6, 9.7, 9.4, 8.95, 8.95, 9.1, 9.15, 8.95, 9.05, 8.7};
const float BACK[13] = {10.6, 10.6, 10.5, 10.6, 10.5, 10.0, 9.2, 8.2, 7.9, 8.0, 8.0, 8.0, 8.0};

float hash31(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 u = fract(p);
	u = u * u * (3.0 - 2.0 * u);
	return mix(
		mix(mix(hash31(i), hash31(i + vec3(1, 0, 0)), u.x), mix(hash31(i + vec3(0, 1, 0)), hash31(i + vec3(1, 1, 0)), u.x), u.y),
		mix(mix(hash31(i + vec3(0, 0, 1)), hash31(i + vec3(1, 0, 1)), u.x), mix(hash31(i + vec3(0, 1, 1)), hash31(i + vec3(1, 1, 1)), u.x), u.y),
		u.z);
}

float bump(vec2 d, vec2 size) {
	d /= size;
	return exp(-dot(d, d));
}

float cubic(float a, float b, float c, float d, float t) {
	return b + 0.5 * t * (c - a + t * (2.0 * a - 5.0 * b + 4.0 * c - d + t * (3.0 * (b - c) + d - a)));
}

vec3 profile(float y) {
	float at = clamp((12.0 - y) * 0.5, 0.0, 11.999);
	int i = int(at);
	float t = at - float(i);
	int a = max(i - 1, 0);
	int c = i + 1;
	int d = min(i + 2, 12);
	return vec3(cubic(WIDE[a], WIDE[i], WIDE[c], WIDE[d], t), cubic(FRONT[a], FRONT[i], FRONT[c], FRONT[d], t),
			cubic(BACK[a], BACK[i], BACK[c], BACK[d], t));
}

// Where the eye is, and a point's place in it: xy from its middle, tilted with
// it, with x running out to the side.
vec2 eye_middle() {
	return vec2(3.15 + 0.42 * dial[EYE_SPACING], 0.55 + 0.55 * dial[EYE_HEIGHT]);
}

float eye_scale() {
	return 1.0 + 0.15 * dial[EYE_SIZE];
}

vec2 in_eye(vec2 at) {
	vec2 d = at - eye_middle();
	float tilt = 0.07 + 0.17 * dial[EYE_TILT];
	return vec2(d.x * cos(tilt) + d.y * sin(tilt), d.y * cos(tilt) - d.x * sin(tilt));
}

float blink() {
	float beat = TIME * 0.31 + life.z * 7.31;
	float when = fract(beat);
	float at = 0.1 + 0.8 * hash31(vec3(floor(beat), life.z, 3.0));
	return life.y <= 0.0 ? 0.0 : 1.0 - smoothstep(0.0, 0.028, abs(when - at));
}

// The edges of the lids over and under a place in the eye: x upper, y lower.
vec2 lids(float ex) {
	float es = eye_scale();
	float hw = 1.48 * es * (1.0 + 0.13 * dial[EYE_WIDTH]);
	float e = clamp(ex / hw, -1.0, 1.0);
	float shape = max(1.0 - e * e, 0.0);
	// The inner half of the upper lid rises sooner than the outer half falls.
	float up = 0.47 * es * (1.0 + 0.34 * dial[EYE_OPEN] - 0.42 * mood.z) * pow(shape, 0.62) * (1.0 - 0.12 * e);
	float low = -0.36 * es * (1.0 + 0.15 * dial[EYE_OPEN] - 0.55 * max(mood.z, 0.0) - 0.4 * max(mood.x, 0.0)) * pow(shape, 0.75) * (1.0 + 0.14 * e);
	up = mix(up, low + 0.02, blink());
	// Past the corners there is no eye at all.
	float past = max(abs(ex) - hw, 0.0);
	return vec2(up - past, low + past);
}

// The mouth: x how far along it, y the line of it, z and w the outer edges of
// the lips over and under.
vec4 mouth(float ax) {
	float half_w = 2.42 * (1.0 + 0.20 * dial[MOUTH_WIDTH] + 0.14 * max(mood.x, 0.0) - 0.05 * max(-mood.x, 0.0));
	float e = min(ax / half_w, 1.0);
	float line = -6.45 + 0.45 * dial[MOUTH_HEIGHT] + (0.22 * dial[MOUTH_CORNERS] + 0.62 * mood.x) * e * e - 0.05 * exp(-ax * ax * 9.0);
	float env = pow(max(1.0 - e * e, 0.0), 0.62);
	float peak = (0.10 + 0.13 * dial[CUPIDS_BOW]) * (bump(vec2(ax - 0.55, 0.0), vec2(0.42, 1.0)) - 0.9 * exp(-ax * ax * 14.0));
	float open = life.x * 0.42 * env;
	float over = line + open + (0.62 * (1.0 + 0.5 * dial[UPPER_LIP] - 0.25 * max(mood.x, 0.0)) + peak) * env;
	float under = line - open - 0.82 * (1.0 + 0.5 * dial[LOWER_LIP] - 0.2 * max(mood.x, 0.0)) * env;
	return vec4(ax / half_w, line, over, under);
}

float nose_tip() {
	return -2.95 - 0.75 * dial[NOSE_LENGTH];
}

// How far a point is from a line, for creases.
float off_line(vec2 p, vec2 a, vec2 b) {
	vec2 d = b - a;
	return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0));
}

// The face on the front of the head: how far each place stands out.
float relief(vec2 at, float s, float z) {
	float ax = abs(at.x);
	float y = at.y;
	vec2 p = vec2(ax, y);
	vec2 eye = eye_middle();
	float es = eye_scale();

	// Bone: the brow, the sockets, the cheekbones, the chin.
	float ridge = 0.32 + 0.42 * dial[BROW_RIDGE];
	z += ridge * bump(p - vec2(2.9, eye.y + 2.0), vec2(2.4, 0.85));
	z += (0.10 + 0.12 * dial[BROW_RIDGE] + 0.10 * mood.y) * bump(p - vec2(0.0, eye.y + 1.9), vec2(1.2, 0.9));
	z -= (1.05 - 0.38 * dial[EYE_DEPTH]) * bump(p - eye - vec2(-0.1, 0.15), vec2(1.95, 1.25));
	z -= 0.62 * bump(p - vec2(eye.x - 1.62, eye.y + 0.15), vec2(0.62, 0.95));
	vec2 bone = vec2(4.9, -1.45 + 0.75 * dial[CHEEKBONE_HEIGHT] + 0.25 * max(mood.x, 0.0));
	z += (0.42 + 0.42 * dial[CHEEKBONE_WIDTH] + 0.30 * max(mood.x, 0.0)) * bump(p - bone, vec2(1.9, 1.25));
	z += (-0.30 + 0.62 * dial[CHEEK_FULLNESS]) * bump(p - vec2(4.5, -5.0), vec2(1.7, 2.0));
	float chin_y = -10.0 - 0.6 * dial[CHIN_LENGTH];
	z += (0.42 + 0.85 * dial[CHIN_FORWARD]) * bump(p - vec2(0.0, chin_y), vec2(1.65 + 0.6 * dial[CHIN_WIDTH], 1.05));
	z -= 0.30 * bump(p - vec2(0.0, -8.45), vec2(1.7, 0.45));
	z -= 0.30 * dial[CHIN_CLEFT] * bump(p - vec2(0.0, chin_y - 0.1), vec2(0.20, 0.75));

	// The eyelids lie on the eyeball.
	vec2 d = p - eye;
	float ball = EYEBALL * es;
	float middle = 6.72 + 0.36 * dial[EYE_DEPTH];
	float skin = ball + 0.13;
	float over = skin * skin - dot(d, d);
	vec2 e = in_eye(p);
	vec2 lid = lids(e.x);
	if (over > 0.0) {
		float lids_z = middle + sqrt(over);
		float k = 0.38;
		float h = clamp(0.5 + 0.5 * (lids_z - z) / k, 0.0, 1.0);
		z = mix(z, lids_z, h) + k * h * (1.0 - h);
		// The fold over the upper lid, and the line under the lower one.
		float fold = e.y - lid.x - (0.30 + 0.17 * dial[LID_FOLD]) * es;
		float along = 1.0 - smoothstep(1.1, 1.75, abs(e.x) / es);
		z -= 0.10 * exp(-fold * fold * 42.0) * along;
		z += 0.10 * bump(vec2(fold - 0.28, 0.0), vec2(0.25, 1.0)) * along;
		float inside = min(lid.x - e.y, e.y - lid.y);
		z = mix(z, middle + sqrt(max(ball * ball - dot(d, d), 0.0)), smoothstep(-0.012, 0.03, inside));
	}
	float bag = 0.07 + 0.12 * max(dial[EYE_BAGS] + 0.3, 0.0) + 0.05 * dial[AGE_LINES];
	z += bag * bump(p - eye - vec2(-0.1, -1.0), vec2(1.2, 0.30));
	z -= bag * 1.1 * bump(p - eye - vec2(-0.2, -1.55 - 0.10 * abs(d.x)), vec2(1.3, 0.16));

	// The nose.
	float x = at.x - 0.42 * dial[NOSE_CROOKED] * bump(vec2(0.0, y + 1.0), vec2(1.0, 1.5));
	ax = abs(x);
	p.x = ax;
	float tip = nose_tip();
	float root = eye.y + 0.95;
	float t = clamp((root - y) / (root - tip), 0.0, 1.0);
	float bridge = 0.62 + 0.42 * dial[NOSE_BRIDGE_HEIGHT];
	float stands = 2.15 + 0.55 * dial[NOSE_FORWARD];
	float out_z = mix(bridge, stands, pow(t, 1.25)) + (0.04 + 0.42 * dial[NOSE_HUMP]) * sin(PI * clamp(t * 1.25, 0.0, 1.0));
	out_z *= smoothstep(root + 1.5, root - 0.4, y);
	// The wings end a little higher than the middle does.
	float below = max(tip - y + 0.16 * smoothstep(0.3, 1.0, ax), 0.0);
	float lift = 0.35 * dial[NOSE_TIP_LIFT];
	out_z *= 1.0 - smoothstep(0.15 + 0.5 * lift, 1.12 + 0.35 * lift, below);
	float wide = mix(0.78 + 0.24 * dial[NOSE_BRIDGE_WIDTH], 1.02 + 0.16 * dial[NOSE_WIDTH], t * t);
	float side = ax / wide;
	z += out_z * exp(-pow(side, 2.0) * 0.95);
	z += (0.36 + 0.24 * dial[NOSE_TIP_SIZE]) * bump(p - vec2(0.0, tip + 0.02 + lift), vec2(0.80 + 0.16 * dial[NOSE_TIP_SIZE], 0.66));
	vec2 wing = vec2(1.30 + 0.36 * dial[NOSE_WIDTH], tip - 0.30);
	z += (0.84 + 0.10 * dial[NOSE_FORWARD]) * bump(p - wing, vec2(0.56 + 0.07 * dial[NOSE_WIDTH], 0.60));
	// Where the wing meets the tip and the cheek.
	z -= 0.10 * bump(p - wing - vec2(-0.55, 0.32), vec2(0.18, 0.42));
	z -= 0.20 * bump(p - wing - vec2(0.62, 0.15), vec2(0.20, 0.55));
	vec2 hole = vec2(0.62 + 0.20 * dial[NOSE_WIDTH], tip - 0.86 + 0.25 * lift);
	z -= (0.55 + 0.2 * dial[NOSTRIL_SIZE]) * bump(p - hole, vec2(0.34, 0.20) * (1.0 + 0.28 * dial[NOSTRIL_SIZE]));

	// The mouth.
	ax = abs(at.x);
	p.x = ax;
	vec4 m = mouth(ax);
	z -= (0.13 + 0.10 * dial[PHILTRUM]) * bump(p - vec2(0.0, 0.5 * (tip - 1.1 + m.z)), vec2(0.27, 0.75));
	z += (0.07 + 0.06 * dial[PHILTRUM]) * bump(p - vec2(0.52, 0.5 * (tip - 1.1 + m.z)), vec2(0.20, 0.75));
	z += 0.38 * bump(p - vec2(0.0, m.y), vec2(2.6, 1.7));
	if (m.x < 1.0) {
		float env = sqrt(1.0 - m.x * m.x);
		float full = 1.0 + 0.55 * dial[LIP_FORWARD];
		float gap = life.x * 0.42 * pow(max(1.0 - m.x * m.x, 0.0), 0.62);
		float up = clamp((y - m.y - gap) / max(m.z - m.y - gap, 0.01), -0.2, 1.4);
		float lo = clamp((m.y - gap - y) / max(m.y - gap - m.w, 0.01), -0.2, 1.4);
		if (y > m.y) {
			z += (0.36 + 0.14 * dial[UPPER_LIP]) * full * env * sqrt(max(sin(PI * clamp(up * 0.80 + 0.12, 0.0, 1.0)), 0.0)) * smoothstep(1.35, 0.85, up);
		} else {
			z += (0.44 + 0.16 * dial[LOWER_LIP]) * full * env * sqrt(max(sin(PI * clamp(lo * 0.72 + 0.14, 0.0, 1.0)), 0.0)) * smoothstep(1.4, 0.8, lo);
		}
		float shut = abs(y - m.y) - gap;
		z -= 0.42 * env * (1.0 - smoothstep(-0.05, 0.13, shut));
		z -= 0.55 * env * (1.0 - smoothstep(-0.10, 0.0, shut)) * step(0.01, life.x);
	}
	z -= (0.16 + 0.22 * max(mood.x, 0.0)) * bump(p - vec2(mouth(9.0).y * 0.0 + 2.42 * (1.0 + 0.20 * dial[MOUTH_WIDTH] + 0.14 * max(mood.x, 0.0)) + 0.12, m.y), vec2(0.45, 0.55));

	// The crease from the nose to the corner of the mouth.
	float crease = off_line(p, vec2(1.95 + 0.3 * dial[NOSE_WIDTH], tip - 0.1), vec2(3.35 + 0.35 * max(mood.x, 0.0), m.y - 0.3));
	float deep = 0.05 + 0.20 * dial[AGE_LINES] + 0.24 * max(mood.x, 0.0) + 0.05 * max(-mood.x, 0.0);
	z -= deep * exp(-crease * crease * 16.0);
	z += deep * 0.8 * bump(p - vec2(3.4, -3.9), vec2(0.8, 1.3));

	// Lines: frowning, raising the brows, and the years.
	float frown = 0.05 * dial[AGE_LINES] + 0.13 * mood.y;
	z -= frown * bump(p - vec2(0.52, eye.y + 1.95), vec2(0.10, 0.75));
	float lines = 0.055 * dial[AGE_LINES] + 0.07 * max(mood.w, 0.0);
	float wave = y + 0.10 * sin(at.x * 0.9 + 1.3) - 0.035 * at.x * at.x * 0.6;
	float ruled = pow(0.5 + 0.5 * cos((wave - 4.9) * 6.0), 6.0) * smoothstep(3.7, 4.6, wave) * (1.0 - smoothstep(6.6, 7.4, wave));
	z -= lines * ruled * (1.0 - smoothstep(2.6, 4.6, ax));
	return z;
}

// Before the face goes on: skull, jaw and neck.
vec3 skull(float a, float v) {
	float A = abs(a);
	float top = 11.7 + 0.9 * dial[FOREHEAD_HEIGHT];
	float chin = -11.4 - 1.0 * dial[CHIN_LENGTH];
	float corner = -7.0 + 0.9 * dial[JAW_HEIGHT];
	float jaw_y = mix(chin, corner, smoothstep(-0.12 + 0.16 * dial[CHIN_WIDTH], 1.45, A));
	jaw_y = mix(jaw_y, -6.0, smoothstep(1.6, 2.5, A));

	float t = min(v / JAW, 1.0);
	float g = t < 0.3 ? t * t / 0.51 : (t - 0.15) / 0.85;
	float y = mix(top, jaw_y, g);
	vec3 r = profile(y);
	float up = clamp(y / top, 0.0, 1.0);
	r *= sqrt(max(1.0 - up * up * up, 0.0));
	r.x *= 1.0 + 0.07 * dial[FACE_WIDTH] * (1.0 - smoothstep(1.0, 5.0, y));
	r.x *= 1.0 + (0.13 * dial[JAW_WIDTH] + 0.02) * smoothstep(-2.0, -7.0, y);
	r.x *= 1.0 + 0.16 * dial[CHIN_WIDTH] * smoothstep(-8.0, -10.5, y);
	r.y -= dial[FOREHEAD_SLOPE] * 0.17 * max(y - 3.5, 0.0) * step(y, top);
	r.z *= 1.0 + 0.08 * dial[HEAD_DEPTH];
	float n = 2.3 + 0.35 * dial[JAW_SQUARE] * smoothstep(-3.0, -7.0, y);
	float ca = cos(a);
	float sa = abs(sin(a));
	float z_r = ca >= 0.0 ? r.y : r.z;
	float round_r = pow(pow(sa / max(r.x, 0.001), n) + pow(abs(ca) / max(z_r, 0.001), n), -1.0 / n);
	// The turn under the jaw.
	float under = clamp((t - 0.84) / 0.16, 0.0, 1.0);
	round_r *= 1.0 - (0.105 - 0.03 * dial[JAW_SQUARE]) * under * under;
	vec3 p = vec3(sin(a) * round_r, y, ca * round_r);
	p.x += sign(a) * (-0.30 + 0.35 * dial[TEMPLES]) * bump(vec2(A - 1.15, y - 3.6), vec2(0.35, 2.2));
	p.x += sign(a) * 0.35 * dial[JAW_SQUARE] * bump(vec2(A - 1.35, y - corner - 0.8), vec2(0.35, 1.6));

	if (v > JAW) {
		float q = (v - JAW) / (1.0 - JAW);
		float neck = 6.0 * (1.0 + 0.16 * dial[NECK]);
		vec3 low = vec3(sin(a) * neck, -17.5, ca * neck * 1.03 - 2.3);
		vec3 bend = vec3(low.x, jaw_y - 0.9 - 1.0 * dial[DOUBLE_CHIN] * smoothstep(1.4, 0.2, A), low.z + 0.6 * max(ca, 0.0) + 1.1 * dial[DOUBLE_CHIN] * max(ca, 0.0));
		p = mix(mix(p, bend, q), mix(bend, low, q), q);
		// The cords down the front of the neck, and the Adam's apple.
		p.z += 0.30 * bump(vec2(a, p.y + 13.6), vec2(0.13, 0.7));
		float cord = A - mix(1.5, 0.45, smoothstep(-8.0, -17.0, p.y));
		p += vec3(sin(a), 0.0, ca) * 0.28 * exp(-cord * cord * 40.0) * smoothstep(0.1, 0.5, q);
	}
	return p;
}

vec3 sculpt(float a, float v) {
	vec3 p = skull(a, v);
	float face = smoothstep(1.5, 4.5, p.z) * (1.0 - smoothstep(JAW + 0.01, JAW + 0.07, v));
	if (face > 0.0) {
		float lean = 0.14 * dial[CROOK] * sign(p.x) * smoothstep(0.3, 2.0, abs(p.x));
		p.z = mix(p.z, relief(p.xy + vec2(0.0, lean), sign(p.x), p.z), face);
		p.x += 0.35 * dial[CROOK] * smoothstep(1.0, -9.0, p.y) * face;
	}
	return p * vec3(1.0 + 0.07 * dial[HEAD_WIDTH], 1.0 + 0.06 * dial[HEAD_LENGTH] * step(-20.0, p.y), 1.0);
}

vec3 to_model(vec3 p) {
	return vec3(p.x, p.y, -p.z) * CM;
}

// Which way the surface faces, by looking a little way along it each way.
vec3 facing(float a, float v, vec3 p, vec2 step_by) {
	vec3 along = sculpt(a + step_by.x, v) - p;
	vec3 down = sculpt(a, v + step_by.y) - p;
	vec3 n = cross(down, along);
	return normalize(vec3(n.x, n.y, -n.z));
}

// ---------------------------------------------------------- where hair grows ---

// How far inside the hair a place on the scalp is, in cm; below 0 is skin.
float scalp(float A, float y) {
	float line = mix(6.9, 6.0, smoothstep(0.0, 0.5, A)) + 1.6 * dial[HAIRLINE] * (0.35 + 0.65 * smoothstep(0.05, 0.6, A)) * step(A, 1.2);
	line += 0.5 * bump(vec2(A - 0.62, 0.0), vec2(0.22, 1.0));
	line = mix(line, 2.6, smoothstep(0.80, 1.10, A));
	line = mix(line, -1.6, smoothstep(1.10, 1.20, A));
	line = mix(line, 2.3, smoothstep(1.36, 1.46, A));
	line = mix(line, -5.6, smoothstep(1.80, 2.02, A));
	return y - line;
}

// How he has it cut, from haircuts.gd, in the order of FIELDS there.
uniform float cut[18];
const int C_TOP = 0; const int C_TOP_GROW = 1; const int C_SIDE = 2; const int C_SIDE_GROW = 3; const int C_SEAM = 4; const int C_SOFT = 5;
const int C_FADE = 6; const int C_FADE_LOW = 7; const int C_FADE_HIGH = 8; const int C_COMB = 9; const int C_FRONT = 10; const int C_SLIDE = 11;
const int C_SIDE_SLIDE = 12; const int C_CURL = 13; const int C_CLUMP = 14; const int C_SHINE = 15; const int C_CREST = 16; const int C_BACK = 17;

// How far in from the nearest edge of the hair below the hat line, in cm.
float rim(float A, float y) {
	float d = scalp(A, y);
	if (A > 1.46) {
		d = min(d, max((A - 1.88) * 8.5, y - 2.3));
	}
	return d;
}

// How far up a fade a place is, on the scale of its low and high.
float up_fade(float A, float y) {
	float at = y + 3.2 * smoothstep(1.7, 2.7, A);
	if (cut[C_FADE] > 2.5) {
		at = length(vec2((A - 1.52) * 8.0, y - 0.5));
	} else if (cut[C_FADE] > 1.5) {
		at = scalp(A, y);
		if (A > 1.46) {
			// The same edges as the rim, but clippers go round the ear in a curve and not a corner.
			vec2 off = vec2((A - 1.88) * 8.5, y - 2.3);
			float ear = length(max(off, vec2(0.0))) + min(max(off.x, off.y), 0.0);
			float near = max(2.5 - abs(at - ear), 0.0) / 2.5;
			at = min(at, ear) - near * near * 0.625;
		}
	}
	return at;
}

// 0 where the clippers went to the skin, 1 where the hair is left alone.
float faded(float A, float y) {
	if (cut[C_FADE] < 0.5) {
		return 1.0;
	}
	// Never up into the front.
	return max(smoothstep(cut[C_FADE_LOW], cut[C_FADE_HIGH], up_fade(A, y)), smoothstep(1.02, 0.80, A));
}

// The same for the shadow the stubble leaves, which starts lower than hair one can see.
float shadowed(float A, float y) {
	if (cut[C_FADE] < 0.5) {
		return 1.0;
	}
	float low = cut[C_FADE_LOW];
	float high = cut[C_FADE_HIGH];
	return max(clamp((up_fade(A, y) - low + 3.0) / (mix(low, high, 0.5) - low + 3.0), 0.0, 1.0), smoothstep(1.02, 0.80, A));
}

// 1 on top of the head, 0 round the sides.
float on_top(float A, float y) {
	return smoothstep(cut[C_SEAM] - cut[C_SOFT], cut[C_SEAM] + cut[C_SOFT], y + 5.0 * smoothstep(1.12, 0.75, A));
}

const int NO_BEARD = 0; const int STUBBLE = 1; const int MOUSTACHE = 2; const int HANDLEBAR = 3; const int SOUL_PATCH = 4;
const int GOATEE = 5; const int CIRCLE = 6; const int CHIN_STRAP = 7; const int SIDEBURNS = 8; const int SHORT_BEARD = 9;
const int FULL_BEARD = 10; const int LONG_BEARD = 11;
uniform int beard_style = 0;
uniform int hair_style = 0;

// How thick the beard is at a place, 0 to 1. `p` is before the head's own scale.
float beard(float a, float v, vec3 p) {
	if (beard_style == NO_BEARD || p.z < -1.0 || v < 0.35) {
		return 0.0;
	}
	float A = abs(a);
	vec2 at = vec2(abs(p.x), p.y);
	vec4 m = mouth(at.x);
	float lip = m.x < 1.0 ? min(p.y - m.z, 9.0) : 9.0;
	float low_lip = m.x < 1.0 ? m.w - p.y : 9.0;
	bool above = p.y > m.y;
	float clear = above ? smoothstep(0.02, 0.18, m.x < 1.0 ? lip : 1.0) : smoothstep(0.05, 0.25, m.x < 1.0 ? low_lip : 1.0);
	float ragged = (noise3(p * 2.6) - 0.5) * 0.5;
	float under_nose = nose_tip() - 1.12;
	float tash = smoothstep(0.0, 0.25, under_nose + 0.10 - 0.16 * at.x * at.x * 0.7 - p.y + ragged * 0.3) * smoothstep(-0.55, -0.2, p.y - m.y)
			* smoothstep(3.25, 2.7, at.x + ragged * 0.4) * clear;
	float soul = smoothstep(0.62, 0.35, at.x) * smoothstep(-9.2, -8.7, p.y) * clear * (above ? 0.0 : 1.0);
	float chin = smoothstep(2.5, 1.9, at.x + ragged) * smoothstep(-8.0, -8.5, p.y + 0.12 * at.x * at.x + ragged * 0.4) * smoothstep(JAW + 0.09, JAW + 0.04, v);
	float neck_line = smoothstep(JAW + 0.10, JAW + 0.05, v + ragged * 0.02);
	float side = smoothstep(1.50, 1.42, A) * smoothstep(1.12, 1.18, A + ragged * 0.05) * smoothstep(1.0, -0.5, p.y) * neck_line;
	float cheek_line = mix(-6.0, -1.0, smoothstep(0.35, 1.22, A)) + 0.5 * ragged;
	float cheeks = smoothstep(0.0, 0.8, cheek_line - p.y) * smoothstep(1.52, 1.42, A) * neck_line * clear;
	float strap = smoothstep(JAW - 0.085, JAW - 0.055, v) * neck_line * smoothstep(1.52, 1.42, A);
	float circle = max(max(tash, chin), smoothstep(3.5, 3.1, at.x) * smoothstep(2.4, 2.7, at.x) * smoothstep(-9.3, -8.3, p.y) * step(p.y, m.y + 0.4));
	switch (beard_style) {
		case STUBBLE: case SHORT_BEARD: case FULL_BEARD: case LONG_BEARD:
			return max(max(cheeks, side), max(max(tash, circle), soul));
		case MOUSTACHE: return tash;
		case HANDLEBAR: return max(tash, smoothstep(3.6, 3.3, at.x) * smoothstep(2.45, 2.7, at.x) * smoothstep(-10.2, -9.6, p.y) * step(p.y, m.y + 0.4));
		case SOUL_PATCH: return soul;
		case GOATEE: return max(chin, soul);
		case CIRCLE: return max(circle, soul);
		case CHIN_STRAP: return max(strap, side);
		case SIDEBURNS: return max(side, cheeks * smoothstep(0.75, 0.95, A) * step(v, JAW));
	}
	return 0.0;
}

// The colour of one hair: some are grey, and no two are quite alike.
vec3 hair_tint(vec3 c, float grey, float which) {
	// Grey comes in hair by hair, but from any way off it is the whole head that
	// has turned, so most of it goes in evenly.
	c = mix(c, vec3(0.42, 0.42, 0.43), clamp(grey * 0.75 + 0.22 * grey * (1.0 - which) , 0.0, 1.0));
	c = mix(c, vec3(0.60, 0.60, 0.61), 0.35 * step(which, grey));
	return c * (0.72 + 0.56 * fract(which * 7.13));
}
