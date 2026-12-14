extends Node3D

const DURATION := 10.6
const IMPACT := 4.9
const FALL_START := 2.95
const PRY_DURATION := 1.7
const ARRIVAL_AUDIO = preload("res://assets/audio/horizon_arrival.wav")
const DOOR_AUDIO = preload("res://assets/audio/horizon_door.wav")
const FLAME = preload("res://shaders/horizon_flame.gdshader")
const SCORCH = preload("res://shaders/horizon_scorch.gdshader")

const PARKED_ANGLE := Vector3(-0.045, 0, -0.095)
const FLIGHT_START := Vector3(-11, 24, -13)

var vehicle := Node3D.new()
var rift := Node3D.new()
var wreck_effects := Node3D.new()
var impact_cloud := Node3D.new()
var doors: Array[Node3D] = []
var dust := CPUParticles3D.new()
var trail := CPUParticles3D.new()
var audio := AudioStreamPlayer.new()
var finished_impact := false
var mirror := Node3D.new()
var smoke := CPUParticles3D.new()
var smoke_alpha: GradientTexture2D
var kit := Node3D.new()
var firelight := OmniLight3D.new()
var effect_time := 0.0

func _ready() -> void:
	add_child(vehicle)
	make_vehicle()
	add_child(rift)
	rift.position = FLIGHT_START + Vector3(-1.5, 1.3, -0.4)
	make_rift()

	add_child(wreck_effects)
	wreck_effects.position = Vector3(-2.25, 0.06, 2.65)
	firelight.light_color = Color("#ff8c43")
	firelight.light_energy = 2.0
	firelight.omni_range = 6.8
	wreck_effects.add_child(firelight)
	firelight.position.y = 0.85
	build_scorch()
	for i in 6:
		var flame_mesh := QuadMesh.new()
		flame_mesh.size = Vector2(0.79, 0.70 + float(i % 3) * 0.22)
		var flame := part(wreck_effects, flame_mesh, Vector3(sin(i * 2.1) * 0.37, flame_mesh.size.y * 0.49, cos(i * 2.1) * 0.34),
			Color.WHITE)
		var hot := ShaderMaterial.new()
		hot.shader = FLAME
		hot.set_shader_parameter("phase", float(i) * 1.39)
		flame.material_override = hot
		flame.rotation.y = i * PI * 0.41
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	make_particles(wreck_effects, smoke, 37, 4.2, 0.67, Color("#534f4b"),
		Vector3.UP, Vector3(0.66, 0.54, 0.1), 0.75, 1.8, 31.0, false)
	smoke.position.y = 0.62

	add_child(impact_cloud)
	impact_cloud.hide()
	for i in 15:
		var puff := SphereMesh.new()
		puff.radial_segments = 10
		puff.rings = 5
		var ash := part(impact_cloud, puff, Vector3.ZERO, Color("#aa8b67"))
		ash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		ash.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ash.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	add_child(dust)
	make_particles(self, dust, 67, 2.7, 0.37, Color("#a88d6d"),
		Vector3.UP, Vector3(0, -1.8, 0), 2.0, 6.6, 78.0, true)
	dust.position.y = 0.28
	make_particles(vehicle, trail, 45, 1.35, 0.32, Color("#817680"),
		Vector3.UP, Vector3(0, 0.75, 0), 0.9, 2.8, 45.0, false)
	trail.position = Vector3(0, 1.55, -0.8)
	var body := StaticBody3D.new()
	body.position = Vector3(0, 1.02, -0.82)
	add_child(body)
	var bounds := BoxShape3D.new()
	bounds.size = Vector3(2.61, 2.04, 5.22)
	var collider := CollisionShape3D.new()
	collider.shape = bounds
	body.add_child(collider)
	add_child(audio)
	audio.volume_db = -4
	show_parked(false)

