shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
// Der Schein der FUGE auf der Tischplatte. UV.x: Feld längs, UV.y: 0 an der Wand, 1 am Rand.
uniform vec3 seam_tint : source_color = vec3(0.1, 0.75, 1.0);
uniform float seam_level = 1.0;
uniform float power = 0.75;
uniform float bays = 30.0;

void fragment() {
	float fall = exp(-UV.y * 3.4) * (1.0 - UV.y);
	// An der Jukebox läuft er aus.
	float ends = smoothstep(0.0, 0.25, UV.x) * (1.0 - smoothstep(bays - 0.25, bays, UV.x));
	ALBEDO = seam_tint * fall * ends * power * seam_level;
}
