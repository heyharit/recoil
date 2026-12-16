shader_type canvas_item;

uniform float grain_strength : hint_range(0.0, 0.15) = 0.032;
uniform float vignette_strength : hint_range(0.0, 0.45) = 0.14;
uniform vec4 paper_tint : source_color = vec4(0.976, 0.976, 0.965, 1.0);
uniform float is_dark_mode : hint_range(0.0, 1.0) = 0.0;
uniform float time_sec = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	// Subtle hand-crafted paper grain
	float n = hash12(floor(FRAGCOORD.xy * 0.65) + floor(time_sec * 6.0) * 0.13) - 0.5;
	// Warm subtle edge vignette
	vec2 centered = uv * 2.0 - 1.0;
	float dist = dot(centered * vec2(0.85, 1.0), centered * vec2(0.85, 1.0));
	float vig = smoothstep(0.55, 1.45, dist) * vignette_strength;

	float ink_shift = (is_dark_mode > 0.5) ? (n * grain_strength + vig * 0.55) : (n * grain_strength - vig * 0.55);
	// Soft transparent overlay: darkens edges slightly in light mode, deepens vignette in dark mode
	float alpha = clamp(abs(ink_shift) + vig * 0.35, 0.0, 0.22);
	vec3 col = (ink_shift < 0.0) ? vec3(0.06, 0.06, 0.07) : vec3(0.97, 0.97, 0.95);
	if (is_dark_mode > 0.5) {
		col = (n > 0.0) ? vec3(0.92, 0.92, 0.89) : vec3(0.03, 0.03, 0.04);
		alpha = clamp(vig * 0.45 + abs(n) * grain_strength * 0.7, 0.0, 0.24);
	}
	COLOR = vec4(col, alpha);
}