func _process(delta: float) -> void:
	if not wreck_effects.is_visible_in_tree():
		return
	effect_time += delta
	firelight.light_energy = 1.56 + sin(effect_time * 9.0) * 0.28 + sin(effect_time * 17.2) * 0.16

func build_scorch() -> void:
	for i in 6:
		var mark := PlaneMesh.new()
		mark.size = Vector2(3.6, 2.2) if i == 0 else Vector2(0.82 + i * 0.26, 0.75 + i * 0.12)
		var ash := part(wreck_effects, mark, Vector3(i * 0.47 - 0.33, -0.039 + i * 0.003, i * 0.45),
			Color.WHITE)
		var soot := ShaderMaterial.new()
		soot.shader = SCORCH
		soot.set_shader_parameter("phase", float(i))
		ash.material_override = soot
		ash.rotation.y = 0.37 + i * 0.24
	for i in 17:
		var size := 0.13 + absf(sin(i * 7.1)) * 0.18
		var wreckage := box(wreck_effects, Vector3(cos(i * 2.39) * (0.67 + i * 0.10), size * 0.22,
			sin(i * 2.39) * (0.63 + i * 0.07)), Vector3(size * 1.35, size * 0.58, size), Color("#514742"))
		wreckage.rotation = Vector3(i * 0.58, i * 2.39, i * 0.23)

func material(tint: Color, glowing: bool = false) -> StandardMaterial3D:
	var surface := StandardMaterial3D.new()
	surface.albedo_color = tint
	surface.roughness = 0.77
	if glowing:
		surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return surface

func part(parent: Node3D, mesh: Mesh, point: Vector3, tint: Color, glowing: bool = false) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material(tint, glowing)
	parent.add_child(node)
	node.position = point
	return node

func box(parent: Node3D, point: Vector3, size: Vector3, tint: Color, glowing: bool = false) -> MeshInstance3D:
	var shape := BoxMesh.new()
	shape.size = size
	return part(parent, shape, point, tint, glowing)

func stroke(parent: Node3D, from: Vector3, to: Vector3, width: float, tint: Color) -> void:
	var chord := to - from
	var beam := box(parent, (from + to) * 0.5, Vector3(width, chord.length(), width), tint, true)
	beam.quaternion = Quaternion(Vector3.UP, chord.normalized())

