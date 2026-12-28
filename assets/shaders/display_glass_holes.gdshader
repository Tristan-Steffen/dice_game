shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;
// Der Grubenboden als GLAS über der Beute: das Bild der Anzeige wie display_skin_holes, aber
// helle Stellen decken, dunkle lassen die Beute durch. veil = Mindestdeckung (1 = undurchsichtig
// wie früher), gap_rect = offene Scheibe (Welt x0, z0, x1, z1), rim = Randlicht der Grube.

uniform sampler2D screen_texture : source_color, filter_linear_mipmap;
uniform vec4 display_map = vec4(0.0, 1.0, 0.0, 1.0);
uniform float emission_energy = 1.2;
uniform vec2 screen_px = vec2(1.0, 1.0);
uniform float veil = 1.0;
uniform float cover_gain = 1.15;
uniform vec4 gap_rect = vec4(0.0);
uniform vec3 gap_edge_color : source_color = vec3(0.55, 0.92, 1.0);
uniform vec4 well_rect = vec4(0.0);
uniform vec4 rim_color = vec4(1.0, 0.25, 0.3, 0.0);
uniform float oval_power = 4.0;  // Form der Mulde (DicePit.OPEN_POWER)
uniform float glint = 0.075;     // schräger Lichtreflex auf dem Glas, wandert mit der Kamera

const int MAX_PITS = 56;
uniform int pit_count = 0;
uniform int skip_slot = -1;
uniform vec4 pit_rects[MAX_PITS];
uniform float pit_radii[MAX_PITS];

varying vec3 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hole_distance(vec2 p, vec4 rect, float radius) {
	vec2 center = (rect.xy + rect.zw) * 0.5;
	vec2 half_size = (rect.zw - rect.xy) * 0.5 - vec2(radius);
	vec2 d = abs(p - center) - half_size;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0) - radius;
}

void fragment() {
	vec2 uv = vec2((world_position.z - display_map.x) / display_map.y,
		(display_map.z - world_position.x) / display_map.w);
	vec2 pixel = uv * screen_px;
	for (int i = 0; i < pit_count; i++) {
		if (i != skip_slot && pit_rects[i].z > pit_rects[i].x
				&& hole_distance(pixel, pit_rects[i], pit_radii[i]) < 0.0) {
			discard;
		}
	}
	vec3 c = texture(screen_texture, clamp(uv, vec2(0.0), vec2(1.0))).rgb * emission_energy;
	// Nur über der Mulde: Randlicht längs ihres Ovals und der Lichtreflex; der Rahmen bleibt dunkel.
	if (well_rect.z > well_rect.x) {
		vec2 mid = (well_rect.xy + well_rect.zw) * 0.5;
		vec2 span = (well_rect.zw - well_rect.xy) * 0.5;
		vec2 w = world_position.xz - mid;
		vec2 q = abs(w) / span;
		float rho = pow(pow(q.x, oval_power) + pow(q.y, oval_power), 1.0 / oval_power);
		float inside = 1.0 - smoothstep(0.985, 1.0, rho);
		c += rim_color.rgb * rim_color.a * smoothstep(0.8, 1.0, rho) * inside;
		float s = w.y + w.x * 0.55 + (CAMERA_POSITION_WORLD.z - mid.y) * 0.35;
		float band = smoothstep(-9.6, -9.0, s) * (1.0 - smoothstep(-6.4, -5.6, s))
			+ 0.6 * smoothstep(-4.9, -4.6, s) * (1.0 - smoothstep(-4.0, -3.7, s));
		c += vec3(0.75, 0.95, 1.0) * glint * band * inside * (0.35 + 0.65 * smoothstep(-0.8, 0.9, w.x / span.x)) * (1.0 - veil);
	}
	// Offene Scheibe: innen fort, an der Kante eine helle Glaskante.
	if (gap_rect.z > gap_rect.x && gap_rect.w > gap_rect.y) {
		vec2 w = world_position.xz;
		vec2 gc = (gap_rect.xy + gap_rect.zw) * 0.5;
		vec2 gh = (gap_rect.zw - gap_rect.xy) * 0.5;
		vec2 d = abs(w - gc) - gh;
		float dist = max(d.x, d.y);
		if (dist < 0.0) {
			discard;
		}
		c = mix(gap_edge_color * 1.4, c, smoothstep(0.0, 0.14, dist));
	}
	// Deckung = hellster Kanal: Schrift und Knöpfe bleiben satt, das Dunkle wird Glas.
	float cover = clamp(max(veil, max(c.r, max(c.g, c.b)) * cover_gain), 0.0, 1.0);
	ALBEDO = min(c / max(cover, 0.001), vec3(4.0));
	ALPHA = cover;
}
