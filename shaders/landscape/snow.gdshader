shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
global uniform vec2 wind_dir;
global uniform float wind_strength;
uniform vec3 centre;
uniform vec3 drift;
uniform float brightness = 1.0;
uniform float box = 34.0;
varying float near_fade;

void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	vec3 p = r.xyz * vec3(box, 16.0, box) + drift * (0.85 + 0.3 * r.w);
	p.x += sin(TIME * (0.7 + r.w) + r.y * 40.0) * 0.35;
	p.z += cos(TIME * (0.6 + r.x) + r.w * 40.0) * 0.35;
	p.x = centre.x + mod(p.x - centre.x, box) - box * 0.5;
	p.z = centre.z + mod(p.z - centre.z, box) - box * 0.5;
	p.y = mod(p.y, 16.0) - 2.0;
	near_fade = smoothstep(0.8, 3.0, distance(p, INV_VIEW_MATRIX[3].xyz));
	float size = 0.022 + 0.022 * r.w;
	vec3 world = p + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * size;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	ALBEDO = vec3(0.93, 0.95, 1.0) * brightness;
	ALPHA = 0.85 * near_fade * smoothstep(0.5, 0.2, length(UV - vec2(0.5)));
}
