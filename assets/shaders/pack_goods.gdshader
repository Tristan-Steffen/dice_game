shader_type spatial;
render_mode unshaded, cull_back;
// Undurchsichtige Haut der Paket-Waren (PackGoodsBody). look: 0 Lack, 1 Metall, 2 Edelstein, 3 Licht.
#include "pack_goods.gdshaderinc"

uniform int look = 0;
uniform vec3 base : source_color = vec3(0.1);
uniform float gloss = 0.5;
// Sicherheitsdruck wie auf Kartenrücken (0 = keiner).
uniform float guilloche = 0.0;
uniform float gain = 1.0;

varying vec3 local;
varying vec3 world;
varying vec3 normal_w;

void vertex() {
	local = VERTEX;
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	normal_w = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

float rosette(vec2 p) {
	float r = length(p);
	float a = atan(p.y, p.x) * 24.0;
	float w = fwidth(r) * 9.0;
	float lines = max(smoothstep(0.82 - w, 0.98, sin(r * 22.0 + 1.5 * sin(a))),
		smoothstep(0.82 - w, 0.98, sin(r * 22.0 - 1.5 * sin(a))));
	// Fern verschwimmt der Druck zum Ton, statt zu flimmern.
	return mix(lines, 0.25, smoothstep(0.02, 0.07, fwidth(r))) * smoothstep(1.15, 1.35, r);
}

void fragment() {
	vec3 n = normalize(normal_w);
	vec3 v = normalize(CAMERA_POSITION_WORLD - world);
	vec3 r = reflect(-v, n);
	float fresnel = 0.04 + 0.96 * pow(1.0 - max(dot(n, v), 0.0), 5.0);
	float lit = 0.45 + 0.75 * clamp(dot(n, normalize(vec3(0.35, 0.9, -0.15))), 0.0, 1.0);
	vec3 c = base;
	if (look == 1) {
		// Gebürstet: feine Riefen quer zur Länge.
		float grain = fract(sin(floor(local.z * 60.0) * 91.7) * 4375.5) - 0.5;
		grain *= 1.0 - smoothstep(0.008, 0.03, fwidth(local.z));
		c = base * (0.24 + 1.25 * studio(normalize(r + vec3(grain * 0.12, 0.0, 0.0))));
	} else if (look == 2) {
		// Jede Facette fängt ihr eigenes Licht: ein fester Wert je Flächen-Normale.
		float facet = fract(sin(dot(round(n * 24.0), vec3(12.99, 78.23, 37.72))) * 43758.5);
		float fire = 0.12 + 0.75 * facet * facet + 0.35 * step(0.86, facet);
		c = mix(base * base, base, facet) * fire * 1.25 + studio(r) * (fresnel + 0.06)
			+ vec3(0.55) * step(0.93, facet);
	} else if (look == 0) {
		c = base * (1.0 + guilloche * rosette(local.xz)) * lit + studio(r) * (fresnel + 0.05) * gloss;
	}
	// Unter der Bloom-Schwelle, nur Licht darf hinauf.
	ALBEDO = look == 3 ? c * gain : min(c * gain, vec3(0.95));
}
