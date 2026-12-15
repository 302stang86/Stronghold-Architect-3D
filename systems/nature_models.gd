extends RefCounted

const DIR:= "res://shaders/landscape/"
static var cache: Dictionary = {}

static func atmosphere() -> GDScript:
	return load("res://systems/atmosphere.gd")

static func rock_material(tint: Color, vein: Color = Color.BLACK, amount: float = 0.0, shine: float = 0.0, moss: float = 0.0) -> ShaderMaterial:
	var key:= "rock%s%s%s%s%s" % [tint, vein, amount, shine, moss]
	if cache.has(key): return cache[key]
	if not cache.has("rock_tex"):
		cache.rock_tex = atmosphere().surface(57, Color(0.18, 0.17, 0.15), Color(0.34, 0.32, 0.29), Color(0.52, 0.5, 0.45), 0.4, false, 7.0)
	var m:= ShaderMaterial.new()
	m.shader = load(DIR + "rock.gdshader")
	m.set_shader_parameter("albedo_tex", cache.rock_tex[0])
	m.set_shader_parameter("normal_tex", cache.rock_tex[1])
	for pair in [["tint", tint], ["vein", vein], ["vein_amount", amount], ["shine", shine], ["moss", moss]]:
		m.set_shader_parameter(pair[0], pair[1])
	cache[key] = m
	return m


static func lump(variant: int) -> ArrayMesh:
	var key:= "lump%d" % variant
	if cache.has(key): return cache[key]
	var noise:= FastNoiseLite.new()
	noise.seed = 300 + variant
	noise.frequency = 0.9
	var ball:= SphereMesh.new()
	ball.radial_segments = 14
	ball.rings = 8
	ball.radius = 1.0
	ball.height = 2.0
	var arrays:= ball.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var st:= SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for index in indices:
		var v:= verts[index]
		var push:= 1.0 + noise.get_noise_3dv(v * 1.4) * 0.75 + noise.get_noise_3dv(v * 3.5) * 0.2
		var p:= v * push
		p.y = maxf(p.y, -0.45)
		st.add_vertex(p)
	st.generate_normals()
	cache[key] = st.commit()
	return cache[key]

static func stone(parent: Node3D, variant: int, at: Vector3, size: Vector3, material: Material) -> void:
	var node:= MeshInstance3D.new()
	node.mesh = lump(posmod(variant, 4))
	node.material_override = material
	node.position = at + Vector3.UP * size.y * 0.3
	node.scale = size
	node.rotation.y = variant * 1.7
	parent.add_child(node)

static func boulder(variant: int, _kind: String) -> Node3D:
	var a:= Node3D.new()
	var m:= rock_material(Color(0.9, 0.88, 0.84), Color.BLACK, 0.0, 0.0, 0.6)
	stone(a, variant, Vector3.ZERO, Vector3(1.3, 0.9, 1.1), m)
	stone(a, variant + 1, Vector3(1.1, 0, 0.6), Vector3(0.55, 0.45, 0.6), m)
	return a

static func part(parent: Node3D, mesh: Mesh, material: Material, at: Vector3, size: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var node:= MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.scale = size
	parent.add_child(node)
	return node

static func flat(color: Color, rough: float = 0.85, metal: float = 0.0) -> StandardMaterial3D:
	var key:= "flat%s%s%s" % [color, rough, metal]
	if cache.has(key): return cache[key]
	var m:= StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	cache[key] = m
	return m

static func ball(radius: float) -> SphereMesh:
	var key:= "ball%s" % radius
	if cache.has(key): return cache[key]
	var mesh:= SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	cache[key] = mesh
	return mesh


static func wheat(size: Vector2, green: bool = false) -> MultiMeshInstance3D:
	if not cache.has("tuft"): cache.tuft = atmosphere().clump(14, 3, 0.022)
	var r:= RandomNumberGenerator.new()
	r.seed = int(size.x * 31 + size.y)
	var mm:= MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = cache.tuft
	mm.instance_count = int(size.x * size.y * 4.0)
	for i in mm.instance_count:

		var x:= floorf(r.randf() * size.x) + 0.5 + r.randf_range(-0.16, 0.16) - size.x / 2
		var z:= r.randf_range( - size.y / 2, size.y / 2)
		var basis:= Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(0.7, r.randf_range(0.55, 0.8), 0.7))
		mm.set_instance_transform(i, Transform3D(basis, Vector3(x, 0, z)))
	var m:= ShaderMaterial.new()
	m.shader = load(DIR + "stalk.gdshader")
	if green:
		m.set_shader_parameter("low_color", Color(0.1, 0.16, 0.04))
		m.set_shader_parameter("high_color", Color(0.48, 0.58, 0.22))
	var node:= MultiMeshInstance3D.new()
	node.multimesh = mm
	node.material_override = m
	return node

