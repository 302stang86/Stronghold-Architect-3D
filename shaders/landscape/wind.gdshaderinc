global uniform vec2 wind_dir;
global uniform float wind_strength;
global uniform sampler2D gust_tex : filter_linear, repeat_enable;

// Gusts are one large noise field sliding downwind, shared by grass, branches and leaves.
float gust_at(vec2 xz, float time) {
	vec2 moved = xz - wind_dir * time * (3.0 + 7.0 * wind_strength);
	return textureLod(gust_tex, moved / 46.0, 0.0).r;
}
