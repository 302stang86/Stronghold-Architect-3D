shader_type spatial;
#include "res://shaders/landscape/frontier.gdshaderinc"
render_mode cull_disabled, depth_prepass_alpha;
#include "res://shaders/landscape/tree.gdshaderinc"
global uniform float wetness;
global uniform float snow;
global uniform float autumn;
global uniform float bare;
uniform sampler2D leaf_tex : source_color, filter_linear_mipmap, repeat_disable;
varying float shade;

varying vec2 fog_point;

void vertex() {
	fog_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	vec3 root = MODEL_MATRIX[3].xyz;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 offset = tree_sway(world, root, COLOR, TIME);
	float tip = length(UV - vec2(0.5));
	float quick = sin(TIME * (6.0 + 5.0 * wind_strength) + dot(VERTEX, vec3(7.1, 5.3, 6.7)));
	offset += (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz * quick * tip * (0.012 + 0.07 * wind_strength * (0.4 + gust_at(world.xz, TIME)));
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world + offset, 1.0)).xyz;
	shade = UV2.x;
}

void fragment() {
	vec4 t = texture(leaf_tex, UV);
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = 0.42;
	if (bare > 0.0 && fract(shade * 7.31) < bare * 0.84) discard;
	vec3 fall_color = mix(vec3(0.55, 0.20, 0.02), vec3(0.62, 0.42, 0.04), fract(shade * 3.7)) * (0.5 + t.g * 1.6);
	vec3 c = mix(t.rgb, fall_color, clamp(autumn * 1.4 - shade * 0.4, 0.0, 1.0));
	c = mix(c, vec3(0.20, 0.11, 0.045) * (0.6 + t.g * 2.0), bare);
	vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	c = c * mix(0.65, 1.2, shade) * mix(1.0, 0.7, wetness);
	ALBEDO = mix(c, vec3(0.72, 0.76, 0.82), snow * smoothstep(0.25, 0.85, abs(up.y)) * 0.8);
	ROUGHNESS = mix(0.8, 0.6, wetness);
	SPECULAR = mix(0.25, 0.12, wetness);
	BACKLIGHT = mix(vec3(0.22, 0.30, 0.06), vec3(0.3, 0.14, 0.02), autumn) * (1.0 - snow);
	float seen = frontier_light(fog_point);
	if (seen < 0.5) discard;
	ALBEDO *= seen;
	SPECULAR *= seen;
	EMISSION += vec3(0.026, 0.039, 0.054) * (1.0 - seen);
}
