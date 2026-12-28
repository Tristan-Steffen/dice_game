shader_type canvas_item;

// Das Feld einer Essenz an der Paket-Öffnung: ihr Licht strömt in einem Muster, das zu ihr gehört
// (turn, grain, swirl), damit auch zwei helle Gase verschieden aussehen.
uniform vec4 base : source_color = vec4(1.0);
uniform vec4 streak : source_color = vec4(1.0);
uniform float turn = 0.0;
uniform float grain = 2.0;
uniform float swirl = 0.5;
uniform float speed = 0.2;

float hash(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1030));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 at = UV - 0.5;
	vec2 dir = vec2(cos(turn), sin(turn));
	vec2 p = vec2(dot(at, dir), dot(at, vec2(-dir.y, dir.x))) * grain + 40.0;
	p.x += TIME * speed;
	p += swirl * (vec2(noise(p * 1.3 + TIME * 0.1), noise(p * 1.3 + 17.0)) - 0.5) * 2.0;
	float n = noise(p * vec2(0.8, 2.4)) * 0.65 + noise(p * vec2(1.7, 5.0) + 7.0) * 0.35;
	vec3 color = mix(base.rgb * 0.1, base.rgb * 0.6, smoothstep(0.3, 0.62, n));
	color = mix(color, streak.rgb, smoothstep(0.62, 0.86, n) * 0.6);
	// Zur Mitte dunkler: dort steht das Zeichen.
	color *= mix(0.4, 1.0, smoothstep(0.12, 0.55, length(at)));
	COLOR.rgb = color;
}
