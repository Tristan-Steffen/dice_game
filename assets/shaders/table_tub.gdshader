shader_type spatial;
render_mode unshaded, cull_disabled;
// Die WANNE (TableBodyView): Lack, Pyramidenwand, Leder, Messing und ihre zwei Lampen. Das Licht
// ist gerechnet: Bernstein von der Lippe oben, die Fuge von unten.
// UV: Feld längs (eine Rippe je ganze Zahl), Profil-Länge. UV2.x: Stauchung der Wandhöhe.
#include "res://assets/shaders/pack_goods.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.5);
uniform float gloss = 0.25;
// 0 Lack, 1 Pyramidenwand, 2 Polsterleder, 3 Messing, 4 Lippen-Lampe, 5 Fugen-Licht.
uniform int style = 0;
uniform float power = 1.0;
uniform float bay = 13.0;
uniform float wall_length = 6.73;
uniform vec3 seam_tint : source_color = vec3(0.1, 0.75, 1.0);
uniform float seam_level = 1.0;

const vec3 AMBER = vec3(1.0, 0.5, 0.14);
const float LIP = 8.95;
const float TILES = 6.0;
const float ROWS = 3.0;
const float TUFTS = 4.0;

varying vec3 wpos;
varying vec3 wnormal;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnormal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

// Bernstein und Fuge auf eine Fläche: n Normale, in Wand-Innenrichtung, y Profilhöhe.
vec3 lamps(vec3 n, vec3 inward, float y) {
	float up = LIP - y;
	vec3 sum = AMBER * 1.5 * max(dot(n, normalize(vec3(0.0, sign(up) * 1.0, 0.0) + inward * 0.55)), 0.0)
		/ (0.45 + 0.24 * up * up);
	sum += seam_tint * seam_level * 0.9 * max(dot(n, normalize(vec3(0.0, -1.0, 0.0) + inward * 0.6)), 0.0)
		/ (0.6 + 0.3 * y * y);
	return sum;
}

void fragment() {
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 n = normalize(wnormal);
	if (dot(n, v) < 0.0) {
		n = -n;
	}
	float facing = max(dot(n, v), 0.0);
	float y = wpos.y / max(UV2.x, 0.01);
	vec3 inward = normalize(vec3(n.x, 0.0, n.z) + vec3(0.0001, 0.0, 0.0));
	vec3 col;
	if (style == 4) {
		col = mix(tint, mix(tint, vec3(1.0), 0.55), pow(facing, 3.0)) * power;
	} else if (style == 5) {
		col = mix(seam_tint, vec3(1.0), 0.35 * pow(facing, 2.0)) * power * seam_level;
	} else if (style == 1) {
		vec3 along = cross(vec3(0.0, 1.0, 0.0), inward);
		vec2 cell = vec2(UV.x * TILES, UV.y / wall_length * ROWS);
		vec2 f = fract(cell) - 0.5;
		// UV läuft je nach Umlauf mit oder gegen along: die Ableitung sagt es.
		float turn = sign(dFdx(UV.x) * dot(dFdx(wpos), along) + dFdy(UV.x) * dot(dFdy(wpos), along));
		bool sideways = abs(f.x) > abs(f.y);
		vec3 lean = sideways ? along * sign(f.x) * turn : vec3(0.0, sign(f.y), 0.0);
		vec3 fn = normalize(n + lean * 0.8);
		// Grundton je Flanke, damit das Relief auf ALLEN Seiten steht.
		float shade = sideways ? (f.x > 0.0 ? 0.85 : 0.55) : (f.y > 0.0 ? 1.25 : 0.35);
		vec3 light = lamps(fn, inward, y);
		// Neben den Rippen fällt ein Schatten.
		float rib = abs(fract(UV.x + 0.5) - 0.5) * bay;
		float shadow = mix(0.45, 1.0, smoothstep(0.2, 1.1, rib));
		col = tint * (shade + light * 3.0) * shadow;
		// Kanten und Spitze fangen das Licht.
		float px = fwidth(cell.x) + fwidth(cell.y);
		float edge = 1.0 - smoothstep(0.0, 0.035 + px, abs(abs(f.x) - abs(f.y)));
		col += (tint * 0.8 + lamps(n, inward, y) * 0.03) * edge * shadow * (1.0 - smoothstep(0.3, 1.0, px));
		vec3 h = normalize(v + normalize(vec3(0.0, 1.0, 0.0) + inward * 0.55));
		col += AMBER * gloss * 0.5 * pow(max(dot(fn, h), 0.0), 24.0) / (1.0 + 0.1 * (LIP - y) * (LIP - y));
	} else if (style == 2) {
		vec3 along = cross(vec3(0.0, 1.0, 0.0), inward);
		vec2 g = vec2(UV.x * TUFTS, UV.y / bay * TUFTS * 1.35);
		vec2 q = vec2(g.x + g.y, g.x - g.y);
		vec2 f = fract(q) - 0.5;
		vec2 d = 0.5 - abs(f);
		float puff = sqrt(sqrt(clamp(d.x * d.y * 4.0, 0.0, 1.0)));
		vec3 across = normalize(cross(n, along));
		vec3 fn = normalize(n + (along * (f.x + f.y) + across * (f.x - f.y)) * 0.85);
		float key = 0.32 + 0.75 * max(dot(fn, normalize(vec3(-0.25, 0.9, -0.3))), 0.0);
		vec3 h = normalize(v + normalize(vec3(-0.25, 0.9, -0.3)));
		col = tint * key * mix(0.3, 1.1, puff);
		col += tint * lamps(fn, inward, min(y, 12.0)) * 0.9;
		col += vec3(1.0, 0.75, 0.85) * gloss * 0.16 * pow(max(dot(fn, h), 0.0), 18.0) * puff;
		// Eine runde Messing-Niete auf jedem Kreuz.
		vec2 c = (fract(q + 0.5) - 0.5);
		float knob = length(c);
		float px = fwidth(knob);
		float dome = 1.0 - smoothstep(0.075 - px, 0.075 + px, knob);
		vec3 brass = vec3(0.71, 0.37, 0.05) * (0.5 + 1.3 * smoothstep(0.08, 0.0, length(c - vec2(-0.02, 0.025))));
		col = mix(col * smoothstep(0.03, 0.16, knob + 0.03), brass, dome);
	} else {
		vec3 r = reflect(-v, n);
		vec3 mirror = studio(r);
		vec3 light = lamps(n, inward, y) * step(0.0, wpos.y);
		if (style == 3) {
			vec3 sum = mirror * 1.1 + light * 0.7 + vec3(0.25) * pow(1.0 - facing, 4.0);
			sum = max(sum, vec3(0.16));
			sum *= mix(vec3(1.0, 0.7, 0.5), vec3(1.0), smoothstep(0.1, 0.9, sum.g));
			col = tint * sum;
		} else {
			// Klavierlack: fast schwarz, das Studio und beide Lampen stehen darin.
			float fresnel = 0.05 + 0.4 * pow(1.0 - facing, 4.0);
			col = tint * (0.6 + light * 3.0) + mirror * fresnel * gloss + light * 0.035 * gloss;
		}
	}
	// Unter der Tischkante verliert sich der Körper im Dunkel.
	ALBEDO = col * (0.25 + 0.75 * smoothstep(-55.0, -1.0, min(wpos.y, 0.0)));
}
