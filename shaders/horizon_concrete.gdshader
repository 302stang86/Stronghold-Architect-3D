shader_type spatial;

uniform vec4 tint : source_color = vec4(0.46, 0.49, 0.51, 1.0);
uniform float wetness : hint_range(0, 1) = 0.0;
varying vec3 world_point;

float hash_cell(vec2 cell) {
	vec3 hash = fract(vec3(cell.xyx) * vec3(0.1031, 0.1030, 0.0973));
	hash += dot(hash, hash.yzx + 33.33);
	return fract((hash.x + hash.y) * hash.z);
}

void vertex() {
	world_point = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 coordinates = world_point.xz + world_point.xy * 0.31;
	float aggregate = hash_cell(floor(coordinates * 57.0));
	float stain = hash_cell(floor(coordinates * 3.2));
	float damp = wetness * smoothstep(0.14, 0.81, stain);
	ALBEDO = tint.rgb * (0.91 + aggregate * 0.13 + stain * 0.11 - damp * 0.22);
	ROUGHNESS = mix(0.89, 0.19, damp);
	SPECULAR = mix(0.25, 0.64, wetness);
}
