extends Node3D

const Act = preload("res://systems/horizon_act_one.gd")
const Settlement = preload("res://systems/settlement.gd")
const Residents = preload("res://systems/residents.gd")
const Controls = preload("res://systems/controls.gd")
const Stage = Act.Stage
const HUD_FONT = preload("res://assets/ui/campaign_hud.fnt")
const OPENING_HAZE = preload("res://shaders/horizon_haze.gdshader")
const Wreck = preload("res://systems/horizon_wreck.gd")
const Village = preload("res://systems/horizon_village.gd")
const CharacterPreview = preload("res://systems/horizon_character_preview.gd")
const Detail = preload("res://systems/horizon_scene_detail.gd")
const Atmosphere = preload("res://systems/atmosphere.gd")
const Nature = preload("res://systems/nature_models.gd")

class ValuePicker extends HBoxContainer:
	signal changed(index: int)
	var selected:= 0
	var values: Array
	var value_label: Label

	func choose(index: int) -> void:
		selected = posmod(index, values.size())
		value_label.text = str(values[selected])
		changed.emit(selected)

const CAMP:= Vector2(0, 2)
const WRECK:= Vector2(-7, 25)
const WOOD:= Vector2(-10, -3)
const STONE:= Vector2(-5, 0)
const BERRIES:= Vector2(8, 7)
const BREACH:= Vector2(15, -1)
const OVERLOOK:= Village.OVERLOOK
const FIRE:= Vector2(-10, 26)
const REPAIR_SECONDS:= 5.0

var state:= Act.new()
var world:= Settlement.new()
var residents:= Residents.new()
var camera:= Camera3D.new()
var city:= Node3D.new()
var interface:= CanvasLayer.new()
var hud: Label
var prompt: Label
var message: Label
var panel: PanelContainer
var modal:= ""
var notification_seconds:= 0.0
var yaw:= 0.0
var pitch:= 0.29
var character_camera_scale:= 1.0
var lift:= 0.0
var jump_velocity:= 0.0
var autosave:= 0.0
var barrier: Node3D
var smoke_marker: Node3D
var hazard_seconds:= 0.0
var next_strike:= 0.0
var cinematic_seconds:= 0.0
var cinematic_done:= Callable()
var cinematic_duration:= 0.0
var cinematic_caption: Label
var player_building:= false
var markers: Dictionary = {}
var sunlight:= DirectionalLight3D.new()
var environment:= Environment.new()
var objective_card: PanelContainer
var opening_haze:= ColorRect.new()
var ambulance:= Wreck.new()
var companion_trail: Array[Vector2] = []
var weather_node: Node3D
var sky_clock:= 8.0 * 60.0
var sky_modal:= ""
var weather_label: Label

func _ready() -> void:
	state.difficulty = Act.selected_difficulty
	if Act.resume_requested:
		state.restore()
	Act.resume_requested = false
	add_child(world)
	make_world()
	add_child(residents)
	apply_appearances()
	residents.setup(world, 42, 2)
	place_actor(0, state.player_position)
	place_actor(1, state.companion_position)
	add_child(camera)
	camera.current = true
	camera.fov = 67.0
	camera.near = 0.055
	make_opening_haze()
	add_child(interface)
	make_hud()
	for marker in [
		["wreck", WRECK, "Ambulance"], ["camp", CAMP, "Campfire"],
		["wood", WOOD, "Fallen timber"], ["stone", STONE, "Scrap stone"],
		["berries", BERRIES, "Wild berries"], ["breach", BREACH, "Eastern breach"],
		["overlook", OVERLOOK, "Village overlook"],
		["gate", Village.GATE, "South gate"], ["road", Village.BEND, "Village road"],
		["well", Village.WELL + Vector2(0, 1.45), "Village well"],
		["ledger", Village.LEDGER, "Storehouse ledger"], ["wagon", Village.WAGON, "Abandoned wagon"],
		["report", CAMP, "Stronghold camp"]
	]:
		make_marker(marker[0], marker[1], marker[2])
	update_barrier()
	add_child(city)
	city.hide()
	if state.stage == Stage.FALL:
		world.hide()
		city.show()
		build_city()
		show_fall()
	else:
		restore_scene()
	update_camera()
	update_hud()

func make_opening_haze() -> void:
	var effect_layer:= CanvasLayer.new()
	effect_layer.layer = 0
	add_child(effect_layer)
	effect_layer.add_child(opening_haze)
	opening_haze.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	opening_haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material:= ShaderMaterial.new()
	material.shader = OPENING_HAZE
	opening_haze.material = material

func opening_first_person() -> bool:
	return state.stage < Stage.SHELTER

