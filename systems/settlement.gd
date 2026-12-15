extends Node3D

const Visuals = preload("res://systems/visuals.gd")
const LAND_SIZE = 256
const Atmosphere = preload("res://systems/atmosphere.gd")
const Nature = preload("res://systems/nature_models.gd")
var atmosphere: Node3D
var ground_mesh: MeshInstance3D
var rng:= RandomNumberGenerator.new()
var materials:= {}
var ground_noise:= FastNoiseLite.new()
var siege_groups: Dictionary = {}

var grid:= PackedFloat32Array()
var pads: Array = []
var frontier:= false
var frontier_shape:= 0
var frontier_seed:= 0

func build(seed_value: int, exploration: bool = false) -> void:
	frontier = exploration
	frontier_seed = seed_value
	frontier_shape = posmod(seed_value, 3)
	rng.seed = seed_value
	ground_noise.seed = seed_value
	ground_noise.frequency = 0.018
	terrain()

	for x in [-22.0, 22.0]:
		wall(Vector3(x, 2, 0), Vector3(1.5, 4, 44))
	wall(Vector3(0, 2, -22), Vector3(45, 4, 1.5))
	for x in [-13.5, 13.5]:
		wall(Vector3(x, 2, 22), Vector3(18, 4, 1.5))
	for x in [-22.0, 22.0]:
		for z in [-22.0, 22.0]:
			tower(Vector3(x, 0, z))
	var gate_start:= get_child_count()
	for x in [-4.5, 4.5]:
		box(Vector3(x, 3.1, 22), Vector3(2, 6.2, 2), "stone")
	box(Vector3(0, 5.5, 22), Vector3(8, 1.4, 2), "wood")
	register_siege_group(gate_start, Vector3(0, 0, 22), "Gatehouse", Vector3(11, 7, 2))
	house(Vector3(0, 0, -10), Vector3(14, 5.5, 10), true)
	house(Vector3(-12, 0, 6), Vector3(9, 3.5, 7), false)
	house(Vector3(12, 0, 6), Vector3(9, 3.5, 7), false)
	for i in range(8):
		box(Vector3(-16 + i % 4 * 1.25, 0.7, 15 + i / 4 * 1.1), Vector3(1, 1.4, 1), "wood")
	var crops:= Nature.wheat(Vector2(16, 24))
	add_child(crops)
	crops.position = Vector3(39, 0, 0.75)
	var forest: Array[Transform3D] = []
	for i in range(150):
		var x:= rng.randf_range(-120, 120)
		var z:= rng.randf_range(-120, 120)
		if absf(x) < 54 and absf(z) < 46: continue
		var scale_value:= rng.randf_range(0.75, 1.45)
		forest.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * scale_value), Vector3(x, height(x, z), z)))
	batch_forest(forest)
	for i in range(24):
		var x:= rng.randf_range(-115, 115)
		var z:= rng.randf_range(-115, 115)
		if absf(x) < 50 and absf(z) < 45: continue
		var rock:= Nature.boulder(i, "field")
		add_child(rock)
		rock.position = Vector3(x, height(x, z), z)
		rock.rotation.y = i * 2.1
	atmosphere = Atmosphere.new()
	atmosphere.name = "Atmosphere"
	add_child(atmosphere)
	atmosphere.build(self, seed_value)
	for i in range(10):
		person(Vector3(-8 + i * 1.7, 0, 9 + sin(i * 2.0) * 4), i)

func height(x: float, z: float) -> float:
	if grid.is_empty(): return natural_height(x, z)
	var gx:= clampf((x + 128.0) / 4.0, 0.0, 63.999)
	var gz:= clampf((z + 128.0) / 4.0, 0.0, 63.999)
	var i:= int(gx)
	var j:= int(gz)
	var u:= gx - i
	var v:= gz - j
	var k:= j * 65 + i
	if u + v <= 1.0: return grid[k] + (grid[k + 1] - grid[k]) * u + (grid[k + 65] - grid[k]) * v
	return grid[k + 66] + (grid[k + 65] - grid[k + 66]) * (1.0 - u) + (grid[k + 1] - grid[k + 66]) * (1.0 - v)

func compute_grid() -> void:
	grid.resize(65 * 65)
	for j in 65:
		for i in 65:
			var x:= i * 4.0 - 128.0
			var z:= j * 4.0 - 128.0
			var strongest:= 0.0
			var total:= 0.0
			var level:= 0.0
			for pad in pads:

				var rect: Rect2 = pad[0].grow(4.0)
				var away:= Vector2(maxf(0.0, maxf(rect.position.x - x, x - rect.end.x)), maxf(0.0, maxf(rect.position.y - z, z - rect.end.y))).length()
				var weight:= 1.0 - smoothstep(0.0, 12.0, away)
				if weight <= 0.0: continue
				var share:= 1000000.0 if away <= 0.0 else pow(weight, 8.0) + 1e-06
				strongest = maxf(strongest, weight)
				total += share
				level += pad[1] * share
			var natural:= natural_height(x, z)
			grid[j * 65 + i] = natural if total <= 0.0 else lerpf(natural, level / total, strongest)


