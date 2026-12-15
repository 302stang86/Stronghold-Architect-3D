extends Node3D

const Weather = preload("res://systems/weather.gd")
const DIR:= "res://shaders/landscape/"
const HALF:= 128.0
const DAY_LENGTH:= 1080.0
const SEASONS:= ["Spring", "Summer", "Fall", "Winter"]
const TEST_WEATHER:= [["Automatic", -1, false], ["Clear", 0, false], ["Cloudy", 1, false], ["Light rain", 2, false], ["Heavy rain", 3, false], ["Thunderstorm", 4, false], ["Light snow", 2, true], ["Heavy snow", 3, true], ["Blizzard", 4, true]]
const RAIN_COUNT:= [16000, 9000, 4000]
const SNOW_COUNT:= [14000, 8000, 3500]
const SPLASH_COUNT:= [2500, 900, 0]
const LEAF_COUNT:= [350, 180, 60]

static var graphics_level:= 0
static var layout:= "settlement"
static var cache: Dictionary = {}

var land: Node3D
var weather: RefCounted
var rng:= RandomNumberGenerator.new()
var quality:= 0
var headless:= false
var last_seconds:= -1.0
var terrain_mat: ShaderMaterial
var grass_mat: ShaderMaterial
var grass_nodes: Array[MultiMeshInstance3D] = []
var sky: Sky
var sky_mat: ShaderMaterial
var rain_node: MultiMeshInstance3D
var snow_node: MultiMeshInstance3D
var splash_node: MultiMeshInstance3D
var leaf_node: MultiMeshInstance3D
var snow_drift:= Vector3.ZERO
var leaf_drift:= Vector3.ZERO
var cloud_drift:= Vector2.ZERO
var v_rain:= 0.0
var v_snow:= 0.0
var v_wind:= 0.2
var v_cover:= 0.2
var v_dark:= 0.0
var flash:= 0.0
var next_bolt:= 6.0
var thunder_wait:= -1.0
var warned_wait:= 4.0
var test_weather:= 0
var season_offset:= 0
var wind_sound: AudioStreamPlayer
var rain_sound: AudioStreamPlayer
var thunder_sound: AudioStreamPlayer
var mask_img: Image
var height_image: Image
var height_tex: ImageTexture
var mask_tex: ImageTexture
var mask_wait:= 0.0
var mask_signature:= 0
var print_img: Image
var print_tex: ImageTexture
var print_origin:= Vector2(-1000, -1000)
var steps: Array = []
var last_step:= Vector3.ZERO
var left_foot:= false
var refill:= 0.0

var wood_st: SurfaceTool
var leaf_st: SurfaceTool
var low_st: SurfaceTool
var cards:= 0

func build(world: Node3D, seed_value: int) -> void:
	land = world
	headless = DisplayServer.get_name() == "headless"
	rng.seed = seed_value + 4217
	weather = Weather.new(seed_value + 77)
	weather.day = 0
	weather.hour = 200.0 / 60.0
	weather.pick_next()
	quality = graphics_level
	gust_texture()
	make_sky()
	make_ground(seed_value)
	mask_img = Image.create(256, 256, false, Image.FORMAT_L8)
	mask_tex = ImageTexture.create_from_image(mask_img)
	print_img = Image.create(512, 512, false, Image.FORMAT_L8)
	print_tex = ImageTexture.create_from_image(print_img)
	terrain_mat.set_shader_parameter("prints", print_tex)
	if not headless:
		make_grass(seed_value)
		make_effects()
		make_sounds()
	snap_visuals()

func _exit_tree() -> void:

	for key in ["wetness", "puddle_level", "snow", "rain", "autumn", "bare", "frozen"]:
		RenderingServer.global_shader_parameter_set(key, 0.0)

static func gust_texture() -> void:
	if not cache.has("gust"):
		var gust:= FastNoiseLite.new()
		gust.seed = 5
		gust.frequency = 0.018
		gust.fractal_octaves = 3
		var image:= gust.get_seamless_image(256, 256)
		image.generate_mipmaps()
		cache.gust = ImageTexture.create_from_image(image)
	RenderingServer.global_shader_parameter_set("gust_tex", cache.gust)


static func noise_image(seed_value: int, freq: float, cellular:= false, size:= 512) -> Image:
	var n:= FastNoiseLite.new()
	n.seed = seed_value
	n.frequency = freq
	if cellular:
		n.noise_type = FastNoiseLite.TYPE_CELLULAR
		n.fractal_type = FastNoiseLite.FRACTAL_NONE
	return n.get_seamless_image(size, size)

static func surface(seed_value: int, dark: Color, mid: Color, light: Color, pebble: float, streak: bool, bump: float) -> Array:
	var size:= 512
	var broad:= noise_image(seed_value, 0.012)
	var fine:= noise_image(seed_value + 1, 0.09)
	var cells:= noise_image(seed_value + 2, 0.055, true)
	var a:= broad.get_data()
	var b:= fine.get_data()
	var c:= cells.get_data()
	var col:= PackedByteArray()
	col.resize(size * size * 3)
	var hgt:= PackedByteArray()
	hgt.resize(size * size)
	for y in size:
		for x in size:
			var i:= y * size + x
			var u:= a[i] / 255.0
			var v:= b[(y / 5 * size + x) if streak else i] / 255.0
			var t:= clampf((u - 0.5) * 1.3 + (v - 0.5) * 1.5 + 0.5, 0.0, 1.0)
			var out:= dark.lerp(mid, t * 2.0) if t < 0.5 else mid.lerp(light, t * 2.0 - 1.0)
			var h:= v * 0.7 + u * 0.3
			var stone:= clampf((0.28 - c[i] / 255.0) * 8.0, 0.0, 1.0) * pebble
			if stone > 0.0:
				out = out.lerp(Color(0.46, 0.43, 0.37) * (0.7 + u * 0.6), stone)
				h += stone * 0.5
			col[i * 3] = int(clampf(out.r, 0, 1) * 255)
			col[i * 3 + 1] = int(clampf(out.g, 0, 1) * 255)
			col[i * 3 + 2] = int(clampf(out.b, 0, 1) * 255)
			hgt[i] = int(clampf(h, 0, 1) * 255)
	var ci:= Image.create_from_data(size, size, false, Image.FORMAT_RGB8, col)
	ci.generate_mipmaps()
	var hi:= Image.create_from_data(size, size, false, Image.FORMAT_L8, hgt)
	hi.convert(Image.FORMAT_RGBA8)
	hi.bump_map_to_normal_map(bump)
	hi.generate_mipmaps()
	return [ImageTexture.create_from_image(ci), ImageTexture.create_from_image(hi)]

