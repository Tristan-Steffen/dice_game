shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

// Lichthof unter einem Rohling: ein weicher Schein und eine Welle, die je Schlag nach außen läuft.
uniform vec3 tint : source_color = vec3(1.0);
uniform float glow = 0.0;
uniform float wave = 1.0;

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float edge = 1.0 - smoothstep(0.75, 1.0, r);
	float core = pow(max(1.0 - r, 0.0), 1.8) * glow;
	float ring = exp(-pow((r - wave) * 9.0, 2.0)) * (1.0 - wave);
	ALBEDO = tint * (core + ring * 1.1) * edge;
}
