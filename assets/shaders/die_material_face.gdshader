shader_type spatial;

// Material-Seite, deckend: dunkle Fuge, je Stufe eine Terrasse, jede in der Oberfläche
// IHRER Stufe. Nur die innerste Terrasse der Stufe 3 bewegt sich. Farben und Maße aus DieMaterial.

uniform int look = 0;   // Index in DieMaterial.LOOKS
uniform int level = 1;
uniform vec3 surface1 = vec3(1.0);
uniform vec3 surface2 = vec3(1.0);
uniform vec3 surface3 = vec3(1.0);
uniform vec3 shine = vec3(1.0);
uniform vec3 glows = vec3(0.6, 0.8, 1.0);
uniform vec3 roughs = vec3(0.3, 0.1, 0.05);
uniform float metal = 0.0;
uniform vec3 tint = vec3(1.0);
uniform float phase = 0.0;
// Halbe Kante der Einlage und der Terrassen 2 und 3 in UV.
uniform float inlay_half = 0.45;
uniform vec2 terrace_half = vec2(0.3825, 0.3195);

const float LOOP = 2.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
float sheen(vec2 uv, float pos, float width) {
	float x = ((uv.x + uv.y) * 0.5 - pos) * width;
	return exp(-x * x);
}
float facets(vec2 p, float count) {
	float seg = floor(atan(p.y, p.x) / (TAU / count) + 0.5);
	return 0.72 + 0.5 * hash(vec2(seg, count));
}

// Stufe 1 und 2 stehen still.
vec3 still(int tier, vec2 uv, vec2 p) {
	float len = length(p);
	if (look == 0) {
		return tier == 1 ? surface1 * (0.85 + 0.25 * noise(uv * 7.0)) : surface2 * facets(p, 8.0);
	}
	if (look == 1) {
		return tier == 1 ? surface1 * (0.72 + 0.4 * noise(uv * 5.0))
			: surface2 * mix(0.72, 1.3, 1.0 - smoothstep(0.0, 0.42, len));
	}
	if (look == 2) {
		return tier == 1 ? surface1 * (0.7 + 0.28 * noise(vec2(uv.x * 3.0, uv.y * 70.0)))
			: surface2 * (0.8 + 0.5 * sheen(uv, 0.42, 6.0));
	}
	if (look == 3) {
		return tier == 1 ? surface1 * (0.88 + 0.16 * noise(vec2(uv.x * 45.0, uv.y * 4.0)))
			: surface2 * (1.02 - 0.25 * len);
	}
	if (look == 4) {
		return tier == 1 ? surface1 * (0.85 + 0.22 * noise(uv * 40.0))
			: mix(surface2, vec3(1.0), 0.75 * sheen(uv, 0.36, 16.0));
	}
	if (look == 5) {
		return tier == 1 ? surface1 * (0.72 + 0.45 * noise(uv * 11.0))
			: surface2 * (0.8 + 0.5 * sheen(uv, 0.42, 6.0));
	}
	if (tier == 1) {
		return surface1 * (0.88 + 0.16 * noise(uv * 4.0));
	}
	float d1 = uv.x - uv.y;
	float d2 = uv.x + uv.y - 0.9;
	float lum = d1 > 0.0 ? (d2 > 0.0 ? 0.62 : 1.15) : (d2 > 0.0 ? 0.88 : 1.0);
	float line = 1.0 - smoothstep(0.0, 0.014, min(abs(d1), abs(d2)) * 0.707);
	return mix(surface2 * lum, vec3(1.0), line * 0.85);
}

