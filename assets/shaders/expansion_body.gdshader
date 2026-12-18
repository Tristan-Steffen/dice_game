shader_type spatial;
render_mode unshaded, cull_back;

// Expansions, Patch-Kacheln und Deckel: Grundfarbe aus der Vertexfarbe, Werkstoff aus UV.x
// (0,05–0,45 Lack nach Rauheit, 0,55–0,85 Metall nach Rauheit, 0,9 Betriebslicht, 0,95 Eigenlicht,
// 0,98 Overflow-Segment mit Nummer in UV.y * 32). Der Tisch beleuchtet nichts: festes Studio-Licht.
uniform float lamp = 0.0;
uniform float flash = 0.0;
uniform float glow = 1.0;
uniform int segments = 0;
uniform float segment_gain = 1.0;
// Deckel-Klappen gleiten längs UV2 (Weltmaß) hinaus und tauchen unter den Tisch.
uniform float open = 0.0;
// Splitter lösen sich gerastert auf, ohne Sortier-Ärger durchsichtiger Flächen.
uniform float fade = 1.0;
uniform float dim = 1.0;
// Nur der Sockel samt Anschluß: die fünf flachen Betten (Modell-Maß, Sockel-Inkreis 1) fallen weg.
uniform bool core_only = false;

varying vec3 world_pos;
varying vec3 world_normal;
varying vec3 local_pos;

void vertex() {
	if (open > 0.0) {
		VERTEX.xz += UV2 * open;
		VERTEX.y -= smoothstep(0.55, 1.0, open) * 0.4;
	}
	local_pos = VERTEX;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

bool in_bed(vec3 p) {
	if (p.y > 0.06) {
		return false;
	}
	float best = -1.0;
	int face = 0;
	for (int k = 0; k < 6; k++) {
		float a = radians(30.0 + 60.0 * float(k));
		float d = p.x * sin(a) + p.z * cos(a);
		if (d > best) {
			best = d;
			face = k;
		}
	}
	// Seite 1 (Bild-oben) trägt den Anschluß.
	return best > 1.02 && face != 1;
}

void fragment() {
	if (core_only && in_bed(local_pos)) {
		discard;
	}
	if (fade < 0.999 && hash(floor(FRAGCOORD.xy)) > fade) {
		discard;
	}
	vec3 albedo = COLOR.rgb;
	float code = UV.x;
	vec3 color;
	if (code > 0.965) {
		int id = int(round(UV.y * 32.0));
		bool lit = id > 0 && ((segments >> (id - 1)) & 1) == 1;
		color = lit ? albedo * (1.6 + 2.0 * flash) * segment_gain : albedo * 0.07 + vec3(0.012, 0.004, 0.004);
	} else if (code > 0.925) {
		color = albedo * glow;
	} else if (code > 0.875) {
		float level = lamp + flash;
		color = mix(vec3(0.03, 0.045, 0.03), albedo * (0.9 + 1.4 * flash), clamp(level, 0.0, 1.0));
	} else {
		bool metal = code > 0.5;
		float rough = clamp(metal ? (code - 0.55) / 0.3 : (code - 0.05) / 0.4, 0.04, 1.0);
		vec3 n = normalize(world_normal);
		if (!FRONT_FACING) {
			n = -n;
		}
		vec3 v = normalize(INV_VIEW_MATRIX[3].xyz - world_pos);
		vec3 key = normalize(vec3(-0.35, 0.85, -0.4));
		float fill = max(dot(n, normalize(vec3(-1.0, 0.25, 0.3))), 0.0);
		float ndl = max(dot(n, key), 0.0);
		float hemi = 0.5 + 0.5 * n.y;
		vec3 r = reflect(-v, n);
		float sky = 0.03 + 0.5 * smoothstep(0.2, 0.95, r.y);
		float spread = mix(260.0, 5.0, rough);
		float box = pow(max(dot(r, key), 0.0), spread) * mix(2.4, 0.35, rough);
		float fres = pow(1.0 - max(dot(n, v), 0.0), 5.0);
		if (metal) {
			color = albedo * (0.22 + 0.6 * ndl + 0.3 * fill + sky * (0.9 - 0.3 * rough)) + albedo * box * 2.0;
		} else {
			color = albedo * (0.45 * hemi + 1.5 * ndl + 0.7 * fill + 0.15);
			color += vec3(0.05 + 0.6 * fres) * (sky * 0.6 + box) * (1.0 - 0.7 * rough);
		}
	}
	ALBEDO = color * dim;
}
