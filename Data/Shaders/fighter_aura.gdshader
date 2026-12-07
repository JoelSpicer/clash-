shader_type canvas_item;

uniform vec4 rim_color : source_color = vec4(1.0, 0.25, 0.2, 1.0);
uniform vec4 tint_color : source_color = vec4(1.0, 0.88, 0.88, 1.0);
uniform float rim_strength : hint_range(0.0, 2.0) = 0.85;
uniform float tint_mix : hint_range(0.0, 1.0) = 0.22;
uniform float pulse_speed : hint_range(0.0, 10.0) = 3.2;
uniform float outline_px : hint_range(0.5, 4.0) = 2.0;

void fragment() {
	vec4 base = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE * outline_px;

	float neighbor_a = 0.0;
	neighbor_a = max(neighbor_a, texture(TEXTURE, UV + vec2(px.x, 0.0)).a);
	neighbor_a = max(neighbor_a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a);
	neighbor_a = max(neighbor_a, texture(TEXTURE, UV + vec2(0.0, px.y)).a);
	neighbor_a = max(neighbor_a, texture(TEXTURE, UV - vec2(0.0, px.y)).a);

	float pulse = 0.72 + 0.28 * sin(TIME * pulse_speed);
	float is_outline = clamp(neighbor_a - base.a, 0.0, 1.0);

	// Inner rim detection for silhouette pop
	float min_neighbor = min(
		min(texture(TEXTURE, UV + vec2(px.x, 0.0)).a, texture(TEXTURE, UV - vec2(px.x, 0.0)).a),
		min(texture(TEXTURE, UV + vec2(0.0, px.y)).a, texture(TEXTURE, UV - vec2(0.0, px.y)).a)
	);
	float inner_rim = base.a * clamp(1.0 - min_neighbor, 0.0, 1.0);

	vec3 tinted_rgb = mix(base.rgb, base.rgb * tint_color.rgb, tint_mix);
	tinted_rgb += rim_color.rgb * inner_rim * rim_strength * 0.45 * pulse;

	vec4 out_col = vec4(tinted_rgb, base.a);
	vec4 outline_col = vec4(rim_color.rgb * (0.9 + 0.35 * pulse), is_outline * rim_color.a * clamp(rim_strength, 0.0, 1.0) * pulse);
	COLOR = mix(outline_col, out_col, step(0.1, base.a)) * COLOR;
}
