shader_type canvas_item;

uniform vec4 color_a : source_color = vec4(0.17, 0.23, 0.29, 1.0); // #2B3A4A
uniform vec4 color_b : source_color = vec4(0.20, 0.27, 0.35, 1.0); // #334558
uniform float tile_size = 32.0; // 픽셀 체크 크기
uniform float speed = 15.0;     // 스크롤 속도

void fragment() {
	vec2 pos = floor((FRAGCOORD.xy + TIME * speed) / tile_size);
	float checker = mod(pos.x + pos.y, 2.0);
	COLOR = mix(color_a, color_b, checker);
}