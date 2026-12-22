// Das gemalte Licht der KATHEDRALE: Leisten, Rosette, Teller und Bogen als gerechnete Quellen.
// Alle Lagen in Welt; +X ist Bild-oben, +Z Bild-rechts, die Apsis liegt auf der Diagonale.
const float APSE_R = 8.82;
const float BAY = 0.244346;          // 14 Grad zwischen zwei Leisten
const float BAY_END = 1.62;          // hier endet die Apsis-Wand
const vec3 AMBER = vec3(1.0, 0.5, 0.14);
const vec3 CYAN = vec3(0.02, 0.62, 1.0);
const vec2 BACK = vec2(0.70710678);
const vec2 ACROSS = vec2(-0.70710678, 0.70710678);
const int ARCH_POINTS = 17;

uniform vec3 ring_at = vec3(0.0);    // Ringmitte auf dem Tisch
uniform float rose_height = 14.4;
uniform float rose_radius = 3.6;
uniform vec3 song_tint : source_color = vec3(0.05, 0.85, 1.0);
uniform vec4 stage = vec4(1.0, 0.0, 0.0, 0.0);  // Bühne 0..1, Baß, Mitten, Höhen
uniform vec3 arch[ARCH_POINTS];

float wall_turn(vec2 q) {
	return atan(dot(q, ACROSS), dot(q, BACK));
}

// Was ein Spiegel an p in Richtung r von der Apsis sieht; blur = Weichheit in Welt.
vec3 apse_mirror(vec3 p, vec3 r, float blur) {
	vec2 q = p.xz - ring_at.xz;
	float a = max(dot(r.xz, r.xz), 0.0001);
	float b = dot(q, r.xz);
	float c = dot(q, q) - APSE_R * APSE_R;
	float disc = b * b - a * c;
	if (disc < 0.0) {
		return vec3(0.0);
	}
	float t = (-b + sqrt(disc)) / a;
	float y = p.y + t * r.y;
	float turn = wall_turn(q + r.xz * t);
	if (t < 0.0 || y < 0.0 || abs(turn) > BAY_END) {
		return vec3(0.0);
	}
	float off = abs(fract(turn / BAY + 0.5) - 0.5) * BAY * APSE_R;
	vec3 col = AMBER * (0.9 + 0.4 * stage.z) * (1.0 - smoothstep(0.08, 0.14 + blur, off))
		* (1.0 - smoothstep(14.0, 20.0, y));
	float rose = length(vec2(turn * APSE_R, y - rose_height)) / rose_radius;
	col += mix(song_tint, vec3(1.0, 0.5, 0.3), 0.4) * 1.2 * (1.0 - smoothstep(0.75, 1.0 + blur * 0.3, rose));
	return col * stage.x * smoothstep(BAY_END, BAY_END - 0.35, abs(turn));
}

float lit(vec3 n, vec3 to, float wrap) {
	return max((dot(n, to) + wrap) / (1.0 + wrap), 0.0);
}

// Das Licht, das auf eine Fläche fällt.
vec3 stage_light(vec3 p, vec3 n) {
	vec3 q = p - ring_at;
	float r = length(q.xz);
	vec2 radial = q.xz / max(r, 0.001);
	vec3 sum = vec3(0.0);
	vec3 rose = vec3(BACK.x * (APSE_R - 0.6), rose_height, BACK.y * (APSE_R - 0.6)) - q;
	float rd = dot(rose, rose);
	sum += mix(song_tint, vec3(1.0, 0.55, 0.35), 0.35) * lit(n, rose / sqrt(rd), 0.1) * 60.0 / (rd + 30.0);
	vec3 rim = vec3(radial.x * 2.7, 6.1, radial.y * 2.7) - q;
	float cd = dot(rim, rim);
	sum += CYAN * lit(n, rim / sqrt(cd + 0.0001), 0.2) * 3.2 / (cd + 1.0);
	// Die Leisten: ein warmer Saum rings um die Apsis.
	float inside = 1.0 - smoothstep(APSE_R + 0.2, APSE_R + 1.4, r);
	float behind = smoothstep(-0.5, 0.4, dot(radial, BACK));
	sum += AMBER * inside * (0.25 + lit(n, vec3(radial.x, 0.0, radial.y), 0.0) * behind * r / APSE_R)
		* (0.8 + 0.5 * stage.z);
	float near = 1e6;
	vec3 to = vec3(0.0, 1.0, 0.0);
	for (int i = 0; i < ARCH_POINTS - 1; i++) {
		vec3 ab = arch[i + 1] - arch[i];
		vec3 d = arch[i] + ab * clamp(dot(p - arch[i], ab) / max(dot(ab, ab), 0.0001), 0.0, 1.0) - p;
		float dd = dot(d, d);
		if (dd < near) {
			near = dd;
			to = d;
		}
	}
	sum += AMBER * (1.0 + 0.9 * stage.y) * lit(n, to / sqrt(near + 0.0001), 0.35) / (near + 0.5);
	return sum * stage.x;
}
