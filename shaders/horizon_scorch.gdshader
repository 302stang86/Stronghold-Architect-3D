shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.17, 0.135, 0.10, 1.0);
uniform float phase = 0.0;

float fragment_hash(vec2 p) {
	return fract(sin(dot(p, vec2(13.43, 51.87))) * 3157.19);
}

void fragment() {
	vec2 point = UV * 2.0 - 1.0;
	float fleck = fragment_hash(floor(UV * 71.0));
	float angle = atan(point.y, point.x);
	float border = 0.86 + sin(angle * 5.0 + phase) * 0.10 + sin(angle * 11.0 - phase) * 0.045;
	float edge = 1.0 - smoothstep(0.44, border, length(point) + (fleck - 0.5) * 0.11);
	ALPHA = edge * (0.72 + fleck * 0.18);
	ALBEDO = tint.rgb * (0.80 + fleck * 0.43);
}
