shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Ein Lichtfall zwischen zwei Platten: UV.x quer, UV.y von oben nach unten. front = so weit ist das Licht gefallen.

uniform float front = 0.0;
uniform float glow = 0.0;
uniform float shade = 0.0;
uniform float wide = 3.0;

const vec3 REST_TOP = vec3(0.034, 0.090, 0.118);
const vec3 REST_LOW = vec3(0.014, 0.040, 0.056);
const vec3 REST_LINE = vec3(0.072, 0.190, 0.240);
const vec3 LIT_TOP = vec3(1.05, 0.72, 0.09);
const vec3 LIT_LOW = vec3(0.90, 0.46, 0.02);
const vec3 LIT_LINE = vec3(1.50, 1.32, 0.66);

void fragment() {
	float u = (UV.x - 0.1) / 0.16;
	float d = abs(fract(u) - 0.5) * 0.16 * wide;
	float aa = fwidth(UV.x) * wide;
	float line = (1.0 - smoothstep(0.03, 0.03 + max(aa, 0.006), d)) * step(0.1, UV.x) * step(UV.x, 0.9);
	vec3 rest = mix(mix(REST_TOP, REST_LOW, UV.y), REST_LINE, line) * (1.0 - 0.4 * shade);
	vec3 lit = mix(mix(LIT_TOP, LIT_LOW, UV.y), LIT_LINE, line);
	float reach = front * 1.15;
	float on = glow * (1.0 - smoothstep(reach - 0.15, reach, UV.y));
	float head = glow * (1.0 - smoothstep(0.0, 0.16, abs(UV.y - reach + 0.1))) * step(front, 0.999) * step(0.001, front);
	ALBEDO = mix(rest, lit, on) + LIT_LINE * head * 0.5;
}
