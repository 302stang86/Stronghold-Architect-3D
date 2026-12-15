shader_type spatial;
render_mode cull_disabled;
global uniform vec2 wind_dir;
uniform vec3 centre;
uniform vec3 drift;
uniform vec3 tint : source_color;
uniform float box = 44.0;
uniform sampler2D height_tex : filter_linear, repeat_disable;
uniform float half_size = 48.0;

void vertex() {
	vec4 r = INSTANCE_CUSTOM;
	vec3 p = r.xyz * vec3(box, 1.0, box) + drift * (0.6 + 0.8 * r.w);
	p.x = centre.x + mod(p.x - centre.x, box) - box * 0.5;
	p.z = centre.z + mod(p.z - centre.z, box) - box * 0.5;
	float ground = textureLod(height_tex, (p.xz + half_size) / (half_size * 2.0), 0.0).r;
	p.y = ground + 0.3 + r.y * 4.0 + sin(TIME * (1.5 + r.w * 2.0) + r.x * 30.0) * 0.7;
	float a = TIME * (5.0 + 6.0 * r.w) + r.z * 20.0;
	vec3 u = vec3(cos(a), sin(a * 0.7), sin(a)) * 0.07;
	vec3 v = normalize(vec3(sin(a * 1.3), cos(a), 0.3)) * 0.045;
	vec3 world = p + u * VERTEX.x * 2.0 + v * VERTEX.y * 2.0;
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}

void fragment() {
	if (length((UV - vec2(0.5)) * vec2(1.0, 1.7)) > 0.5) discard;
	ALBEDO = tint * (0.7 + 0.6 * UV.x);
	ROUGHNESS = 0.8;
}
