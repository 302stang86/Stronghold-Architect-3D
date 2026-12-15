shader_type spatial;
#include "res://shaders/landscape/frontier.gdshaderinc"
global uniform float rain;
global uniform float wetness;
global uniform float puddle_level;
global uniform float snow;
global uniform float autumn;
global uniform float frozen;
uniform sampler2D prints : filter_linear, repeat_disable;
global uniform vec2 wind_dir;
global uniform float wind_strength;
uniform sampler2D splat : filter_linear_mipmap, repeat_disable;
uniform sampler2D grass_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grass_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float half_size = 128.0;
uniform vec2 prints_origin = vec2(-1000.0);
uniform float prints_size = 32.0;
varying vec3 wp;
varying vec3 wn;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

// Raindrop rings: returns the slope of the water surface.
vec2 rings(vec2 p, float time) {
	vec2 slope = vec2(0.0);
	for (int i = 0; i < 4; i++) {
		vec2 q = p * 2.6 + vec2(float(i) * 0.37, float(i) * 0.71);
		vec2 cell = floor(q);
		float r = hash(cell + float(i) * 13.0);
		vec2 centre = cell + 0.3 + 0.4 * vec2(hash(cell + 3.1), hash(cell + 7.7));
		float age = fract(time * (0.85 + 0.5 * r) + r);
		vec2 d = q - centre;
		float len = length(d);
		float x = (len - age * 0.29) * 38.0;
		float wave = cos(x) * exp(-x * x * 0.09) * (1.0 - age) * (1.0 - age);
		slope += d / max(len, 0.001) * wave * step(hash(cell + 9.9 + float(i)), rain);
	}
	return slope;
}

void vertex() {
	wp = VERTEX;
	wn = NORMAL;
	TANGENT = normalize(vec3(1.0, 0.0, 0.0) - NORMAL * NORMAL.x);
	BINORMAL = normalize(cross(TANGENT, NORMAL));
	float ruts = textureLod(splat, (VERTEX.xz + half_size) / (half_size * 2.0), 0.0).r;
	float roofed = textureLod(splat, (VERTEX.xz + half_size) / (half_size * 2.0), 0.0).b;
	VERTEX.y += snow * 0.15 * (1.0 - 0.5 * ruts) * (1.0 - roofed);
}