func set_pads(value: Array) -> bool:
	if value == pads: return false
	pads = value
	var before:= grid.duplicate()
	compute_grid()
	if before == grid: return false
	ground_mesh.mesh = ground_surface()
	return true

func natural_height(x: float, z: float) -> float:
	var blend:= smoothstep(45, 85, maxf(absf(x), absf(z)))
	if frontier:
		var regional:= ground_noise.get_noise_2d(x, z)
		if frontier_shape == 0: return regional * 10.0 * blend
		if frontier_shape == 1: return regional * 16.0 * blend
		return (regional * 12.0 + ground_noise.get_noise_2d(z * 0.72 + 300.0, x * 0.72) * 5.0) * blend
	return ground_noise.get_noise_2d(x, z) * 9.0 * blend

func mat(key: String) -> Material:
	if Visuals.COLORS.has(key): return Visuals.surface(key)
	if materials.has(key): return materials[key]
	var colors:= {"grass": Color("#657c43"), "dirt": Color("#8b7756"), "path": Color("#a79a77"), "stone": Color("#88877a"), "wood": Color("#60452c"), "roof": Color("#604238"), "leaf": Color("#355d32"), "crop": Color("#ac9e46"), "skin": Color("#c49370"), "blue": Color("#526a87"), "red": Color("#89483c"), "cloth": Color("#a29373")}
	var m:= StandardMaterial3D.new()
	m.albedo_color = colors.get(key, Color.WHITE)
	m.roughness = 0.92
	materials[key] = m
	return m

func add_mesh(mesh: Mesh, pos: Vector3, scl: Vector3, key: String) -> MeshInstance3D:
	var obj:= MeshInstance3D.new()
	obj.mesh = mesh
	obj.material_override = mat(key)
	obj.position = pos
	obj.scale = scl
	add_child(obj)
	return obj

func box(pos: Vector3, size: Vector3, key: String) -> MeshInstance3D:
	var mesh:= BoxMesh.new()
	mesh.size = size
	return add_mesh(mesh, pos, Vector3.ONE, key)

func wall(pos: Vector3, size: Vector3) -> void:
	var start:= get_child_count()
	box(pos, size, "stone")
	var horizontal:= size.x > size.z
	var length:= size.x if horizontal else size.z
	for i in range(int(length / 2.2)):
		var offset:= - length / 2 + 1 + i * 2.2
		var p:= pos + Vector3(offset if horizontal else 0, size.y / 2 + 0.4, 0 if horizontal else offset)
		box(p, Vector3(1.15, 0.8, size.z + 0.2) if horizontal else Vector3(size.x + 0.2, 0.8, 1.15), "stone")
	for level in range(1, 4):
		var p:= pos + Vector3(0, - size.y / 2 + level * 0.92, 0)
		box(p, Vector3(size.x + 0.02, 0.045, size.z + 0.02), "wood")
	register_siege_group(start, pos, "Wall section", size)

func tower(pos: Vector3) -> void:
	var start:= get_child_count()
	var mesh:= CylinderMesh.new()
	mesh.top_radius = 3.2
	mesh.bottom_radius = 3.5
	mesh.height = 7
	mesh.radial_segments = 12
	add_mesh(mesh, pos + Vector3.UP * 3.5, Vector3.ONE, "stone")
	for i in range(8):
		var a:= i * TAU / 8
		box(pos + Vector3(cos(a) * 2.65, 7.45, sin(a) * 2.65), Vector3(1.3, 0.9, 1.3), "stone")
	register_siege_group(start, pos, "Watchtower", Vector3(7, 7, 7))

