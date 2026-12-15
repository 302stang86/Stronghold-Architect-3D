shader_type sky;
uniform vec3 top_color : source_color;
uniform vec3 horizon_color : source_color;
uniform vec3 cloud_color : source_color;
uniform float cover = 0.2;
uniform float night = 0.0;
uniform float flash = 0.0;
uniform vec2 drift = vec2(0.0);
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;

void sky() {
	float up = max(EYEDIR.y, 0.0);
	vec3 col = mix(horizon_color, top_color, pow(up, 0.55));
	if (LIGHT0_ENABLED) {
		float d = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
		col += LIGHT0_COLOR * (pow(d, 1800.0) * 6.0 + pow(d, 12.0) * 0.12) * (1.0 - cover);
	}
	if (night > 0.0) {
		vec3 cell = floor(EYEDIR * 190.0);
		float h = fract(sin(dot(cell, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
		col += vec3(step(0.9975, h)) * night * (1.0 - cover) * step(0.02, EYEDIR.y);
	}
	vec2 p = EYEDIR.xz / (up + 0.18) * 0.22 + drift;
	float n = texture(noise_tex, p).r * 0.65 + texture(noise_tex, p * 2.7 + drift).r * 0.35;
	float edge = 1.0 - cover * 1.1;
	float c = smoothstep(edge - 0.08, edge + 0.22, n) * smoothstep(0.0, 0.12, up);
	float shade = mix(1.12, 0.72, smoothstep(edge, edge + 0.5, n));
	col = mix(col, cloud_color * shade, c);
	col += vec3(0.75, 0.8, 1.0) * flash * (0.35 + c);
	if (EYEDIR.y < 0.0) {
		col = mix(horizon_color, horizon_color * 0.45, clamp(-EYEDIR.y * 6.0, 0.0, 1.0));
	}
	COLOR = col;
}