static func clump(blades: int, segments: int, width: float) -> ArrayMesh:
	var st:= SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r:= RandomNumberGenerator.new()
	r.seed = 31 + blades
	for b in blades:
		var a:= r.randf() * TAU
		var origin:= Vector3(cos(a), 0, sin(a)) * r.randf_range(0.0, 0.16)
		var face:= r.randf() * TAU
		var side:= Vector3(cos(face), 0, sin(face)) * width * r.randf_range(0.7, 1.2)
		var lean:= Vector3(cos(a), 0, sin(a)) * r.randf_range(0.08, 0.42)
		var tall:= r.randf_range(0.55, 1.0)
		var normal:= side.cross(Vector3.UP).normalized()
		var rows:= []
		for s in segments + 1:
			var t:= float(s) / segments
			var centre:= origin + lean * t * t + Vector3.UP * tall * (t - 0.18 * t * t)
			var w:= side * (1.0 - t * t * 0.95)
			rows.append([centre - w, centre + w, t])
		for s in segments:
			var p: Array = rows[s]
			var q: Array = rows[s + 1]
			for v in [[p[0], p[2]], [p[1], p[2]], [q[0], q[2]], [p[1], p[2]], [q[1], q[2]], [q[0], q[2]]]:
				st.set_normal(normal)
				st.set_uv(Vector2(float(b) / blades, v[1]))
				st.add_vertex(v[0])
	return st.commit()

func limb(from: Vector3, dir: Vector3, length: float, radius: float, level: int, flex: float, phase: float, total: float) -> void:
	var segments:= 4 if level < 2 else 3
	var sides: int = [12, 8, 5, 4][level]
	var p:= from
	var d:= dir.normalized()
	var rings: Array = []
	var points: Array = []
	for s in segments + 1:
		var t:= float(s) / segments
		var r:= radius * lerpf(1.0, 0.55 if level < 3 else 0.2, t)
		if level == 0:
			r *= 1.0 + pow(1.0 - t, 6.0) * 0.75
		var side:= d.cross(Vector3(0.31, 0.12, 0.94)).normalized()
		var up:= d.cross(side).normalized()
		var f: float = flex + t * [0.0, 0.3, 0.45, 0.35][level]
		var ring: Array = []
		for k in sides + 1:
			var a:= TAU * k / sides
			var n:= side * cos(a) + up * sin(a)
			ring.append([p + n * r, n, Vector2(float(k) / sides * maxf(1.0, round(radius * 9.0)), t * length * 0.8), Color(clampf(p.y / total, 0, 1), f, phase)])
		rings.append(ring)
		points.append([p, d, r, f])
		if s < segments:
			p += d * length / segments
			d = (d + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.5, 0.9), rng.randf_range(-1, 1)) * (0.05 if level == 0 else 0.22)).normalized()
	for s in segments:
		for k in sides:
			for v in [rings[s][k], rings[s + 1][k], rings[s][k + 1], rings[s][k + 1], rings[s + 1][k], rings[s + 1][k + 1]]:
				wood_st.set_normal(v[1])
				wood_st.set_uv(v[2])
				wood_st.set_color(v[3])
				wood_st.add_vertex(v[0])
	if level < 3:
		var count: int = [7, 5, 5][level]
		for i in count:
			var t:= lerpf(0.45 if level == 0 else 0.25, 1.0, float(i + 1) / count)
			var at:= mini(int(t * segments), segments - 1)
			var w:= t * segments - at
			var start: Vector3 = points[at][0].lerp(points[at + 1][0], w)
			var around:= i * 2.4 + rng.randf()
			var parent: Vector3 = points[at + 1][1]
			var side:= parent.cross(Vector3(0.31, 0.12, 0.94)).normalized().rotated(parent, around)
			var next:= (parent * (0.5 if i < count - 1 else 1.5) + side + Vector3.UP * 0.22).normalized()
			var reach:= length * rng.randf_range(0.55, 0.75) * (1.25 if level == 0 else 1.0)
			var branch_phase:= rng.randf() if level == 0 else phase + rng.randf() * 0.15
			limb(start, next, reach, points[at][2] * 0.66, level + 1, points[at][3], branch_phase, total)
	if level >= 2:
		for i in (9 if level == 3 else 5):
			var t:= rng.randf_range(0.3, 1.05)
			var at:= mini(int(t * segments), segments - 1)
			var c: Vector3 = points[at][0].lerp(points[at + 1][0], t * segments - at)
			c += Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 0.8), rng.randf_range(-1, 1)) * 0.24
			leaf_card(c, rng.randf_range(0.24, 0.4), Color(clampf(c.y / total, 0, 1), points[at + 1][3], phase))

func leaf_card(c: Vector3, size: float, weight: Color) -> void:
	var n:= Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.2, 1.2), rng.randf_range(-1, 1)).normalized()
	var u:= n.cross(Vector3(0.2, 0.9, 0.4)).normalized().rotated(n, rng.randf() * TAU)
	var v:= n.cross(u)
	var shade:= rng.randf()
	var soft:= (n + (c - Vector3(0, 4.6, 0)).normalized() * 1.6).normalized()
	for q in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		leaf_st.set_normal(soft)
		leaf_st.set_uv(q)
		leaf_st.set_uv2(Vector2(shade, 0))
		leaf_st.set_color(weight)
		leaf_st.add_vertex(c + u * (q.x - 0.5) * size * 2.0 + v * (q.y - 0.5) * size * 2.0)
	cards += 1
	if cards % 3 == 0:
		for q in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			low_st.set_normal(soft)
			low_st.set_uv(q)
			low_st.set_uv2(Vector2(shade, 0))
			low_st.set_color(weight)
			low_st.add_vertex(c + u * (q.x - 0.5) * size * 3.3 + v * (q.y - 0.5) * size * 3.3)