func house(pos: Vector3, size: Vector3, keep: bool) -> void:
	var start:= get_child_count()
	var h:= size.y
	var key:= "stone" if keep else "plaster"

	for side in [-1, 1]:
		box(pos + Vector3(side * size.x / 2, h / 2, 0), Vector3(0.45, h, size.z), key)
	box(pos + Vector3(0, h / 2, - size.z / 2), Vector3(size.x, h, 0.5), key)
	for side in [-1, 1]:
		box(pos + Vector3(side * (size.x + 2) / 4, h / 2, size.z / 2), Vector3((size.x - 2) / 2, h, 0.5), key)
	box(pos + Vector3(0, h - 0.5, size.z / 2), Vector3(2, 1, 0.5), key)
	box(pos + Vector3(0, 0.12, 0), Vector3(size.x, 0.24, size.z), "wood")

	for side in [-1, 1]:
		var roof:= box(pos + Vector3(0, h + size.z * 0.13, side * size.z / 4), Vector3(size.x + 1, 0.24, size.z * 0.57), "roof")
		roof.rotation.x = side * 0.47
	for side in [-1, 1]:
		box(pos + Vector3(side * size.x / 2, h * 0.5, 0), Vector3(0.5, 0.15, size.z + 0.1), "wood")
	box(pos + Vector3(0, h * 0.55, size.z / 2 + 0.3), Vector3(size.x, 0.18, 0.18), "wood")
	for side in [-1.0, 1.0]:
		for x in [ - size.x * 0.33, size.x * 0.33]:
			box(pos + Vector3(x, h * 0.62, side * (size.z * 0.5 + 0.27)), Vector3(1.15, 1.1, 0.08), "roof")
			box(pos + Vector3(x, h * 0.62 + 0.57, side * (size.z * 0.5 + 0.32)), Vector3(1.4, 0.12, 0.22), "wood")
		if not keep:
			for x in [ - size.x * 0.42, size.x * 0.42]:
				box(pos + Vector3(x, h * 0.46, side * (size.z * 0.5 + 0.28)), Vector3(0.18, h * 0.9, 0.14), "wood")
	register_siege_group(start, pos, "Keep" if keep else "House", size)

func tree(pos: Vector3, s: float) -> void:
	var trunk:= CylinderMesh.new()
	trunk.top_radius = 0.16
	trunk.bottom_radius = 0.3
	trunk.height = 4
	add_mesh(trunk, pos + Vector3.UP * 2 * s, Vector3.ONE * s, "wood")
	for i in range(3):
		var canopy:= CylinderMesh.new()
		canopy.top_radius = 0.03
		canopy.bottom_radius = 2.1 - i * 0.45
		canopy.height = 3
		canopy.radial_segments = 8
		add_mesh(canopy, pos + Vector3.UP * (3.0 + i * 1.35) * s, Vector3.ONE * s, "leaf")

func batch_forest(trees: Array[Transform3D]) -> void:
	Atmosphere.plant_oaks(self, trees)

func forest_size() -> int:
	var total:= 0
	for child in get_children():
		if child is MultiMeshInstance3D and child.name.begins_with("ForestCanopies"):
			total += child.multimesh.instance_count
	return total

func person(pos: Vector3, index: int) -> void:
	var root:= Node3D.new()
	root.name = "Resident_%02d" % index
	root.position = pos
	add_child(root)
	var colors:= ["blue", "red", "cloth"]
	var torso:= CapsuleMesh.new()
	torso.radius = 0.27
	torso.height = 0.82
	var body:= add_mesh(torso, Vector3(0, 1.07, 0), Vector3.ONE, colors[index % 3])
	body.reparent(root, false)
	var head:= SphereMesh.new()
	head.radius = 0.19
	head.height = 0.38
	var face:= add_mesh(head, Vector3(0, 1.68, 0), Vector3.ONE, "skin")
	face.reparent(root, false)
	for side in [-1, 1]:
		var leg:= box(Vector3(side * 0.15, 0.4, 0), Vector3(0.22, 0.8, 0.23), "wood")
		leg.reparent(root, false)
		var arm:= box(Vector3(side * 0.36, 1.05, 0), Vector3(0.17, 0.65, 0.18), colors[index % 3])
		arm.reparent(root, false)

func terrain() -> void:
	compute_grid()
	ground_mesh = add_mesh(ground_surface(), Vector3.ZERO, Vector3.ONE, "grass")

func ground_surface() -> ArrayMesh:
	var st:= SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in range(-128, 128, 4):
		for z in range(-128, 128, 4):
			var a:= Vector3(x, height(x, z), z)
			var b:= Vector3(x + 4, height(x + 4, z), z)
			var c:= Vector3(x, height(x, z + 4), z + 4)
			var d:= Vector3(x + 4, height(x + 4, z + 4), z + 4)
			for p in [a, b, c, b, d, c]:
				st.add_vertex(p)
	st.index()
	st.generate_normals()
	return st.commit()


func register_siege_group(start: int, pos: Vector3, kind: String, size: Vector3) -> void:
	var key: String = "%s_%d" % [kind, siege_groups.size()]
	var nodes: Array = []
	for i in range(start, get_child_count()): nodes.append(get_child(i))
	siege_groups[key] = {"nodes": nodes, "pos": Vector2(pos.x, pos.z), "kind": kind, "size": size}
