global uniform bool frontier_fog_enabled;
global uniform sampler2D frontier_fog_texture : filter_linear, repeat_disable;

// 1.0 where the land is visible, 0.0 where the frontier is unexplored.
float frontier_light(vec2 xz) {
	if (!frontier_fog_enabled) return 1.0;
	float seen = texture(frontier_fog_texture, (xz + vec2(128.0)) / 256.0).r;
	return smoothstep(0.02, 0.98, seen);
}
