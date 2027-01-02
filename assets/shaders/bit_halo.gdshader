shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
// Der Schein um eine Lampe oder ein Bit. INSTANCE_CUSTOM.x: Licht, COLOR: Farbe.

varying vec3 glow;

void vertex() {
	glow = COLOR.rgb * INSTANCE_CUSTOM.x;
}

void fragment() {
	float d = clamp(1.0 - length(UV * 2.0 - 1.0), 0.0, 1.0);
	ALBEDO = glow * d * d * 0.34;
}
