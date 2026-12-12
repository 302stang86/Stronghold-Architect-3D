shader_type spatial;

uniform vec4 tint : source_color = vec4(1.0);
uniform int surface_kind = 0;
uniform bool terrain_colors = false;
uniform bool detailed = true;
varying vec3 world_point;
varying vec3 world_normal;

float grain(vec2 cell) {
	return fract(sin(dot(mod(cell, 173.0), vec2(27.1, 91.7))) * 43758.54);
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
			value = 0.86 + 0.12 * sin(p.x * 1.8 + sin(p.y * 0.73)) + 0.10 * sin(p.y * 2.55 - p.x * 0.8) + 0.13 * fine * distance_fade;
		} else {
			value = 0.90 + 0.22 * fine;
		}
		value = mix(1.0, value, 0.33 + distance_fade * 0.67);
	}
	ALBEDO = color * value;
	ROUGHNESS = 0.89;
}
