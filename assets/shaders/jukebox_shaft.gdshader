shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
// Der LICHTSCHACHT von der Rosette auf die laufende Platte. UV: rundum, längs (0 = Rosette).
uniform vec3 song_tint : source_color = vec3(0.05, 0.85, 1.0);
uniform float level = 0.0;
uniform float spin = 0.0;

void fragment() {
	float soft = pow(abs(dot(normalize(NORMAL), VIEW)), 1.4);
	float rays = 0.55 + 0.3 * sin(UV.x * TAU * 6.0 - spin * 6.0) + 0.15 * sin(UV.x * TAU * 17.0 + spin * 4.0);
	float along = mix(1.0, 0.55, UV.y) * smoothstep(1.0, 0.93, UV.y) * mix(0.12, 1.0, smoothstep(0.02, 0.4, UV.y));
	ALBEDO = song_tint * soft * rays * along * level;
}
