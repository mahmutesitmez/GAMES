shader_type canvas_item;

uniform vec3 top_color : source_color = vec3(0.098, 0.106, 0.141);
uniform vec3 bot_color : source_color = vec3(0.063, 0.068, 0.094);
uniform vec3 glow_color : source_color = vec3(0.032, 0.036, 0.055);

void fragment() {
	vec2 uv = UV;
	float t = TIME * 0.18;

	// Base vertical gradient
	vec3 bg = mix(top_color, bot_color, uv.y);

	// Soft breathing ambient glow behind the board
	float breath = 0.88 + 0.12 * sin(t * 1.4);
	float center_glow = smoothstep(0.92, 0.0, distance(uv, vec2(0.5, 0.44)));
	bg += glow_color * 1.45 * center_glow * breath;

	// Three slow-drifting bokeh / aurora orbs for living Zen Glass atmosphere
	vec2 orb1_pos = vec2(0.22 + 0.12 * sin(t * 0.9), 0.24 + 0.09 * cos(t * 0.7));
	vec2 orb2_pos = vec2(0.78 + 0.10 * cos(t * 0.8), 0.68 + 0.11 * sin(t * 0.6));
	vec2 orb3_pos = vec2(0.52 + 0.14 * sin(t * 0.5 + 1.8), 0.86 + 0.06 * cos(t * 0.9));

	float orb1 = smoothstep(0.55, 0.0, distance(uv, orb1_pos));
	float orb2 = smoothstep(0.60, 0.0, distance(uv, orb2_pos));
	float orb3 = smoothstep(0.50, 0.0, distance(uv, orb3_pos));

	bg += (glow_color + vec3(0.025, 0.055, 0.085)) * orb1 * 0.42;
	bg += (glow_color + vec3(0.075, 0.048, 0.015)) * orb2 * 0.32;
	bg += (glow_color + vec3(0.035, 0.035, 0.075)) * orb3 * 0.28;

	// Subtle diagonal glass sheen
	float sheen = smoothstep(0.18, 0.0, abs((uv.x * 0.65 + uv.y * 0.35) - (0.45 + 0.08 * sin(t * 0.4))));
	bg += vec3(0.018, 0.022, 0.032) * sheen;

	// Gentle edge vignette for focus
	float vig = smoothstep(0.42, 1.05, distance(uv, vec2(0.5, 0.5)));
	bg *= (1.0 - vig * 0.28);

	COLOR = vec4(bg, 1.0);
}