func leaf_texture() -> ImageTexture:
	var size:= 256
	var img:= Image.create(size, size, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.14, 0.22, 0.05, 0))
	var r:= RandomNumberGenerator.new()
	r.seed = 12
	for i in 34:
		var centre:= Vector2(128, 128) + Vector2.from_angle(r.randf() * TAU) * sqrt(r.randf()) * 92.0
		var axis:= Vector2.from_angle(r.randf() * TAU)
		var long:= r.randf_range(22, 34)
		var wide:= long * 0.55
		var col:= Color(0.11, 0.21, 0.045).lerp(Color(0.33, 0.45, 0.11), r.randf())
		for y in range(maxi(0, int(centre.y - long)), mini(size, int(centre.y + long) + 1)):
			for x in range(maxi(0, int(centre.x - long)), mini(size, int(centre.x + long) + 1)):
				var d:= Vector2(x, y) - centre
				var a:= d.dot(axis) / long
				var b:= d.dot(axis.orthogonal()) / wide

				if a * a + b * b < 1.0 - 0.28 * absf(sin(a * 9.0)) * absf(b) * 1.6:
					var vein:= 1.35 if absf(b) < 0.07 else 1.0
					img.set_pixel(x, y, Color(col.r * vein, col.g * vein, col.b * vein, 1))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)




func ground_y(x: float, z: float) -> float:
	return land.height(x, z)

static func roads() -> Array:
	if layout == "horizon":
		var village: PackedVector2Array = PackedVector2Array(load("res://systems/horizon_village.gd").ROAD)
		return [
			[1.8, village],
			[1.0, PackedVector2Array([Vector2(0, 12), Vector2(0, 4), Vector2(-4, 1), Vector2(-10, -3)])],
			[0.9, PackedVector2Array([Vector2(0, 3), Vector2(5, 5), Vector2(8, 7)])],
			[1.2, PackedVector2Array([Vector2(0, 16), Vector2(-4, 22), Vector2(-7, 25)])]]
	return [

		[1.7, PackedVector2Array([Vector2(0, 22), Vector2(-6, 28), Vector2(-10, 44), Vector2(-4, 70), Vector2(8, 95), Vector2(4, 128)])],
		[1.3, PackedVector2Array([Vector2(0, 25), Vector2(20, 25), Vector2(34, 15), Vector2(40, 1)])],
		[1.7, PackedVector2Array([Vector2(0, 5), Vector2(0, 22)])]]

static func road_distance(p: Vector2) -> Vector2:
	var best:= Vector2(1000, 1.5)
	for road in roads():
		var points: PackedVector2Array = road[1]
		for i in points.size() - 1:
			var d:= p.distance_to(Geometry2D.get_closest_point_to_segment(p, points[i], points[i + 1]))
			if d - road[0] < best.x - best.y: best = Vector2(d, road[0])
	return best

static func footprints() -> Array:
	if layout == "horizon":
		var list:= [Rect2(35.5, -65, 7, 6), Rect2(42, -71.2, 8, 6.4), Rect2(51.5, -67.2, 7, 6.4), Rect2(56, -57, 6, 6), Rect2(39, -50.5, 6, 5)]
		return list
	return [Rect2(-7, -15, 14, 10), Rect2(-16.5, 2.5, 9, 7), Rect2(7.5, 2.5, 9, 7)]

static func roofed(p: Vector2) -> bool:
	for r in footprints():
		if r.has_point(p): return true
	return false

static func inside_walls(p: Vector2) -> bool:
	if layout == "horizon": return absf(p.x) < 14.0 and absf(p.y) < 11.0
	return absf(p.x) < 23.0 and absf(p.y) < 23.0

static func field_soil(p: Vector2) -> bool:
	return layout != "horizon" and p.x > 30.5 and p.x < 49.5 and p.y > -12.0 and p.y < 14.0


static func trampled(p: Vector2) -> bool:
	if layout != "horizon": return false
	for spot in [[Vector2(-7, 23), 3.6], [Vector2(0, 2), 1.6], [Vector2(-6, -2), 2.6], [Vector2(-11, -3), 2.0], [Vector2(8, 7), 1.8], [Vector2(44, -55), 1.6], [Vector2(54, -52), 2.6], [Vector2(50, -60), 1.4]]:
		if p.distance_to(spot[0]) < spot[1]: return true
	return false

func make_splat() -> ImageTexture:
	if cache.has("splat_" + layout): return cache["splat_" + layout]
	var res:= 640
	var broad:= FastNoiseLite.new()
	broad.seed = 901
	broad.frequency = 0.16
	var patches:= FastNoiseLite.new()
	patches.seed = 77
	patches.frequency = 0.07
	var bytes:= PackedByteArray()
	bytes.resize(res * res * 3)

	var distance:= PackedFloat32Array()
	var width:= PackedFloat32Array()
	distance.resize(res * res)
	width.resize(res * res)
	distance.fill(1000.0)
	var scale:= res / (HALF * 2.0)
	for road in roads():
		var points: PackedVector2Array = road[1]
		for i in points.size() - 1:
			var low:= (points[i].min(points[i + 1]) - Vector2(4, 4) + Vector2(HALF, HALF)) * scale
			var high:= (points[i].max(points[i + 1]) + Vector2(4, 4) + Vector2(HALF, HALF)) * scale
			for py in range(clampi(int(low.y), 0, res), clampi(int(high.y) + 1, 0, res)):
				for px in range(clampi(int(low.x), 0, res), clampi(int(high.x) + 1, 0, res)):
					var p:= Vector2((px + 0.5) / scale - HALF, (py + 0.5) / scale - HALF)
					var d:= p.distance_to(Geometry2D.get_closest_point_to_segment(p, points[i], points[i + 1]))
					var k:= py * res + px
					if d < distance[k]:
						distance[k] = d
						width[k] = road[0]
	for py in res:
		for px in res:
			var x:= - HALF + (px + 0.5) / scale
			var z:= - HALF + (py + 0.5) / scale
			var k:= py * res + px
			var d:= distance[k]
			var dirt:= 0.0
			var puddle:= 0.0
			var dip:= smoothstep(0.02, 0.5, broad.get_noise_2d(x, z))
			if d < 4.0:
				var edge:= width[k]
				dirt = 1.0 - smoothstep(edge * 0.65, edge * 1.25, d)
				dirt *= 1.0 - 0.45 * (1.0 - smoothstep(0.0, 0.3, d))
				var rut:= 1.0 - smoothstep(0.05, 0.4, absf(d - edge * 0.5))
				puddle = rut * (0.45 + 0.55 * dip)
			var p:= Vector2(x, z)
			if inside_walls(p):
				dirt = maxf(dirt, 0.45 + 0.4 * patches.get_noise_2d(x * 2.0, z * 2.0))
			if field_soil(p): dirt = 1.0
			var bare:= smoothstep(0.34, 0.55, patches.get_noise_2d(x * 1.7 + 40.0, z * 1.7))
			dirt = maxf(dirt, bare * 0.8)
			puddle = clampf(puddle + dirt * dip * 0.75, 0.0, 1.0)
			bytes[k * 3] = int(clampf(dirt, 0, 1) * 255)
			bytes[k * 3 + 1] = int(puddle * 255)
			bytes[k * 3 + 2] = 255 if roofed(p) else 0
	var image:= Image.create_from_data(res, res, false, Image.FORMAT_RGB8, bytes)
	image.generate_mipmaps()
	cache["splat_" + layout] = ImageTexture.create_from_image(image)
	return cache["splat_" + layout]

