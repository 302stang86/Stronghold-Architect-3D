shader_type spatial;
#include "res://shaders/landscape/frontier.gdshaderinc"
render_mode cull_disabled, diffuse_burley;
#include "res://shaders/landscape/wind.gdshaderinc"
global uniform vec3 walker_pos;
global uniform float wetness;
global uniform float snow;
global uniform float autumn;
uniform sampler2D clear_mask : filter_nearest, repeat_disable;
varying float h;
varying float tone;
varying float gusting;

varying vec2 fog_point;

void vertex() {
	fog_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec3 root = MODEL_MATRIX[3].xyz;
	h = UV.y;
	// Nothing grows through buildings, work sites or player construction.
	float cleared = textureLod(clear_mask, (root.xz + vec2(128.0)) / 256.0, 0.0).r;
	tone = INSTANCE_CUSTOM.r;
	float phase = INSTANCE_CUSTOM.g * 6.283 + UV.x * 5.0;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float tall = max(world.y - root.y, 0.0);
	float g = gust_at(root.xz, TIME);
	gusting = smoothstep(0.45, 0.8, g) * wind_strength;
	float push = wind_strength * (0.18 + 1.25 * smoothstep(0.35, 0.85, g)) + pow(wind_strength, 3.0) * 0.7;
	float flutter = sin(TIME * (3.0 + 2.0 * tone) + phase + dot(root.xz, wind_dir) * 0.9) * 0.16 * (0.25 + wind_strength);
	float bend = pow(h, 1.7) * (push + flutter) * min(tall / max(h, 0.05), 0.9) * 0.8;
	vec3 offset = vec3(wind_dir.x, 0.0, wind_dir.y) * bend;
	offset.y -= bend * bend * 0.45;
	vec2 away = root.xz - walker_pos.xz;
	float d = length(away);
	float press = (1.0 - smoothstep(0.25, 1.1, d)) * step(abs(walker_pos.y - root.y), 2.5);
	offset.xz += away / max(d, 0.05) * press * h * 0.5;
	offset.y -= press * h * tall * 0.6;
	offset.y -= tall * 0.35 * snow;
	vec3 placed = mix(world + offset, root, step(0.5, cleared));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(placed, 1.0)).xyz;
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.75));
}

void fragment() {
	vec3 base = mix(vec3(0.025, 0.055, 0.010), vec3(0.055, 0.085, 0.016), tone);
	vec3 tip = mix(vec3(0.16, 0.27, 0.045), vec3(0.42, 0.34, 0.11), smoothstep(0.55, 1.0, tone));
	vec3 c = mix(base, tip, smoothstep(0.05, 1.0, h));
	c = mix(c, vec3(0.34, 0.25, 0.09) * (0.35 + h), autumn * (0.45 + 0.4 * tone));
	c += vec3(0.07, 0.075, 0.035) * gusting * h;
	c = mix(c, vec3(0.66, 0.70, 0.76), snow * smoothstep(0.35, 1.0, h) * (0.35 + 0.4 * tone));
	ALBEDO = c * mix(1.0, 0.72, wetness);
	NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	ROUGHNESS = mix(0.85, 0.35, wetness);
	SPECULAR = 0.25;
	BACKLIGHT = vec3(0.18, 0.24, 0.05) * h;
	float seen = frontier_light(fog_point);
	ALBEDO *= seen;
	SPECULAR *= seen;
	EMISSION += vec3(0.026, 0.039, 0.054) * (1.0 - seen);
}
