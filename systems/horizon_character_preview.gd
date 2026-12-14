extends SubViewportContainer

const Residents = preload("res://systems/residents.gd")
const Avatar = preload("res://systems/ruler_visual.gd")

var viewport := SubViewport.new()
var stage := Node3D.new()
var camera := Camera3D.new()
var turntable := Node3D.new()
var model: Node3D
var selected_slot := -1
var face_view := false
var head_height := 1.68
var dragging := false

func _ready() -> void:
	custom_minimum_size = Vector2(0, 272)
	stretch = true
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	viewport.msaa_3d = Viewport.MSAA_2X
	add_child(viewport)
	viewport.add_child(stage)
	stage.add_child(turntable)
	stage.add_child(camera)
	camera.current = true
	camera.near = 0.035

	var background := WorldEnvironment.new()
	background.environment = Environment.new()
	background.environment.background_mode = Environment.BG_COLOR
	background.environment.background_color = Color("#29383c")
	background.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	background.environment.ambient_light_color = Color("#9dabbc")
	background.environment.ambient_light_energy = 0.76
	stage.add_child(background)
	add_light(Vector3(-33, 23, 10), Color("#fff0dc"), 1.10)
	add_light(Vector3(-19, -141, 0), Color("#9db9df"), 0.67)

	var plinth := MeshInstance3D.new()
	var disk := CylinderMesh.new()
	disk.top_radius = 0.60
	disk.bottom_radius = 0.65
	disk.height = 0.07
	plinth.mesh = disk
	var matte := StandardMaterial3D.new()
	matte.albedo_color = Color("#465559")
	matte.roughness = 0.88
	plinth.material_override = matte
	stage.add_child(plinth)
	plinth.position.y = -0.045
	frame_model()

func add_light(angles: Vector3, tint: Color, energy: float) -> void:
	var source := DirectionalLight3D.new()
	source.rotation_degrees = angles
	source.light_color = tint
	source.light_energy = energy
	stage.add_child(source)

func show_slot(slot: int) -> void:
	if slot == selected_slot:
		return
	var packed := Residents.studio_asset(slot)
	if packed == null:
		return
	if is_instance_valid(model):
		turntable.remove_child(model)
		model.queue_free()
	var avatar := Avatar.new()
	avatar.model = packed
	model = avatar
	turntable.add_child(model)
	selected_slot = slot
	var skeleton := model.find_children("*", "Skeleton3D", true, false).front() as Skeleton3D
	var head := skeleton.find_bone("Head")
	head_height = 1.68
	if head >= 0:
		head_height = (skeleton.global_transform * skeleton.get_bone_global_pose(head).origin).y
	frame_model()

func set_face_view(value: bool) -> void:
	face_view = value
	frame_model()

func frame_model() -> void:
	if face_view:
		camera.fov = 35.0
		camera.position = Vector3(0, head_height + 0.013, -0.97)
		camera.look_at(Vector3(0, head_height - 0.065, 0))
	else:
		camera.fov = 34.0
		camera.position = Vector3(0, 1.14, -3.52)
		camera.look_at(Vector3(0, 0.96, 0))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		dragging = event.pressed
		accept_event()
	elif event is InputEventMouseMotion and dragging:
		turntable.rotate_y(event.relative.x * 0.011)
		accept_event()
