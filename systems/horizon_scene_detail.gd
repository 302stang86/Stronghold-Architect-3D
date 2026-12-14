extends RefCounted

const CONCRETE = preload("res://shaders/horizon_concrete.gdshader")
const GRASS = preload("res://shaders/horizon_grass.gdshader")

static func concrete(color: Color, wetness: float = 0) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = CONCRETE
	material.set_shader_parameter("tint", color)
	material.set_shader_parameter("wetness", wetness)
	return material

static func finish_street(city: Node3D, box: Callable, road: MeshInstance3D) -> void:
	road.material_override = concrete(Color("#414a54"), 0.84)
	var paving := concrete(Color("#777b7b"), 0.26)
	var slab := concrete(Color("#575e63"), 0.29)
	for side in [-1.0, 1.0]:
		var sidewalk: MeshInstance3D = box.call(city, Vector3(side * 4.64, 0.078, -4), Vector3(1.83, 0.16, 33), Color.WHITE)
		sidewalk.material_override = paving
		for tile in 13:
			box.call(city, Vector3(side * 3.75, 0.105, 10 - tile * 2.4), Vector3(0.26, 0.22, 2.33), Color("#858986"))
		for floor_index in 3:
			box.call(city, Vector3(side * 5.43, 1.40 + floor_index * 2.32, -6.8), Vector3(0.14, 0.12, 16.7), Color("#37424b"))
			for bay in 6:
				var z := 0.15 - bay * 2.37
				var y := 2.22 + floor_index * 2.32
				box.call(city, Vector3(side * 5.45, y, z), Vector3(0.15, 1.37, 1.53), Color("#29353e"))
				var lit := (floor_index + bay) % 4 == 1
				var glazing: MeshInstance3D = box.call(city, Vector3(side * 5.36, y, z), Vector3(0.055, 1.08, 1.25),
					Color("#7f8275") if lit else Color("#4d6271"))
				var finish := glazing.material_override as StandardMaterial3D
				finish.roughness = 0.22
				finish.emission_enabled = lit
				finish.emission = Color("#9c8c68")
				finish.emission_energy_multiplier = 0.6
				box.call(city, Vector3(side * 5.317, y, z), Vector3(0.06, 1.11, 0.046), Color("#2c3b45"))
				box.call(city, Vector3(side * 5.30, y - 0.68, z), Vector3(0.31, 0.11, 1.63), Color("#7e8585"))
		for pier in 3:
			var panel: MeshInstance3D = box.call(city, Vector3(side * 5.39, 4.93, 1.06 - pier * 5.4),
				Vector3(0.25, 9.86, 0.30), Color.WHITE)
			panel.material_override = slab
		var door_z := -3.42 if side < 0 else -1.28
		box.call(city, Vector3(side * 5.37, 1.21, door_z), Vector3(0.22, 2.34, 2.4), Color("#33424a"))
		for jamb in [-1,1]:
			box.call(city, Vector3(side * 5.26, 1.17, door_z + jamb * 0.55),
				Vector3(0.09, 2.19, 1.02), Color("#617478"))
			box.call(city, Vector3(side * 5.17, 1.09, door_z + jamb * 0.18), Vector3(0.08, 0.38, 0.045), Color("#adc0bb"))
		box.call(city, Vector3(side * 4.88, 2.61, door_z), Vector3(1.36, 0.16, 2.81), Color("#46525a"))
		var sign := Label3D.new()
		sign.text = "RESEARCH ANNEX" if side < 0 else "EMERGENCY"
		sign.font = preload("res://assets/ui/campaign_hud.fnt")
		sign.font_size = 20
		sign.pixel_size = 0.009
		sign.modulate = Color("#d4ded7")
		sign.outline_size = 0
		city.add_child(sign)
		sign.position = Vector3(side * 5.17, 2.89, door_z)
		sign.rotation.y = -side * PI / 2
		for fixture in [-8.0, 7.0]:
			box.call(city, Vector3(side * 3.87, 1.91, fixture), Vector3(0.086, 3.65, 0.086), Color("#323b41"))
			box.call(city, Vector3(side * 3.51, 3.72, fixture), Vector3(0.76, 0.092, 0.09), Color("#323b41"))
			box.call(city, Vector3(side * 3.19, 3.64, fixture), Vector3(0.31, 0.10, 0.28), Color("#a6a887"))
		var ambient := OmniLight3D.new()
		ambient.light_color = Color("#bdc6ad")
		ambient.light_energy = 1.35
		ambient.omni_range = 7.1
		city.add_child(ambient)
		ambient.position = Vector3(side * 3.22, 3.45, 6.9)
	for i in 5:
		var stripe: MeshInstance3D = box.call(city, Vector3(-2.8 + i * 1.28, 0.026, -4.63),
			Vector3(0.58, 0.021, 1.65), Color("#a0a29a"))
		stripe.rotation.y = 0.035
	var puddle := StandardMaterial3D.new()
	puddle.albedo_color = Color("#465560")
	puddle.roughness = 0.20
	puddle.metallic = 0.16
	for i in 11:
		var water := MeshInstance3D.new()
		var shallow := CylinderMesh.new()
		shallow.top_radius = 0.5
		shallow.bottom_radius = 0.52
		shallow.height = 0.018
		shallow.radial_segments = 14
		water.mesh = shallow
		water.material_override = puddle
		city.add_child(water)
		water.position = Vector3(sin(i * 2.1) * 3.45, 0.017 + i * 0.0006, 11.2 - i * 1.65)
		water.scale = Vector3(0.76 + absf(sin(i)) * 1.46, 1, 0.55 + absf(cos(i)) * 1.15)

