shader_type spatial;
render_mode unshaded, cull_back;

// Glasrohr mit strömender ESSENZ in EINEM Netz (ein Einheits-Zylinder, Achse lokal Y): Glaswand,
// Schlieren, Blasen, Spiegel, Glanzlicht. Voll ist es von y = -0.5 aus; clip wie stick_skin.
uniform vec3 base : source_color = vec3(1.0);
uniform vec3 streak : source_color = vec3(1.0);
uniform float gain = 1.0;
uniform float fill : hint_range(0.0, 1.0) = 1.0;
// Länge zu Breite: hält Schlieren und Blasen unverzerrt.
uniform float stretch = 6.0;
// Fluß längs der Achse (negativ = zum Stecker) und Unruhe nach Seltenheit.
uniform float speed = -0.4;
uniform float unrest = 0.3;
uniform float seed = 0.0;
// Zusätzlicher Weg des Stroms (unter dem Zeiger): speed zu ändern risse die Phase.
uniform float drift = 0.0;
// Wandernder Regenbogen statt base/streak: im Paket kann alles stecken. hue = Versatz je Ampulle.
uniform bool rainbow = false;
uniform float hue = 0.0;
uniform bool clip_on = false;
uniform vec4 clip_plane = vec4(1.0, 0.0, 0.0, 1000.0);

varying vec3 local;
varying vec3 world_pos;

vec3 spectrum(float h) {
	return clamp(abs(fract(h + vec3(0.0, 0.6667, 0.3333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	local = VERTEX;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	if (clip_on && dot(world_pos, clip_plane.xyz) > clip_plane.w) {
		discard;
	}
	float along = local.y + 0.5;
	float across = local.x * 2.0;
	float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	vec2 at = vec2(across, along * stretch);
	float t = TIME;
	vec3 tone = base;
	vec3 bright = streak;
	if (rainbow) {
		tone = mix(vec3(0.1), spectrum(hue + along * 0.3 + t * 0.09), 0.9);
		bright = mix(tone, vec3(1.0), 0.4);
	}
	// Leeres Glas: dunkel, am Rand ein kühler Saum.
	vec3 color = vec3(0.018, 0.022, 0.032) + vec3(0.1, 0.12, 0.16) * pow(1.0 - facing, 2.0);
	if (along < fill) {
		vec2 flow = vec2(at.x * 1.5 + seed, at.y * 0.42 - t * speed + drift);
		flow.x += (noise(vec2(flow.y * 1.3, seed + t * 0.15)) - 0.5) * (0.6 + 1.3 * unrest);
		float n = noise(flow) * 0.65 + noise(flow * vec2(2.1, 1.7) + 7.0) * 0.35;
		vec3 liquid = mix(tone * mix(0.72, 0.5, unrest), tone, smoothstep(0.28, 0.5, n));
		liquid = mix(liquid, bright, smoothstep(0.54, 0.8, n) * 0.85);
		// Blasen steigen gegen den Strom.
		vec2 cell = vec2(at.x * 1.6 + seed, at.y * 1.6 + t * speed * 0.7 - drift * 0.7);
		vec2 id = floor(cell);
		vec2 spot = vec2(0.3) + 0.4 * vec2(hash(id + 3.0), hash(id + 9.0));
		float size = 0.05 + 0.1 * hash(id + 5.0);
		float bubble = step(0.66, hash(id)) * (1.0 - smoothstep(size * 0.7, size, length(fract(cell) - spot)));
		liquid = mix(liquid, mix(tone, vec3(1.0), 0.7), bubble * 0.8);
		// Der Spiegel einer Teilfüllung.
		liquid = mix(liquid, vec3(1.0), step(fill, 0.995) * smoothstep(0.1, 0.0, (fill - along) * stretch) * 0.7);
		float body = smoothstep(0.12, 0.5, facing);
		color = mix(color + tone * 0.12, liquid * mix(0.45, 1.0, smoothstep(0.2, 0.75, facing)), body) * gain;
	}
	float shine = smoothstep(0.075, 0.03, abs(across + 0.5)) * step(0.0, local.z)
		* smoothstep(0.05, 0.09, along) * smoothstep(0.95, 0.91, along);
	color += vec3(0.62) * shine * mix(0.45, 1.0, gain) * mix(0.35, 1.0, step(along, fill));
	// Unter der Bloom-Schwelle.
	ALBEDO = min(color, vec3(0.95));
}
