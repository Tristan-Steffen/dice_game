shader_type spatial;
render_mode unshaded, cull_front;
// Die Wand des LEVEL-SCHACHTS: Spanten und Lichtleisten, die mit den Stockwerken sinken (drop), nach unten ins Dunkle.

uniform float glow = 0.0;
uniform float drop = 0.0;

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float deep = -local.y;
	float rail = abs(fract((atan(local.z, local.x) / TAU + 0.5) * 10.0) - 0.5) * 2.0;
	float led = smoothstep(0.955, 0.985, rail);
	float beam_at = abs(fract((deep - drop - 0.6) / 2.7 + 0.5) - 0.5) * 2.7;
	vec3 c = vec3(0.090, 0.099, 0.189) * (0.8 + 0.4 * (1.0 - rail));
	c = mix(c, vec3(0.13, 0.14, 0.25), 1.0 - smoothstep(0.10, 0.14, beam_at));
	c += (1.0 - smoothstep(0.03, 0.12, abs(beam_at - 0.16))) * vec3(0.05, 0.22, 0.34);
	c += led * vec3(0.12, 0.55, 0.75) * (0.8 + 1.6 * glow);
	ALBEDO = c * exp(-max(deep - 3.0, 0.0) * 0.095) + vec3(0.05, 0.16, 0.30) * exp(-deep * 0.9);
}