func make_ground(_seed_value: int) -> void:
	terrain_mat = ShaderMaterial.new()
	terrain_mat.shader = load(DIR + "terrain.gdshader")
	if not cache.has("ground"):
		cache.ground = {
			"grass": surface(3, Color(0.075, 0.11, 0.03), Color(0.17, 0.23, 0.07), Color(0.34, 0.33, 0.13), 0.0, true, 3.0),
			"dirt": surface(23, Color(0.2, 0.13, 0.07), Color(0.34, 0.25, 0.15), Color(0.5, 0.4, 0.27), 0.9, false, 4.0),
			"rock": surface(57, Color(0.18, 0.17, 0.15), Color(0.34, 0.32, 0.29), Color(0.52, 0.5, 0.45), 0.4, false, 7.0)}
		var noise:= noise_image(88, 0.02, false, 256)
		noise.generate_mipmaps()
		cache.noise = ImageTexture.create_from_image(noise)
	for key in cache.ground:
		terrain_mat.set_shader_parameter(key + "_a", cache.ground[key][0])
		terrain_mat.set_shader_parameter(key + "_n", cache.ground[key][1])
	terrain_mat.set_shader_parameter("noise_tex", cache.noise)
	terrain_mat.set_shader_parameter("splat", make_splat())
	land.ground_mesh.material_override = terrain_mat


func make_grass(seed_value: int) -> void:
	grass_mat = ShaderMaterial.new()
	grass_mat.shader = load(DIR + "grass.gdshader")
	grass_mat.set_shader_parameter("clear_mask", mask_tex)
	var near_mesh:= clump(10, 3, 0.014)
	var far_mesh:= clump(5, 2, 0.04)
	var r:= RandomNumberGenerator.new()
	r.seed = seed_value + 9
	var patches:= FastNoiseLite.new()
	patches.seed = 77
	patches.frequency = 0.07
	var tile:= 16.0
	var count:= int(HALF * 2 / tile)
	for tz in count:
		for tx in count:
			var origin:= Vector3( - HALF + tx * tile + tile / 2, 0, - HALF + tz * tile + tile / 2)
			var near_data:= PackedFloat32Array()
			var far_data:= PackedFloat32Array()
			var near_count:= 0
			var far_count:= 0

			var per_square:= 5.0 if maxf(absf(origin.x), absf(origin.z)) < 64.0 else 2.6
			for i in int(tile * tile * per_square):
				var x:= origin.x + r.randf_range( - tile / 2, tile / 2)
				var z:= origin.z + r.randf_range( - tile / 2, tile / 2)
				var p:= Vector2(x, z)
				if roofed(p) or field_soil(p) or trampled(p): continue
				var road:= road_distance(p)
				if road.x < road.y * (0.85 + r.randf() * 0.35): continue
				var walled:= inside_walls(p)
				if walled and r.randf() < 0.7: continue
				if patches.get_noise_2d(x * 1.7 + 40.0, z * 1.7) > 0.4 and r.randf() < 0.85: continue
				var long_patch:= smoothstep(-0.05, 0.35, patches.get_noise_2d(x, z))
				var tall:= lerpf(0.13, 0.46, long_patch) * r.randf_range(0.75, 1.2)
				if walled: tall *= 0.25
				tall *= lerpf(0.35, 1.0, smoothstep(road.y, road.y + 1.8, road.x))
				var basis:= Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(0.95, tall, 0.95))
				var at:= Vector3(x, ground_y(x, z) - 0.02, z) - origin
				var tone:= clampf(long_patch * 0.5 + r.randf() * 0.55, 0, 1)
				var row:= PackedFloat32Array([basis.x.x, basis.y.x, basis.z.x, at.x, basis.x.y, basis.y.y, basis.z.y, at.y, basis.x.z, basis.y.z, basis.z.z, at.z, tone, r.randf(), 0, 0])
				near_data.append_array(row)
				near_count += 1
				if near_count % 3 == 0:
					far_data.append_array(row)
					far_count += 1
			for lod in 2:
				var mm:= MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.use_custom_data = true
				mm.mesh = near_mesh if lod == 0 else far_mesh
				mm.instance_count = near_count if lod == 0 else far_count
				mm.buffer = near_data if lod == 0 else far_data
				var node:= MultiMeshInstance3D.new()
				node.multimesh = mm
				node.material_override = grass_mat
				node.position = origin
				node.extra_cull_margin = 1.0
				if lod == 1: node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(node)
				grass_nodes.append(node)


