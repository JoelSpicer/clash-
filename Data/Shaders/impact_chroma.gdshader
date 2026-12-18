shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform float split_px = 0.0;

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * split_px;
	float r = texture(screen_tex, SCREEN_UV + vec2(px.x, 0.0)).r;
	float g = texture(screen_tex, SCREEN_UV).g;
	float b = texture(screen_tex, SCREEN_UV - vec2(px.x, 0.0)).b;
	float a = texture(screen_tex, SCREEN_UV).a;
	COLOR = vec4(r, g, b, a);
}
