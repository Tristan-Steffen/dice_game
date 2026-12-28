shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

// Die Scheibe über der Wanne: fast klar, zwei schräge Glanzstreifen, eine helle Kante.
uniform vec2 size = vec2(3.0, 18.0);
uniform vec3 tint : source_color = vec3(0.6, 0.82, 1.0);

varying vec2 at;

void vertex() {
	at = VERTEX.xz;
}

void fragment() {
	float s = fract((at.y + at.x * 0.7) / 9.3 + 0.13);
	float streak = smoothstep(0.0, 0.02, s) * (1.0 - smoothstep(0.10, 0.12, s))
		+ 0.6 * smoothstep(0.15, 0.16, s) * (1.0 - smoothstep(0.18, 0.19, s));
	vec2 e = size * 0.5 - abs(at);
	float rim = 1.0 - smoothstep(0.02, 0.10, min(e.x, e.y));
	ALBEDO = tint * (0.008 + streak * 0.03 + rim * 0.22);
}