// Die bewegte Stufe 3, Schleife über LOOP Sekunden; e = Zuschlag aufs Eigenlicht.
vec3 moving(vec2 uv, vec2 p, float t, out float e) {
	float ph = TAU * t;
	e = 0.0;
	if (look == 0) {
		float g = pow(max(0.0, cos(atan(p.y, p.x) - ph)), 6.0);
		e = 0.7 * g;
		return mix(surface3, shine, g * 0.75) * facets(p, 12.0);
	}
	if (look == 1) {
		vec2 orbit = vec2(cos(ph), sin(ph));
		float n = noise(uv * 5.0 + 0.7 * orbit) * 0.6 + noise(uv * 9.0 - 0.5 * orbit.yx) * 0.4;
		return mix(surface3, shine, smoothstep(0.35, 0.75, n));
	}
	if (look == 2) {
		float band = sheen(uv, fract(t) * 1.7 - 0.35, 7.0);
		e = 0.4 * band;
		return mix(surface3, shine, band) * (0.85 + 0.6 * band);
	}
	if (look == 3) {
		vec3 pearl = vec3(cos(ph + uv.x * 6.0), cos(ph + 2.1 + uv.y * 6.0), cos(ph + 4.2 + (uv.x + uv.y) * 4.0));
		return surface3 + 0.13 * pearl;
	}
	if (look == 4) {
		float hue = fract((uv.x + uv.y) * 0.8 + t);
		vec3 rainbow = 0.5 + 0.5 * cos(TAU * (hue + vec3(0.0, 0.33, 0.67)));
		return mix(surface3, rainbow, 0.5);
	}
	if (look == 5) {
		float pulse = pow(0.5 + 0.5 * sin(TAU * ((uv.x - uv.y) * 2.0 - 2.0 * t)), 6.0);
		e = 0.7 * pulse;
		return mix(surface3, shine, pulse);
	}
	float d1 = uv.x - uv.y;
	float d2 = uv.x + uv.y - 0.9;
	float lum = d1 > 0.0 ? (d2 > 0.0 ? 0.62 : 1.15) : (d2 > 0.0 ? 0.88 : 1.0);
	float line = 1.0 - smoothstep(0.0, 0.014, min(abs(d1), abs(d2)) * 0.707);
	float ring = pow(0.5 + 0.5 * cos(TAU * (length(p) * 4.0 - 2.0 * t)), 6.0);
	e = 0.8 * ring;
	return mix(surface3 * lum, shine, max(line * 0.85, ring * 0.7));
}

void fragment() {
	vec2 uv = UV;
	vec2 p = uv - vec2(0.5);
	float d = max(abs(p.x), abs(p.y));
	// Schlagschatten außen und Grat innen: auf Distanz nie schmaler als ein Pixel.
	float px = fwidth(d);
	float shade_w = max(0.03, px * 1.5);
	float ridge_w = max(0.014, px);
	int tier = 1;
	float relief = 1.0;
	float spark = 0.0;
	if (level >= 2) {
		float k = terrace_half.x - d;
		tier = k >= 0.0 ? 2 : 1;
		relief *= 1.0 - 0.7 * smoothstep(-shade_w, 0.0, k) * step(k, 0.0);
		spark = max(spark, (1.0 - smoothstep(0.0, ridge_w, k)) * step(0.0, k));
	}
	if (level >= 3) {
		float k = terrace_half.y - d;
		tier = k >= 0.0 ? 3 : tier;
		relief *= 1.0 - 0.7 * smoothstep(-shade_w, 0.0, k) * step(k, 0.0);
		spark = max(spark, (1.0 - smoothstep(0.0, ridge_w, k)) * step(0.0, k));
	}
	vec3 col;
	float e = 0.0;
	if (tier == 3) {
		col = moving(uv, p, TIME / LOOP + phase, e);
	} else {
		col = still(tier, uv, p);
	}
	float glow = tier == 1 ? glows.x : (tier == 2 ? glows.y : glows.z);
	col = mix(col * relief, vec3(1.0), spark * 0.55);
	// Fuge zwischen Rahmen und Einlage.
	float gap = smoothstep(inlay_half - px, inlay_half + px, d);
	ALBEDO = mix(col * 0.6, vec3(0.008), gap) * tint;
	EMISSION = col * (glow + e) * (1.0 - gap) * tint;
	METALLIC = metal * (1.0 - gap);
	ROUGHNESS = tier == 1 ? roughs.x : (tier == 2 ? roughs.y : roughs.z);
}