func make_world() -> void:
	world.ground_noise.seed = 42
	world.ground_noise.frequency = 0.018
	Atmosphere.layout = "horizon"
	RenderingServer.global_shader_parameter_set("frontier_fog_enabled", false)
	var plots: Array = []
	for rect in Atmosphere.footprints():
		plots.append([rect, world.natural_height(rect.get_center().x, rect.get_center().y)])
	for spot in [Village.WELL, Village.LEDGER, Village.WAGON, Village.SMOLDER, Village.OVERLOOK]:
		plots.append([Rect2(spot - Vector2(2, 2), Vector2(4, 4)), world.natural_height(spot.x, spot.y)])
	world.pads = plots
	world.terrain()
	var env:= WorldEnvironment.new()
	env.environment = environment
	add_child(env)
	sunlight.rotation_degrees = Vector3(-38, -28, 0)
	sunlight.shadow_enabled = true
	sunlight.light_angular_distance = 1.3
	sunlight.light_color = Color("#dedce0")
	sunlight.light_energy = 0.64
	add_child(sunlight)
	make_planet()

	world.wall(Vector3(0, 1.65, -12), Vector3(30, 3.3, 1.5))
	world.wall(Vector3(-15, 1.33, 0), Vector3(1.5, 2.65, 24))
	for x in [-9.0, 9.0]:
		world.wall(Vector3(x, 1.1, 12), Vector3(12, 2.2, 1.5))
	for z in [-8.0, 7.0]:
		world.wall(Vector3(15, 1.2, z), Vector3(1.5, 2.4, 8))
	for corner in [Vector2(-15, -12), Vector2(15, -12), Vector2(-15, 12)]:
		world.box(Vector3(corner.x, 2, corner.y), Vector3(3.5, 4, 3.5), "stone")
	var scrap:= Nature.rock_material(Color(0.95, 0.93, 0.9))
	for i in 10:
		Nature.stone(world, i, Vector3(-7 + i % 5 * 0.65, 0.0, -1.4 - i / 5 * 0.75), Vector3(0.45, 0.34, 0.4), scrap)
	for i in 5:
		var log_mesh:= world.box(Vector3(-12, 0.18 + i % 2 * 0.28, -4.15 + i * 0.4),
			Vector3(2.5, 0.3, 0.32), "wood")
		log_mesh.rotation.y = i * 0.08
	for i in 4:
		Nature.bush(world, Vector3(8 + sin(i * 1.7) * 0.85, 0, 7 + cos(i * 1.7) * 0.9), 0.7, i)
	world.box(Vector3(CAMP.x, 0.11, CAMP.y), Vector3(1.15, 0.21, 1), "wood")
	flame(CAMP, 0.32)
	world.add_child(ambulance)
	ambulance.position = Vector3(WRECK.x, world.height(WRECK.x, WRECK.y - 3), WRECK.y - 3)
	var trees: Array[Transform3D] = []
	var random:= RandomNumberGenerator.new()
	random.seed = 6145
	for i in 190:
		var x:= random.randf_range(-120, 120)
		var z:= random.randf_range(-120, 120)
		if absf(x) < 20 and absf(z) < 40 or x > 12 and x < 68 and z < 22 and z > -75:
			continue
		var size:= random.randf_range(0.78, 1.6)
		trees.append(Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), Vector3(x, world.height(x, z), z)))
	world.batch_forest(trees)
	Village.build(world)
	weather_node = Atmosphere.new()
	add_child(weather_node)
	weather_node.build(world, 42)
	weather_node.set_quality(Atmosphere.graphics_level, get_viewport())
	smoke_marker = Node3D.new()
	world.add_child(smoke_marker)
	make_smoke(smoke_marker, Village.ground_point(world, Village.SMOLDER) + Vector3.UP * 0.38,
		Color("#615a5b"), 1.1)
	smoke_marker.hide()

func make_planet() -> void:
	var planet:= Node3D.new()
	world.add_child(planet)
	planet.position = Vector3(-72, 34, -169)
	planet.rotation_degrees = Vector3(12, 0, -16)
	var material:= StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("#a9c3b8")
	var globe:= SphereMesh.new()
	globe.radius = 14
	globe.height = 28
	var globe_node:= MeshInstance3D.new()
	globe_node.mesh = globe
	globe_node.material_override = material
	planet.add_child(globe_node)
	var ring:= TorusMesh.new()
	ring.inner_radius = 16
	ring.outer_radius = 24
	var ring_node:= MeshInstance3D.new()
	ring_node.mesh = ring
	ring_node.scale.y = 0.035
	ring_node.material_override = material.duplicate()
	ring_node.material_override.albedo_color = Color("#bdd1b9")
	planet.add_child(ring_node)

