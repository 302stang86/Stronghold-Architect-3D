shader_type spatial;
render_mode cull_disabled;

uniform vec4 shadow_color : source_color = vec4(0.19, 0.26, 0.12, 1.0);
uniform vec4 tip_color : source_color = vec4(0.49, 0.53, 0.31, 1.0);
varying float tint_variation;

void vertex() {
	vec3 origin = MODEL_MATRIX[3].xyz;
	tint_variation = fract(sin(dot(origin.xz, vec2(42.13, 91.78))) * 4198.17);
	float strength = pow(clamp(UV.y, 0.0, 1.0), 1.55);
	VERTEX.x += (sin(TIME * 1.9 + origin.x * 0.47 + origin.z * 0.31) * 0.18 + 0.07) * strength;
	VERTEX.z += cos(TIME * 1.28 + origin.z * 0.43) * 0.089 * strength;
}

void fragment() {
	ALBEDO = mix(shadow_color.rgb, tip_color.rgb, smoothstep(0.03, 1.0, UV.y)) * mix(0.74, 1.23, tint_variation);
	ROUGHNESS = 0.96;
	SPECULAR = 0.11;
}
