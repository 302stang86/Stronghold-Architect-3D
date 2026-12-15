shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
global uniform vec2 wind_dir;
global uniform float wind_strength;
global uniform float rain;
uniform vec3 centre;
uniform float box = 36.0;
varying float near_fade;

void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	float speed = 11.0 + r.w * 4.0;
	vec3 fall = vec3(wind_dir.x * wind_strength * 5.0, -speed, wind_dir.y * wind_strength * 5.0);
	vec3 p = r.xyz * vec3(box, 20.0, box) + fall * TIME;
	p.x = centre.x + mod(p.x - centre.x, box) - box * 0.5;
	p.z = centre.z + mod(p.z - centre.z, box) - box * 0.5;
	p.y = mod(p.y, 20.0) - 2.0;
	vec3 along = normalize(fall);
	vec3 side = normalize(cross(along, p - INV_VIEW_MATRIX[3].xyz));
	vec3 world = p + side * VERTEX.x * 0.009 + along * VERTEX.y * 0.55;
	near_fade = smoothstep(1.5, 7.0, distance(p, INV_VIEW_MATRIX[3].xyz));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	ALBEDO = vec3(0.72, 0.77, 0.84);
	ALPHA = 0.30 * near_fade * step(0.01, rain) * (1.0 - abs(UV.y - 0.5) * 1.6);
}