func update_mask(gameplay: Node, construction: Node) -> void:
	var spots: Array = []
	if is_instance_valid(gameplay):
		for site in gameplay.sites:
			var size:= Vector2(6, 6)
			if site.kind == "Farmland": size = Vector2(8, 7)
			elif site.kind in ["Keep", "Barracks", "Gatehouse"]: size = Vector2(9, 8)
			elif not str(site.kind)[0] == str(site.kind)[0].to_upper(): size = Vector2(5, 3)
			spots.append(Rect2(site.pos - size / 2, size))
	if is_instance_valid(construction):
		for piece in construction.pieces:
			spots.append(Rect2(Vector2(piece.x, piece.z) * 4.0 - Vector2(2.2, 2.2), Vector2(4.4, 4.4)))
	var signature:= hash(spots)
	if signature == mask_signature: return
	mask_signature = signature
	mask_img.fill(Color.BLACK)
	for spot in spots:
		mask_img.fill_rect(Rect2i(Vector2i(spot.position + Vector2(HALF, HALF)), Vector2i(spot.size.ceil())), Color.WHITE)
	mask_tex.update(mask_img)


static func oak_assets() -> Dictionary:
	if cache.has("oak"): return cache.oak
	gust_texture()
	var maker = load("res://systems/atmosphere.gd").new()
	maker.rng.seed = 141
	var bark_tex: Array = surface(141, Color(0.09, 0.065, 0.045), Color(0.22, 0.17, 0.12), Color(0.38, 0.32, 0.25), 0.0, true, 9.0)
	var bark:= ShaderMaterial.new()
	bark.shader = load(DIR + "bark.gdshader")
	bark.set_shader_parameter("albedo_tex", bark_tex[0])
	bark.set_shader_parameter("normal_tex", bark_tex[1])
	var leaves:= ShaderMaterial.new()
	leaves.shader = load(DIR + "leaves.gdshader")
	leaves.set_shader_parameter("leaf_tex", maker.leaf_texture())
	var variants: Array = []
	for i in 3:
		maker.wood_st = SurfaceTool.new()
		maker.wood_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		maker.leaf_st = SurfaceTool.new()
		maker.leaf_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		maker.low_st = SurfaceTool.new()
		maker.low_st.begin(Mesh.PRIMITIVE_TRIANGLES)
		maker.cards = 0
		maker.limb(Vector3(0, -0.2, 0), Vector3(0.04, 1, 0.02), 3.3, 0.34, 0, 0.0, 0.0, 8.0)
		maker.wood_st.generate_tangents()
		variants.append([maker.wood_st.commit(), maker.leaf_st.commit(), maker.low_st.commit()])
	maker.free()
	cache.oak = {"bark": bark, "leaves": leaves, "variants": variants}
	return cache.oak

static func plant_oaks(parent: Node3D, trees: Array[Transform3D]) -> void:
	var assets:= oak_assets()
	for v in 3:
		var group: Array[Transform3D] = []
		for i in range(v, trees.size(), 3):
			var t:= trees[i]
			group.append(t * Transform3D(Basis(Vector3.UP, i * 2.1), Vector3.ZERO))
		for part in 3:
			var mm:= MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = assets.variants[v][part]
			mm.instance_count = group.size()
			for i in group.size(): mm.set_instance_transform(i, group[i])
			var node:= MultiMeshInstance3D.new()
			node.multimesh = mm
			node.material_override = assets.bark if part == 0 else assets.leaves
			node.extra_cull_margin = 2.0
			node.name = ["ForestTrunks", "ForestCanopies", "ForestSparse"][part] + ("" if v == 0 else str(v))
			if part == 0 and v == 0: node.set_meta("tree_positions", trees)
			if part == 1: node.add_to_group("oak_full")
			if part == 2:
				node.add_to_group("oak_low")
				node.visible = false
			parent.add_child(node)


func particles(count: int, shader: String) -> MultiMeshInstance3D:
	var quad:= QuadMesh.new()
	quad.size = Vector2(1, 1)
	var mm:= MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var mat:= ShaderMaterial.new()
	mat.shader = load(DIR + shader + ".gdshader")
	var node:= MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = mat
	node.custom_aabb = AABB(Vector3(-500, -100, -500), Vector3(1000, 300, 1000))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visible = false
	add_child(node)
	return node

func make_effects() -> void:
	rain_node = particles(RAIN_COUNT[0], "rain")
	snow_node = particles(SNOW_COUNT[0], "snow")
	splash_node = particles(SPLASH_COUNT[0], "splash")
	leaf_node = particles(LEAF_COUNT[0], "flying")
	height_image = Image.create(256, 256, false, Image.FORMAT_RF)
	paint_heights(Rect2i(0, 0, 256, 256))
	var tex:= ImageTexture.create_from_image(height_image)
	height_tex = tex
	for node in [splash_node, leaf_node]:
		node.material_override.set_shader_parameter("height_tex", tex)
		node.material_override.set_shader_parameter("half_size", HALF)

func paint_heights(area: Rect2i) -> void:
	for y in range(area.position.y, area.end.y):
		for x in range(area.position.x, area.end.x):
			height_image.set_pixel(x, y, Color(ground_y( - HALF + (x + 0.5), - HALF + (y + 0.5)), 0, 0))


func reseat(rects: Array) -> void:
	if headless: return
	for node in grass_nodes:
		var tile:= Rect2(Vector2(node.position.x, node.position.z) - Vector2(8, 8), Vector2(16, 16))
		var touched:= false
		for rect in rects:
			if tile.intersects(rect.grow(18.0)):
				touched = true
				break
		if not touched: continue
		var mm:= node.multimesh
		for i in mm.instance_count:
			var t:= mm.get_instance_transform(i)
			t.origin.y = land.height(node.position.x + t.origin.x, node.position.z + t.origin.z) - 0.02
			mm.set_instance_transform(i, t)
	for rect in rects:
		var wide: Rect2 = rect.grow(18.0)
		var area:= Rect2i(Vector2i(wide.position + Vector2(HALF, HALF)), Vector2i(wide.size)).intersection(Rect2i(0, 0, 256, 256))
		paint_heights(area)
	height_tex.update(height_image)


