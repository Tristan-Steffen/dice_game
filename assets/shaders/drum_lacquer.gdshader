shader_type spatial;
render_mode unshaded;

// Klavierlack der Walze: der Tisch beleuchtet nichts - ein festes Schlüssellicht gibt
// Glanzpunkt und Fresnel-Kante, die Fläche bleibt tiefschwarz.
uniform vec3 base : source_color = vec3(0.014, 0.014, 0.018);
uniform vec3 sheen : source_color = vec3(0.72, 0.78, 0.9);
uniform float gloss = 0.7;
uniform float rim = 0.22;

varying vec3 world_normal;

void vertex() {
	world_normal = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 key = normalize((VIEW_MATRIX * vec4(normalize(vec3(0.5, 0.8, -0.35)), 0.0)).xyz);
	vec3 h = normalize(key + VIEW);
	float spec = pow(clamp(dot(n, h), 0.0, 1.0), 90.0);
	float soft = pow(clamp(dot(n, h), 0.0, 1.0), 12.0);
	float fres = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 4.0);
	float up = normalize(world_normal).y * 0.5 + 0.5;
	vec3 color = base * (0.6 + 0.8 * up);
	color += sheen * (spec * gloss + soft * 0.035 + fres * rim);
	ALBEDO = color;
}
