shader_type spatial;
render_mode unshaded, cull_back;

// Haut des RIEGELS: Eigenlicht, optional mit festem Schlüssellicht (Platine, Deckel). Der Teil,
// der im Leser oder im Lager-Schlitz steckt, schneidet sich an clip_plane ab (Welt).
uniform vec3 base : source_color = vec3(0.1);
uniform bool shaded = false;
uniform bool clip_on = false;
uniform vec4 clip_plane = vec4(1.0, 0.0, 0.0, 1000.0);

varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	if (clip_on && dot(world_pos, clip_plane.xyz) > clip_plane.w) {
		discard;
	}
	vec3 color = base;
	if (shaded) {
		vec3 n = normalize(world_normal);
		vec3 key = normalize(vec3(0.55, 0.7, -0.4));
		float lit = clamp(dot(n, key) * 0.5 + 0.5, 0.0, 1.0);
		color = base * (0.55 + 0.7 * lit);
	}
	// Unter der Bloom-Schwelle.
	ALBEDO = min(color, vec3(0.95));
}
