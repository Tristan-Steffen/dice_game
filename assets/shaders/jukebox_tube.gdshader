shader_type spatial;
render_mode unshaded, cull_back;
// Eine BLASENRÖHRE: leuchtende Flüssigkeit im Glas, die Blasen steigen von allein.
uniform vec3 low_tint : source_color = vec3(1.0, 0.08, 0.55);
uniform vec3 high_tint : source_color = vec3(1.0, 0.66, 0.24);
uniform vec4 stage = vec4(1.0, 0.0, 0.0, 0.0);
uniform float radius = 0.34;
uniform float height = 5.0;
uniform float seed = 0.0;

varying float up;

float hash(float n) {
	return fract(sin(n * 91.345 + seed * 17.13) * 47453.5453);
}

void vertex() {
	up = VERTEX.y + height * 0.5;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float s = clamp(n.x, -1.0, 1.0);
	float facing = max(dot(n, VIEW), 0.0);
	float share = up / height;
	vec3 tint = mix(low_tint, high_tint, smoothstep(0.1, 0.9, share + 0.12 * sin(TIME * 0.4 + seed * 2.0)));
	vec3 col = tint * (0.1 + 0.3 * facing * facing) * (0.8 + 0.7 * stage.z);
	col += tint * 0.5 * exp(-up * 1.6);
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float cell = 0.95 + fi * 0.35;
		float y = up - TIME * (0.55 + fi * 0.28) + hash(fi) * 7.0;
		float id = floor(y / cell);
		float size = mix(0.07, 0.17, hash(id + fi * 31.0)) * (1.0 - fi * 0.18);
		vec2 at = vec2((hash(id * 1.7 + fi) - 0.5) * (radius - size) * 1.7 + 0.03 * sin(TIME * 2.0 + id), 0.5 * cell);
		vec2 d = vec2(s * radius, mod(y, cell)) - at;
		float b = length(d) / size;
		float aa = fwidth(b);
		float body = 1.0 - smoothstep(1.0 - aa, 1.0 + aa, b);
		float shell = smoothstep(0.45, 1.0, b);
		float spark = 1.0 - smoothstep(0.1, 0.38, length(d / size - vec2(-0.32, 0.36)));
		vec3 bubble = mix(tint, vec3(1.0, 0.92, 0.85), 0.3) * (0.45 + 0.9 * shell) + vec3(1.0) * spark;
		col = mix(col, bubble * (0.85 + 0.6 * stage.z), body);
	}
	// Das Glas: dunkler Rand, zwei Lichtkanten.
	col *= smoothstep(0.0, 0.5, facing);
	col += vec3(0.75, 0.8, 0.9) * (0.5 * smoothstep(0.1, 0.0, abs(s + 0.56)) + 0.18 * smoothstep(0.05, 0.0, abs(s - 0.7)));
	ALBEDO = col * mix(0.35, 1.0, stage.x);
}