func stamp(step: Array) -> void:
	var centre: Vector2 = (Vector2(step[0].x, step[0].z) - print_origin) * 16.0
	var forward: Vector2 = step[1]
	for y in range(-4, 5):
		for x in range(-4, 5):
			var d:= Vector2(x, y)
			var along:= d.dot(forward) / 4.0
			var across:= d.dot(forward.orthogonal()) / 2.3
			var q:= along * along + across * across
			var p:= Vector2i(centre + d)
			if q < 1.0 and p.x >= 0 and p.y >= 0 and p.x < 512 and p.y < 512:
				var value: float = step[2] * minf(1.0, (1.0 - q) * 2.0)
				print_img.set_pixel(p.x, p.y, Color(maxf(value, print_img.get_pixel(p.x, p.y).r), 0, 0))

func redraw_prints() -> void:
	print_img.fill(Color.BLACK)
	for step in steps: stamp(step)
	print_tex.update(print_img)

func walked(pos: Vector3) -> void:
	var gone:= Vector2(pos.x - last_step.x, pos.z - last_step.z)
	if gone.length() < 0.65: return
	last_step = pos
	if weather.snow <= 0.3 or gone.length() > 3.0: return
	var moved:= false
	var here:= Vector2(pos.x, pos.z)
	if (here - (print_origin + Vector2(16, 16))).length() > 10.0:
		print_origin = (here - Vector2(16, 16)).round()
		terrain_mat.set_shader_parameter("prints_origin", print_origin)
		moved = true
	var forward:= gone.normalized()
	left_foot = not left_foot
	var side:= forward.orthogonal() * (0.13 if left_foot else -0.13)
	var step:= [pos + Vector3(side.x, 0, side.y), forward, 1.0]
	steps.append(step)
	if steps.size() > 400: steps.pop_front()
	if moved: redraw_prints()
	else:
		stamp(step)
		print_tex.update(print_img)


static func wav(samples: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var bytes:= PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size(): bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32000))
	var w:= AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = samples.size()
	return w

static func noise_sound(seconds: float, smooth: float, gain: float, kind: String) -> PackedFloat32Array:
	var r:= RandomNumberGenerator.new()
	r.seed = kind.hash()
	var n:= int(seconds * 22050)
	var out:= PackedFloat32Array()
	out.resize(n)
	var low:= 0.0
	var low2:= 0.0
	for i in n:
		low += (r.randf_range(-1, 1) - low) * smooth
		low2 += (low - low2) * smooth
		var v:= low2 * gain
		var t:= float(i) / 22050.0
		if kind == "wind":
			v *= 0.7 + 0.3 * sin(t * TAU / seconds * 2.0) * sin(t * TAU / seconds * 5.0)
		elif kind == "rain":
			v = (low - low2) * gain + (r.randf_range(-0.6, 0.6) if r.randf() < 0.004 else 0.0)
		elif kind == "thunder":
			v *= minf(1.0, t * 14.0) * exp( - t * 1.1) * (1.0 + 0.8 * maxf(0.0, sin(t * 9.0)) * exp( - t))
		out[i] = v
	if kind != "thunder":
		var fade:= 2000
		for i in fade:
			var w:= float(i) / fade
			out[i] = out[i] * w + out[n - fade + i] * (1.0 - w)
		out.resize(n - fade)
	return out

func player(stream: AudioStreamWAV) -> AudioStreamPlayer:
	var p:= AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = -60
	add_child(p)
	return p

func make_sounds() -> void:
	if not cache.has("sounds"):
		cache.sounds = [wav(noise_sound(6.0, 0.06, 5.0, "wind"), true), wav(noise_sound(4.0, 0.45, 0.9, "rain"), true), wav(noise_sound(4.0, 0.035, 9.0, "thunder"), false)]
	wind_sound = player(cache.sounds[0])
	rain_sound = player(cache.sounds[1])
	thunder_sound = player(cache.sounds[2])
	wind_sound.play()
	rain_sound.play()

func thunder(volume: float) -> void:
	if thunder_sound == null: return
	thunder_sound.volume_db = linear_to_db(volume)
	thunder_sound.pitch_scale = rng.randf_range(0.8, 1.15)
	thunder_sound.play()


func make_sky() -> void:
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load(DIR + "sky.gdshader")
	if not cache.has("clouds"):
		var noise:= FastNoiseLite.new()
		noise.seed = 61
		noise.frequency = 0.014
		noise.fractal_octaves = 5
		var image:= noise.get_seamless_image(512, 512)
		image.generate_mipmaps()
		cache.clouds = ImageTexture.create_from_image(image)
	sky_mat.set_shader_parameter("noise_tex", cache.clouds)
	sky = Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	sky.process_mode = Sky.PROCESS_MODE_REALTIME

static func restore_plain(env: Environment, sun: DirectionalLight3D, _viewport: Viewport) -> void:
	if env.background_mode != Environment.BG_SKY: return
	env.background_mode = Environment.BG_COLOR
	env.sky = null
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.ssao_enabled = false
	env.ssr_enabled = false
	env.glow_enabled = false
	env.fog_sky_affect = 1.0
	sun.directional_shadow_max_distance = 130

