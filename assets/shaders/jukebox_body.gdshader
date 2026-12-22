shader_type spatial;
render_mode unshaded, cull_disabled;
// Der Körper der KATHEDRALE: wie table_body, dazu das Licht ihrer eigenen Lampen und für
// Metall ein gemaltes Studio. Leder und Lack gehen nahtlos in die Wanne über.
#include "res://assets/shaders/pack_goods.gdshaderinc"
#include "res://assets/shaders/jukebox_light.gdshaderinc"

uniform vec3 tint : source_color = vec3(0.5);
uniform float gloss = 0.25;
// 0 glatt, 1 Apsis-Wand, 2 gestepptes Leder, 3 Metall, 4 Bühnenboden, 5 Lampe, 6 Taste.
uniform int style = 0;
uniform float power = 1.0;
// Lampe: Anteil von Baß, Mitten, Höhen.
uniform vec3 beat = vec3(0.0);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	if (dot(n, VIEW) < 0.0) {
		n = -n;
	}
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	if (style == 4 && nw.y > 0.3) {
		nw = vec3(0.0, 1.0, 0.0);
	}
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float facing = max(dot(nw, v), 0.0);
	vec3 col;
	if (style == 5) {
		// Neon: heißer Kern, farbiger Mantel.
		vec3 hot = mix(tint, vec3(1.0), 0.55);
		float swing = 0.86 + dot(beat, stage.yzw);
		col = mix(tint, hot, pow(facing, 3.0)) * power * swing * mix(0.3, 1.0, stage.x);
	} else if (style == 6) {
		col = tint * power;
	} else if (style == 1) {
		vec3 q = wpos - ring_at;
		float turn = wall_turn(q.xz);
		vec2 radial = normalize(q.xz);
		vec3 inward = vec3(-radial.x, 0.0, -radial.y);
		vec3 along = vec3(-radial.y, 0.0, radial.x);
		// Zwei Pyramiden je Feld, an den Leisten ausgerichtet.
		float tile = BAY * APSE_R * 0.5;
		vec2 f = fract(vec2(turn / BAY * 2.0, q.y / tile)) - 0.5;
		vec3 lean = abs(f.x) > abs(f.y) ? along * sign(f.x) : vec3(0.0, sign(f.y), 0.0);
		vec3 fn = normalize(inward + lean * 0.75);
		float ridge = smoothstep(0.0, 0.06, abs(abs(f.x) - abs(f.y)));
		col = tint * (0.35 + 0.65 * max(dot(fn, normalize(vec3(-0.35, 0.8, -0.45))), 0.0));
		// Die Leisten streifen die Wand: hell daneben, dunkel in Feldmitte.
		float side = fract(turn / BAY + 0.5) - 0.5;
		float off = abs(side) * BAY * APSE_R;
		float graze = max(dot(fn, normalize(-along * sign(side) + inward * 0.6)), 0.0);
		float high = 1.0 - 0.75 * smoothstep(4.0, 19.0, q.y);
		vec3 light = AMBER * (0.9 + 0.7 * stage.z) * graze * 1.1 / (off * off * 2.2 + 0.28) * high * stage.x;
		light += stage_light(wpos + inward * 0.4, fn);
		// Die Rosette strahlt auf das Mauerwerk um sich.
		float halo = length(vec2(turn * APSE_R, q.y - rose_height)) / rose_radius;
		light += mix(song_tint, vec3(1.0, 0.4, 0.5), 0.4) * 5.0 * exp(-max(halo - 1.0, 0.0) * 2.6) * stage.x;
		col = (col + tint * light) * mix(1.25, 1.0, ridge);
		col *= smoothstep(-0.3, 1.6, q.y) * 0.6 + 0.4;
	} else {
		vec3 l = normalize(vec3(-0.35, 0.8, -0.45));
		vec3 base = tint;
		float shade = 0.3 + 0.7 * max(dot(nw, l), 0.0);
		if (style == 2) {
			vec2 d = 0.5 - abs(fract(vec2(wpos.x + wpos.z, wpos.x - wpos.z) / 3.4) - 0.5);
			shade *= 0.5 + 0.75 * sqrt(d.x * d.y * 4.0);
			// Auf senkrechtem Leder zöge sich die Niete zum Streifen.
			if (d.x < 0.07 && d.y < 0.07 && abs(nw.y) > 0.4) {
				base = vec3(0.86, 0.64, 0.24);
			}
		}
		vec3 light = stage_light(wpos, nw);
		vec3 r = reflect(-v, nw);
		if (style == 3) {
			vec3 mirror = studio(r) * 1.15 + apse_mirror(wpos, r, 1.6) * 0.45;
			vec3 sum = mirror + light * 0.45 + vec3(0.25) * pow(1.0 - facing, 4.0);
			// Messing wird im Dunkeln braun, nicht oliv.
			float warm = step(tint.b * 2.0, tint.r);
			sum *= mix(vec3(1.0), mix(vec3(1.0, 0.7, 0.5), vec3(1.0), smoothstep(0.1, 0.9, sum.g)), warm);
			col = tint * sum;
		} else {
			col = base * (shade + light * 1.6);
			col += gloss * 0.4 * pow(max(dot(nw, normalize(l + v)), 0.0), 40.0);
			col += gloss * 0.2 * pow(1.0 - facing, 3.0);
			if (style == 4) {
				float fresnel = 0.16 + 0.6 * pow(1.0 - facing, 3.0);
				col += apse_mirror(wpos, r, 0.9) * fresnel * 1.5;
				vec3 q = wpos - ring_at;
				// Der Teller steht als Lichtring im Lack.
				float pool = length(q.xz);
				col += CYAN * 0.1 * stage.x * exp(-pow((pool - 3.4) / 1.6, 2.0));
			}
		}
	}
	// Unter der Tischkante verliert sich der Körper im Dunkel.
	ALBEDO = col * (0.25 + 0.75 * smoothstep(-55.0, -1.0, min(wpos.y, 0.0)));
}
