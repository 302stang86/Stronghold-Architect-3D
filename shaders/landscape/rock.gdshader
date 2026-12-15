shader_type spatial;
#include "res://shaders/landscape/frontier.gdshaderinc"
global uniform float wetness;
global uniform float snow;
uniform sampler2D albedo_tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 vein : source_color = vec3(0.0);
uniform float vein_amount = 0.0;
uniform float shine = 0.0;
uniform float moss = 0.0;
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	// Three-way projection so the lumpy shapes never stretch the texture.
	vec3 w = pow(abs(wn), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 p = wp * 0.55;
	vec3 c = texture(albedo_tex, p.zy).rgb * w.x + texture(albedo_tex, p.xz).rgb * w.y + texture(albedo_tex, p.xy).rgb * w.z;
	c *= tint * 1.35;
	float band = sin(wp.y * 9.0 + sin(wp.x * 4.3) * 2.0 + sin(wp.z * 5.1) * 2.0);
	float seam = smoothstep(1.0 - vein_amount, 1.0, band);
	c = mix(c, vein, seam);
	float up = clamp(wn.y, 0.0, 1.0);
	c = mix(c, vec3(0.10, 0.16, 0.04), moss * smoothstep(0.55, 0.95, up));
	c *= 1.0 - 0.3 * wetness;
	ALBEDO = mix(c, vec3(0.78, 0.81, 0.87), snow * smoothstep(0.45, 0.85, up));
	NORMAL_MAP = texture(normal_tex, p.xz).rgb;
	ROUGHNESS = mix(0.92, 0.4, max(wetness, seam * shine));
	METALLIC = seam * shine * 0.7;
	float seen = frontier_light(wp.xz);
	ALBEDO *= seen;
	SPECULAR *= seen;
	EMISSION += vec3(0.026, 0.039, 0.054) * (1.0 - seen);
}
