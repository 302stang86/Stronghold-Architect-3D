shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
uniform vec3 centre;
uniform float box = 22.0;
uniform float brightness = 1.0;
uniform sampler2D height_tex : filter_linear, repeat_disable;
uniform float half_size = 48.0;
varying float age;

void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	float cycle = TIME * (2.2 + r.w) + r.z * 7.0;
	age = fract(cycle);
	vec2 jitter = fract(r.xy + floor(cycle) * vec2(0.618, 0.414));
	vec2 p = jitter * box;
	p = centre.xz + mod(p - centre.xz, box) - box * 0.5;
	float y = textureLod(height_tex, (p + half_size) / (half_size * 2.0), 0.0).r;
	float size = 0.012 + age * 0.04;
	vec3 world = vec3(p.x, y + 0.03 + age * 0.04, p.y) + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y * 0.6) * size;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	float d = length((UV - vec2(0.5)) * vec2(1.0, 1.3));
	ALBEDO = vec3(0.75, 0.8, 0.86) * brightness;
	ALPHA = (1.0 - age) * 0.32 * smoothstep(0.5, 0.36, d) * smoothstep(0.18, 0.34, d);
}
