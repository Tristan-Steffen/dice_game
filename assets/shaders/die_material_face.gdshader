shader_type spatial;

// Material-Seite, deckend: dunkle Fuge, je Stufe eine Terrasse mit eigener Form (Quadrat, Achteck, Kreis),
// jede in der Oberfläche IHRER Stufe. Nur die Stufe 3 bewegt sich: ihr Kreis, sein Saum und sein Schein. Farben und Maße aus DieMaterial.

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
// Halbe Breite der Einlage, des Achtecks (2) und des Kreises (3) in UV.
uniform float inlay_half = 0.45;
uniform vec2 terrace_half = vec2(0.4032, 0.315);
// Stufe 3: Leuchtfarbe des Saums, Tönung des Achtecks darunter.
uniform vec3 aura = vec3(1.0);
uniform vec3 under = vec3(0.36);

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

// Weicher Grat knapp innerhalb der Kante; ein harter zerfiele in Striche.
float ridge(float k, float width) {
	return 1.0 - smoothstep(0.0, width, abs(k - width * 0.5));
}
// Vier Schliff-Flächen des Quarzes; line = ihre Grate.
float quartz_cut(vec2 uv, out float line) {
	float d1 = uv.x - uv.y;
	float d2 = uv.x + uv.y - 0.9;
	line = 1.0 - smoothstep(0.0, 0.02, min(abs(d1), abs(d2)) * 0.707);
	return d1 > 0.0 ? (d2 > 0.0 ? 0.76 : 1.1) : (d2 > 0.0 ? 0.92 : 1.0);
}
// Bein: feine Poren und wenige Haarrisse (Höhenlinie eines groben Rauschens).
float bone_grain(vec2 uv) {
	vec2 cell = floor(uv * 15.0);
	vec2 seat = vec2(hash(cell), hash(cell + 7.3)) * 0.5 + 0.25;
	float size = 0.22 * hash(cell + 3.1);
	float pores = (1.0 - smoothstep(size * 0.4, size + 0.05, length(fract(uv * 15.0) - seat)))
		* step(0.45, hash(cell + 19.7));
	float field = noise(uv * 3.2 + 4.7) + 0.12 * noise(uv * 17.0);
	float crack = 1.0 - smoothstep(0.0, 0.022, abs(field - 0.56));
	crack *= smoothstep(0.45, 0.65, noise(uv * 4.0 + 11.0));
	return 0.94 + 0.08 * noise(uv * 5.0) - 0.2 * pores - 0.32 * crack;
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
		return tier == 1 ? surface1 * (0.78 + 0.24 * noise(vec2(uv.x * 3.0, uv.y * 70.0)))
			: surface2 * (0.8 + 0.5 * sheen(uv, 0.42, 6.0));
	}
	if (look == 3) {
		return tier == 1 ? surface1 * bone_grain(uv)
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
	float line;
	float lum = quartz_cut(uv, line);
	return mix(surface2 * lum, vec3(1.0), line * 0.6);
}

// Die bewegte Stufe 3, Schleife über LOOP Sekunden; e = Zuschlag aufs Eigenlicht.
vec3 moving(vec2 uv, vec2 p, float t, out float e) {
	float ph = TAU * t;
	e = 0.0;
	if (look == 0) {
		float g = pow(max(0.0, cos(atan(p.y, p.x) - ph)), 5.0);
		e = 0.7 * g;
		return mix(surface3, shine, g * 0.75) * facets(p, 12.0);
	}
	if (look == 1) {
		vec2 orbit = vec2(cos(ph), sin(ph));
		float n = noise(uv * 5.0 + 0.7 * orbit) * 0.6 + noise(uv * 9.0 - 0.5 * orbit.yx) * 0.4;
		return mix(surface3, shine, smoothstep(0.35, 0.75, n));
	}
	if (look == 2) {
		float band = sheen(uv, fract(t) * 1.7 - 0.35, 11.0);
		e = 0.12 * band;
		return mix(surface3 * (1.06 - 0.22 * (uv.x + uv.y) * 0.5), shine, band * 0.85);
	}
	if (look == 3) {
		vec3 pearl = vec3(cos(ph + uv.x * 6.0), cos(ph + 2.1 + uv.y * 6.0), cos(ph + 4.2 + (uv.x + uv.y) * 4.0));
		return surface3 * 0.88 + 0.24 * pearl;
	}
	if (look == 4) {
		float hue = fract((uv.x + uv.y) * 0.8 + t);
		vec3 rainbow = 0.5 + 0.5 * cos(TAU * (hue + vec3(0.0, 0.33, 0.67)));
		return mix(surface3, rainbow, 0.68);
	}
	if (look == 5) {
		float pulse = pow(0.5 + 0.5 * sin(TAU * ((uv.x - uv.y) * 2.0 - 2.0 * t)), 4.0);
		e = 0.2 * pulse;
		return mix(surface3, shine, pulse * 0.8);
	}
	float line;
	float lum = quartz_cut(uv, line);
	float ring = pow(0.5 + 0.5 * cos(TAU * (length(p) * 4.0 - 2.0 * t)), 6.0);
	e = 0.15 * ring;
	return mix(mix(surface3 * lum, vec3(1.0), line * 0.35), shine, ring * 0.8);
}

