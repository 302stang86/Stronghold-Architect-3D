shader_type canvas_item;
render_mode unshaded;

uniform sampler2D scene_color : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float strength : hint_range(0.0, 1.0) = 0.55;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 center_offset = (uv - 0.5) * vec2(1.15, 1.0);
	float edge = smoothstep(0.22, 0.71, length(center_offset));
	float blur = strength * mix(0.25, 4.4, edge);
	vec3 seen = textureLod(scene_color, uv, blur).rgb;
	vec3 haze = vec3(0.66, 0.73, 0.77);
	seen = mix(seen, haze, strength * (0.09 + edge * 0.33));
	seen *= 1.0 - edge * strength * 0.42;
	COLOR = vec4(seen, 1.0);
}
