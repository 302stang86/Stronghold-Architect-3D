shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float phase = 0.0;

void fragment() {
	float y = 1.0 - UV.y;
	float flicker = sin(TIME * 9.0 + phase + y * 9.0) * 0.086 + sin(TIME * 13.4 + phase * 0.59 - y * 6.3) * 0.040;
	float spine = 0.5 + flicker * y;
	float width = (1.0 - y) * (0.22 + 0.024 * sin(TIME * 15.0 + phase)) + 0.022;
	float body = 1.0 - smoothstep(width * 0.23, width, abs(UV.x - spine));
	float vertical = smoothstep(0.015, 0.16, y) * (1.0 - smoothstep(0.58 + flicker, 0.99, y));
	ALPHA = body * vertical * 0.91;
	ALBEDO = mix(vec3(1.0, 0.89, 0.55), vec3(0.94, 0.20, 0.041), smoothstep(0.17, 0.83, y));
}
