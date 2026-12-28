shader_type spatial;
render_mode unshaded, cull_back;

// Haut eines ROHLINGS: mattes Metall mit festem Schlüssellicht und blasser Kante; tint/energy lassen ihn in einer
// Seltenheit glühen, über 1 blüht er.
uniform vec3 tint : source_color = vec3(1.0);
uniform float energy = 0.0;

varying vec3 wn;
varying vec3 wp;

void vertex() {
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(wn);
	vec3 v = normalize(CAMERA_POSITION_WORLD - wp);
	float lit = 0.38 + 0.62 * clamp(dot(n, normalize(vec3(-0.35, 0.85, -0.4))), 0.0, 1.0);
	float rim = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 2.5);
	vec3 base = COLOR.rgb * lit + vec3(0.30, 0.33, 0.40) * rim * 0.45;
	float on = clamp(energy, 0.0, 1.0);
	vec3 hot = tint * (0.25 + 0.6 * lit + 0.5 * rim);
	ALBEDO = mix(base, hot * (0.55 + COLOR.g * 0.9), on * 0.88) + mix(tint, vec3(1.0), 0.35) * max(energy - 1.0, 0.0);
}
