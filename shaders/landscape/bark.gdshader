shader_type spatial;
#include "res://shaders/landscape/frontier.gdshaderinc"
#include "res://shaders/landscape/tree.gdshaderinc"
global uniform float wetness;
global uniform float snow;
varying float up_facing;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;

varying vec2 fog_point;

void vertex() {
	fog_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world += tree_sway(world, MODEL_MATRIX[3].xyz, COLOR, TIME);
	up_facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
}

void fragment() {
	ALBEDO = mix(texture(albedo_tex, UV).rgb * mix(1.0, 0.55, wetness), vec3(0.74, 0.78, 0.84), snow * smoothstep(0.35, 0.75, up_facing));
	NORMAL_MAP = texture(normal_tex, UV).rgb;
	NORMAL_MAP_DEPTH = 1.5;
	ROUGHNESS = mix(0.95, 0.4, wetness);
	float seen = frontier_light(fog_point);
	if (seen < 0.5) discard;
	ALBEDO *= seen;
	SPECULAR *= seen;
	EMISSION += vec3(0.026, 0.039, 0.054) * (1.0 - seen);
}
