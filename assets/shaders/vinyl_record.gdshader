shader_type spatial;
// Die Schallplatte der Jukebox: unbeleuchtet wie der Tischkörper, das Licht ist gerechnet.
// Feine Rillen mit Glanzkeil (Kajiya-Kay längs der Rille), Lauf-Lücken, Rand, Etikett mit Cover.
render_mode unshaded, cull_back;
#include "res://assets/shaders/jukebox_light.gdshaderinc"

uniform sampler2D cover : source_color, filter_linear_mipmap;
uniform bool has_cover = false;
uniform vec4 label_color : source_color = vec4(0.2, 0.8, 1.0, 1.0);
uniform float radius = 0.6;
uniform float label_share = 0.36;
uniform float level = 1.0;
// 1 = im Lichtschacht der Rosette.
uniform float spot = 0.0;

varying vec3 local_pos;
varying vec3 local_normal;
varying vec3 world_tangent;
varying vec3 world_normal;
varying vec3 wpos;

void vertex() {
	local_pos = VERTEX;
	local_normal = NORMAL;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 t = normalize(vec3(-VERTEX.z, 0.0, VERTEX.x) + vec3(1e-5, 0.0, 0.0));
	world_tangent = normalize((MODEL_MATRIX * vec4(t, 0.0)).xyz);
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 view = normalize((INV_VIEW_MATRIX * vec4(-VERTEX, 0.0)).xyz);
	vec3 light_dir = normalize(vec3(0.3, 1.0, 0.45));
	vec3 h = normalize(view + light_dir);
	float r = length(local_pos.xz) / radius;
	vec3 col;
	if (abs(local_normal.y) < 0.5) {
		// Die Kante: schwarz mit schmalem Glanz.
		float rim = pow(max(dot(world_normal, h), 0.0), 12.0);
		col = vec3(0.012) + vec3(0.18) * rim + label_color.rgb * 0.1;
		col += stage_light(wpos, world_normal) * 0.06;
	} else if (r < label_share) {
		vec2 uv = local_pos.xz / (radius * label_share * 2.0) + 0.5;
		uv.x = local_normal.y > 0.0 ? uv.x : 1.0 - uv.x;
		vec3 art = has_cover ? texture(cover, uv).rgb : label_color.rgb * 0.85;
		float ring = smoothstep(label_share - 0.035, label_share - 0.02, r);
		col = mix(art, label_color.rgb, ring);
		col = mix(col, vec3(0.0), 1.0 - smoothstep(0.03, 0.045, r));
		col *= level * (0.85 + 0.4 * spot * stage.x);
	} else {
		// Rillen: Glanz längs der Rille, gebrochen von feinen Ringen und den Lauf-Lücken.
		float th = dot(world_tangent, h);
		float sheen = pow(sqrt(max(1.0 - th * th, 0.0)), 90.0);
		// Feine Rillen nur, wo der Bildpunkt sie auflöst - sonst Moiré.
		float f = r * 900.0;
		float fine = mix(0.75 + 0.25 * sin(f), 0.75, smoothstep(0.25, 0.9, fwidth(f) / 6.2832));
		float gaps = 1.0;
		for (int i = 0; i < 4; i++) {
			float at = mix(0.48, 0.9, float(i) / 3.0);
			gaps -= 0.7 * (1.0 - smoothstep(0.0, 0.006, abs(r - at)));
		}
		float lead = smoothstep(0.965, 0.975, r);
		float run = 1.0 - smoothstep(label_share + 0.03, label_share + 0.045, r);
		float groove = gaps * (1.0 - lead) * (1.0 - run);
		col = vec3(0.016, 0.016, 0.02);
		col += vec3(0.34, 0.35, 0.4) * sheen * fine * groove;
		col += vec3(0.08) * sheen * (lead + run);
		// Leisten und Rosette im Lack, längs der Rille verwischt; dazu der Saum in der Songfarbe.
		vec3 back = reflect(-view, world_normal);
		col += apse_mirror(wpos, back, 1.2) * (0.05 + 0.3 * pow(1.0 - abs(dot(view, world_normal)), 3.0)) * fine * (0.5 + 0.5 * groove);
		float beam = pow(sqrt(max(1.0 - pow(dot(world_tangent, normalize(view + normalize(vec3(0.5, 0.75, 0.5)))), 2.0), 0.0)), 70.0);
		col += song_tint * spot * stage.x * (0.012 + 0.28 * beam) * fine * groove;
		col += label_color.rgb * 0.55 * level * (1.0 - smoothstep(0.004, 0.016, abs(r - 0.985)));
	}
	ALBEDO = col;
}
