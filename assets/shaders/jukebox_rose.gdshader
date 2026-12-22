shader_type spatial;
render_mode unshaded, cull_disabled;
// Das ROSETTENFENSTER: Buntglas in Blei, zwölf Blätter um das Herz in der Farbe des Songs.
// UV liegt als -1..1 auf der Scheibe.
#include "res://assets/shaders/jukebox_light.gdshaderinc"

uniform float spin = 0.0;
const float SECTOR = 0.5235988;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

vec3 jewel(float k) {
	int i = int(mod(k, 4.0));
	if (i == 0) return vec3(0.02, 0.5, 1.0);
	if (i == 1) return vec3(0.42, 0.05, 1.0);
	if (i == 2) return vec3(1.0, 0.03, 0.32);
	return vec3(1.0, 0.34, 0.03);
}

void fragment() {
	vec2 p = UV;
	float r = length(p);
	float a = atan(p.y, p.x) + spin;
	float k = floor(a / SECTOR);
	float la = a - (k + 0.5) * SECTOR;
	k = mod(k, 12.0);
	vec2 q = r * vec2(sin(la), cos(la));
	// Abstände: positiv = im Glas.
	float t = clamp((q.y - 0.29) / 0.61, 0.0, 1.0);
	float petal = 0.135 * pow(sin(PI * pow(t, 1.15)), 0.75) - abs(q.x);
	float ea = abs(la) - SECTOR * 0.5;
	vec2 e = r * vec2(sin(ea), cos(ea));
	float eye = 0.068 - length(e - vec2(0.0, 0.8));
	float heart = 0.2 - r;
	float field = min(0.92 - r, r - 0.25);
	float side = la > 0.0 ? k + 1.0 : k;

	vec3 glass = vec3(0.025, 0.02, 0.16);
	float d = min(field, max(-petal, 0.0));
	d = min(d, max(-eye, 0.0));
	float level = 0.55;
	if (petal > 0.0) {
		glass = jewel(k);
		// Ein Querblei teilt das Blatt, die Spitze ist heller.
		float bar = abs(q.y - 0.56 - q.x * q.x * 2.0);
		d = min(petal, bar);
		level = q.y > 0.56 ? 1.25 : 0.85;
	} else if (eye > 0.0) {
		glass = jewel(mod(side, 12.0) + 2.0);
		d = eye;
		level = 1.1;
	} else if (r < 0.25) {
		glass = song_tint;
		float ray = abs(fract(a / SECTOR * 0.5) - 0.5) * r * SECTOR * 2.0;
		d = min(heart, r < 0.08 ? 0.08 - r : min(r - 0.08, ray));
		level = r < 0.08 ? 1.7 : 1.15;
	}
	float aa = fwidth(r) + 0.0005;
	float pane = smoothstep(0.007, 0.007 + aa * 1.5, d);
	float grain = 0.72 + 0.5 * noise(vec2(a * 6.0 + k * 9.0, r * 14.0)) * (0.6 + 0.4 * noise(p * 40.0));
	float swing = 0.85 + 0.3 * stage.z + 0.25 * stage.w * hash(vec2(k, floor(r * 5.0)));
	vec3 col = glass * level * grain * swing * mix(0.25, 1.0, stage.x) * 1.35;
	col += vec3(1.0) * pow(max(max(glass.r, glass.g), glass.b), 2.0) * 0.12 * level * stage.x * step(0.2, level - 0.6);
	vec3 lead = vec3(0.055, 0.035, 0.015) * (1.0 + 2.0 * stage.x);
	col = mix(lead, col, pane * step(d, 5.0));
	// Fassung in Messing.
	float rim = smoothstep(0.92 - aa, 0.92 + aa, r);
	float bow = sin(clamp((r - 0.92) / 0.08, 0.0, 1.0) * PI);
	float sheen = 0.5 + 0.5 * dot(normalize(p + 0.0001), normalize(vec2(-0.5, 0.8)));
	col = mix(col, vec3(0.71, 0.37, 0.05) * (0.12 + bow * (0.25 + 0.9 * pow(sheen, 3.0))), rim);
	ALBEDO = col;
}
