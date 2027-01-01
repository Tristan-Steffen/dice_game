shader_type spatial;
render_mode unshaded, cull_disabled;
// Der Kragen des LEVEL-SCHACHTS: cyanfarbener Stahl, damit er von den Wagen absticht; seal schließt von oben nach beiden Seiten einen Messingring.

uniform float seal = 0.0;
uniform float glow = 0.0;
uniform float line_at = 6.80;

varying vec3 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec3 world_n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float turn = fract(atan(local.z, local.x) / TAU + 1.0);
	float key = clamp(dot(world_n, normalize(vec3(0.6, 0.75, -0.35))), 0.0, 1.0);
	float sweep = 0.5 + 0.5 * sin(turn * TAU * 2.0 + 0.8);
	vec3 metal = mix(vec3(0.17, 0.33, 0.44), vec3(0.98, 0.66, 0.26), smoothstep(0.0, 0.03, seal * 1.04 - min(turn, 1.0 - turn) * 2.0));
	vec3 c = metal * (0.35 + 0.65 * key) * (0.85 + 0.15 * sweep);
	c += vec3(0.25, 0.85, 1.0) * (1.0 - smoothstep(0.02, 0.07, abs(length(local.xz) - line_at))) * (0.25 + 2.0 * glow);
	ALBEDO = c;
}
