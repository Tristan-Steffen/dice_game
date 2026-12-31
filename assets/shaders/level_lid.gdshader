shader_type spatial;
render_mode unshaded, cull_disabled;
// Der DECKEL des LEVEL-SCHACHTS: eine Blende aus acht Lamellen. Ganz zu geht sie ins Bild der Anzeige über (Abbildung wie
// display_skin), darum sieht man nicht, wann das Loch schließt.

uniform sampler2D screen_texture : source_color, filter_linear_mipmap;
uniform vec4 display_map = vec4(0.0, 1.0, 0.0, 1.0);
uniform float emission_energy = 1.2;
uniform float shut = 0.0;  // 0 offen, 1 zu
uniform float reach = 6.9;

const float BLADES = 8.0;

varying vec3 local;
varying vec3 world_position;

void vertex() {
	local = VERTEX;
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float close = clamp(shut / 0.8, 0.0, 1.0);
	float angle = atan(local.z, local.x) - close * 1.1;
	float r = length(local.xz);
	float blade = fract(angle / TAU * BLADES);
	float along = r * cos((blade - 0.5) * TAU / BLADES);
	float gap = reach * (1.0 - close) - 0.02;
	if (along < gap) {
		discard;
	}
	vec3 c = vec3(0.085, 0.090, 0.170) * (0.75 + 0.5 * blade);
	c += vec3(0.10, 0.11, 0.20) * (1.0 - smoothstep(0.02, 0.06, min(blade, 1.0 - blade) * r));
	c += vec3(0.20, 0.85, 1.0) * (1.0 - smoothstep(0.03, 0.12, along - gap)) * 0.9 * (1.0 - close * 0.6);
	vec2 uv = vec2((world_position.z - display_map.x) / display_map.y, (display_map.z - world_position.x) / display_map.w);
	vec3 shown = texture(screen_texture, clamp(uv, vec2(0.0), vec2(1.0))).rgb * emission_energy;
	ALBEDO = mix(c, shown, smoothstep(0.8, 1.0, shut));
}