void fragment() {
	vec4 s = texture(splat, (wp.xz + half_size) / (half_size * 2.0));
	float n1 = texture(noise_tex, wp.xz * 0.035).r;
	float n2 = texture(noise_tex, wp.xz * 0.21).r;
	vec2 uv = wp.xz / 2.4;
	// Mix two scales so the texture does not visibly repeat.
	vec3 grass = mix(texture(grass_a, uv).rgb, texture(grass_a, uv * 0.23 + 0.4).rgb, 0.4) * mix(0.75, 1.3, n1);
	vec3 dirt = mix(texture(dirt_a, uv).rgb, texture(dirt_a, uv * 0.29 + 0.2).rgb, 0.35) * mix(0.82, 1.18, n2);
	vec3 rock = texture(rock_a, wp.xz / 4.0).rgb;
	grass = mix(grass, vec3(dot(grass, vec3(0.5))) * vec3(1.35, 1.0, 0.5), autumn * 0.7);
	float open_sky = 1.0 - s.b;
	float dirt_w = smoothstep(0.35, 0.65, s.r + (n2 - 0.5) * 0.55);
	float rock_w = smoothstep(0.30, 0.55, 1.0 - wn.y + (n2 - 0.5) * 0.12);
	vec3 col = mix(grass, dirt, dirt_w);
	col = mix(col, rock, rock_w);
	vec3 nm = mix(texture(grass_n, uv).rgb, texture(dirt_n, uv).rgb, dirt_w);
	nm = mix(nm, texture(rock_n, wp.xz / 4.0).rgb, rock_w);

	float soaked = wetness * open_sky;
	float mud = dirt_w * soaked;
	col *= mix(1.0, mix(0.72, 0.45, dirt_w), soaked);
	float rough = mix(0.95, mix(0.6, 0.28, dirt_w), soaked);

	// Puddles fill the low spots first and spread as the level rises.
	float depth = s.g * open_sky + (n2 - 0.5) * 0.22 - (1.0 - puddle_level);
	float water = smoothstep(0.0, 0.06, depth) * step(0.01, puddle_level);
	float shore = smoothstep(-0.14, 0.02, depth) * step(0.01, puddle_level);
	col *= mix(1.0, 0.7, shore * (1.0 - water));
	rough = mix(rough, 0.18, shore);
	col = mix(col, col * 0.3 + vec3(0.24, 0.26, 0.29), water);
	rough = mix(rough, 0.02, water);

	vec3 world_n = vec3(0.0, 1.0, 0.0);
	if (water > 0.0) {
		vec2 slope = rings(wp.xz, TIME) * 0.65 * (1.0 - frozen);
		vec2 flow = wind_dir * TIME * 0.12;
		float e = 0.02;
		vec2 q = wp.xz * 0.55 - flow;
		float c = texture(noise_tex, q).r;
		slope += vec2(texture(noise_tex, q + vec2(e, 0.0)).r - c, texture(noise_tex, q + vec2(0.0, e)).r - c) * wind_strength * 0.85 * (1.0 - frozen);
		world_n = normalize(vec3(-slope.x, 1.0, -slope.y));
	}
	float ice = water * frozen;
	col = mix(col, vec3(0.42, 0.50, 0.58), ice * 0.6);
	rough = mix(rough, 0.12, ice);

	// Snow: thin patches first, thinner on the old path and steep rock.
	float cover = snow * 1.45 - (1.0 - n2) * 0.35 - (1.0 - n1) * 0.15 - s.r * 0.36 - s.g * 0.22 - rock_w * 0.45;
	float white = smoothstep(0.0, 0.32, cover) * step(0.005, snow) * open_sky;
	vec2 puv = (wp.xz - prints_origin) / prints_size;
	float inside = step(0.0, puv.x) * step(puv.x, 1.0) * step(0.0, puv.y) * step(puv.y, 1.0);
	float foot = texture(prints, puv).r * inside;
	float px = 1.0 / 512.0;
	vec2 dent = vec2(texture(prints, puv + vec2(px, 0.0)).r - texture(prints, puv - vec2(px, 0.0)).r,
		texture(prints, puv + vec2(0.0, px)).r - texture(prints, puv - vec2(0.0, px)).r) * inside;
	vec3 snow_col = mix(vec3(0.47, 0.51, 0.59), vec3(0.60, 0.62, 0.67), n2);
	float track = smoothstep(0.35, 0.75, s.g) * s.r;
	snow_col = mix(snow_col, vec3(0.36, 0.34, 0.33), track * 0.85);
	snow_col = mix(snow_col, vec3(0.42, 0.45, 0.52), foot * 0.75);
	col = mix(col, snow_col, white);
	rough = mix(rough, 0.7, white);
	water *= 1.0 - white;
	if (white > 0.0) {
		world_n = normalize(mix(world_n, normalize(wn + vec3(dent.x, 0.0, dent.y) * 1.6), white));
	}
	vec3 flat_n = normalize((VIEW_MATRIX * vec4(world_n, 0.0)).xyz);
	NORMAL = normalize(mix(NORMAL, flat_n, max(water, white * min(foot * 3.0 + length(dent) * 2.0, 1.0))));
	ALBEDO = col;
	NORMAL_MAP = mix(nm, vec3(0.5, 0.5, 1.0), max(water, white * 0.85));
	NORMAL_MAP_DEPTH = mix(1.0 + mud * 0.6, 0.0, water);
	ROUGHNESS = rough;
	SPECULAR = mix(0.3, 0.6, water);
	METALLIC = 0.75 * water * (1.0 - frozen * 0.6);
	float seen = frontier_light(wp.xz);
	ALBEDO *= seen;
	SPECULAR *= seen;
	EMISSION += vec3(0.026, 0.039, 0.054) * (1.0 - seen);
}
