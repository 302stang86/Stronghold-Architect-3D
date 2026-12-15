shader_type spatial;
global uniform bool frontier_fog_enabled;
global uniform sampler2D frontier_fog_texture : filter_linear, repeat_disable;

global uniform float snow;
global uniform float wetness;
uniform vec4 tint : source_color = vec4(1.0);
uniform int surface_kind = 0;
uniform bool terrain_colors = false;
uniform bool detailed = true;
varying vec3 world_point;
varying vec3 world_normal;

float grain(vec2 cell) {
	return fract(sin(dot(mod(cell, 173.0), vec2(27.1, 91.7))) * 43758.54);
}

float ground_hash(vec2 cell) {
	vec3 h = fract(vec3(cell.xyx) * vec3(0.1031, 0.1099, 0.0973));
	h += dot(h, h.yzx + 33.33);
	return fract((h.x + h.y) * h.z);
}

float ground_noise(vec2 point) {
	vec2 cell = floor(point);
	vec2 weight = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	float bottom = mix(ground_hash(cell), ground_hash(cell + vec2(1.0, 0.0)), weight.x);
	float top = mix(ground_hash(cell + vec2(0.0, 1.0)), ground_hash(cell + vec2(1.0, 1.0)), weight.x);
	return mix(bottom, top, weight.y) - 0.5;
}

float ground_variation(vec2 point, float pixel_width) {
	// Blend offset, rotated noise layers to avoid repeated bands at strategy zoom.
	vec2 rotated = vec2(dot(point, vec2(0.8, 0.6)), dot(point, vec2(-0.6, 0.8)));
	float broad = ground_noise(point * 0.10 + vec2(17.0, 53.0));
	float patches = ground_noise(rotated * 0.37 + vec2(41.0, -12.0));
	float detail_fade = 1.0 - smoothstep(0.05, 0.22, pixel_width);
	float detail = ground_noise(rotated * 5.0 + vec2(-11.0, 26.0)) * detail_fade;
	return 1.0 + broad * 0.12 + patches * 0.075 + detail * 0.045;
}

float masonry(vec2 point, vec2 brick) {
	vec2 grid = point / brick;
	grid.x += mod(floor(grid.y), 2.0) * 0.5;
	vec2 tile = fract(grid);
	float edge = min(min(tile.x, 1.0-tile.x), min(tile.y, 1.0-tile.y));
	float mortar = smoothstep(0.016, 0.065, edge);
	return mix(0.55, 0.84 + 0.35 * grain(floor(grid)), mortar);
}

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 color = tint.rgb * (terrain_colors ? COLOR.rgb : vec3(1.0));
	float value = 1.0;
	if (detailed) {
		vec3 n = abs(normalize(world_normal));
		vec2 p = n.y > max(n.x,n.z) ? world_point.xz : (n.x > n.z ? world_point.zy : world_point.xy);
		float fine = grain(floor(p * 28.0));
		float distance_fade = 1.0 - smoothstep(58.0, 135.0, length(VERTEX));
		if (surface_kind == 1) {
			value = masonry(p, vec2(1.05, 0.43)) * (0.91 + 0.16 * fine);
		} else if (surface_kind == 2) {
			float board = fract(p.x / 0.26);
			float fiber = sin(p.x * 185.0 + sin(p.y * 4.8) * 1.3);
			value = (0.84 + 0.24 * grain(vec2(floor(p.x / 0.26), 3.0))) * mix(0.63, 1.0, smoothstep(0.0, 0.075, board)) + fiber * 0.04;
		} else if (surface_kind == 3) {
			value = masonry(p, vec2(0.45, 0.34)) * (0.9 + 0.2 * fine);
		} else if (surface_kind == 4) {
			vec2 footprint = fwidth(world_point.xz);
			value = ground_variation(world_point.xz, max(footprint.x, footprint.y));
		} else {
			value = 0.90 + 0.22 * fine;
		}
		value = mix(1.0, value, 0.33 + distance_fade * 0.67);
	}
	ALBEDO = color * value;
	// Weather settles on surfaces that face the sky, above ground level.
	float upward = smoothstep(0.55, 0.85, normalize(world_normal).y) * smoothstep(0.7, 1.4, world_point.y);
	ALBEDO *= 1.0 - 0.28 * wetness;
	ALBEDO = mix(ALBEDO, vec3(0.62, 0.65, 0.71), snow * upward);
	ROUGHNESS = mix(0.89, 0.45, wetness);
	if (frontier_fog_enabled) {
		float visibility = texture(frontier_fog_texture, (world_point.xz + vec2(128.0)) / 256.0).r;
		float light = smoothstep(0.02, 0.98, visibility);
		ALBEDO *= light;
		SPECULAR *= light;
		EMISSION += vec3(0.026, 0.039, 0.054) * (1.0 - light);
	}
}