func apply_light(sun: DirectionalLight3D, env: Environment, underground: bool, detail: bool) -> void:
	sun.visible = not underground
	if underground:
		restore_plain(env, sun, null)
		env.background_color = Color("#161816")
		env.ambient_light_color = Color("#a1a9a6")
		env.ambient_light_energy = 0.4
		env.fog_enabled = false
		return
	var h: float = weather.hour
	var up:= sin(PI * (h - 2.0) / 13.0) if h >= 2.0 and h <= 15.0 else -0.3
	var daylight:= smoothstep(-0.02, 0.3, up)
	var dusk:= (1.0 - smoothstep(0.1, 0.55, up)) * smoothstep(-0.15, 0.05, up)
	var cloud:= clampf(maxf(v_cover * 1.15 - 0.25, v_dark), 0.0, 1.0)
	var white:= v_snow
	if up > 0.0:
		sun.rotation_degrees = Vector3( - maxf(8.0, up * 58.0), lerpf(-100.0, 100.0, (h - 2.0) / 13.0), 0)
		sun.light_color = Color(1.0, 0.94, 0.83).lerp(Color(1.0, 0.55, 0.28), dusk).lerp(Color(0.8, 0.85, 0.93), cloud)
		sun.light_energy = lerpf(1.55, 0.4, cloud) * smoothstep(0.0, 0.2, up)
	else:
		sun.rotation_degrees = Vector3(-42, 30, 0)
		sun.light_color = Color(0.45, 0.58, 0.9)
		sun.light_energy = lerpf(0.55, 0.14, cloud)
	var top:= Color(0.045, 0.065, 0.14).lerp(Color(0.2, 0.38, 0.68), daylight)
	var horizon:= Color(0.13, 0.17, 0.27).lerp(Color(0.66, 0.73, 0.8), daylight).lerp(Color(0.85, 0.45, 0.24), dusk * 0.7)
	var grey:= Color(0.05, 0.06, 0.08).lerp(Color(0.46, 0.49, 0.53).lerp(Color(0.62, 0.66, 0.72), white), daylight)
	top = top.lerp(grey.darkened(0.3), cloud)
	horizon = horizon.lerp(grey, cloud)
	var clouds:= Color(0.1, 0.11, 0.15).lerp(Color(0.92, 0.93, 0.95), daylight).lerp(Color(0.95, 0.55, 0.35), dusk * 0.6)
	clouds = clouds.lerp(grey.darkened(0.15 + 0.3 * v_dark * (1.0 - white)), cloud)
	sky_mat.set_shader_parameter("top_color", top)
	sky_mat.set_shader_parameter("horizon_color", horizon)
	sky_mat.set_shader_parameter("cloud_color", clouds)
	sky_mat.set_shader_parameter("cover", v_cover)
	sky_mat.set_shader_parameter("night", 1.0 - daylight)
	sky_mat.set_shader_parameter("flash", flash)
	sky_mat.set_shader_parameter("drift", cloud_drift)
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = detail and quality < 2
	env.ssr_enabled = detail and quality == 0
	env.ssr_max_steps = 48
	env.glow_enabled = detail and quality < 2
	env.glow_intensity = 0.35
	env.ambient_light_energy = lerpf(0.9, 1.5, cloud) * lerpf(3.2, 1.0, daylight) * (1.0 - 0.25 * white * daylight) + flash * 2.0
	var fog: float = weather.fog_amount()
	env.fog_enabled = true
	env.fog_light_color = horizon

	env.fog_density = 0.0012 + 0.004 * v_rain + 0.01 * v_snow * v_wind * v_wind + 0.002 * v_snow + 0.012 * fog
	env.fog_sky_affect = clampf(0.25 + fog * 0.5 + v_snow * v_wind * 0.5, 0.0, 0.85)
	if not headless:
		for node in [rain_node, snow_node, splash_node]:
			node.material_override.set_shader_parameter("brightness", lerpf(0.3, 1.0, daylight) + flash)


func wanted() -> Dictionary:
	var level: int = weather.level
	return {
		"rain": [0.0, 0.0, 0.3, 0.65, 1.0][level] if weather.raining() else 0.0,
		"snow": [0.0, 0.0, 0.25, 0.6, 1.0][level] if weather.snowing() else 0.0,
		"wind": weather.wind_mph / 45.0,
		"cover": 0.8 if weather.storm_coming() and level >= 2 else [0.18, 0.55, 0.78, 0.92, 1.0][level],
		"dark": 0.55 if weather.storm_coming() else [0.0, 0.0, 0.35, 0.65, 1.0][level]}

func snap_visuals() -> void:
	var w:= wanted()
	v_rain = w.rain
	v_snow = w.snow
	v_wind = w.wind
	v_cover = w.cover
	v_dark = w.dark
	apply_visuals()

func apply_visuals() -> void:
	var season: int = weather.season()
	var autumn:= 0.0
	var bare:= 0.0
	var into: float = fmod(weather.day, 40.0) / 40.0
	if season == 2:
		autumn = smoothstep(0.0, 0.5, into)
		bare = smoothstep(0.75, 1.0, into)
	elif season == 3:
		autumn = 1.0 - smoothstep(0.85, 1.0, into)
		bare = 1.0 - smoothstep(0.85, 1.0, into)
	var globals:= {"wind_strength": v_wind, "rain": v_rain, "wetness": weather.wet / 100.0, "puddle_level": weather.pool, "snow": weather.snow / 6.0, "autumn": autumn, "bare": bare, "frozen": 1.0 if weather.temperature() <= 32.0 else 0.0}
	for key in globals: RenderingServer.global_shader_parameter_set(key, globals[key])
	if headless: return
	rain_node.visible = v_rain > 0.01
	rain_node.multimesh.visible_instance_count = int(RAIN_COUNT[quality] * v_rain)
	snow_node.visible = v_snow > 0.01
	snow_node.multimesh.visible_instance_count = int(SNOW_COUNT[quality] * v_snow)
	splash_node.visible = v_rain > 0.4 and SPLASH_COUNT[quality] > 0
	splash_node.multimesh.visible_instance_count = int(SPLASH_COUNT[quality] * v_rain * v_rain)
	var blowing:= smoothstep(0.55, 1.0, v_wind) * (1.0 - smoothstep(0.0, 0.3, weather.snow))
	leaf_node.visible = blowing > 0.02
	leaf_node.multimesh.visible_instance_count = int(LEAF_COUNT[quality] * blowing)
	leaf_node.material_override.set_shader_parameter("tint", Color(0.16, 0.24, 0.05).lerp(Color(0.5, 0.24, 0.04), maxf(autumn, bare)))


func sync_clock(day_seconds: float) -> void:
	if last_seconds < 0.0 or day_seconds < last_seconds - 1.0 or day_seconds - last_seconds > 120.0:
		last_seconds = day_seconds
	var hours:= (day_seconds - last_seconds) / 60.0
	last_seconds = day_seconds

	var day:= (int(day_seconds / DAY_LENGTH) + (season_offset * 40 + 20 if season_offset > 0 else 0)) % 160
	var hour:= fmod(day_seconds, DAY_LENGTH) / 60.0
	if hours > 0.0:
		var before: float = weather.snow
		weather.day = day
		weather.hour = maxf(0.0, hour - hours)
		weather.advance(hours)
		if weather.snowing() and weather.snow > before:
			refill += weather.snow - before
			if refill > 0.15 and not steps.is_empty():
				for step in steps: step[2] -= refill / 1.5
				steps = steps.filter( func(s): return s[2] > 0.05)
				redraw_prints()
				refill = 0.0
	weather.day = day
	weather.hour = hour

