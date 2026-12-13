shader_type spatial;
global uniform bool frontier_fog_enabled;
global uniform sampler2D frontier_fog_texture : filter_linear, repeat_disable;

uniform vec4 deep : source_color = vec4(0.08, 0.24, 0.28, 1.0);
uniform vec4 shimmer : source_color = vec4(0.30, 0.55, 0.56, 1.0);
uniform bool detailed = true;
varying vec2 water_point;

void vertex() {
	water_point = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}

void fragment() {
	float angle = 1.0 - max(dot(normalize(NORMAL),normalize(VIEW)),0.0);
	float ripple = 0.0;
	if (detailed) {
		ripple = sin(water_point.x * 1.8 + water_point.y * 1.1 + TIME * 1.4);
		ripple *= cos(water_point.x * 1.1 - water_point.y * 2.1 - TIME * 0.9);
	}
	ALBEDO = mix(deep.rgb, shimmer.rgb, clamp(0.23 + angle * 0.4 + ripple * 0.12,0.0,1.0));
	ROUGHNESS = 0.35 - ripple * 0.075;
	SPECULAR = 0.62;
	if (frontier_fog_enabled) {
		float visibility = texture(frontier_fog_texture, (water_point + vec2(128.0)) / 256.0).r;
		float light = smoothstep(0.02, 0.98, visibility);
		ALBEDO *= light;
		SPECULAR *= light;
		EMISSION += vec3(0.026, 0.039, 0.054) * (1.0 - light);
	}
}
