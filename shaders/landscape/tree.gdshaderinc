#include "res://shaders/landscape/wind.gdshaderinc"
// COLOR.r = height up the tree, COLOR.g = branch flexibility, COLOR.b = branch phase.
// Bark and leaves use this same motion, so leaves stay on their twigs.
vec3 tree_sway(vec3 world, vec3 root, vec4 weight, float time) {
	float g = gust_at(root.xz, time);
	float push = wind_strength * (0.3 + 1.1 * smoothstep(0.35, 0.85, g)) + pow(wind_strength, 3.0) * 0.9;
	float trunk = weight.r * weight.r * (push * 0.22 + sin(time * 1.1 + root.x * 0.3) * 0.05 * (0.3 + wind_strength));
	float limb = weight.g * (0.04 + wind_strength * 0.20 + pow(wind_strength, 3.0) * 0.14) * (0.5 + g);
	float phase = weight.b * 6.283;
	vec3 offset = vec3(wind_dir.x, 0.0, wind_dir.y) * (trunk + limb * (0.6 + sin(time * 2.1 + phase)));
	offset.y += limb * 0.55 * sin(time * 2.7 + phase * 1.7);
	offset.xz += vec2(-wind_dir.y, wind_dir.x) * limb * 0.45 * sin(time * 1.7 + phase * 2.3);
	return offset;
}
