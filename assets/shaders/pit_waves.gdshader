// Punkt-Pulse der Grube: je verdientem Punkt eine Stoßwelle vom Würfel aus (TableScreen.pit_impulse).
shader_type canvas_item;
render_mode blend_add;

uniform vec2 rect_size = vec2(800.0, 400.0);
uniform float corner_radius = 40.0;

// Punkt-Pulse: je Würfel-Gewinn eine schnelle Stoßwelle vom Würfel aus, in der
// Farbe der Punktart (Basis/Mult/Krit) - hell bei Geburt, verklingt beim
// Auslaufen. progress außerhalb (0,1) = Bahn frei (TableScreen.pit_impulse).
const int IMPULSES = 6;
uniform vec2 impulse_pos[IMPULSES];      // lokale Pixel im Overlay
uniform vec4 impulse_color[IMPULSES];
uniform float impulse_progress[IMPULSES];
uniform float impulse_radius = 420.0;    // Endradius in px (setzt place_pit_window)
uniform float impulse_width = 60.0;      // Ringdicke (Gauß-Sigma, px)
uniform float impulse_gain : hint_range(0.0, 4.0) = 1.5;

void fragment() {
	// Rounded-Rect-SDF: depth = Pixelweg vom Rand ins Innere (außen negativ).
	vec2 p = UV * rect_size - rect_size * 0.5;
	vec2 q = abs(p) - (rect_size * 0.5 - vec2(corner_radius));
	float sd = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - corner_radius;
	float depth = -sd;
	// Punkt-Pulse: enger heller Ring, läuft schnell aus und verliert dabei Kraft.
	vec3 imp = vec3(0.0);
	vec2 lp = UV * rect_size;
	for (int i = 0; i < IMPULSES; i++) {
		float pr = impulse_progress[i];
		if (pr <= 0.0 || pr >= 1.0) {
			continue;
		}
		float r = length(lp - impulse_pos[i]);
		float x2 = (r - pr * impulse_radius) / impulse_width;
		float ring = exp(-0.5 * x2 * x2);
		float env = pow(1.0 - pr, 1.6);
		imp += impulse_color[i].rgb * (ring * env * impulse_color[i].a);
	}

	float mask = step(0.0, depth);
	COLOR = vec4(imp * impulse_gain * mask, 1.0);
}
