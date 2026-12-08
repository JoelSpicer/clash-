shader_type canvas_item;

uniform float sheen_speed : hint_range(0.0, 3.0) = 0.85;
uniform float sheen_strength : hint_range(0.0, 0.8) = 0.28;
uniform float sheen_width : hint_range(0.04, 0.4) = 0.14;

void fragment() {
	vec4 base_col = texture(TEXTURE, UV) * COLOR;
	float band_pos = fract(TIME * sheen_speed * 0.45) * 2.4 - 0.7;
	float diag = (UV.x * 0.75 + UV.y * 0.55) - band_pos;
	float sheen = exp(-(diag * diag) / max(0.001, sheen_width * sheen_width));
	vec3 prism = vec3(
		0.55 + 0.45 * sin(UV.x * 6.28 + TIME * 2.1),
		0.55 + 0.45 * sin(UV.y * 6.28 + TIME * 2.1 + 2.09),
		0.55 + 0.45 * sin((UV.x + UV.y) * 6.28 + TIME * 2.1 + 4.18)
	);
	vec3 mixed = base_col.rgb + prism * sheen * sheen_strength;
	COLOR = vec4(mixed, base_col.a);
}