func tick(delta: float, day_seconds: float, camera: Camera3D, actor: Node3D, outside: bool, gameplay: Node, construction: Node) -> void:
	sync_clock(day_seconds)
	var w:= wanted()
	var ease_in:= 1.0 - exp( - delta / 5.0)
	v_rain = move_toward(lerpf(v_rain, w.rain, ease_in), w.rain, delta * 0.01)
	v_snow = move_toward(lerpf(v_snow, w.snow, ease_in), w.snow, delta * 0.01)
	v_wind = lerpf(v_wind, w.wind, ease_in)
	v_cover = lerpf(v_cover, w.cover, ease_in)
	v_dark = lerpf(v_dark, w.dark, ease_in)
	var wind:= Vector3(0.86, 0.0, 0.5) * v_wind * 20.0
	snow_drift += (wind * 0.45 + Vector3(0, -1.1 - v_wind, 0)) * delta
	leaf_drift += wind * 0.5 * delta
	cloud_drift += Vector2(0.86, 0.5) * delta * (0.002 + 0.02 * v_wind)
	if weather.snow < 0.05 and not steps.is_empty():
		steps.clear()
		redraw_prints()
	mask_wait -= delta
	if mask_wait <= 0.0:
		mask_wait = 1.0
		update_mask(gameplay, construction)
	var walker:= Vector3(0, -100, 0)
	if is_instance_valid(actor):
		walker = actor.position
		walked(actor.position)
	RenderingServer.global_shader_parameter_set("walker_pos", walker)

	flash = maxf(0.0, flash - delta * 5.0)
	if outside and weather.level == 4 and weather.raining():
		next_bolt -= delta
		if next_bolt <= 0.0:
			next_bolt = rng.randf_range(5.0, 14.0)
			flash = 1.0
			thunder_wait = rng.randf_range(0.4, 2.2)
	if thunder_wait >= 0.0:
		thunder_wait -= delta
		if thunder_wait < 0.0: thunder(0.9)
	if outside and weather.storm_coming() and weather.temperature() > 33.0:
		warned_wait -= delta
		if warned_wait <= 0.0:
			warned_wait = rng.randf_range(12.0, 22.0)
			thunder(0.18)

	apply_visuals()
	if headless: return
	snow_node.material_override.set_shader_parameter("drift", snow_drift)
	leaf_node.material_override.set_shader_parameter("drift", leaf_drift)
	var forward:= - camera.global_transform.basis.z
	var reach:= clampf(camera.global_position.y * 1.2, 11.0, 26.0)
	var ahead:= camera.global_position + forward * reach
	for node in [rain_node, snow_node, splash_node, leaf_node]:
		node.material_override.set_shader_parameter("centre", ahead)
	wind_sound.volume_db = linear_to_db(maxf(0.001, v_wind * v_wind * 0.9 + 0.03) if outside else 0.001)
	wind_sound.pitch_scale = 0.8 + 0.6 * v_wind
	rain_sound.volume_db = linear_to_db(maxf(0.001, v_rain * 0.6) if outside else 0.001)


func set_quality(value: int, viewport: Viewport) -> void:
	quality = value
	viewport.msaa_3d = Viewport.MSAA_2X if value < 2 else Viewport.MSAA_DISABLED
	viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	viewport.scaling_3d_scale = 0.75 if value == 2 else 1.0
	sky.process_mode = Sky.PROCESS_MODE_REALTIME if value < 2 else Sky.PROCESS_MODE_INCREMENTAL
	var share: float = [1.0, 0.65, 0.35][value]
	var near_end: float = [34.0, 26.0, 18.0][value]
	var far_end: float = [150.0, 110.0, 75.0][value]
	for i in grass_nodes.size():
		var n:= grass_nodes[i]
		n.multimesh.visible_instance_count = int(n.multimesh.instance_count * share)
		if i % 2 == 0: n.visibility_range_end = near_end
		else:
			n.visibility_range_begin = near_end
			n.visibility_range_end = far_end
	for child in land.get_children():
		if child.is_in_group("oak_full"): child.visible = value < 2
		elif child.is_in_group("oak_low"): child.visible = value == 2


func describe() -> String:
	var names:= ["Clear", "Cloudy", "Light snow", "Heavy snow", "Blizzard"] if weather.temperature() <= 33.0 else ["Clear", "Cloudy", "Light rain", "Heavy rain", "Thunderstorm"]
	var text:= "%s, %s, %d°F" % [SEASONS[weather.season()], names[weather.level], roundi(weather.temperature())]
	if weather.storm_coming(): text += " (storm coming)"
	return text

func snapshot() -> Dictionary:
	var data:= {}
	for key in ["level", "target", "left", "wind_mph", "anomaly", "snow", "wet", "pool", "fog_today"]: data[key] = weather.get(key)
	data.rng = weather.rng.state
	return data

func restore(data: Dictionary, day_seconds: float) -> void:
	for key in ["level", "target", "left", "wind_mph", "anomaly", "snow", "wet", "pool", "fog_today"]:
		if data.has(key): weather.set(key, data[key])
	if data.has("rng"): weather.rng.state = data.rng
	weather.level = clampi(weather.level, 0, 4)
	weather.target = clampi(weather.target, 0, 4)
	last_seconds = -1.0
	sync_clock(day_seconds)
	snap_visuals()

func next_test_weather() -> String:
	test_weather = (test_weather + 1) % TEST_WEATHER.size()
	var choice: Array = TEST_WEATHER[test_weather]
	weather.force(choice[1], choice[2])
	if choice[2]: weather.snow = maxf(weather.snow, 3.0)
	return choice[0]

func next_test_season() -> String:
	season_offset = (season_offset + 1) % 4
	sync_clock(maxf(last_seconds, 0.0))
	weather.anomaly = 0.0
	weather.snow = 4.0 if weather.season() == 3 else 0.0
	snap_visuals()
	return SEASONS[weather.season()]