static func bush(parent: Node3D, at: Vector3, size: float, variant: int) -> void:
	var oak: Dictionary = atmosphere().oak_assets()

	var holder:= Node3D.new()
	holder.position = at
	holder.scale = Vector3.ONE * size
	holder.rotation.y = variant * 2.3
	parent.add_child(holder)
	part(holder, oak.variants[variant % 3][1], oak.leaves, Vector3(0, -0.55, 0), Vector3(0.26, 0.22, 0.26))
	var r:= RandomNumberGenerator.new()
	r.seed = variant + 5
	for i in 14:
		var around:= r.randf() * TAU
		var lift:= r.randf_range(0.25, 0.95)
		var reach:= r.randf_range(0.55, 0.85) * sqrt(1.0 - pow(lift - 0.5, 2))
		part(holder, ball(0.075), flat(Color("#a3243b"), 0.45), Vector3(cos(around) * reach, lift, sin(around) * reach))

static func resource(kind: String, parent: Node3D) -> void:
	if kind == "wood":
		var oak: Dictionary = atmosphere().oak_assets()
		for i in 3:
			var holder:= Node3D.new()
			holder.position = Vector3(i * 1.7 - 1.7, 0, (i % 2) * 0.9 - 0.4)
			holder.scale = Vector3.ONE * [0.52, 0.66, 0.47][i]
			holder.rotation.y = i * 2.1
			parent.add_child(holder)
			part(holder, oak.variants[i][0], oak.bark, Vector3.ZERO)
			part(holder, oak.variants[i][1], oak.leaves, Vector3.ZERO)

		var trunk:= CylinderMesh.new()
		trunk.top_radius = 0.17
		trunk.bottom_radius = 0.2
		trunk.height = 1.8
		for i in 3:
			var log_node:= part(parent, trunk, flat(Color("#5a4129")), Vector3(0.2, 0.18 + 0.27 * (i / 2), 1.35 + 0.34 * (i % 2) - 0.17 * (i / 2)))
			log_node.rotation.z = PI / 2
	elif kind == "food":
		for i in 3: bush(parent, Vector3(i * 1.5 - 1.5, 0, (i % 2) * 0.7 - 0.3), 0.95, i)
	elif kind == "fish":
		var water:= CylinderMesh.new()
		water.top_radius = 2.3
		water.bottom_radius = 2.5
		water.height = 0.14
		part(parent, water, flat(Color("#24485a"), 0.08, 0.5), Vector3(0, 0.09, 0))
		var rim:= rock_material(Color(0.75, 0.72, 0.66))
		for i in 14:
			var a:= TAU * i / 14.0
			stone(parent, i, Vector3(cos(a) * 2.45, 0, sin(a) * 2.45), Vector3(0.4, 0.3, 0.38), rim)
		for i in 5:
			var a:= i * 1.9
			var fish:= part(parent, ball(0.2), flat(Color("#9db3bd"), 0.3, 0.7), Vector3(cos(a) * 1.2, 0.17, sin(a) * 1.2), Vector3(2.0, 0.35, 0.6))
			fish.rotation.y = - a - PI / 2
		for i in 3:
			var reeds:= wheat(Vector2(1, 1), true)
			reeds.position = Vector3(cos(i * 2.2) * 2.1, 0.1, sin(i * 2.2) * 2.1)
			reeds.scale = Vector3(1, 1.4, 1)
			parent.add_child(reeds)
	elif kind == "clay":
		var clay:= rock_material(Color(1.35, 0.72, 0.46))
		stone(parent, 0, Vector3(-0.3, -0.15, 0), Vector3(1.7, 0.55, 1.4), clay)
		stone(parent, 1, Vector3(1.3, -0.1, 0.5), Vector3(0.9, 0.45, 0.8), clay)
		for i in 7:
			stone(parent, i, Vector3(cos(i * 2.4) * 1.8, 0, sin(i * 2.4) * 1.4), Vector3.ONE * 0.22, clay)
	else:
		var material:= rock_material(Color(0.95, 0.93, 0.9), Color.BLACK, 0.0, 0.0, 0.35)
		if kind == "ore": material = rock_material(Color(0.62, 0.55, 0.52), Color("#9c3d20"), 0.55, 0.25)
		elif kind == "gold_ore": material = rock_material(Color(0.7, 0.66, 0.58), Color("#f2bc34"), 0.42, 1.0)
		elif kind == "silver_ore": material = rock_material(Color(0.55, 0.57, 0.62), Color("#e3ebf2"), 0.42, 1.0)
		elif kind == "copper_ore": material = rock_material(Color(0.62, 0.58, 0.52), Color("#2fae8c"), 0.5, 0.4)
		stone(parent, 0, Vector3(-0.2, 0, 0), Vector3(1.25, 1.15, 1.1), material)
		stone(parent, 1, Vector3(1.25, 0, 0.35), Vector3(0.85, 0.75, 0.9), material)
		stone(parent, 2, Vector3(-1.45, 0, 0.45), Vector3(0.75, 0.6, 0.7), material)
		stone(parent, 3, Vector3(0.45, 0, 1.2), Vector3(0.4, 0.3, 0.4), material)