func colored_box(parent: Node3D, position_value: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var material:= StandardMaterial3D.new()
	material.albedo_color = color
	var shape:= BoxMesh.new()
	shape.size = size
	var mesh:= MeshInstance3D.new()
	mesh.mesh = shape
	mesh.material_override = material
	parent.add_child(mesh)
	mesh.position = position_value
	return mesh

func shaped_sphere(position_value: Vector3, size: Vector3, color: Color) -> void:
	var shape:= SphereMesh.new()
	shape.radial_segments = 9
	shape.rings = 5
	var material:= StandardMaterial3D.new()
	material.albedo_color = color
	var mesh:= MeshInstance3D.new()
	mesh.mesh = shape
	mesh.material_override = material
	world.add_child(mesh)
	mesh.position = position_value
	mesh.scale = size

func flame(point: Vector2, size: float) -> void:
	var light:= OmniLight3D.new()
	light.light_color = Color("#ff9b45")
	light.light_energy = 1.2
	light.omni_range = 5.0 * size + 1
	world.add_child(light)
	light.position = Vector3(point.x, 0.6, point.y)
	for i in 3:
		shaped_sphere(Vector3(point.x + (i - 1) * size * 0.44, size * (0.45 + i * 0.15), point.y),
			Vector3(size * 0.45, size * (1.15 + i * 0.1), size * 0.45), Color("#ed7824"))

func make_smoke(parent: Node3D, position_value: Vector3, color: Color, size: float) -> void:
	var emitter:= CPUParticles3D.new()
	emitter.amount = 24
	emitter.lifetime = 4.0
	emitter.preprocess = 2.5
	emitter.gravity = Vector3(0.22, 0.38, 0.08)
	emitter.direction = Vector3.UP
	emitter.spread = 35.0
	emitter.initial_velocity_min = 0.45
	emitter.initial_velocity_max = 1.0
	emitter.scale_amount_min = 0.3
	emitter.scale_amount_max = 1.1
	var phase:= Gradient.new()
	phase.set_color(0, Color(1, 1, 1, 0.52))
	phase.set_color(1, Color(1, 1, 1, 0))
	emitter.color_ramp = phase
	var material:= StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	var sphere:= SphereMesh.new()
	sphere.material = material
	sphere.radius = size
	sphere.height = size * 2.0
	sphere.radial_segments = 7
	sphere.rings = 4
	emitter.mesh = sphere
	parent.add_child(emitter)
	emitter.position = position_value

func build_city() -> void:
	city.position = Vector3(0, 0, 240)
	var pavement:= colored_box(city, Vector3(0, -0.2, 0), Vector3(65, 0.4, 62), Color("#323842"))
	for i in 7:
		var height:= 7.0 + sin(i * 2.1) * 3.0
		colored_box(city, Vector3(-27 + i * 9, height * 0.5, -25 - i % 2 * 3),
			Vector3(8.2, height, 7), Color("#47535e"))
	for side in [-1, 1]:
		var building:= colored_box(city, Vector3(side * 11, 5, -7), Vector3(11, 10, 17), Color("#63717c"))
		building.material_override = Detail.concrete(Color("#677781" if side < 0 else "#797e7e"), 0.17)
		for floor in range(3):
			for column in range(5):
				colored_box(city, Vector3(side * 11 - 4 + column * 2, 2.2 + floor * 2.3, 1.55), Vector3(1.22, 0.92, 0.08), Color("#aabaca"))
		colored_box(city, Vector3(side * 17, 7, -19), Vector3(8, 14, 8), Color("#56606b"))
	for band in range(7):
		colored_box(city, Vector3(0, 0.007, band * 3 - 9), Vector3(0.14, 0.02, 1.4), Color("#c7ac72"))
	for i in 12:
		var fracture:= colored_box(city, Vector3(-5 + sin(i * 4.2) * 2, 4 + i * 0.28, -4 + i * 0.3),
			Vector3(0.085, 0.8, 0.095), Color("#d9a2ff"))
		var material:= fracture.material_override as StandardMaterial3D
		material.emission_enabled = true
		material.emission = Color("#9b53ff")
		fracture.rotation.z = i * 0.56
	Detail.finish_street(city, colored_box, pavement)
	var flash:= OmniLight3D.new()
	flash.name = "RiftLight"
	flash.light_color = Color("#a45bfa")
	flash.light_energy = 3
	flash.omni_range = 21
	city.add_child(flash)
	flash.position = Vector3(-4, 5, -4)

func place_actor(index: int, point: Vector2) -> void:
	companion_trail.clear()
	var actor:= residents.actors[index]
	actor.position = Vector3(point.x, world.height(point.x, point.y), point.y)
	residents.profiles[index].x = point.x
	residents.profiles[index].z = point.y

func apply_appearances() -> void:
	residents.studio_slots[0] = state.player_model
	residents.studio_slots[1] = state.companion_model
	if residents.actors.is_empty():
		return
	residents.update_model(0)
	residents.update_model(1)

func make_marker(id: String, point: Vector2, title: String) -> void:
	var marker:= Label3D.new()
	marker.text = title
	marker.position = Vector3(point.x, world.height(point.x, point.y) + 2.25, point.y)
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.font = HUD_FONT
	marker.font_size = 20
	marker.pixel_size = 0.0085
	marker.outline_size = 0
	marker.hide()
	marker.modulate = Color("#ffe7ad")
	marker.visibility_range_end = 34.0 if id in ["well", "ledger", "wagon"] else 95.0
	add_child(marker)
	markers[id] = marker

func hud_label() -> Label:
	var entry:= Label.new()
	entry.add_theme_font_override("font", HUD_FONT)
	entry.add_theme_font_size_override("font_size", 20)
	entry.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return entry

func card_style(background: Color, padding: int) -> StyleBoxFlat:
	var style:= StyleBoxFlat.new()
	style.bg_color = background
	style.set_corner_radius_all(6)
	style.content_margin_left = padding
	style.content_margin_right = padding
	style.content_margin_top = padding * 0.6
	style.content_margin_bottom = padding * 0.6
	return style

func make_hud() -> void:
	hud = hud_label()
	prompt = hud_label()
	message = hud_label()
	objective_card = PanelContainer.new()
	objective_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objective_card.add_theme_stylebox_override("panel", card_style(Color("#162229e8"), 13))
	interface.add_child(objective_card)
	objective_card.position = Vector2(22, 19)
	objective_card.add_child(hud)
	for entry in [prompt, message]:
		interface.add_child(entry)
		entry.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		entry.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		entry.offset_left = -500
		entry.offset_right = 500
		entry.add_theme_color_override("font_shadow_color", Color("#162229"))
		entry.add_theme_constant_override("shadow_offset_y", 2)
	prompt.offset_top = -55
	message.offset_top = -123
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	weather_label = hud_label()
	weather_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	interface.add_child(weather_label)
	weather_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	weather_label.offset_left = -440
	weather_label.offset_right = -22
	weather_label.offset_top = 22

func panel_content(title: String, details: String, kind: String, cinematic: bool) -> VBoxContainer:
	close_panel()
	modal = kind
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	panel = PanelContainer.new()
	interface.add_child(panel)
	if cinematic:
		panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		panel.offset_bottom = -19
	else:
		panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN if cinematic else Control.GROW_DIRECTION_BOTH
	var style:= card_style(Color("#121a20d9" if cinematic else "#151e24f7"), 19)
	if not cinematic:
		style.border_color = Color("#a98b68")
		style.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", style)
	var content:= VBoxContainer.new()
	content.custom_minimum_size.x = 720 if cinematic else 440
	content.add_theme_constant_override("separation", 7)
	panel.add_child(content)
	var heading:= hud_label() if cinematic else Label.new()
	heading.text = title
	if not cinematic:
		heading.add_theme_font_size_override("font_size", 25)
	content.add_child(heading)
	if not details.is_empty():
		var description:= hud_label() if cinematic else Label.new()
		description.text = details
		description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		content.add_child(description)
		if cinematic:
			cinematic_caption = description
	return content

func open_panel(title: String, details: String, kind: String) -> VBoxContainer:
	return panel_content(title, details, kind, false)

func play_cinematic(title: String, subtitle: String, kind: String, button_text: String,
		next: Callable, duration: float = 7.0) -> void:
	var content:= panel_content(title, subtitle, kind, true)
	cinematic_seconds = 0.0
	cinematic_duration = duration
	cinematic_done = next
	var skip:= action(content, button_text + "  [Space]", next)
	skip.size_flags_horizontal = Control.SIZE_SHRINK_END
	skip.add_theme_font_override("font", HUD_FONT)
	skip.add_theme_font_size_override("font_size", 20)
	update_camera()
	update_hud()

func close_panel() -> void:
	if modal == "shelter":
		set_night(false)
	cinematic_done = Callable()
	cinematic_caption = null
	if is_instance_valid(panel):
		panel.hide()
		panel.queue_free()
		panel = null
	modal = ""
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func action(parent: Control, title: String, callback: Callable) -> Button:
	var button:= Button.new()
	button.text = title
	button.custom_minimum_size.y = 32
	parent.add_child(button)
	button.pressed.connect(callback)
	return button

func show_fall() -> void:
	play_cinematic("SHATTERED HORIZON   /   THE FALL",
		"I hear sirens. Violet light spills from the research facility. Then the street tilts.",
		"fall", "Skip scene", begin_arrival, 8.0)

func begin_arrival() -> void:
	city.hide()
	world.show()
	state.stage = Stage.ARRIVAL
	open_arrival()
	checkpoint()

func open_arrival() -> void:
	ambulance.begin_arrival()
	play_cinematic("THE ARRIVAL", "I can feel grass against my cheek. My ears are ringing.",
		"arrival", "Skip scene", begin_wreck, Wreck.DURATION)

func arrival_caption(elapsed: float) -> String:
	if elapsed < 3.45:
		return "I can feel grass against my cheek. My ears are ringing."
	if elapsed < Wreck.IMPACT:
		return "A voice behind me shouts, “Move!”"
	if elapsed < 7.8:
		return "The impact shakes the ground. Dirt and smoke blot out the meadow."
	return "“That’s an ambulance. Check inside. I’ll watch the ridge.”"

func begin_wreck() -> void:
	ambulance.finish_arrival()
	var direction:= WRECK - actor_point(0)
	yaw = atan2( - direction.x, - direction.y)
	pitch = 0.0
	close_panel()
	advance(Stage.WRECK)
	update_camera()
	update_hud()

func pry_wreck_doors() -> void:
	ambulance.play_audio(Wreck.DOOR_AUDIO)
	play_cinematic("THE WRECK", "The rear doors are jammed. I brace against the bumper and pull.",
		"pry", "Skip", open_wreck, Wreck.PRY_DURATION)

func open_wreck() -> void:
	ambulance.audio.stop()
	ambulance.set_door_progress(1.0)
	state.meds = 3
	ambulance.set_kit_taken(true)
	advance(Stage.CREATE)
	show_character_creation()
	update_camera()
	update_hud()

func preview_column(parent: HBoxContainer, title: String) -> VBoxContainer:
	var card:= PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", card_style(Color("#202c32"), 12))
	parent.add_child(card)
	var column:= VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	card.add_child(column)
	var controls:= HBoxContainer.new()
	column.add_child(controls)
	var label:= hud_label()
	label.text = title
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(label)
	var preview:= CharacterPreview.new()
	preview.name = title.to_pascal_case() + "Preview"
	var inspect:= CheckButton.new()
	inspect.text = "Face"
	inspect.tooltip_text = "Switch between full body and face close-up"
	inspect.toggled.connect(preview.set_face_view)
	controls.add_child(inspect)
	column.add_child(preview)
	return column

func show_character_creation() -> void:
	var content:= open_panel("The shattered mirror", "The ambulance is empty. You take the medical kit and catch a faint reflection in the cracked mirror.", "create")
	content.custom_minimum_size.x = 946
	var previews:= HBoxContainer.new()
	previews.add_theme_constant_override("separation", 14)
	content.add_child(previews)
	var main_column:= preview_column(previews, "Main player")
	var survivor_column:= preview_column(previews, "Survivor")
	var main_preview:= main_column.get_node("MainPlayerPreview") as CharacterPreview
	var survivor_preview:= survivor_column.get_node("SurvivorPreview") as CharacterPreview
	var player:= name_field(main_column, "Your name", state.player_name)
	var player_look:= options(main_column, "Your appearance", Act.MODELS, state.player_model)
	var background:= options(main_column, "Your background", Act.BACKGROUNDS, state.background)
	var companion:= name_field(survivor_column, "Companion name", state.companion_name)
	var companion_look:= options(survivor_column, "Companion appearance", Act.MODELS, state.companion_model)
	var personality:= options(survivor_column, "Companion personality", Act.PERSONALITIES, state.personality)
	player_look.changed.connect(main_preview.show_slot)
	companion_look.changed.connect(survivor_preview.show_slot)
	main_preview.show_slot(player_look.selected)
	survivor_preview.show_slot(companion_look.selected)
	var hint:= Label.new()
	hint.text = "Drag a preview to rotate"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(hint)
	action(content, "Confirm both survivors", func():
		state.player_name = player.text.strip_edges() if not player.text.strip_edges().is_empty() else "Alex"
		state.companion_name = companion.text.strip_edges() if not companion.text.strip_edges().is_empty() else "Morgan"
		state.player_model = player_look.selected
		state.companion_model = companion_look.selected
		state.background = background.selected
		state.personality = personality.selected
		if state.background == 0:
			state.meds += 1
		apply_appearances()
		place_actor(1, WRECK + Vector2(2.25, 0.3))
		var survivor:= residents.actors[1]
		var toward_player:= actor_point(0) - actor_point(1)
		if toward_player.length_squared() > 0.04:
			survivor.rotation.y = atan2( - toward_player.x, - toward_player.y)
		pitch = 0.29
		close_panel()
		advance(Stage.SHELTER)
		update_camera()
		update_hud()
		announce("“The ruin has walls. Let’s get there before dark.”"))

func name_field(parent: Control, title: String, value: String) -> LineEdit:
	var field:= LineEdit.new()
	field.max_length = 32
	field.text = value
	option_row(parent, title).add_child(field)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return field

func option_row(parent: Control, title: String) -> HBoxContainer:
	var row:= HBoxContainer.new()
	parent.add_child(row)
	var label:= Label.new()
	label.text = title
	label.custom_minimum_size.x = 175
	row.add_child(label)
	return row

func options(parent: Control, title: String, values: Array, selection: int) -> ValuePicker:
	var picker:= ValuePicker.new()
	picker.name = title.to_pascal_case()
	picker.values = values
	option_row(parent, title).add_child(picker)
	picker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var previous:= action(picker, "‹", func(): picker.choose(picker.selected - 1))
	previous.custom_minimum_size.x = 35
	previous.tooltip_text = "Previous " + title.to_lower()
	picker.value_label = hud_label()
	picker.value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	picker.value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	picker.value_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for value in values:
		var width:= HUD_FONT.get_string_size(str(value), HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		picker.value_label.custom_minimum_size.x = maxf(picker.value_label.custom_minimum_size.x, width + 12)
	picker.add_child(picker.value_label)
	var following:= action(picker, "›", func(): picker.choose(picker.selected + 1))
	following.custom_minimum_size.x = 35
	following.tooltip_text = "Next " + title.to_lower()
	picker.choose(selection)
	return picker

func show_shelter() -> void:
	place_actor(0, CAMP + Vector2(-1.5, -0.4))
	place_actor(1, CAMP + Vector2(1.5, -0.4))
	residents.actors[0].rotation.y = - PI * 0.5
	residents.actors[1].rotation.y = PI * 0.5
	play_cinematic("SHELTER FOR THE NIGHT",
		"“Whatever pulled us here … I think the door just closed.”",
		"shelter", "Rest until morning", begin_morning)
	set_night(true)

func set_night(night: bool) -> void:

	var day:= int(sky_clock / Atmosphere.DAY_LENGTH)
	sky_clock = day * Atmosphere.DAY_LENGTH + 17.0 * 60.0 if night else (day + 1) * Atmosphere.DAY_LENGTH + 2.6 * 60.0


func update_sky(delta: float) -> void:
	if modal != sky_modal:
		sky_modal = modal
		if modal == "fall":
			weather_node.weather.force(4, false)
			weather_node.weather.wet = 85.0
			weather_node.snap_visuals()
		elif modal in ["arrival", "wreck", "pry"]:
			weather_node.weather.force(1, false)
			weather_node.snap_visuals()
		elif weather_node.weather.forced and weather_node.test_weather == 0:
			weather_node.weather.force(-1, false)
	if modal != "pause":
		sky_clock += delta
	for node in weather_node.grass_nodes:
		node.visible = modal != "fall"
	weather_node.tick(delta, sky_clock, camera, residents.actors[0] if state.stage > Stage.CREATE else null, true, null, null)
	weather_node.apply_light(sunlight, environment, false, true)
	if modal == "fall":
		sunlight.light_energy = 0.35
		if weather_node.splash_node != null:
			weather_node.splash_node.visible = false
	weather_label.text = weather_node.describe()
	weather_label.visible = modal.is_empty()

func begin_morning() -> void:
	state.stage = Stage.CHOICE
	show_tutorial_choice()
	checkpoint()

func show_tutorial_choice() -> void:
	var greeting: String = [
		"Morning. We need food and that breach needs a barricade.",
		"Morning. We found shelter. Now let’s make it safe.",
		"Morning. These walls won’t hold unless we patch that breach."
	][state.personality]
	var content:= open_panel("Survival & Command", greeting + "\n\nWASD to move · Mouse to look · Shift to run · Space to jump · E or click to interact. Talk to your companion to give orders.\n\nWeather now changes as you play. A day lasts eighteen (18) minutes, rain leaves mud and puddles, and snow keeps your footprints.", "choice")
	action(content, "Start the tutorial", func():
		close_panel()
		advance(Stage.GATHER))
	action(content, "Skip to Follow the Smoke", func():
		close_panel()
		begin_smoke())

func show_commands() -> void:
	var content:= open_panel(state.companion_name, "Current order: %s" % state.order, "commands")
	action(content, "Follow me", func(): set_order("Follow"))
	action(content, "Hold this position", func(): set_order("Hold"))
	if state.stage >= Stage.GATHER and state.wood == 0:
		action(content, "Scavenge timber", func(): set_order("Scavenge"))
	if state.blueprint and not state.repaired:
		action(content, "Help build the barricade", func(): set_order("Build"))
	action(content, "Back", close_panel)

func set_order(order: String) -> void:
	state.order = order
	companion_trail.clear()
	close_panel()
	checkpoint()

func show_build() -> void:
	if state.stage < Stage.BUILD or state.repaired or state.blueprint:
		return
	var content:= open_panel("Build mode", "Reinforced Timber Barricade\nEastern wall breach · 4 timber · 2 scrap stone", "build")
	var place:= action(content, "Place blueprint", func():
		state.wood -= 4
		state.stone -= 2
		state.blueprint = true
		if state.recovery <= 0:
			state.order = "Build"
		update_barrier()
		close_panel()
		checkpoint())
	place.disabled = state.wood < 4 or state.stone < 2
	action(content, "Return to third person", close_panel)

func show_pause() -> void:
	var content:= open_panel("Shattered Horizon", "Paused", "pause")
	action(content, "Resume", close_panel)
	action(content, "Save checkpoint", func():
		close_panel()
		if checkpoint():
			announce("Checkpoint saved."))
	action(content, "Save and return to title", func():
		if checkpoint():
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			get_tree().change_scene_to_file("res://scenes/main.tscn"))

func update_barrier() -> void:
	if not state.blueprint or is_instance_valid(barrier):
		if not is_instance_valid(barrier) or not state.repaired:
			return
		remove_child(barrier)
		barrier.queue_free()
	barrier = Node3D.new()
	add_child(barrier)
	for i in 10:
		var plank:= colored_box(barrier, Vector3(BREACH.x, 1.02, BREACH.y - 2.6 + i * 0.58),
			Vector3(0.32, 2.0, 0.55), Color("#705035") if state.repaired else Color(0.38, 0.72, 0.82, 0.38))
		if state.repaired:
			plank.create_convex_collision()
		else:
			plank.material_override.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if state.repaired:
		colored_box(barrier, Vector3(BREACH.x - 0.22, 1.1, BREACH.y), Vector3(0.22, 0.24, 5.95), Color("#423022"))

func restore_scene() -> void:
	ambulance.show_parked(state.stage >= Stage.CREATE)
	ambulance.set_kit_taken(state.stage >= Stage.CREATE)
	smoke_marker.visible = state.stage >= Stage.SMOKE
	match state.stage:
		Stage.ARRIVAL: open_arrival()
		Stage.CREATE: show_character_creation()
		Stage.CHOICE: show_tutorial_choice()
		Stage.COMPLETE: show_ending()
		_: close_panel()

func announce(text: String) -> void:
	message.text = text
	notification_seconds = 4.5

func checkpoint() -> bool:
	state.player_position = actor_point(0)
	state.companion_position = actor_point(1)
	if state.write_checkpoint() == OK:
		return true
	announce("Could not save the campaign checkpoint.")
	return false

func advance(stage: int) -> void:
	state.stage = stage
	checkpoint()

func begin_smoke() -> void:
	smoke_marker.show()
	advance(Stage.SMOKE)
	announce("A horn echoes from the valley. Smoke rises northeast of the stronghold.")

func show_ending() -> void:
	var briefing:= "You bring two flasks back to camp. The ledger marks a watchtower on the northern ridge. The iron crest from the wagon matches the mark beside the tower.\n\nIf anyone escaped the village, that’s where you’ll look next."
	var content:= open_panel("Follow the Smoke complete", briefing, "ending")
	action(content, "Stay at the stronghold", close_panel)
	action(content, "Return to title", func():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file("res://scenes/main.tscn"))

func actor_point(index: int) -> Vector2:
	var position_value:= residents.actors[index].position
	return Vector2(position_value.x, position_value.z)

func interact(target: String) -> void:
	match target:
		"wreck":
			pry_wreck_doors()
		"camp":
			show_shelter()
		"companion":
			if state.recovery > 0:
				var doses:= state.meds
				var revived:= state.treat()
				if state.meds < doses:
					announce("%s received a dose." % state.companion_name)
					if revived:
						finish_recovery()
					checkpoint()
				else:
					announce("The medical kit is empty.")
			else:
				show_commands()
		"stone":
			state.stone = 2
			check_supplies()
		"berries":
			state.berries = 2
			check_supplies()
		"breach":
			show_build()
		"work":
			player_building = true
			announce("Working on the barricade. Move to stop.")
		"overlook":
			if state.stage == Stage.SMOKE:
				advance(Stage.VILLAGE)
				village_message("The smoke is coming from the village square. Check the well, the storehouse, and the wagon.")
		"well":
			if state.stage == Stage.VILLAGE and state.village_clues & Village.WELL_CLUE == 0:
				state.water = 2
				record_village_clue(Village.WELL_CLUE, "You fill two flasks at the village well.")
		"ledger":
			record_village_clue(Village.LEDGER_CLUE, "The last entry reads: “When the horn sounds, make for the northern watchtower.”")
		"wagon":
			record_village_clue(Village.WAGON_CLUE, "The wagon’s axle is broken. An iron crest lies in the wheel rut, stamped with a tower.")
		"report":
			if state.stage == Stage.RETURN:
				advance(Stage.COMPLETE)
				show_ending()

func village_message(text: String) -> void:
	announce(text)
	notification_seconds = 6.0

func record_village_clue(clue: int, note: String) -> void:
	if state.stage != Stage.VILLAGE or state.village_clues & clue != 0:
		return
	state.village_clues |= clue
	if state.village_clues == Village.ALL_CLUES:
		advance(Stage.RETURN)
		note += " Return to the stronghold camp."
	else:
		checkpoint()
	village_message(note)

func check_supplies() -> void:
	if state.stage == Stage.GATHER and state.wood >= 4 and state.stone >= 2 and state.berries > 0:
		advance(Stage.BUILD)
	else:
		checkpoint()

func finish_repair() -> void:
	state.repaired = true
	player_building = false
	state.order = "Follow"
	update_barrier()
	if state.stage == Stage.BUILD:
		begin_smoke()
	else:
		checkpoint()

func finish_recovery() -> void:
	if actor_point(0).distance_to(actor_point(1)) > 20 or actor_point(1).distance_to(FIRE) < 2.1:
		place_actor(1, CAMP + Vector2(2, 0))
	announce("%s is back on their feet." % state.companion_name)

func available_targets() -> Array:
	var targets:= []
	if state.stage == Stage.WRECK:
		targets.append(["wreck", WRECK, "Pry open the ambulance doors"])
	if state.stage == Stage.SHELTER:
		targets.append(["camp", CAMP, "Shelter for the night"])
	if state.stage >= Stage.GATHER:
		targets.append(["companion", actor_point(1), "Treat %s (%ds per dose)" % [state.companion_name, Act.DOSE_SECONDS[state.difficulty]]
			if state.recovery > 0 else "Give %s an order" % state.companion_name])
		if state.stone == 0 and not state.blueprint:
			targets.append(["stone", STONE, "Collect scrap stone"])
		if state.berries == 0:
			targets.append(["berries", BERRIES, "Collect wild berries"])
		if state.wood >= 4 and state.stone >= 2 and not state.blueprint:
			targets.append(["breach", BREACH, "Open the barricade plan"])
		if state.blueprint and not state.repaired:
			targets.append(["work", BREACH, "Help reinforce the breach"])
	match state.stage:
		Stage.SMOKE:
			targets.append(["overlook", OVERLOOK, "Scout the village from the overlook"])
		Stage.VILLAGE:
			if state.village_clues & Village.WELL_CLUE == 0:
				targets.append(["well", Village.WELL + Vector2(0, 1.45), "Fill your flasks at the well"])
			if state.village_clues & Village.LEDGER_CLUE == 0:
				targets.append(["ledger", Village.LEDGER, "Read the storehouse ledger"])
			if state.village_clues & Village.WAGON_CLUE == 0:
				targets.append(["wagon", Village.WAGON, "Inspect the broken wagon"])
		Stage.RETURN:
			targets.append(["report", CAMP, "Set down the water and review what you found"])
	return targets

func nearby_target() -> Array:
	var best:= []
	var score:= INF
	var forward:= Vector2( - sin(yaw), - cos(yaw))
	for entry in available_targets():
		var offset: Vector2 = entry[1] - actor_point(0)
		var distance:= offset.length()
		if distance > 3.5:
			continue
		var rank:= distance - offset.normalized().dot(forward) * 1.6
		if rank < score:
			best = entry
			score = rank
	return best

func _input(event: InputEvent) -> void:
	if cinematic_done.is_valid() and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode in [KEY_SPACE, KEY_ESCAPE]:
			get_viewport().set_input_as_handled()
			cinematic_done.call()

func _unhandled_input(event: InputEvent) -> void:
	if modal.is_empty() and event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_F9:
			announce("Weather test: " + weather_node.next_test_weather())
		elif event.physical_keycode == KEY_F10:
			announce("Season test: " + weather_node.next_test_season())
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if modal in ["pause", "commands", "build"]:
				close_panel()
			elif modal.is_empty():
				show_pause()
			return
		if not modal.is_empty():
			return
		match event.physical_keycode:
			KEY_B:
				show_build()
				return
			KEY_F:
				try_strike()
				return
			KEY_E:
				use_nearby()
				return
			KEY_SPACE:
				if lift <= 0.0:
					jump_velocity = 4.8
				return
	if not modal.is_empty():
		return
	if event is InputEventMouseMotion:
		yaw -= event.relative.x * 0.003
		var vertical: float = event.relative.y * 0.0025
		if opening_first_person():
			pitch = clampf(pitch - vertical, -0.95, 1.03)
		else:
			pitch = clampf(pitch + vertical, -0.58, 1.03)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			use_nearby()
		elif not opening_first_person():
			character_camera_scale = Controls.character_zoom(character_camera_scale, event.button_index)

func use_nearby() -> void:
	var target:= nearby_target()
	if not target.is_empty():
		interact(target[0])

func try_strike() -> void:
	if next_strike <= 0.0:
		residents.show_attack(residents.actors[0])
		next_strike = 0.43 if state.background == 2 else 0.6

func _physics_process(delta: float) -> void:
	update_sky(delta)
	if not modal.is_empty():
		if cinematic_done.is_valid():
			cinematic_seconds += delta
			if modal == "arrival":
				ambulance.update_arrival(cinematic_seconds)
				var caption:= arrival_caption(cinematic_seconds)
				if cinematic_caption.text != caption:
					cinematic_caption.text = caption
			elif modal == "pry":
				ambulance.set_door_progress(smoothstep(0.5, 1.57, cinematic_seconds))
			if cinematic_seconds >= cinematic_duration:
				cinematic_done.call()
		update_camera()
		update_hud()
		return
	notification_seconds = maxf(0, notification_seconds - delta)
	next_strike = maxf(0, next_strike - delta)
	move_player(delta)
	if not opening_first_person():
		update_companion(delta)
	if player_building:
		state.work += delta * (1.4 if state.background == 1 else 1.0)
		if state.work >= REPAIR_SECONDS:
			finish_repair()
	autosave += delta
	if autosave >= 20.0:
		autosave = 0.0
		checkpoint()
	update_camera()
	update_hud()

func move_player(delta: float) -> void:
	var player:= residents.actors[0]
	var movement:= Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	).rotated( - yaw)
	if movement.length_squared() > 0.001 or lift > 0.01:
		player_building = false
	var running:= Input.is_physical_key_pressed(KEY_SHIFT)
	player.position.y = world.height(player.position.x, player.position.z)
	var moving:= residents.move_actor(0, movement, delta * (6.9 if running else 4.1))
	player.rotation.y = yaw
	lift = maxf(0.0, lift + jump_velocity * delta)
	jump_velocity = jump_velocity - 13.5 * delta if lift > 0.0 else 0.0
	player.position.y += lift
	player.get_node("Body").jump_pose(lift > 0.01)
	if player_building:
		residents.animate_work(0, "Barricade")
	else:
		residents.animate(0, moving, running)

func update_companion(delta: float) -> void:
	if state.recovery > 0:
		residents.animate(1, false, false, true)
		var fallen:= residents.actors[1].get_node("Body") as Node3D
		fallen.rotation.z = - PI / 2.3
		if state.recover(delta):
			fallen.rotation.z = 0
			finish_recovery()
			checkpoint()
		return
	var companion:= residents.actors[1]
	companion.get_node("Body").rotation.z = 0
	var point:= actor_point(1)
	hazard_seconds = hazard_seconds + delta if point.distance_to(FIRE) < 1.85 else 0.0
	if hazard_seconds >= 1.1:
		hazard_seconds = 0.0
		state.injure(34.0)
		if state.recovery > 0:
			announce("%s is down. Stay nearby or let them recover at camp." % state.companion_name)
			checkpoint()
			return
	var target: Vector2 = point
	match state.order:
		"Follow": target = follow_target(point)
		"Scavenge": target = WOOD
		"Build": target = BREACH
	var offset:= target - point
	var close:= 1.65
	if state.order == "Follow":
		close = 0.68 if companion_trail.size() > 1 else 2.3
	if offset.length() > close:
		var moved:= false
		for angle in [0.0, 0.8, -0.8, 1.5, -1.5]:
			if residents.move_actor(1, offset.rotated(angle), delta * (6.6 if state.order == "Follow" and companion_trail.size() > 3 else (4.5 if offset.length() > 5 else 3.2))):
				moved = true
				break
		residents.animate(1, moved)
	elif state.order == "Scavenge":
		residents.animate_work(1, "Timber")
		state.gathering += delta
		if state.gathering >= 3.5:
			state.wood = 4
			state.gathering = 0.0
			state.order = "Follow"
			announce("Timber delivered to your shared supplies.")
			check_supplies()
	elif state.order == "Build" and state.blueprint and not state.repaired:
		residents.animate_work(1, "Barricade")
		state.work += delta * (1.4 if state.background == 1 else 1.0)
		if state.work >= REPAIR_SECONDS:
			finish_repair()
	else:
		residents.animate(1, false)

func follow_target(companion_point: Vector2) -> Vector2:
	var player_point:= actor_point(0)
	if companion_trail.is_empty() or companion_trail.back().distance_to(player_point) >= 1.3:
		companion_trail.append(player_point)
		if companion_trail.size() > 96:
			companion_trail.pop_front()
	while companion_trail.size() > 1 and companion_trail[0].distance_to(companion_point) <= 0.7:
		companion_trail.pop_front()
	return companion_trail[0] if companion_trail.size() > 1 else player_point

func update_opening_camera(player: Node3D) -> void:
	var strength:= 0.54
	match modal:
		"fall":
			var progress:= smoothstep(0.0, 8.0, cinematic_seconds)
			var rift_light:= city.get_node_or_null("RiftLight") as OmniLight3D
			if rift_light:
				rift_light.light_energy = 1.5 + progress * 6.0 + pow(absf(sin(cinematic_seconds * 6.2)), 5.0) * progress * 4.5
			camera.position = Vector3(0.8 + sin(cinematic_seconds * 3.0) * 0.07,
				1.66 + sin(cinematic_seconds * 5.0) * 0.045, 251.8 - progress * 3.2)
			camera.look_at(Vector3(-4.2, 3.45, 237))
			camera.rotate_object_local(Vector3.BACK, sin(progress * 2.0) * 0.085)
			strength = lerpf(0.6, 0.98, smoothstep(5.5, 8.0, cinematic_seconds))
		"arrival":
			var rise:= smoothstep(0.35, 2.8, cinematic_seconds)
			var impact_age:= cinematic_seconds - Wreck.IMPACT
			var flinch:= exp( - impact_age * 3.1) if impact_age >= 0 else 0.0
			var recoil:= Vector3(sin(impact_age * 52.0) * 0.16, -0.32 + cos(impact_age * 46.0) * 0.09, 0.19) * flinch
			camera.position = player.position + Vector3(lerpf(-0.22, 0.0, rise), lerpf(0.29, 1.62, rise), 0) + recoil
			var scene_focus:= Vector3(WRECK.x, 1.43, WRECK.y - 1.5)
			var track:= smoothstep(1.2, 2.6, cinematic_seconds) * (1.0 - smoothstep(Wreck.IMPACT, 6.1, cinematic_seconds))
			var falling:= ambulance.vehicle.global_position + Vector3(0, 1.1, 0)
			if cinematic_seconds < Wreck.FALL_START:
				falling = ambulance.rift.global_position
			camera.look_at(scene_focus.lerp(falling, track))
			camera.rotate_object_local(Vector3.BACK, lerpf(-0.23, 0.0, rise) - flinch * 0.12)
			strength = lerpf(0.94, 0.53, rise) + 0.35 * flinch
		"pry":
			var reach:= smoothstep(0.15, 1.02, cinematic_seconds)
			var pull:= 0.15 * sin(reach * PI)
			var handhold:= ambulance.global_position + Vector3(0, 1.21, 1.99)
			camera.position = player.position + Vector3.UP * (1.62 - pull)
			camera.look_at(handhold)
			camera.rotate_object_local(Vector3.BACK, 0.04 * sin(reach * PI))
			strength = 0.57
		_:
			camera.position = player.position + Vector3.UP * 1.62
			camera.rotation = Vector3(pitch, yaw, 0.0)
			if state.stage == Stage.CREATE:
				var reflection:= ambulance.mirror.global_position
				if camera.position.distance_squared_to(reflection) > 0.15:
					camera.look_at(reflection)
				strength = 0.7
	opening_haze.material.set_shader_parameter("strength", strength)

func update_camera() -> void:
	var player:= residents.actors[0]
	var first_person:= opening_first_person()
	opening_haze.visible = first_person
	residents.actors[1].visible = not first_person
	if first_person:
		player.get_node("Body").hide()
		update_opening_camera(player)
		return
	if not modal.is_empty():
		player.get_node("Body").show()
	match modal:
		"shelter":
			camera.position = Vector3(4.6 - cinematic_seconds * 0.52, 2.85, 7.6)
			camera.look_at(Vector3(CAMP.x, 0.95, CAMP.y))
			return
	if modal == "build":
		camera.position = Vector3(17, 22, 13)
		camera.look_at(Vector3(10, 0, -1))
		return
	var focus:= player.position + Vector3.UP * 1.47
	var basis_yaw:= Basis(Vector3.UP, yaw)
	var desired:= focus + basis_yaw * Vector3(0.62, 0.55 + sin(pitch) * 3.2, cos(pitch) * 3.6) * character_camera_scale
	desired.y = maxf(desired.y, world.height(desired.x, desired.z) + 0.38)
	var query:= PhysicsRayQueryParameters3D.create(focus, desired)
	query.hit_from_inside = true
	var hit:= get_world_3d().direct_space_state.intersect_ray(query)
	var boom:= desired - focus
	var clearance:= boom.length() if hit.is_empty() else focus.distance_to(hit.position) - 0.23
	if clearance >= 0.82:
		camera.position = focus + boom.normalized() * clearance
	else:

		query.to = focus + Vector3.UP * 1.18
		hit = get_world_3d().direct_space_state.intersect_ray(query)
		camera.position = query.to if hit.is_empty() else hit.position.move_toward(focus, 0.17)
		if camera.position.distance_squared_to(focus) < 0.02:
			camera.position = focus + basis_yaw * Vector3(0, 0.035, -0.16)
	player.get_node("Body").visible = camera.position.distance_squared_to(focus) >= 0.5
	camera.look_at(focus + basis_yaw * Vector3(0.45, (sin(pitch) - 0.25) * -1.0, -1.35))

func update_hud() -> void:
	var objectives:= [
		"The Fall", "The arrival", "Investigate the ambulance wreck", "Create both survivors",
		"Reach the courtyard campfire · north", "Survival & Command",
		"Order timber scavenging and collect berries and scrap stone",
		"Reinforce the eastern breach · B to build",
		"Follow the Smoke · reach the northeast overlook", "",
		"Follow the Smoke · search the village", "Follow the Smoke · return to the stronghold camp",
		"Follow the Smoke complete"
	]
	var show_gameplay:= modal.is_empty()
	objective_card.visible = show_gameplay
	var objective:= "ACT I  ·  %s" % objectives[state.stage]
	if state.stage > Stage.WRECK:
		objective += "\nTimber %d   Stone %d   Berries %d   Meds %d" % [state.wood, state.stone, state.berries, state.meds]
	if state.stage >= Stage.VILLAGE:
		objective += "\nWater %d   ·   Village findings %d / 3" % [state.water, village_findings_count()]
	if state.recovery > 0.0:
		objective += "\n%s is down · %ds to recover" % [state.companion_name, ceili(state.recovery)]
	if state.blueprint and not state.repaired:
		objective += "\nBarricade %d%%" % mini(99, roundi(100.0 * state.work / REPAIR_SECONDS))
	if hud.text != objective:
		hud.text = objective
	var visible_markers:= {}
	if show_gameplay:
		for entry in available_targets():
			visible_markers["breach" if entry[0] == "work" else entry[0]] = true
		visible_markers.wood = state.stage in [Stage.GATHER, Stage.BUILD] and state.wood == 0 and not state.blueprint
		var point:= actor_point(0)
		if state.stage == Stage.SMOKE:
			visible_markers.gate = absf(point.x) < 15 and point.y < 12 and point.y > -11
			visible_markers.road = point.y > 7 and point.x < 19 and not visible_markers.gate
		elif state.stage == Stage.RETURN:
			visible_markers.road = point.y < 14 and point.x >= 16
			visible_markers.gate = point.y >= 14.0 and not visible_markers.road
	for id in markers:
		markers[id].visible = visible_markers.get(id, false)
	var target:= nearby_target()
	var instruction:= "WASD Move   ·   Mouse Look   ·   Wheel Zoom   ·   Shift Run   ·   Space Jump   ·   F Attack   ·   Esc Pause"
	if opening_first_person():
		instruction = "WASD Move   ·   Mouse Look   ·   Esc Pause"
	if not target.is_empty():
		instruction = "E / click   %s" % target[2]
	if prompt.text != instruction:
		prompt.text = instruction
	prompt.visible = show_gameplay
	message.visible = show_gameplay and notification_seconds > 0

func village_findings_count() -> int:
	var total:= 0
	for clue in [Village.WELL_CLUE, Village.LEDGER_CLUE, Village.WAGON_CLUE]:
		if state.village_clues & clue != 0:
			total += 1
	return total
