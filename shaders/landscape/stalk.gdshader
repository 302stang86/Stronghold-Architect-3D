shader_type spatial;
#include "res://shaders/landscape/frontier.gdshaderinc"
#include "res://shaders/landscape/wind.gdshaderinc"
render_mode cull_disabled;
global uniform float snow;
global uniform float wetness;
uniform vec3 low_color : source_color = vec3(0.25, 0.22, 0.05);
uniform vec3 high_color : source_color = vec3(0.85, 0.66, 0.22);
varying float h;
varying vec2 fog_point;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	fog_point = world.xz;
	h = UV.y;
	float g = gust_at(world.xz, TIME);
	float sway = (0.02 + wind_strength * (0.1 + 0.3 * g)) * h * h;
	world.xz += wind_dir * sway + vec2(sin(TIME * 2.3 + world.x * 3.0), sin(TIME * 1.9 + world.z * 3.0)) * 0.012 * h;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	vec3 c = mix(low_color, high_color, h) * (1.0 - 0.25 * wetness);
	c = mix(c, vec3(0.75, 0.79, 0.86), snow * smoothstep(0.3, 1.0, h));
	ALBEDO = c * frontier_light(fog_point);
	ROUGHNESS = 0.85;
	SPECULAR = 0.15;
}