static func dress_meadow(world: Node3D) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for blade in 6:
		var angle := blade * 2.399963
		var origin := Vector3(cos(angle), 0, sin(angle)) * (0.04 + float(blade % 3) * 0.058)
		var span := Vector3(sin(angle), 0, -cos(angle)) * 0.036
		var lean := origin.normalized() * 0.11
		var height := 0.22 + float(blade % 3) * 0.098
		var vertices := [origin - span, origin + span, origin + lean * 0.56 + Vector3.UP * height * 0.62,
			origin + span, origin + lean + Vector3.UP * height, origin + lean * 0.56 + Vector3.UP * height * 0.62]
		for i in vertices.size():
			surface.set_uv(Vector2(float(i % 2), [0.0, 0.0, 0.62, 0.0, 1.0, 0.62][i]))
			surface.add_vertex(vertices[i])
	surface.generate_normals()
	var instance := MultiMeshInstance3D.new()
	var clumps := MultiMesh.new()
	clumps.transform_format = MultiMesh.TRANSFORM_3D
	clumps.mesh = surface.commit()
	var transforms: Array[Transform3D] = []
	var random := RandomNumberGenerator.new()
	random.seed = 567131
	for i in 3400:
		var x := random.randf_range(-40, 38)
		var z := random.randf_range(17, 69)
		if absf(x) < 3.2 and z < 30 or Vector2(x + 7, z - 24).length() < 3.6:
			continue
		var growth := (sin(x * 0.18 + 1.4) + cos(z * 0.29 + x * 0.15)) * 0.5
		if random.randf() > 0.58 + growth * 0.26:
			continue
		var basis := Basis(Vector3.UP, random.randf_range(0.0, TAU)).scaled(Vector3.ONE * random.randf_range(0.58, 1.65))
		transforms.append(Transform3D(basis, Vector3(x, world.height(x, z) - 0.032, z)))
	clumps.instance_count = transforms.size()
	for i in transforms.size():
		clumps.set_instance_transform(i, transforms[i])
	instance.multimesh = clumps
	var material := ShaderMaterial.new()
	material.shader = GRASS
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(instance)