func make_vehicle() -> void:
	var ivory := Color("#dddcd0")
	var stripe := Color("#a82c38")
	var rubber := Color("#29292a")
	var metal := Color("#6b747b")
	var glass := Color("#405966")
	box(vehicle, Vector3(0, 0.49, 0), Vector3(2.37, 0.42, 5.95), rubber)
	box(vehicle, Vector3(0, 0.92, -2.35), Vector3(2.38, 0.70, 2.20), ivory)
	box(vehicle, Vector3(0, 1.44, -1.72), Vector3(2.35, 1.12, 1.04), ivory)
	box(vehicle, Vector3(0, 1.58, -2.25), Vector3(1.88, 0.48, 0.05), glass).rotation.x = -0.17
	box(vehicle, Vector3(0, 2.19, 0.04), Vector3(2.60, 0.15, 3.78), ivory)
	box(vehicle, Vector3(0, 1.37, -1.87), Vector3(2.53, 1.60, 0.14), ivory)
	box(vehicle, Vector3(0, 0.83, 0.09), Vector3(2.60, 0.16, 3.61), metal)
	box(vehicle, Vector3(0, 0.54, 1.99), Vector3(2.60, 0.125, 0.18), metal)
	box(vehicle, Vector3(0, 0.67, -3.52), Vector3(2.43, 0.18, 0.18), metal)
	box(vehicle, Vector3(0, 1.03, -3.47), Vector3(1.04, 0.21, 0.04), rubber)
	box(vehicle, Vector3(0, 2.37, -1.25), Vector3(1.82, 0.15, 0.26), stripe, true)
	build_interior()
	for side in [-1.0, 1.0]:
		box(vehicle, Vector3(side * 1.24, 1.43, 0.02), Vector3(0.12, 1.52, 3.75), ivory)
		box(vehicle, Vector3(side * 1.312, 1.28, 0.01), Vector3(0.036, 0.24, 3.69), stripe)
		box(vehicle, Vector3(side * 1.31, 1.71, -0.31), Vector3(0.035, 0.43, 0.76), glass)
		box(vehicle, Vector3(side * 1.18, 1.69, -1.83), Vector3(0.032, 0.44, 0.51), glass)
		box(vehicle, Vector3(side * 0.91, 1.04, -3.48), Vector3(0.41, 0.19, 0.06), Color("#f0e2c0"))
		box(vehicle, Vector3(side * 1.29, 1.78, 1.93), Vector3(0.12, 0.28, 0.08), stripe, true)
		for offset in [-2.41, 1.06]:
			var wheel := CylinderMesh.new()
			wheel.top_radius = 0.42
			wheel.bottom_radius = 0.42
			wheel.height = 0.30
			wheel.radial_segments = 16
			part(vehicle, wheel, Vector3(side * 1.17, 0.43, offset), rubber).rotation.z = PI * 0.5
			var hub := CylinderMesh.new()
			hub.top_radius = 0.23
			hub.bottom_radius = 0.23
			hub.height = 0.045
			hub.radial_segments = 12
			part(vehicle, hub, Vector3(side * 1.33, 0.43, offset), metal).rotation.z = PI * 0.5
		var hinge := Node3D.new()
		vehicle.add_child(hinge)
		hinge.position = Vector3(side * 1.18, 0.71, 1.89)
		doors.append(hinge)
		box(hinge, Vector3(-side * 0.58, 0.70, 0), Vector3(1.12, 1.37, 0.075), ivory)
		var window := box(hinge, Vector3(-side * 0.58, 0.96, 0.051), Vector3(0.75, 0.37, 0.043), glass)
		window.material_override.roughness = 0.27
		if side == 1.0:
			for shard in [Vector3(-0.89, 1.11, 0.077), Vector3(-0.29, 1.09, 0.077),
				Vector3(-0.84, 0.84, 0.077), Vector3(-0.45, 0.81, 0.077)]:
				stroke(hinge, Vector3(-0.63, 0.97, 0.077), shard, 0.008, Color("#a2b2b3"))
		box(hinge, Vector3(-side * 0.58, 0.55, 0.052), Vector3(1.12, 0.23, 0.035), stripe)
		box(hinge, Vector3(-side * 0.92, 0.46, 0.073), Vector3(0.22, 0.056, 0.066), metal)

	doors[1].add_child(mirror)
	mirror.position = Vector3(-0.77, 0.91, -0.09)
	box(mirror, Vector3.ZERO, Vector3(0.32, 0.21, 0.06), Color("#343c46")).rotation.z = -0.19
	box(mirror, Vector3(0, 0, -0.039), Vector3(0.28, 0.17, 0.023), Color("#80969b")).rotation.z = -0.19
	stroke(mirror, Vector3(-0.13, 0.09, -0.055), Vector3(0.025, -0.016, -0.055), 0.008, Color("#3c4950"))
	stroke(mirror, Vector3(0.025, -0.016, -0.055), Vector3(0.12, 0.078, -0.055), 0.006, Color("#3c4950"))
	stroke(mirror, Vector3(0.025, -0.016, -0.055), Vector3(0.06, -0.082, -0.055), 0.006, Color("#3c4950"))

