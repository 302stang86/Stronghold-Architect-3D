extends RefCounted

const GATE := Vector2(0, 13)
const BEND := Vector2(21, 17)
const OVERLOOK := Vector2(30, -36)
const WELL := Vector2(44, -55)
const LEDGER := Vector2(45.5, -65.2)
const WAGON := Vector2(54.2, -51)
const SMOLDER := Vector2(50, -60)

const WELL_CLUE := 1
const LEDGER_CLUE := 2
const WAGON_CLUE := 4
const ALL_CLUES := WELL_CLUE | LEDGER_CLUE | WAGON_CLUE

const ROAD := [
	Vector2(0, 12), Vector2(0, 16), Vector2(5, 18), Vector2(16, 18), BEND,
	Vector2(23, 9), Vector2(23, -6), Vector2(25, -21), OVERLOOK,
	Vector2(34, -46), Vector2(39, -54), Vector2(42, -52.9), Vector2(46, -53), Vector2(53, -56), Vector2(62, -61)
]

static func build(world: Node3D) -> void:
	build_road(world)
	for plot in [
		[Vector2(39, -62), Vector3(6.6, 3.05, 5.4)],
		[Vector2(46, -68), Vector3(7.5, 3.34, 5.8)],
		[Vector2(55, -64), Vector3(6.4, 2.86, 5.8)],
		[Vector2(59, -54), Vector3(5.6, 2.95, 5.2)],
		[Vector2(42, -48), Vector3(5.4, 2.6, 4.4)]
	]:
		world.house(ground_point(world, plot[0]), plot[1], false)
	build_well(world)
	build_wagon(world)
	build_ledger(world)
	build_hearth(world)
	for pos in [Vector2(33,-38), Vector2(37,-52), Vector2(56,-56)]:
		world.box(ground_point(world, pos) + Vector3.UP * 0.65, Vector3(0.16, 1.3, 0.16), "wood")
		world.box(ground_point(world, pos) + Vector3.UP * 1.05, Vector3(0.61, 0.21, 0.17), "wood")

static func ground_point(world: Node3D, point: Vector2) -> Vector3:
	return Vector3(point.x, world.height(point.x, point.y), point.y)

static func build_road(world: Node3D) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points: Array[Vector2] = []
	for segment in range(1, ROAD.size()):
		var from: Vector2 = ROAD[segment - 1]
		var to: Vector2 = ROAD[segment]
		var subdivisions := ceili(from.distance_to(to) / 1.6)
		for step in subdivisions:
			points.append(from.lerp(to, float(step) / subdivisions))
	points.append(ROAD.back())
	var last_left := Vector3.ZERO
	var last_right := Vector3.ZERO
	for i in points.size():
		var axis := points[mini(i+1, points.size()-1)] - points[maxi(0,i-1)]
		var edge := axis.orthogonal().normalized() * (1.67 + sin(i * 1.46) * 0.18)
		var left := ground_point(world, points[i] - edge) + Vector3.UP * 0.092
		var right := ground_point(world, points[i] + edge) + Vector3.UP * 0.092
		if i > 0:
			for vertex in [last_left, left, last_right, last_right, left, right]:
				surface.set_normal(Vector3.UP)
				surface.add_vertex(vertex)
		last_left = left
		last_right = right
	var road := MeshInstance3D.new()
	road.mesh = surface.commit()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("#9b8c6d")
	material.roughness = 0.94
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	road.material_override = material
	world.add_child(road)

static func build_well(world: Node3D) -> void:
	var center := ground_point(world, WELL)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.68
	ring.outer_radius = 1.07
	ring.ring_segments = 12
	world.add_mesh(ring, center + Vector3.UP * 0.56, Vector3(1, 2.7, 1), "stone")
	var water := CylinderMesh.new()
	water.top_radius = 0.72
	water.bottom_radius = 0.72
	water.height = 0.07
	world.add_mesh(water, center + Vector3.UP * 0.23, Vector3.ONE, "blue")
	for side in [-1,1]:
		world.box(center + Vector3(side * 0.89, 1.24, 0), Vector3(0.16, 2.47, 0.17), "wood")
	world.box(center + Vector3.UP * 2.51, Vector3(2.17, 0.16, 0.21), "wood")
	world.box(center + Vector3(0.21, 1.5, 0.05), Vector3(0.04, 1.86, 0.04), "wood")
	world.box(center + Vector3(0.21, 0.57, 0.05), Vector3(0.22, 0.23, 0.22), "wood")
	var body := StaticBody3D.new()
	body.position = center + Vector3.UP * 0.45
	var shape := CylinderShape3D.new()
	shape.radius = 1.02
	shape.height = 0.9
	var collider := CollisionShape3D.new()
	collider.shape = shape
	body.add_child(collider)
	world.add_child(body)

static func build_wagon(world: Node3D) -> void:
	var center := ground_point(world, WAGON + Vector2(0.9, -1.35))
	world.box(center + Vector3(0, 0.72, 0), Vector3(2.02, 0.22, 2.72), "wood")
	for side in [-1, 1]:
		world.box(center + Vector3(side * 0.99, 1.02, 0), Vector3(0.13, 0.44, 2.72), "wood")
		world.box(center + Vector3(side * 0.46, 0.68, 1.88), Vector3(0.12, 0.12, 1.27), "wood")
		var wheel := TorusMesh.new()
		wheel.inner_radius = 0.39
		wheel.outer_radius = 0.52
		var facing := PI / 2 if side == -1 else 1.08
		var wheel_point := center + Vector3(side * 1.13, 0.54 if side == -1 else 0.24, -0.29)
		world.add_mesh(wheel, wheel_point, Vector3.ONE, "wood").rotation.z = facing
		for i in 5:
			var spoke: MeshInstance3D = world.box(wheel_point, Vector3(0.09, 0.83, 0.075), "wood")
			spoke.rotation = Vector3(i * PI / 5, 0, facing - PI / 2)
	for i in 3:
		var rut: MeshInstance3D = world.box(ground_point(world, Vector2(WAGON.x - 0.45 + i * 0.31, WAGON.y + 0.28)) + Vector3.UP * 0.062,
			Vector3(0.13, 0.018, 1.68), "dirt")
		rut.rotation.y = -0.29

static func build_ledger(world: Node3D) -> void:
	var ground := ground_point(world, LEDGER + Vector2(-0.65, 0.42))
	world.box(ground + Vector3.UP * 0.32, Vector3(0.89, 0.62, 0.67), "wood")
	world.box(ground + Vector3.UP * 0.65, Vector3(0.46, 0.061, 0.40), "roof").rotation.y = 0.24
	world.box(ground + Vector3.UP * 0.688, Vector3(0.41, 0.027, 0.36), "cloth").rotation.y = 0.24
	for i in 3:
		world.box(ground + Vector3(-0.07, 0.705, 0.06 * i - 0.065), Vector3(0.23, 0.012, 0.017), "wood").rotation.y = 0.24

static func build_hearth(world: Node3D) -> void:
	var center := ground_point(world, SMOLDER)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.56
	ring.outer_radius = 0.83
	ring.ring_segments = 9
	world.add_mesh(ring, center + Vector3.UP * 0.16, Vector3(1, 1.7, 1), "stone")
	for i in 4:
		world.box(center + Vector3(i * 0.18 - 0.28, 0.13, 0), Vector3(0.24, 0.20, 0.66), "wood").rotation.y = i * 0.71
