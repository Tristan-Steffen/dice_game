shader_type spatial;
render_mode unshaded, cull_disabled;
// Metall und Lack der LEVEL-WAGEN (LevelWagonsBody): festes Schlüssellicht, Bürstung, unter dem Tisch dunkler.
uniform vec3 tint : source_color = vec3(0.16, 0.17, 0.27);
uniform float gloss = 0.5;
uniform float brush = 0.3;
uniform vec3 glow : source_color = vec3(0.0);
uniform float glow_power = 0.0;
uniform float depth_dark = 0.16;

varying vec3 local;
varying vec3 world;
void vertex() { local = VERTEX; world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	n = dot(n, v) < 0.0 ? -n : n;
	float key = clamp(dot(n, normalize(vec3(0.55, 0.75, -0.35))), 0.0, 1.0);
	vec3 h = normalize(normalize(vec3(0.55, 0.75, -0.35)) + v);
	float spec = pow(clamp(dot(n, h), 0.0, 1.0), mix(8.0, 60.0, gloss));
	float grain = fract(sin(floor(length(local.xz) * 46.0) * 12.9898) * 43758.5) - 0.5;
	vec3 c = tint * (0.32 + 0.62 * key + 0.22 * clamp(n.y, 0.0, 1.0)) * (1.0 + grain * 0.16 * brush);
	c += (tint * 0.5 + 0.12) * spec * gloss + tint * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 3.0) * 0.5;
	c *= exp(min(world.y, 0.0) * depth_dark);
	ALBEDO = c + glow * glow_power;

}