func build_interior() -> void:
	var cabinet := Color("#657d82")
	var rail := Color("#96a6a8")
	box(vehicle, Vector3(0.82, 1.35, -0.53), Vector3(0.60, 0.91, 2.18), cabinet)
	box(vehicle, Vector3(0.81, 1.83, -0.52), Vector3(0.67, 0.08, 2.29), Color("#aab6b6"))
	for shelf in 3:
		var z := -1.24 + shelf * 0.67
		box(vehicle, Vector3(0.507, 1.39, z), Vector3(0.05, 0.68, 0.60), Color("#7b9398"))
		box(vehicle, Vector3(0.47, 1.52, z), Vector3(0.04, 0.043, 0.19), Color("#384a51"))
	box(vehicle, Vector3(-0.78, 1.08, -0.45), Vector3(0.65, 0.45, 2.36), Color("#45555e"))
	box(vehicle, Vector3(-0.78, 1.34, -0.45), Vector3(0.67, 0.16, 2.37), Color("#6e8b83"))
	for side in [-1,1]:
		box(vehicle, Vector3(side * 0.54, 0.96, 0.12), Vector3(0.047, 0.027, 2.93), rail)
	box(vehicle, Vector3(0.16, 2.066, -0.64), Vector3(0.10, 0.049, 1.68), Color("#b3bfbd"))
	vehicle.add_child(kit)
	kit.position = Vector3(0.49, 0.99, 1.34)
	kit.rotation.y = -0.22
	box(kit, Vector3(0, 0.125, 0), Vector3(0.43, 0.26, 0.32), Color("#a83e41"))
	for side in [-1,1]:
		box(kit, Vector3(side * 0.084, 0.29, 0), Vector3(0.034, 0.087, 0.045), Color("#533d40"))
	box(kit, Vector3(0, 0.327, 0), Vector3(0.20, 0.041, 0.039), Color("#533d40"))
	box(kit, Vector3(0, 0.158, 0.166), Vector3(0.13, 0.035, 0.018), Color("#e7e6d3"))
	box(kit, Vector3(0, 0.158, 0.171), Vector3(0.036, 0.13, 0.018), Color("#e7e6d3"))

func set_kit_taken(taken: bool) -> void:
	kit.visible = not taken

func make_rift() -> void:
	var seam := [
		Vector3(-5.7, -0.6, 0.25), Vector3(-3.9, 0.15, 0.0), Vector3(-2.1, -0.39, 0.08),
		Vector3(-0.83, 0.56, -0.16), Vector3(0.53, -0.12, 0.06), Vector3(1.95, 0.68, 0.1),
		Vector3(3.89, 0.41, -0.14), Vector3(5.6, 1.0, 0.18)
	]
	for i in range(1, seam.size()):
		stroke(rift, seam[i - 1], seam[i], 0.17, Color("#9051c4"))
		stroke(rift, seam[i - 1] + Vector3.BACK * 0.12, seam[i] + Vector3.BACK * 0.12, 0.061, Color("#e8d0ff"))
	for i in [2, 3, 5]:
		var bend: Vector3 = seam[i] + Vector3(0.76, 1.15 if i != 3 else -0.96, 0.1)
		stroke(rift, seam[i], bend, 0.042, Color("#b78be9"))
		stroke(rift, bend, bend + Vector3(0.96, 0.51 if i != 3 else -0.61, 0), 0.026, Color("#bd94ee"))

