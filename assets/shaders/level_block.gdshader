shader_type spatial;
render_mode unshaded;
// Ein LEVEL-Block (LevelShaftBody): heller Rand, tiefer Kern, festes Schlüssellicht.
// INSTANCE_CUSTOM: x = Glut, y = Dunkel (Tiefe im Schacht).

uniform vec2 half_size = vec2(0.45, 0.56);

varying vec3 tint;
varying vec2 state;
varying vec3 local;

void vertex() {
	tint = COLOR.rgb;
	state = INSTANCE_CUSTOM.xy;
	local = VERTEX;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 world_n = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float up = clamp(world_n.y, 0.0, 1.0);
	float key = clamp(dot(world_n, normalize(vec3(0.55, 0.75, -0.35))), 0.0, 1.0);
	float rim = pow(1.0 - clamp(dot(n, normalize(VIEW)), 0.0, 1.0), 2.5);
	vec2 q = abs(local.xz) / half_size;
	float edge = smoothstep(0.55, 0.98, max(q.x, q.y));
	vec3 c = tint * (0.30 + 0.34 * key + 0.30 * up);
	c = mix(c, tint * 1.12 + 0.10, edge * up * 0.62);
	c += tint * rim * 0.35 + pow(key, 14.0) * 0.30;
	c = mix(c, vec3(1.0), state.x * 0.75) * (1.0 + state.x * 0.8);
	float dark = clamp(state.y, 0.0, 1.0);
	ALBEDO = mix(c, c * vec3(0.55, 0.72, 1.0), dark) * (1.0 - 0.80 * dark);
}
