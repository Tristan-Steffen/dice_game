shader_type spatial;
render_mode unshaded, cull_disabled;
// Der Ringboden eines Stockwerks mit seinen 50 Fassungen (LevelShaftBody).

uniform float dark = 0.0;
uniform float brass = 0.0;
uniform float glow = 0.0;
uniform float open = 1.0;
uniform float full = 0.0;
uniform float r_in = 4.40;
uniform float r_out = 6.72;
uniform vec2 rings = vec2(6.10, 5.06);
uniform vec2 counts = vec2(28.0, 22.0);

varying vec3 local;

void vertex() {
	local = VERTEX;
}

float socket(float angle, float r, float count, float middle) {
	float wide = TAU / count;
	vec2 b = abs(vec2((fract(angle / wide) - 0.5) * wide * middle, r - middle)) - vec2(0.50, 0.39);
	float s = length(max(b, vec2(0.0))) + min(max(b.x, b.y), 0.0) - 0.08;
	return 1.0 - smoothstep(0.02, 0.05, abs(s));
}

void fragment() {
	float r = length(local.xz);
	float angle = atan(local.z, local.x);
	angle += angle < 0.0 ? TAU : 0.0;
	float lip = mix(r_out, r_in, open);
	if (r < lip) {
		discard;
	}
	float up = step(0.5, abs(normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz).y));
	vec3 c = vec3(0.055, 0.060, 0.115) * (0.8 + 0.5 * smoothstep(r_in, r_out, r));
	c += up * max(socket(angle, r, counts.x, rings.x), socket(angle, r, counts.y, rings.y)) * vec3(0.045, 0.060, 0.110) * (1.0 - full);  // leer nur geahnt: voll soll auffallen
	vec3 line = mix(vec3(0.20, 0.85, 1.0), vec3(1.0, 0.66, 0.24), brass);
	float edge = max(1.0 - smoothstep(0.05, 0.12, abs(r - lip - 0.07)), (1.0 - up) * 0.8);
	c += line * edge * (0.10 + 0.35 * full + 1.6 * glow) + line * glow * 0.35;
	ALBEDO = c * (1.0 - 0.50 * dark);
}