func make_particles(parent: Node3D, particles: CPUParticles3D, amount: int, duration: float,
		radius: float, tint: Color, direction: Vector3, gravity: Vector3, speed_min: float,
		speed_max: float, spread: float, burst: bool) -> void:
	if particles.get_parent() == null:
		parent.add_child(particles)
	particles.emitting = false
	particles.amount = amount
	particles.lifetime = duration
	particles.one_shot = burst
	particles.explosiveness = 0.92 if burst else 0.0
	particles.direction = direction
	particles.spread = spread
	particles.gravity = gravity
	particles.initial_velocity_min = speed_min
	particles.initial_velocity_max = speed_max
	particles.scale_amount_min = 0.36
	particles.scale_amount_max = 1.36
	particles.local_coords = false
	var tint_fade := Gradient.new()
	tint_fade.set_color(0, Color(1, 1, 1, 0.51))
	tint_fade.set_color(1, Color(1, 1, 1, 0))
	particles.color_ramp = tint_fade
	if smoke_alpha == null:
		smoke_alpha = GradientTexture2D.new()
		smoke_alpha.width = 64
		smoke_alpha.height = 64
		smoke_alpha.fill = GradientTexture2D.FILL_RADIAL
		smoke_alpha.fill_from = Vector2(0.5, 0.5)
		smoke_alpha.fill_to = Vector2(1.0, 0.5)
		var softness := Gradient.new()
		softness.set_color(0, Color.WHITE)
		softness.add_point(0.46, Color(1, 1, 1, 0.73))
		softness.set_color(2, Color(1, 1, 1, 0))
		smoke_alpha.gradient = softness
	var surface := material(tint, true)
	surface.vertex_color_use_as_albedo = true
	surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	surface.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	surface.billboard_keep_scale = true
	surface.albedo_texture = smoke_alpha
	var cloud := QuadMesh.new()
	cloud.size = Vector2.ONE * radius * 3.1
	cloud.material = surface
	particles.mesh = cloud
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func begin_arrival() -> void:
	finished_impact = false
	impact_cloud.hide()
	play_audio(ARRIVAL_AUDIO)
	update_arrival(0.0)

func update_arrival(elapsed: float) -> void:
	var descent := clampf((elapsed - FALL_START) / (IMPACT - FALL_START), 0.0, 1.0)
	var reveal := smoothstep(1.9, 2.75, elapsed)
	var fade := 1.0 - smoothstep(4.45, 5.1, elapsed)
	rift.visible = reveal * fade > 0.02
	rift.scale = Vector3(lerpf(0.12, 1, reveal * fade), lerpf(0.3, 1, reveal * fade), 1.0)
	if elapsed < IMPACT:
		vehicle.visible = elapsed >= FALL_START
		vehicle.position = FLIGHT_START.lerp(Vector3.ZERO, pow(descent, 1.85))
		vehicle.rotation = Vector3(0.55, -0.97, 0.48).lerp(PARKED_ANGLE, descent)
		trail.emitting = vehicle.visible
		wreck_effects.hide()
		return
	if not finished_impact:
		finished_impact = true
		show_parked(false)
		dust.restart()
		dust.emitting = true
	update_impact_cloud(elapsed - IMPACT)

func update_impact_cloud(age: float) -> void:
	impact_cloud.visible = age < 3.2
	if not impact_cloud.visible:
		return
	var spread := ease(clampf(age / 3.2, 0.0, 1.0), 0.45)
	for i in impact_cloud.get_child_count():
		var puff := impact_cloud.get_child(i) as MeshInstance3D
		var direction := i * 2.39996
		var travel := (0.65 + spread * 4.7) * (0.58 + 0.42 * sin(i * 1.64) * sin(i * 1.64))
		puff.position = Vector3(cos(direction) * travel, 0.51 + spread * (1.0 + sin(i * 0.84)), sin(direction) * travel)
		var size := (1.05 + spread * 1.88) * (0.76 + 0.24 * cos(i))
		puff.scale = Vector3(size, size * (0.72 + spread * 0.24), size)
		puff.material_override.albedo_color.a = 0.68 * (1.0 - smoothstep(0.48, 3.2, age))

func play_audio(stream: AudioStream) -> void:
	audio.stream = stream
	audio.play()

func finish_arrival() -> void:
	audio.stop()
	dust.emitting = false
	impact_cloud.hide()
	show_parked(false)

func show_parked(open: bool) -> void:
	rift.hide()
	trail.emitting = false
	vehicle.position = Vector3.ZERO
	vehicle.rotation = PARKED_ANGLE
	vehicle.show()
	wreck_effects.show()
	smoke.emitting = true
	set_door_progress(1.0 if open else 0.0)

func set_door_progress(progress: float) -> void:
	doors[0].rotation.y = -1.56 * progress
	doors[1].rotation.y = 1.56 * progress