// Das Licht des Kreises: heißer Saum mit zwei kreisenden Funken und ein atmender Schein nach
// außen. Über 1 hinaus, damit der Bloom ihn trägt.
vec3 medal_light(vec2 p, float t, float px) {
	float r = length(p) - terrace_half.y;
	float ph = TAU * t;
	float head = pow(0.5 + 0.5 * cos(2.0 * atan(p.y, p.x) - ph), 5.0);
	float width = max(0.026, px * 1.4);
	float rim = 1.0 - smoothstep(0.0, width, abs(r));
	float breath = 0.75 + 0.25 * sin(ph);
	float halo = step(0.0, r) * exp(-r * 22.0) * (0.4 * breath + 0.8 * head);
	return aura * (rim * (0.9 + 0.9 * head) + halo) + vec3(rim * head * 0.7);
}

void fragment() {
	vec2 uv = UV;
	vec2 p = uv - vec2(0.5);
	float d = max(abs(p.x), abs(p.y));
	// Schlagschatten außen und Grat innen: auf Distanz nie schmaler als ein Pixel.
	float px = fwidth(d);
	float shade_w = max(0.03, px * 1.5);
	float ridge_w = max(0.017, px * 1.5);
	int tier = 1;
	float relief = 1.0;
	float spark = 0.0;
	if (level >= 2) {
		float k = terrace_half.x - max(d, (abs(p.x) + abs(p.y)) * 0.70711);
		tier = k >= 0.0 ? 2 : 1;
		relief *= 1.0 - 0.7 * smoothstep(-shade_w, 0.0, k) * step(k, 0.0);
		spark = max(spark, ridge(k, ridge_w));
	}
	if (level >= 3) {
		float k = terrace_half.y - length(p);
		tier = k >= 0.0 ? 3 : tier;
		relief *= 1.0 - 0.7 * smoothstep(-shade_w, 0.0, k) * step(k, 0.0);
	}
	vec3 col;
	float e = 0.0;
	float t = TIME / LOOP + phase;
	vec3 light = vec3(0.0);
	if (level >= 3) {
		light = medal_light(p, t, px);
	}
	if (tier == 3) {
		col = moving(uv, p, t, e);
		// Zur Mitte dunkler: dort steht die Ziffer.
		col *= mix(0.72, 1.2, smoothstep(0.06, 0.3, length(p)));
	} else {
		col = still(tier, uv, p);
		if (tier == 2 && level >= 3) {
			col *= under;
		}
	}
	float glow = tier == 1 ? glows.x : (tier == 2 ? glows.y : glows.z);
	col = mix(col * relief, vec3(1.0), spark * 0.4);
	// Fuge zwischen Rahmen und Einlage.
	float gap = smoothstep(inlay_half - px, inlay_half + px, d);
	ALBEDO = mix(col * 0.6, vec3(0.008), gap) * tint;
	EMISSION = (col * (glow + e) + light) * (1.0 - gap) * tint;
	METALLIC = metal * (1.0 - gap);
	ROUGHNESS = tier == 1 ? roughs.x : (tier == 2 ? roughs.y : roughs.z);
}
