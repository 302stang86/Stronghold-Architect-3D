extends Node3D

const Minimap = preload("res://systems/minimap.gd")
var minimap: Control
var unit_strip: HBoxContainer
var command_row: HBoxContainer
var map_refresh:= 0.0
var unit_signature:= []
var return_strategy: Button
var build_navigation_button: Button
var direct_attack_button: Button
var direct_interact_button: Button
var strategy_navigation: HBoxContainer
var character_hud: PanelContainer
var stamina_meter: ProgressBar
var dungeon_stamina_meter: ProgressBar
var sprint_stamina:= 100.0
var sprint_recovering:= false
var template_category: OptionButton
var selection_ring_mesh: TorusMesh
var placement_marker: MeshInstance3D
var placement_material: StandardMaterial3D
const BUILD_CATEGORIES = {
	"Housing": ["House"],
	"Farming": ["Farmland", "Granary", "Kitchen"],
	"Production": ["Mining camp", "Lumber camp", "Smelter", "Blacksmith", "Library"],
	"Storage": ["Stockpile", "Treasury"],
	"Defense": ["Keep", "Wall section", "Watchtower", "Gatehouse"],
	"Military": ["Barracks", "Battering ram", "Catapult", "Trebuchet"]
}
var command_move_pending:= false
var movement_kind:= "Rally"
var patrol_start:= Vector2.INF
var formation_picker: OptionButton
var idle_workers_button: Button
var idle_worker_cursor:= -1
var auto_builders_check: CheckButton
var construction_priority: OptionButton
var barracks_rally: Button
var clear_barracks_rally: Button
var rally_site:= -1
var hud_pause: Button
var hud_speed: Array[Button] = []
const Controls = preload("res://systems/controls.gd")
var controls_config = Controls.new()
var controls_panel: Control
var controls_mode: OptionButton
var controls_action: OptionButton
var controls_notice: Label
var capturing_key:= false
const DIRECT_DISTANCE = 4.3
const DIRECT_PITCH = 0.24
var camera_tilt:= 0.8
var mouse_sensitivity:= 0.008
const Kingdom = preload("res://systems/kingdom.gd")
var kingdom: RefCounted
var kingdom_panel: Control
var kingdom_map: Control
var kingdom_info: Label
var kingdom_army: ItemList
var kingdom_goods: OptionButton
var kingdom_quantity: SpinBox
var kingdom_war: Button
var kingdom_truce: Button
var kingdom_buy: Button
var kingdom_sell: Button
var kingdom_mission_board: ItemList
var kingdom_board_signature: Array = []
var kingdom_target:= 1
var kingdom_buttons: Array[Button] = []
const Dungeons = preload("res://systems/dungeons.gd")
var dungeons: Node3D
var dungeon_panel: Control
var dungeon_hud: Control
var dungeon_info: Label
var dungeon_status: Label
var dungeon_choice: OptionButton
var dungeon_party: ItemList
var dungeon_parked: Dictionary = {}
var dungeon_hidden: Array[Node3D] = []
var dungeon_yaw:= 0.0
var dungeon_paused:= false
const Gameplay = preload("res://systems/gameplay.gd")
var gameplay: Node3D
var gameplay_panel: Control
var gameplay_title: Label
var gameplay_details: Label
var gameplay_notice: Label
var template_picker: OptionButton
var template_rotation: OptionButton
var template_place: Button
var site_crop: OptionButton
var site_troop: OptionButton
var site_count: SpinBox
var site_actions: HBoxContainer
var site_assign: Button
var site_train: Button
var site_repair: Button
var site_pause: Button
var site_idx:= -1
var template_mode:= false
var resource_bar: Label
var difficulty_picker: OptionButton
var legacy_test:= false
var strategy_top:= false
var drag_start:= Vector2.ZERO
var dragging_units:= false
var selection_box: ColorRect
var control_groups: Dictionary = {}
const Military = preload("res://systems/military.gd")
var military: Node3D
var military_panel: Control
var military_stats: Label
var military_notice: Label
var military_picker: OptionButton
var training_picker: OptionButton
var training_button: Button
var starter_button: Button
var training_cost: Label
var class_picker: OptionButton
var auto_raid_check: CheckButton
var rally_pending:= false
var military_alert: Label
const Economy = preload("res://systems/economy.gd")
var economy: RefCounted
var economy_panel: Control
var economy_stats: Label
var economy_notice: Label
var ration_picker: OptionButton
const Residents = preload("res://systems/residents.gd")
const Construction = preload("res://systems/construction.gd")
const MapEditor = preload("res://systems/medieval_map.gd")
const Settlement = preload("res://systems/settlement.gd")
const SETTINGS = "user://settings.cfg"
const SAVE = "user://settlement.cfg"
var world: Node3D
var residents: Node3D
var resident_panel: Control
var resident_picker: OptionButton
var resident_name: LineEdit
var role_picker: OptionButton
var outfit_picker: OptionButton
var hair_picker: OptionButton
var color_picker: OptionButton
var skin_picker: OptionButton
var personality_picker: OptionButton
var job_picker: OptionButton
var height_picker: SpinBox
var width_picker: SpinBox
var resident_stats: Label
var direct_mode:= false
var character_play:= false
var build_view:= false
var character_look_pitch:= 0.17
var character_camera_scale:= 1.0
var character_index:= 0
var character_motion:= Vector3.ZERO
var jump_height:= 0.0
var jump_velocity:= 0.0
var reticle: Label
var direct_camera:= {}
var construction: Node3D
var construction_panel: Control
var construction_status: Label
var construction_resources: Label
var part_picker: OptionButton
var level_picker: OptionButton
var side_picker: OptionButton
var room_picker: OptionButton
var build_action: OptionButton
var building:= false
var editor_world: Node3D
var editor_panel: Control
var editor_status: Label
var editor_active:= false
var top_view:= true
var map_size_option: OptionButton
var biome_option: OptionButton
var tool_option: OptionButton
var asset_option: OptionButton
var brush_radius: SpinBox
var brush_strength: SpinBox
var asset_rotation: SpinBox
var asset_scale: SpinBox
var editor_seed: LineEdit
var selected_object:= -1
var undo_maps: Array = []
var redo_maps: Array = []
var map_file: FileDialog
var custom_map:= {}
var parked_camera:= {}
var camera: Camera3D
const Scenarios = preload("res://systems/scenarios.gd")
var scenario: RefCounted
var scenario_menu: Control
var scenario_selection: OptionButton
var scenario_difficulty: OptionButton
var scenario_description: Label
var scenario_record_label: Label
var scenario_next_button: Button
var scenario_records: Dictionary = {}
var scenario_record_path:= SETTINGS
var objective_panel: Control
var objective_title: Label
var objective_detail: Label
var siege_start_button: Button
var objective_toggle: Button
var objectives_hidden:= false
const Visuals = preload("res://systems/visuals.gd")
var sun: DirectionalLight3D
var scene_environment: Environment
var enhanced_detail:= true
var last_light_time:= -1.0
var last_dungeon_lighting:= false
var ui: CanvasLayer
var menu: Control
var hud: Control
var settings_panel: Control
var focus:= Vector3.ZERO
var yaw:= 0.65
var distance:= 72.0
var seed_input: LineEdit
var status: Label
var hud_status: Label
var manual_save_paths: Array[String] = [SAVE, "user://settlement-slot-2.cfg", "user://settlement-slot-3.cfg"]
var autosave_path:= "user://settlement-autosave.cfg"
const AUTOSAVE_INTERVAL = 90.0
var saves_overlay: Control
var save_slot_picker: OptionButton
var save_slot_info: Label
var slot_save_button: Button
var slot_load_button: Button
var autosave_enabled:= true
var autosave_elapsed:= 0.0
var save_path:= SAVE
var running:= false
var paused:= false
var speed:= 1
var day_seconds:= 200.0
var current_seed:= 42
var clock_label: Label
var weather_label: Label
var config:= ConfigFile.new()
var fullscreen:= false
const Horizon = preload("res://systems/horizon_act_one.gd")
const FIELD_BUILD = "Phase 24 • v2.41"
const DAY_LENGTH:= 1080.0
const FrontierFog = preload("res://systems/frontier_fog.gd")
const FrontierHolds = preload("res://systems/frontier_holds.gd")
var frontier_fog: RefCounted
var frontier_holds: Node3D
var scout_refresh:= 0.0
var reported_discovery_count:= 0
var inspector_refresh_due:= 0.0
var dungeon_pause_before_retreat:= false
var high_quality:= true
var graphics_level:= 0
const Atmosphere = preload("res://systems/atmosphere.gd")
const Leveling = preload("res://systems/leveling.gd")
var level_wait:= 0.0
var level_signature:= 0
var graphics_picker: OptionButton
var shadows_check: CheckButton
var detail_check: CheckButton
var diagnostics_dialog: AcceptDialog
var recorded_fps:= -1.0
var fps_sample_elapsed:= 0.0
var volume:= 0.8

func _ready() -> void:
	config.load(SETTINGS)
	scenario_records = Scenarios.read_records(config.get_value("scenarios", "best_difficulty", {}))
	controls_config.load_config(config)
	mouse_sensitivity = clampf(float(config.get_value("controls", "mouse_sensitivity", 0.008)), 0.002, 0.02)
	var previous_slot: int = clampi(int(config.get_value("saves", "manual_slot", 0)), 0, 2)
	save_path = manual_save_paths[previous_slot]
	autosave_enabled = config.get_value("saves", "autosave_enabled", true)
	fullscreen = config.get_value("display", "fullscreen", false)
	high_quality = config.get_value("display", "shadows", true)
	enhanced_detail = config.get_value("display", "enhanced_detail", true)
	graphics_level = 0 if high_quality and enhanced_detail else 2 if not high_quality and not enhanced_detail else 1
	volume = config.get_value("audio", "volume", 0.8)
	scene_environment = Environment.new()
	scene_environment.background_mode = Environment.BG_COLOR
	scene_environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	scene_environment.fog_light_energy = 0.8
	var we:= WorldEnvironment.new()
	we.environment = scene_environment
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.directional_shadow_max_distance = 130
	add_child(sun)
	update_world_light(true)
	camera = Camera3D.new()
	camera.fov = 55
	camera.far = 650
	add_child(camera)
	camera.current = true
	ui = CanvasLayer.new()
	add_child(ui)
	make_menu()
	make_hud()
	make_settings()
	make_controls_settings()
	make_editor()
	make_construction()
	make_residents()
	make_economy()
	make_military()
	make_gameplay()
	make_dungeons()
	make_kingdom()
	make_saves_panel()
	make_scenario_menu()
	selection_box = ColorRect.new();selection_box.color = Color(0.5, 0.85, 0.4, 0.22);selection_box.mouse_filter = Control.MOUSE_FILTER_IGNORE;ui.add_child(selection_box);selection_box.hide()

	legacy_test = Array(OS.get_cmdline_user_args()).any( func(a): return a in ["--smoke-test", "--persistence-write", "--persistence-read", "--map-test", "--construction-test", "--resident-test", "--economy-test", "--military-test"])
	apply_settings()
	new_world(42)
	update_camera()
	show_menu()
	if "--smoke-test" in OS.get_cmdline_user_args():
		call_deferred("smoke_test")
	elif "--persistence-write" in OS.get_cmdline_user_args():
		call_deferred("persistence_write")
	elif "--persistence-read" in OS.get_cmdline_user_args():
		call_deferred("persistence_read")
	elif "--map-test" in OS.get_cmdline_user_args():
		call_deferred("map_test")
	elif "--construction-test" in OS.get_cmdline_user_args():
		call_deferred("construction_test")
	elif "--resident-test" in OS.get_cmdline_user_args():
		call_deferred("resident_test")
	elif "--economy-test" in OS.get_cmdline_user_args():
		call_deferred("economy_test")
	elif "--military-test" in OS.get_cmdline_user_args():
		call_deferred("military_test")
	elif "--frontier-test" in OS.get_cmdline_user_args():
		call_deferred("frontier_test")
	elif "--continuity-test" in OS.get_cmdline_user_args():
		call_deferred("continuity_test")
	elif "--field-build-test" in OS.get_cmdline_user_args():
		call_deferred("field_build_test")
	elif "--scenario-test" in OS.get_cmdline_user_args():
		call_deferred("scenario_test")
	elif "--reliability-test" in OS.get_cmdline_user_args():
		call_deferred("reliability_test")
	elif "--visual-test" in OS.get_cmdline_user_args():
		call_deferred("visual_test")
	elif "--orders-test" in OS.get_cmdline_user_args():
		call_deferred("orders_test")
	elif "--interface-test" in OS.get_cmdline_user_args():
		call_deferred("interface_test")
	elif "--controls-test" in OS.get_cmdline_user_args():
		call_deferred("controls_test")
	elif "--kingdom-test" in OS.get_cmdline_user_args():
		call_deferred("kingdom_test")
	elif "--dungeon-test" in OS.get_cmdline_user_args():
		call_deferred("dungeon_test")
	elif "--siege-test" in OS.get_cmdline_user_args():
		call_deferred("siege_test")
	elif "--gameplay-test" in OS.get_cmdline_user_args():
		call_deferred("gameplay_test")

func label(parent: Node, text_value: String, size: int = 18) -> Label:
	var l:= Label.new()
	l.text = text_value
	l.add_theme_font_size_override("font_size", size)
	parent.add_child(l)
	return l

func button(parent: Node, text_value: String, action: Callable) -> Button:
	var b:= Button.new()
	b.text = text_value
	b.custom_minimum_size.y = 42
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func panel_at(x: float, y: float, w: float, h: float) -> PanelContainer:
	var p:= PanelContainer.new()
	p.position = Vector2(x, y)
	p.custom_minimum_size = Vector2(w, h)
	var style:= StyleBoxFlat.new()
	style.bg_color = Color("#222620f5")
	style.border_color = Color("#a68c61")
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	p.add_theme_stylebox_override("panel", style)
	ui.add_child(p)
	return p

func make_menu() -> void:
	menu = panel_at(28, 22, 410, 650)
	var v:= VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	menu.add_child(v)
	label(v, "STRONGHOLD", 38)
	label(v, "ARCHITECT 3D", 30)
	label(v, FIELD_BUILD, 14)
	label(v, "Shattered Horizon • Act I", 17)
	label(v, "World seed", 16)
	seed_input = LineEdit.new()
	seed_input.text = "42"
	seed_input.placeholder_text = "Integer seed"
	v.add_child(seed_input)
	label(v, "Difficulty", 14)
	difficulty_picker = choice(v, Gameplay.DIFFICULTIES);difficulty_picker.select(1)
	button(v, "New game · Shattered Horizon", func(): start_horizon(false))
	button(v, "Continue Shattered Horizon", func(): start_horizon(true)).disabled = not Horizon.has_checkpoint()
	button(v, "New frontier settlement", start_from_seed)
	button(v, "Scenarios", open_scenario_menu)
	button(v, "Resume current settlement", func(): resume();enter_character_play())
	button(v, "Saved settlements", open_saves_panel)
	button(v, "Map editor", open_editor)
	button(v, "Settings", open_settings)
	button(v, "Exit game", func(): get_tree().quit())
	status = label(v, "Offline • Native Godot", 14)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func start_horizon(resume_campaign: bool) -> void:
	Horizon.resume_requested = resume_campaign
	Horizon.selected_difficulty = clampi(difficulty_picker.selected - 1, 0, 2)
	get_tree().change_scene_to_file("res://scenes/shattered_horizon.tscn")

func make_saves_panel() -> void:
	var overlay:= ColorRect.new()
	overlay.color = Color(0.03, 0.04, 0.03, 0.65)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	saves_overlay = overlay
	var panel:= panel_at(420, 150, 440, 360)
	panel.reparent(overlay, false)
	var v:= VBoxContainer.new()
	v.add_theme_constant_override("separation", 9)
	panel.add_child(v)
	label(v, "Saved settlements", 24)
	save_slot_picker = choice(v, ["Slot 1", "Slot 2", "Slot 3", "Autosave"])
	save_slot_picker.item_selected.connect( func(_index): refresh_save_slot())
	save_slot_info = label(v, "", 15)
	save_slot_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	save_slot_info.custom_minimum_size.y = 66
	var actions:= HBoxContainer.new()
	v.add_child(actions)
	slot_save_button = button(actions, "Save settlement", save_selected_slot)
	slot_load_button = button(actions, "Load settlement", load_selected_slot)
	var autosave:= CheckButton.new()
	autosave.text = "Autosave every 90 seconds of play"
	autosave.set_pressed_no_signal(autosave_enabled)
	autosave.toggled.connect( func(enabled):
		autosave_enabled = enabled
		autosave_elapsed = 0.0
		config.set_value("saves", "autosave_enabled", enabled)
		config.save(SETTINGS))
	v.add_child(autosave)
	button(v, "Close", func(): saves_overlay.hide())
	saves_overlay.hide()

func open_saves_panel() -> void:
	var slot:= manual_save_paths.find(save_path)
	save_slot_picker.select(maxi(0, slot))
	saves_overlay.show()
	refresh_save_slot()

func slot_path() -> String:
	var index:= save_slot_picker.selected
	return autosave_path if index == manual_save_paths.size() else manual_save_paths[index]

func refresh_save_slot() -> void:
	var path:= slot_path()
	for index in manual_save_paths.size():
		var suffix:= " • Quick-save target" if manual_save_paths[index] == save_path else ""
		save_slot_picker.set_item_text(index, "Slot %d%s" % [index + 1, suffix])
	var save:= ConfigFile.new()
	var valid:= read_valid(save, path) if FileAccess.file_exists(path) else false
	var backup:= false
	if not valid and FileAccess.file_exists(path + ".bak"):
		save = ConfigFile.new()
		backup = read_valid(save, path + ".bak")
	slot_load_button.disabled = not valid and not backup
	slot_save_button.disabled = not running or path == autosave_path
	if valid or backup:
		var day:= int(float(save.get_value("settlement", "day_seconds")) / DAY_LENGTH) + 1
		save_slot_info.text = "Seed %d • Day %d" % [save.get_value("settlement", "seed"), day]
		if save.has_section_key("settlement", "scenario"):
			var mode: Dictionary = save.get_value("settlement", "scenario")
			save_slot_info.text += "\n" + Scenarios.CATALOG[mode.id].title
		elif save.has_section_key("settlement", "frontier_explored"):
			save_slot_info.text += "\nFrontier settlement"
		if backup: save_slot_info.text += "\nBackup available. Loading recovers this save."
	else:
		save_slot_info.text = "Save is damaged." if FileAccess.file_exists(path) or FileAccess.file_exists(path + ".bak") else "Empty slot."
	if path == autosave_path:
		save_slot_info.text += "\nAutosaves are stored separately from manual slots."

func use_manual_slot(path: String) -> void:
	var index:= manual_save_paths.find(path)
	if index >= 0:
		save_path = path
		config.set_value("saves", "manual_slot", index)
		config.save(SETTINGS)

func save_selected_slot() -> void:
	if not running or slot_path() == autosave_path: return
	use_manual_slot(slot_path())
	if save_game(): save_slot_info.text += "\nSaved to the active slot."

func load_selected_slot() -> void:
	var path:= slot_path()
	if slot_load_button.disabled: return
	if path != autosave_path: use_manual_slot(path)
	load_game(path, true)

func make_hud() -> void:
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(hud)
	var top:= panel_at(14, 12, 1252, 56)
	top.reparent(hud)
	var row:= HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	top.add_child(row)
	resource_bar = label(row, "", 15)
	resource_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resource_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	resource_bar.tooltip_text = "Open settlement economy"
	resource_bar.gui_input.connect( func(event):
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed and not kingdom_panel.visible:
			toggle_economy())
	clock_label = label(row, "Day 1", 15)
	hud_pause = button(row, "Pause", func(): paused = not paused)
	for s in [1, 2, 3]:
		hud_speed.append(button(row, "%d×" % s, func(): speed = s;paused = false))
	button(row, "Saves", open_saves_panel)
	button(row, "Menu", show_menu)
	weather_label = Label.new()
	weather_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	weather_label.add_theme_font_size_override("font_size", 15)
	weather_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	weather_label.add_theme_constant_override("outline_size", 5)
	weather_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	weather_label.position = Vector2(866, 94)
	weather_label.size = Vector2(400, 24)
	hud.add_child(weather_label)

	var map_panel:= panel_at(14, 544, 255, 164)
	map_panel.reparent(hud)
	var map_column:= VBoxContainer.new()
	map_panel.add_child(map_column)
	minimap = Minimap.new()
	minimap.custom_minimum_size = Vector2(210, 123)
	minimap.mouse_filter = Control.MOUSE_FILTER_STOP
	minimap.tooltip_text = "Click to center the camera. Gold: deposits. Red: enemies. Green: residents."
	minimap.center_requested.connect(center_from_minimap)
	map_column.add_child(minimap)

	var bottom:= panel_at(279, 544, 987, 164)
	bottom.reparent(hud)
	var column:= VBoxContainer.new()
	bottom.add_child(column)
	var navigation:= HBoxContainer.new()
	column.add_child(navigation)
	strategy_navigation = HBoxContainer.new()
	navigation.add_child(strategy_navigation)
	build_navigation_button = button(strategy_navigation, "Build", toggle_construction)
	button(strategy_navigation, "People", toggle_residents)
	button(strategy_navigation, "Economy", toggle_economy)
	button(strategy_navigation, "Military", toggle_military)
	button(strategy_navigation, "Dungeons", open_dungeon_panel)
	button(strategy_navigation, "Kingdom", open_kingdom)
	idle_workers_button = button(strategy_navigation, "Idle workers", select_idle_worker)
	objective_toggle = button(strategy_navigation, "Objectives", func():
		objectives_hidden = not objectives_hidden
		refresh_objectives())
	objective_toggle.hide()
	button(strategy_navigation, "Center camera", func(): focus = Vector3.ZERO;distance = 72;yaw = 0.65;update_camera())
	return_strategy = button(navigation, "Build (B)", toggle_construction)
	return_strategy.hide()
	direct_attack_button = button(navigation, "Attack", attempt_direct_attack)
	direct_attack_button.hide()
	direct_interact_button = button(navigation, "Interact", interact_direct)
	direct_interact_button.hide()
	character_hud = panel_at(14, 86, 295, 86)
	character_hud.reparent(hud)
	var movement:= VBoxContainer.new()
	character_hud.add_child(movement)
	label(movement, "WASD move • Mouse look • Wheel zoom • Space jump", 13)
	label(movement, "Shift sprint • Alt cursor • Left click use", 13)
	reticle = label(ui, "+", 20)
	reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reticle.hide()
	stamina_meter = make_stamina_meter(movement)
	character_hud.hide()
	var orders:= HBoxContainer.new()
	column.add_child(orders)
	var strip_scroll:= ScrollContainer.new()
	strip_scroll.custom_minimum_size = Vector2(330, 44)
	strip_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	orders.add_child(strip_scroll)
	unit_strip = HBoxContainer.new()
	strip_scroll.add_child(unit_strip)
	command_row = HBoxContainer.new()
	orders.add_child(command_row)
	button(command_row, "Move", queue_hud_move)
	button(command_row, "Hold", func(): order_hud_soldiers("Hold"))
	button(command_row, "Defend", func(): order_hud_soldiers("Defend"))
	button(command_row, "Attack move", func(): queue_hud_move("Attack move"))
	button(command_row, "Stop", stop_selected)
	button(command_row, "Patrol", func(): queue_hud_move("Patrol route"))
	formation_picker = choice(command_row, Military.FORMATIONS)
	formation_picker.tooltip_text = "Soldier spacing on move and attack-move orders"
	var messages:= HBoxContainer.new()
	column.add_child(messages)
	hud_status = label(messages, "Left-click to select. Right-click to move or assign.", 13)
	hud_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_status.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	military_alert = label(messages, "", 13)
	military_alert.modulate = Color("#ffcb91")
	military_alert.custom_minimum_size.x = 230
	military_alert.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS

func center_from_minimap(point: Vector2) -> void:
	if direct_mode:
		if character_play: return
		end_direct()
	focus = Vector3(point.x, 0, point.y)
	update_camera()

func queue_hud_move(kind: String = "Rally") -> void:
	template_mode = false
	rally_pending = false
	rally_site = -1
	movement_kind = kind
	patrol_start = Vector2.INF
	command_move_pending = true
	var prompt:= "Click the first patrol point." if kind == "Patrol route" else "Click ground. Shift adds a waypoint. Escape cancels."
	feedback(prompt, true)

func select_idle_worker() -> void:
	if not is_instance_valid(gameplay) or direct_mode or kingdom_panel.visible:
		return
	var idle: Array = gameplay.idle_workers()
	if idle.is_empty():
		feedback("All workers are assigned.", true)
		return
	idle_worker_cursor = idle[(idle.find(idle_worker_cursor) + 1) % idle.size()]
	var actor: Node3D = residents.actors[idle_worker_cursor]
	gameplay.selected_ids = [idle_worker_cursor]
	focus = actor.position
	update_camera()
	feedback("Idle worker: " + residents.profiles[idle_worker_cursor].name, true)

func stop_selected() -> void:
	military.order(gameplay.selected_ids, "Hold", Vector2.ZERO)
	for id in gameplay.selected_ids:
		gameplay.move_orders.erase(id)
		gameplay.move_queue.erase(id)
		gameplay.clear_travel(id)
	feedback("Stopped movement and cleared queued waypoints.", true)

func order_hud_soldiers(kind: String) -> void:
	military.order(gameplay.selected_ids, kind, Vector2(0, 18))
	feedback(kind + " order issued.", true)

func refresh_strategy_hud(delta: float) -> void:
	strategy_navigation.visible = not direct_mode
	build_navigation_button.visible = not build_view
	return_strategy.visible = direct_mode or build_view
	return_strategy.text = "Exit build (B)" if build_view else "Build (B)"
	direct_attack_button.visible = direct_mode
	direct_interact_button.visible = direct_mode
	direct_interact_button.text = "Interact (%s)" % OS.get_keycode_string(controls_config.key("Character", "Interact"))
	character_hud.visible = direct_mode
	stamina_meter.value = sprint_stamina
	direct_attack_button.text = "Attack (%s)" % OS.get_keycode_string(controls_config.key("Character", "Attack"))
	hud_pause.text = "Resume" if paused else "Pause"
	for i in hud_speed.size():
		hud_speed[i].modulate = Color("#ead39a") if speed == i + 1 else Color.WHITE
	var ids: Array = []
	var idle_count: int = gameplay.idle_workers().size() if is_instance_valid(gameplay) else 0
	idle_workers_button.text = "Idle workers (%d)" % idle_count
	idle_workers_button.disabled = direct_mode or idle_count == 0
	if is_instance_valid(gameplay) and not direct_mode:
		for id in gameplay.selected_ids:
			if id >= 0 and id < residents.profiles.size() and residents.profiles[id].health > 0 and not residents.away.has(id):
				ids.append(id)
	var details: Array = [[direct_mode]]
	for id in ids:
		var p: Dictionary = residents.profiles[id]
		details.append([id, p.name, p.role, roundi(p.health)])
	if details != unit_signature or unit_strip.get_child_count() == 0:
		unit_signature = details
		for child in unit_strip.get_children():
			unit_strip.remove_child(child)
			child.queue_free()
		if ids.is_empty():
			label(unit_strip, "Direct control" if direct_mode else "Select residents to issue orders", 14)
		for index in range(1, details.size()):
			var detail: Array = details[index]
			var id: int = detail[0]
			var item:= button(unit_strip, "%s · %d HP" % [detail[1], detail[3]], func(): inspect_hud_resident(id))
			item.tooltip_text = "%s • %s" % [detail[1], detail[2]]
	var soldiers: Array = military.soldiers()
	var has_soldiers: bool = ids.any( func(id): return id in soldiers)
	for i in range(6):
		var command: Button = command_row.get_child(i)
		command.disabled = ids.is_empty() if i in [0, 4] else not has_soldiers
	map_refresh -= delta
	if map_refresh > 0 and minimap.world == world: return
	map_refresh = 0.15
	var half_size:= float(custom_map.get("size", 256)) / 2.0
	if minimap.world != world or minimap.extent != half_size:
		minimap.set_world(world, half_size)
	minimap.residents = residents
	minimap.military = military
	minimap.sites = gameplay.sites if is_instance_valid(gameplay) else []
	minimap.selected = ids
	minimap.gameplay = gameplay
	minimap.frontier_fog = frontier_fog
	minimap.kingdom = kingdom
	minimap.camera_center = Vector2(focus.x, focus.z) if not direct_mode else Vector2(residents.actors[residents.controlled].position.x, residents.actors[residents.controlled].position.z)
	minimap.camera_area = Vector2(distance, distance * 0.68) if not direct_mode else Vector2.ONE * DIRECT_DISTANCE
	minimap.queue_redraw()

func inspect_hud_resident(id: int) -> void:
	if not resident_panel.visible:
		toggle_residents()
	resident_picker.select(id)
	show_resident()

func make_scenario_menu() -> void:
	scenario_menu = panel_at(28, 34, 475, 525)
	var column:= VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	scenario_menu.add_child(column)
	label(column, "Scenarios", 26)
	scenario_record_label = label(column, "", 15)
	var names: Array = []
	for entry in Scenarios.CATALOG.values(): names.append(entry.title)
	scenario_selection = choice(column, names)
	scenario_selection.item_selected.connect( func(_index): describe_scenario())
	scenario_description = label(column, "", 16)
	scenario_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	scenario_description.custom_minimum_size.y = 84
	label(column, "Difficulty", 14)
	scenario_difficulty = choice(column, Gameplay.DIFFICULTIES)
	scenario_difficulty.item_selected.connect( func(_index): describe_scenario())
	button(column, "Start selected scenario", start_selected_scenario)
	scenario_next_button = button(column, "Select next unfinished", choose_next_scenario)
	button(column, "Back", func(): scenario_menu.hide();menu.show())
	scenario_menu.hide()

	objective_panel = panel_at(14, 86, 358, 120)
	objective_panel.reparent(hud)
	var content:= VBoxContainer.new()
	objective_panel.add_child(content)
	objective_title = label(content, "", 18)
	objective_detail = label(content, "", 15)
	objective_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	siege_start_button = button(content, "Begin siege", begin_scenario_siege)
	objective_panel.hide()

func open_scenario_menu() -> void:
	scenario_difficulty.select(difficulty_picker.selected)
	scenario_record_label.text = "%d of %d scenarios complete" % [scenario_records.size(), Scenarios.CATALOG.size()]
	for i in scenario_selection.item_count:
		var key: String = Scenarios.CATALOG.keys()[i]
		var suffix:= " • Complete" if scenario_records.has(key) else ""
		scenario_selection.set_item_text(i, Scenarios.CATALOG[key].title + suffix)
	scenario_next_button.disabled = Scenarios.next_unfinished(scenario_records).is_empty()
	describe_scenario()
	menu.hide()
	scenario_menu.show()

func describe_scenario() -> void:
	var key: String = Scenarios.CATALOG.keys()[scenario_selection.selected]
	var info: Dictionary = Scenarios.CATALOG[key]
	var description: String = info.summary
	if key == "guided":
		description += "\nAutomatic raids are disabled during the guide."
	elif key == "dungeon":
		var tier:= clampi(scenario_difficulty.selected - 1, 0, 2) + 1
		description += "\nTier %d. Dungeon guardians are active at every difficulty." % tier
	elif key == "siege":
		description += "\nThe scripted siege runs at every difficulty."
	if scenario_records.has(key):
		description += "\nBest completion: " + Gameplay.DIFFICULTIES[scenario_records[key]]
	scenario_description.text = description

func choose_next_scenario() -> void:
	var next:= Scenarios.next_unfinished(scenario_records)
	if not next.is_empty():
		scenario_selection.select(Scenarios.CATALOG.keys().find(next))
		describe_scenario()

func save_scenario_result() -> void:
	if scenario == null or scenario.result != "won":
		return
	if Scenarios.record_win(scenario_records, scenario.id, gameplay.difficulty):
		if scenario_record_path == SETTINGS:
			config.set_value("scenarios", "best_difficulty", scenario_records)
			config.save(SETTINGS)
		else:
			var record:= ConfigFile.new()
			record.set_value("scenarios", "best_difficulty", scenario_records)
			record.save(scenario_record_path)

func start_selected_scenario() -> void:
	var key: String = Scenarios.CATALOG.keys()[scenario_selection.selected]
	setup_scenario(key, scenario_difficulty.selected)
	enter_character_play()

func setup_scenario(key: String, difficulty: int) -> void:
	new_world(Scenarios.CATALOG[key].seed)
	gameplay.set_difficulty(difficulty)
	scenario = Scenarios.new()
	scenario.start(key)
	military.auto_raids = false
	match key:
		"guided":
			economy.set_amount("wood", 160)
			economy.set_amount("stone", 120)
		"siege":
			for i in [8, 9]:
				gameplay.jobs.erase(i)
				military.finish_training(i, "Archer" if i == 8 else "Spearman")
			for i in military.soldiers():
				residents.profiles[i].outfit = "Chainmail"
				residents.update_model(i)
			military.order(military.soldiers(), "Hold", Vector2.ZERO)
		"dungeon":
			var tier:= clampi(difficulty - 1, 0, 2)
			dungeons.discover(tier)
			for i in [1, 2, 8, 9]:
				gameplay.jobs.erase(i)
				military.finish_training(i, "Archer" if i in [8, 9] else "Swordsman")
				residents.profiles[i].outfit = "Plate armor" if tier >= 1 else "Chainmail"
				residents.update_model(i)
			gameplay.selected_ids = [1, 2, 8, 9]
		"kingdom":
			economy.set_amount("gold", [240, 220, 180, 150][difficulty])
	resume()
	refresh_objectives()

func begin_scenario_siege() -> void:
	if scenario == null or scenario.id != "siege" or scenario.step != 0 or scenario.result != "active":
		return
	if military.spawn_raid(true, [3, 3, 4, 5][gameplay.difficulty]):
		scenario.rally_raid_started()
		paused = false
		refresh_objectives()

func refresh_objectives() -> void:
	objective_toggle.visible = scenario != null and not direct_mode
	objective_panel.visible = scenario != null and not objectives_hidden and not direct_mode and not kingdom_panel.visible
	if scenario == null: return
	objective_title.text = scenario.title()
	if scenario.result == "active":
		objective_title.text += " · %d/%d" % [scenario.step + 1, Scenarios.STEPS[scenario.id]]
	objective_detail.text = scenario.instructions(gameplay.difficulty)
	siege_start_button.visible = scenario.id == "siege" and scenario.step == 0 and scenario.result == "active"

func make_settings() -> void:
	settings_panel = panel_at(425, 60, 455, 600)
	var v:= VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	settings_panel.add_child(v)
	label(v, "Settings", 32)
	var f:= CheckButton.new()
	f.text = "Fullscreen"
	f.button_pressed = fullscreen
	f.toggled.connect( func(value): fullscreen = value;apply_settings())
	v.add_child(f)
	label(v, "Graphics preset", 15)
	graphics_picker = choice(v, ["Performance", "Balanced", "High detail", "Custom"])
	graphics_picker.set_item_disabled(3, true)
	graphics_picker.item_selected.connect(apply_graphics_preset)
	shadows_check = CheckButton.new()
	shadows_check.text = "Dynamic shadows"
	shadows_check.toggled.connect( func(value): high_quality = value;apply_settings())
	v.add_child(shadows_check)
	detail_check = CheckButton.new()
	detail_check.text = "Detailed surfaces and atmosphere"
	detail_check.toggled.connect( func(value): enhanced_detail = value;apply_settings())
	v.add_child(detail_check)
	label(v, "Master volume", 16)
	var slider:= HSlider.new()
	slider.min_value = 0
	slider.max_value = 1
	slider.step = 0.05
	slider.value = volume
	slider.value_changed.connect( func(value): volume = value;apply_settings())
	v.add_child(slider)
	button(v, "Customize controls", open_controls_settings)
	button(v, "Field test information", open_diagnostics)
	diagnostics_dialog = AcceptDialog.new()
	diagnostics_dialog.title = "Field test information"
	diagnostics_dialog.min_size = Vector2i(490, 295)
	diagnostics_dialog.add_button("Copy report", true, "copy")
	diagnostics_dialog.custom_action.connect( func(action):
		if action == "copy" and DisplayServer.get_name() != "headless":
			DisplayServer.clipboard_set(diagnostics_dialog.dialog_text))
	add_child(diagnostics_dialog)
	button(v, "Back", func(): settings_panel.hide();menu.show())
	settings_panel.hide()

func apply_graphics_preset(index: int) -> void:
	if index < 0 or index > 2: return
	high_quality = index == 2
	enhanced_detail = index >= 1
	apply_settings()

func show_graphics_preferences() -> void:
	if not is_instance_valid(graphics_picker): return
	var setting:= 2 if high_quality and enhanced_detail else 3 if high_quality else 1 if enhanced_detail else 0
	graphics_picker.select(setting)
	shadows_check.set_pressed_no_signal(high_quality)
	detail_check.set_pressed_no_signal(enhanced_detail)

func diagnostic_text() -> String:
	var fps:= "No gameplay sample" if recorded_fps < 0.0 else "%.0f FPS (last gameplay sample)" % recorded_fps
	var mode: String = scenario.title() if scenario != null else "Sandbox"
	var population: int = economy.living() if economy != null else 0
	var driver:= RenderingServer.get_video_adapter_api_version()
	if driver.is_empty(): driver = "Unavailable"
	var viewport_size:= get_viewport().get_visible_rect().size
	return "\n".join([
		"Stronghold Architect 3D " + FIELD_BUILD,
		"Platform: " + OS.get_name(),
		"Graphics: " + driver,
		"Viewport: %d × %d" % [viewport_size.x, viewport_size.y],
		"Shadows: %s | Surface detail: %s" % ["On" if high_quality else "Off", "On" if enhanced_detail else "Off"],
		"Seed: %d | Mode: %s | Residents: %d" % [current_seed, mode, population],
		"Frame rate: " + fps
	])

func open_diagnostics() -> void:
	diagnostics_dialog.dialog_text = diagnostic_text()
	diagnostics_dialog.popup_centered(Vector2i(490, 295))

func apply_settings() -> void:
	sun.shadow_enabled = high_quality
	graphics_level = 0 if high_quality and enhanced_detail else 2 if not high_quality and not enhanced_detail else 1
	Atmosphere.graphics_level = graphics_level
	if settlement_atmosphere() != null: settlement_atmosphere().set_quality(graphics_level, get_viewport())
	show_graphics_preferences()
	Visuals.set_detail(enhanced_detail)
	update_world_light(true)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.001)))
	AudioServer.set_bus_mute(0, volume == 0)
	config.set_value("display", "fullscreen", fullscreen)
	config.set_value("display", "shadows", high_quality)
	config.set_value("display", "enhanced_detail", enhanced_detail)
	config.set_value("audio", "volume", volume)
	config.save(SETTINGS)

func open_settings() -> void:
	menu.hide()
	settings_panel.show()

func new_world(value: int, frontier: bool = false) -> void:
	build_view = false
	character_play = false
	character_index = 0
	clear_jump()
	frontier_fog = null
	frontier_holds = null
	RenderingServer.global_shader_parameter_set("frontier_fog_enabled", false)
	sprint_stamina = 100.0
	sprint_recovering = false
	scenario = null
	objectives_hidden = false
	autosave_elapsed = 0.0
	custom_map = {}
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
	world = Settlement.new()
	add_child(world)
	Atmosphere.layout = "settlement"
	Atmosphere.graphics_level = graphics_level
	world.build(value, frontier)
	world.atmosphere.set_quality(graphics_level, get_viewport())
	reset_construction()
	reset_residents(value)
	reset_economy()
	reset_military()
	reset_gameplay(value, true)
	reset_dungeons(value)
	reset_kingdom(value)
	if frontier:
		setup_frontier()
	level_signature = 0
	level_buildings(true)
	current_seed = value
	focus = Vector3.ZERO
	yaw = 0.65
	distance = 72
	day_seconds = 200.0
	speed = 1
	paused = false
	update_camera()

func setup_frontier() -> void:
	frontier_fog = FrontierFog.new()
	frontier_holds = FrontierHolds.new()
	world.add_child(frontier_holds)
	frontier_holds.create(world, kingdom.regions, world.frontier_seed, gameplay.sites, dungeons.entrances)
	kingdom.requires_discovery = true
	gameplay.deposit_discovered = frontier_known
	kingdom_target = 0
	reported_discovery_count = 1
	RenderingServer.global_shader_parameter_set("frontier_fog_texture", frontier_fog.texture)
	RenderingServer.global_shader_parameter_set("frontier_fog_enabled", true)
	update_frontier(0.0, true)

func frontier_known(point: Vector2) -> bool:
	return frontier_fog == null or frontier_fog.state_at(point) > FrontierFog.HIDDEN

func update_frontier(delta: float, force: bool = false) -> void:
	if frontier_fog == null: return
	scout_refresh -= delta
	if scout_refresh > 0.0 and not force: return
	scout_refresh = 0.2
	frontier_fog.begin_update()
	frontier_fog.reveal(Vector2.ZERO, 45.0)
	for id in residents.actors.size():
		if residents.away.has(id) or residents.profiles[id].health <= 0: continue
		var point: Vector3 = residents.actors[id].position
		var soldier: bool = residents.profiles[id].role in Military.ROLES
		frontier_fog.reveal(Vector2(point.x, point.z), 21.0 if soldier or id == residents.controlled else 12.0)
	for index in gameplay.sites.size():
		var site: Dictionary = gameplay.sites[index]
		if site.complete and not site.destroyed and not Gameplay.RESOURCES.has(site.kind):
			frontier_fog.reveal(site.pos, 30.0 if site.kind == "Watchtower" else 10.0)
	for i in range(1, kingdom.regions.size()):
		if frontier_known(kingdom.regions[i].world_position):
			kingdom.discovered[i] = true
	if kingdom.discovered.size() > reported_discovery_count and not force:
		feedback("New territory discovered. Open Kingdom to inspect it.", true)
	reported_discovery_count = kingdom.discovered.size()
	for index in gameplay.sites.size():
		if Gameplay.RESOURCES.has(gameplay.sites[index].kind):
			gameplay.visuals[index].visible = frontier_known(gameplay.sites[index].pos)
	for index in dungeons.entrances.size():
		var gate: Vector2 = dungeons.entrances[index]
		dungeons.entrance_markers[index].visible = frontier_known(gate)
		if frontier_fog.state_at(gate) == FrontierFog.VISIBLE:
			dungeons.discover(index)
	for actor in military.actors:
		var spot:= Vector2(actor.position.x, actor.position.z)
		actor.visible = frontier_fog.state_at(spot) == FrontierFog.VISIBLE
	frontier_holds.update_visibility(frontier_fog, kingdom.regions)
	frontier_fog.publish()

func start_from_seed() -> void:
	if not seed_input.text.is_valid_int():
		status.text = "Enter a valid integer seed."
		return
	new_world(seed_input.text.to_int(), true)
	if is_instance_valid(gameplay): gameplay.set_difficulty(difficulty_picker.selected)
	resume()
	enter_character_play()
	feedback("Move a resident to scout the frontier. Watchtowers reveal nearby ground.", true)

func feedback(message: String, success: bool) -> void:
	status.text = message
	hud_status.text = message
	var color:= Color("#b4e1a0") if success else Color("#ffb8a6")
	status.modulate = color
	hud_status.modulate = color

func save_game(destination: String = "", automatic: bool = false) -> bool:
	if destination.is_empty(): destination = save_path
	if is_instance_valid(dungeons) and dungeons.active >= 0:
		dungeon_status.text = "Return to the settlement before saving."
		return false
	var snapshot:= ConfigFile.new()
	snapshot.set_value("settlement", "version", 13 if frontier_fog != null else 12 if scenario != null else 11 if kingdom != null else 10 if is_instance_valid(dungeons) else 9 if is_instance_valid(gameplay) else 7)
	if is_instance_valid(gameplay): snapshot.set_value("settlement", "gameplay", gameplay.snapshot())
	if is_instance_valid(dungeons): snapshot.set_value("settlement", "dungeons", dungeons.snapshot())
	if kingdom != null: snapshot.set_value("settlement", "kingdom", kingdom.snapshot())
	if scenario != null: snapshot.set_value("settlement", "scenario", scenario.snapshot())
	if frontier_fog != null: snapshot.set_value("settlement", "frontier_explored", frontier_fog.explored)
	snapshot.set_value("settlement", "military", military.snapshot())
	snapshot.set_value("settlement", "economy", economy.snapshot())
	snapshot.set_value("settlement", "residents", residents.snapshot())
	snapshot.set_value("settlement", "construction", construction.snapshot())
	if not custom_map.is_empty(): snapshot.set_value("settlement", "map", custom_map)
	snapshot.set_value("settlement", "seed", current_seed)
	snapshot.set_value("settlement", "day_seconds", day_seconds)
	if settlement_atmosphere() != null: snapshot.set_value("settlement", "weather", settlement_atmosphere().snapshot())
	snapshot.set_value("settlement", "speed", speed)
	snapshot.set_value("settlement", "paused", paused)
	var camera_state:= direct_camera if direct_mode else {}
	snapshot.set_value("camera", "focus", camera_state.get("focus", focus))
	snapshot.set_value("camera", "yaw", camera_state.get("yaw", yaw))
	snapshot.set_value("camera", "distance", camera_state.get("distance", distance))
	var temp:= destination + ".tmp"
	var err:= snapshot.save(temp)
	if err == OK and not read_valid(ConfigFile.new(), temp):
		err = ERR_FILE_CORRUPT

	if err == OK and FileAccess.file_exists(destination) and read_valid(ConfigFile.new(), destination):
		var temporary_backup:= destination + ".bak.tmp"
		err = DirAccess.copy_absolute(destination, temporary_backup)
		if err == OK: err = DirAccess.rename_absolute(temporary_backup, destination + ".bak")
	if err == OK:
		err = DirAccess.rename_absolute(temp, destination)
	if err != OK:
		feedback("Save failed: " + error_string(err), false)
		if saves_overlay.visible: save_slot_info.text = "Save failed: " + error_string(err)
		return false
	if not automatic:
		var slot:= manual_save_paths.find(destination)
		var name:= "Slot %d" % (slot + 1) if slot >= 0 else "Settlement"
		feedback("%s saved • Seed %d • %s" % [name, current_seed, clock_text()], true)
	if saves_overlay.visible: refresh_save_slot()
	return true

func load_game(source: String = "", enter_view: bool = false) -> void:
	if source.is_empty(): source = save_path
	var snapshot:= ConfigFile.new()
	var recovered:= false
	if not read_valid(snapshot, source):
		snapshot = ConfigFile.new()
		if not read_valid(snapshot, source + ".bak"):
			feedback("No valid local settlement save found.", false)
			if saves_overlay.visible: refresh_save_slot()
			return
		recovered = true
	new_world(snapshot.get_value("settlement", "seed"), snapshot.get_value("settlement", "version") == 13)
	if snapshot.has_section_key("settlement", "map"):
		install_custom_map(snapshot.get_value("settlement", "map"))
	if snapshot.get_value("settlement", "version") >= 4:
		construction.restore(snapshot.get_value("settlement", "construction"))
	if snapshot.get_value("settlement", "version") >= 5:
		residents.restore(snapshot.get_value("settlement", "residents"))
		refresh_resident_picker()
	if snapshot.get_value("settlement", "version") >= 6:
		economy.restore(snapshot.get_value("settlement", "economy"))
	if snapshot.get_value("settlement", "version") >= 7: military.restore(snapshot.get_value("settlement", "military"))
	if is_instance_valid(gameplay):
		if snapshot.get_value("settlement", "version") >= 8: gameplay.restore(snapshot.get_value("settlement", "gameplay"))
		else:
			gameplay.jobs.clear()
			gameplay.difficulty = 1 if military.auto_raids else 0
	if is_instance_valid(dungeons) and snapshot.get_value("settlement", "version") >= 10: dungeons.restore(snapshot.get_value("settlement", "dungeons"))
	if kingdom != null and snapshot.get_value("settlement", "version") >= 11: kingdom.restore(snapshot.get_value("settlement", "kingdom"))
	if snapshot.get_value("settlement", "version") == 13:
		frontier_fog.explored = snapshot.get_value("settlement", "frontier_explored").duplicate()
		update_frontier(0.0, true)
	if snapshot.get_value("settlement", "version") == 12:
		scenario = Scenarios.new()
		scenario.restore(snapshot.get_value("settlement", "scenario"))
		save_scenario_result()
	day_seconds = float(snapshot.get_value("settlement", "day_seconds"))
	if settlement_atmosphere() != null: settlement_atmosphere().restore(snapshot.get_value("settlement", "weather", {}), day_seconds)
	level_buildings(true)
	focus = snapshot.get_value("camera", "focus")
	yaw = float(snapshot.get_value("camera", "yaw"))
	distance = float(snapshot.get_value("camera", "distance"))
	speed = clampi(int(snapshot.get_value("settlement", "speed", 1)), 1, 3)

	paused = true
	seed_input.text = str(current_seed)
	update_camera()
	resume()
	clock_label.text = clock_text()
	if enter_view: enter_character_play()
	var pause_key:= OS.get_keycode_string(controls_config.key(input_context(), "Pause"))
	feedback(("Backup restored" if recovered else "Settlement loaded") + " • Seed %d • Press %s to resume" % [current_seed, pause_key], true)

func read_valid(snapshot: ConfigFile, path: String) -> bool:
	if snapshot.load(path) != OK or snapshot.get_value("settlement", "version", 0) not in [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13]: return false
	if snapshot.get_value("settlement", "version") == 13 and (snapshot.has_section_key("settlement", "map") or not FrontierFog.valid(snapshot.get_value("settlement", "frontier_explored", null))): return false
	if snapshot.get_value("settlement", "version") == 12 and not Scenarios.valid(snapshot.get_value("settlement", "scenario", null)): return false
	if snapshot.get_value("settlement", "version") >= 11 and not Kingdom.valid(snapshot.get_value("settlement", "kingdom", null)): return false
	if snapshot.get_value("settlement", "version") == 13:
		for region in snapshot.get_value("settlement", "kingdom").regions.slice(1):
			if not region.has("world_position") or region.world_position.length() < 73.0: return false
	if snapshot.get_value("settlement", "version") >= 10 and not Dungeons.valid(snapshot.get_value("settlement", "dungeons", null)): return false
	if snapshot.get_value("settlement", "version") >= 8 and not Gameplay.valid(snapshot.get_value("settlement", "gameplay", null)): return false
	if snapshot.get_value("settlement", "version") >= 7 and not Military.valid(snapshot.get_value("settlement", "military", null)): return false
	if snapshot.get_value("settlement", "version") >= 6 and not Economy.valid(snapshot.get_value("settlement", "economy", null)): return false
	if snapshot.get_value("settlement", "version") >= 5 and not Residents.valid(snapshot.get_value("settlement", "residents", null)): return false
	if snapshot.get_value("settlement", "version") >= 4 and not Construction.valid(snapshot.get_value("settlement", "construction", null)): return false
	if (snapshot.get_value("settlement", "version") == 3 or snapshot.has_section_key("settlement", "map")) and not MapEditor.valid(snapshot.get_value("settlement", "map", null)): return false
	var saved_seed = snapshot.get_value("settlement", "seed", null)
	var seconds = snapshot.get_value("settlement", "day_seconds", null)
	var pos = snapshot.get_value("camera", "focus", null)
	var angle = snapshot.get_value("camera", "yaw", null)
	var zoom = snapshot.get_value("camera", "distance", null)
	return saved_seed is int and numeric(seconds) and seconds >= 0 and pos is Vector3 and pos.is_finite() and numeric(angle) and numeric(zoom) and zoom >= 18 and zoom <= 155

func numeric(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))

func update_world_light(force: bool = false) -> void:
	var underground: bool = is_instance_valid(dungeons) and dungeons.active >= 0
	var living: Node3D = settlement_atmosphere()
	if living != null:
		living.sync_clock(day_seconds)
		living.apply_light(sun, scene_environment, underground, enhanced_detail)
		return
	Atmosphere.restore_plain(scene_environment, sun, get_viewport())
	var daytime:= 200.0 if editor_active else fposmod(day_seconds, DAY_LENGTH)
	if not force and underground == last_dungeon_lighting and absf(daytime - last_light_time) < 0.6:
		return
	last_light_time = daytime
	last_dungeon_lighting = underground
	sun.visible = not underground
	if underground:
		scene_environment.background_color = Color("#161816")
		scene_environment.ambient_light_color = Color("#a1a9a6")
		scene_environment.ambient_light_energy = 0.4
		scene_environment.fog_enabled = false
		return
	var phase: float = daytime / DAY_LENGTH
	var elevation:= sin((phase - 0.25) * TAU)
	var daylight:= smoothstep( - 0.19, 0.34, elevation)
	var twilight:= 1.0 - smoothstep(0.04, 0.45, absf(elevation))
	var sky:= Color("#28364f").lerp(Color("#a8bccc"), daylight).lerp(Color("#c79a7a"), twilight * 0.28)
	scene_environment.background_color = sky
	scene_environment.ambient_light_color = Color("#a5b5dd").lerp(Color("#f0eadb"), daylight)
	scene_environment.ambient_light_energy = lerpf(0.47, 0.68, daylight)
	scene_environment.fog_enabled = enhanced_detail
	scene_environment.fog_light_color = sky
	scene_environment.fog_density = lerpf(0.0017, 0.0011, daylight)
	sun.rotation_degrees = Vector3( - lerpf(18, 70, maxf(0.0, elevation)), -85.0 + phase * 220.0, 0)
	sun.light_color = Color("#afc3ff").lerp(Color("#fff2d5"), daylight).lerp(Color("#ffb473"), twilight * 0.2)
	sun.light_energy = lerpf(0.19, 1.21, daylight)


func level_buildings(force: bool = false) -> void:
	if not is_instance_valid(world) or not custom_map.is_empty() or editor_active: return
	var gates: Array = dungeons.entrances if is_instance_valid(dungeons) else []
	var rects: Array = Leveling.footprints(gameplay, construction, frontier_holds, gates)
	var signature:= hash(rects)
	if signature == level_signature and not force: return
	level_signature = signature
	var old: Array = world.pads.map( func(pad): return pad[0])
	if not world.set_pads(Leveling.pads(rects, world)): return
	if is_instance_valid(construction): construction.rebuild()
	if is_instance_valid(gameplay):
		for i in gameplay.visuals.size():
			var at: Vector2 = gameplay.sites[i].pos
			gameplay.visuals[i].position.y = world.height(at.x, at.y)
	var standing: Array = []
	if is_instance_valid(residents): standing.append_array(residents.actors)
	if is_instance_valid(military):
		standing.append_array(military.actors)
	if is_instance_valid(frontier_holds): standing.append_array(frontier_holds.markers)
	if is_instance_valid(dungeons) and dungeons.active < 0: standing.append_array(dungeons.entrance_markers)
	for node in standing:
		if is_instance_valid(node): node.position.y = world.height(node.position.x, node.position.z)
	if is_instance_valid(world.atmosphere): world.atmosphere.reseat(old + rects)

func settlement_atmosphere() -> Node3D:
	if editor_active or not is_instance_valid(world) or not custom_map.is_empty(): return null
	var node = world.get("atmosphere")
	return node if is_instance_valid(node) else null

func clock_text() -> String:
	var day:= int(day_seconds / DAY_LENGTH) + 1
	var hour:= int(fmod(day_seconds, DAY_LENGTH) / 60.0)
	return "Day %d  •  Hour %d of 18%s" % [day, hour, "  (paused)" if paused else ""]


func refresh_weather_label() -> void:
	if not is_instance_valid(weather_label): return
	var living: Node3D = settlement_atmosphere()
	weather_label.visible = living != null and running
	if living != null: weather_label.text = living.describe()

func process_atmosphere(delta: float) -> void:
	refresh_weather_label()
	var living: Node3D = settlement_atmosphere()
	if living == null: return
	var underground: bool = is_instance_valid(dungeons) and dungeons.active >= 0
	var actor: Node3D = null
	if direct_mode and is_instance_valid(residents): actor = residents.actors[residents.controlled]
	living.tick(delta, day_seconds, camera, actor, running and not underground, gameplay, construction)
	living.apply_light(sun, scene_environment, underground, enhanced_detail)

func resume() -> void:
	RenderingServer.global_shader_parameter_set("frontier_fog_enabled", frontier_fog != null)
	scenario_menu.hide()
	saves_overlay.hide()
	running = true
	menu.hide()
	settings_panel.hide()
	hud.show()
	refresh_objectives()

func show_menu() -> void:
	command_move_pending = false
	rally_site = -1
	kingdom_panel.hide()
	dungeon_panel.hide()
	gameplay_panel.hide();template_mode = false
	dragging_units = false;selection_box.hide()
	military_panel.hide();rally_pending = false
	if direct_mode: end_direct()
	economy_panel.hide()
	resident_panel.hide()
	building = false
	construction_panel.hide()
	running = false
	build_view = false
	refresh_mouse_mode()
	hud.hide()
	settings_panel.hide()
	menu.show()

func update_camera() -> void:
	if direct_mode and is_instance_valid(residents) and residents.controlled >= 0:
		var a: Node3D = residents.actors[residents.controlled]
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = 66.0
		a.rotation.y = yaw
		var back:= Vector3(sin(yaw), 0, cos(yaw))
		var right:= Vector3(cos(yaw), 0, - sin(yaw))
		var anchor:= a.position + Vector3.UP * 1.55
		var pitch:= character_look_pitch if character_play else DIRECT_PITCH
		var shoulder:= (right * 0.64 + back * (cos(pitch) * DIRECT_DISTANCE) + Vector3.UP * (sin(pitch) * DIRECT_DISTANCE)) * character_camera_scale
		camera.position = direct_camera_position(anchor, shoulder, back, right)
		camera.look_at(camera.position - back * cos(pitch) - Vector3.UP * sin(pitch))
		return
	camera.fov = 55.0
	camera.far = 2500 if editor_active else 1000
	if (editor_active and top_view) or ( not editor_active and strategy_top):
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = distance
		camera.position = focus + Vector3(0, 200, 0)
		camera.look_at(focus, Vector3.FORWARD)
		return
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.position = focus + Vector3(sin(yaw) * distance * 0.75, distance * camera_tilt, cos(yaw) * distance * 0.75)
	camera.look_at(focus)

func direct_camera_position(anchor: Vector3, shoulder: Vector3, back: Vector3, right: Vector3) -> Vector3:
	var space:= get_world_3d().direct_space_state
	var offsets: Array[Vector3] = [
		shoulder,
		( - right * 0.64 + back * 2.2 + Vector3.UP * 1.55) * character_camera_scale,
		(right * 0.64 + back * 2.2 + Vector3.UP * 1.55) * character_camera_scale,
		(back * 0.65 + Vector3.UP * 2.4) * character_camera_scale,
	]
	var best:= anchor
	for offset in offsets:
		var desired:= anchor + offset
		desired.y = maxf(desired.y, world.height(desired.x, desired.z) + 0.45)
		var hit:= space.intersect_ray(PhysicsRayQueryParameters3D.create(anchor, desired))
		if hit.is_empty(): return desired
		var clearance:= maxf(0.14, anchor.distance_to(hit.position) - 0.18)
		var position:= anchor + anchor.direction_to(desired) * clearance
		if clearance >= 1.8 * character_camera_scale: return position
		if clearance > anchor.distance_to(best): best = position
	return best

func view_panel_open() -> bool:
	for panel in [settings_panel, saves_overlay, resident_panel, economy_panel, military_panel, gameplay_panel, dungeon_panel, kingdom_panel]:
		if panel.visible: return true
	return false

func refresh_mouse_mode() -> void:
	var dungeon_active: bool = is_instance_valid(dungeons) and dungeons.active >= 0
	var capture: bool = character_play and running and not editor_active and (direct_mode or dungeon_active)
	capture = capture and not view_panel_open() and not Input.is_physical_key_pressed(KEY_ALT)
	capture = capture and ( not dungeon_paused if dungeon_active else not paused)
	var mode:= Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != mode:
		Input.mouse_mode = mode
		if capture: get_viewport().gui_release_focus()
	reticle.visible = capture
	if capture: reticle.position = get_viewport().get_visible_rect().size * 0.5 - Vector2(6, 13)

func enter_character_play() -> void:
	character_play = true
	build_view = false
	return_to_character()

func return_to_character() -> void:
	if not running: return
	if direct_mode: return
	for id in [character_index] + range(residents.profiles.size()):
		if residents.profiles[id].health > 0 and not residents.away.has(id):
			resident_picker.select(id)
			start_direct()
			return

func close_build_view() -> void:
	gameplay_panel.hide()
	template_mode = false
	command_move_pending = false
	rally_pending = false
	dragging_units = false
	selection_box.hide()
	site_idx = -1
	build_view = false
	if character_play: return_to_character()
	refresh_mouse_mode()

func clear_jump() -> void:
	jump_height = 0.0
	jump_velocity = 0.0

func begin_jump() -> void:
	if jump_height <= 0.0 and jump_velocity <= 0.0:
		jump_velocity = 4.6

func update_jump(delta: float) -> void:
	if jump_height <= 0.0 and jump_velocity <= 0.0: return
	jump_height += jump_velocity * delta - 0.5 * 13.5 * delta * delta
	jump_velocity -= 13.5 * delta
	if jump_height <= 0.0: clear_jump()

func use_point(screen: Vector2) -> Vector2:
	return get_viewport().get_visible_rect().size * 0.5 if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else screen

func aimed_distance(screen: Vector2, point: Vector3, radius: float, obstruction: float = INF) -> float:
	var origin:= camera.project_ray_origin(screen)
	var ray:= camera.project_ray_normal(screen)
	var offset:= point - origin
	var forward:= offset.dot(ray)
	if forward < 0.0 or forward - radius > obstruction: return INF
	var lateral:= origin + ray * forward
	return forward if lateral.distance_to(point) <= radius else INF

func click_character_target(screen: Vector2) -> void:
	var point:= use_point(screen)
	var origin:= camera.project_ray_origin(point)
	var dir:= camera.project_ray_normal(point)
	var intersection:= get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(origin, origin + dir * 70.0))
	var obstruction:= INF if intersection.is_empty() else origin.distance_to(intersection.position)
	var actor: Node3D = residents.actors[residents.controlled]
	var actor_pos:= Vector2(actor.position.x, actor.position.z)
	var best:= INF
	var kind:= ""
	var target:= -1
	for i in gameplay.sites.size():
		var site: Dictionary = gameplay.sites[i]
		if not frontier_known(site.pos): continue
		var visual: Node3D = gameplay.visuals[i]
		var radius:= 1.7 if Gameplay.RESOURCES.has(site.kind) else 2.5
		var t:= aimed_distance(point, visual.position + Vector3.UP * radius * 0.6, radius, obstruction)
		if not intersection.is_empty() and not str(site.get("native", "")).is_empty():
			var surface: Vector3 = intersection.position
			if gameplay.target_distance(site, Vector2(surface.x, surface.z)) <= 0.3 and surface.y > world.height(surface.x, surface.z) + 0.3:
				t = minf(t, obstruction)
		if t < best: best = t;kind = "site";target = i
	for i in dungeons.entrances.size():
		var pos: Vector2 = dungeons.entrances[i]
		if not frontier_known(pos): continue
		var t:= aimed_distance(point, Vector3(pos.x, world.height(pos.x, pos.y) + 1.4, pos.y), 1.55, obstruction)
		if t < best: best = t;kind = "dungeon";target = i
	for i in residents.actors.size():
		if i == residents.controlled or residents.profiles[i].health <= 0 or residents.away.has(i): continue
		var other: Node3D = residents.actors[i]
		var t:= aimed_distance(point, other.position + Vector3.UP, 0.7, obstruction)
		if t < best: best = t;kind = "person";target = i
	match kind:
		"site":
			if gameplay.target_distance(gameplay.sites[target], actor_pos) <= 6.0: open_site(target)
			else: feedback("Move closer to interact with this site.", false)
		"dungeon":
			if actor_pos.distance_to(dungeons.entrances[target]) <= 6.0: inspect_dungeon(target)
			else: feedback("Move closer to the dungeon entrance.", false)
		"person":
			var other: Node3D = residents.actors[target]
			if other.position.distance_to(actor.position) <= 6.0:
				resident_picker.select(target)
				show_resident()
				resident_panel.show()
			else: feedback("Move closer to this resident.", false)

func inspect_dungeon(index: int) -> void:
	dungeons.discover(index)
	open_dungeon_panel()
	dungeon_choice.select(index)
	refresh_dungeon_panel()

func _unhandled_input(event: InputEvent) -> void:
	if scenario_menu.visible:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			scenario_menu.hide()
			menu.show()
		return
	if saves_overlay.visible:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
			saves_overlay.hide()
		return
	if controls_panel.visible:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_ESCAPE:
				if capturing_key: capturing_key = false;refresh_control_notice("Cancelled.")
				else: controls_panel.hide();settings_panel.show()
				return
			if capturing_key:
				var err: String = controls_config.change(controls_mode.get_item_text(controls_mode.selected), controls_action.get_item_text(controls_action.selected), event.physical_keycode if event.physical_keycode != 0 else event.keycode)
				capturing_key = false
				if err.is_empty(): save_controls()
				refresh_control_notice(err)
		return
	if is_instance_valid(dungeons) and dungeons.active >= 0:
		dungeon_input(event);return
	if event is InputEventMouseMotion and direct_mode and character_play:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			yaw -= event.relative.x * mouse_sensitivity * 0.42
			character_look_pitch = clampf(character_look_pitch + event.relative.y * mouse_sensitivity * 0.35, - 0.3, 0.62)
			update_camera()
		return
	if event is InputEventMouseMotion and (Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE) or (direct_mode and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))):
		if (running or editor_active) and not kingdom_panel.visible:
			yaw -= event.relative.x * mouse_sensitivity
			if not direct_mode:
				camera_tilt = clampf(camera_tilt + event.relative.y * mouse_sensitivity, 0.25, 1.6)
			update_camera()
		return
	if kingdom_panel.visible:
		if event is InputEventKey and event.pressed and (event.keycode == KEY_ESCAPE or key_event(event, "Kingdom")): kingdom_panel.hide()
		elif event is InputEventKey and event.pressed and not event.echo and key_event(event, "Pause"): paused = not paused
		elif event is InputEventKey and event.pressed and not event.echo and key_event(event, "Save"): save_game()
		return
	if editor_active:
		editor_input(event)
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if settings_panel.visible: settings_panel.hide();menu.show()
		elif running:
			if build_view:
				close_build_view()
			elif character_play and direct_mode:
				if view_panel_open():
					for panel in [gameplay_panel, military_panel, resident_panel, economy_panel, dungeon_panel]: panel.hide()
				else: show_menu()
			elif template_mode or rally_pending or dragging_units or command_move_pending:
				template_mode = false;rally_pending = false;dragging_units = false;command_move_pending = false;rally_site = -1;selection_box.hide();feedback("Action cancelled.", true)
			elif direct_mode: end_direct()
			elif gameplay_panel.visible or military_panel.visible or resident_panel.visible or economy_panel.visible or dungeon_panel.visible or construction_panel.visible:
				for panel in [gameplay_panel, military_panel, resident_panel, economy_panel, dungeon_panel, construction_panel]: panel.hide()
				building = false
			elif is_instance_valid(gameplay) and not gameplay.selected_ids.is_empty(): gameplay.selected_ids.clear()
			else: show_menu()
			return
		else: resume();enter_character_play()
	if not running: return
	if event is InputEventKey and event.pressed and not event.echo:
		if not direct_mode and is_instance_valid(gameplay) and event.keycode >= KEY_1 and event.keycode <= KEY_9:
			var group: int = event.keycode - KEY_1 + 1
			if event.ctrl_pressed: control_groups[group] = gameplay.selected_ids.duplicate();feedback("Control group %d saved." % group, true)
			else: gameplay.selected_ids = control_groups.get(group, []).duplicate();feedback("Selected group %d." % group, true)
			return
		if key_event(event, "Center"):
			focus = Vector3.ZERO;distance = 72;update_camera();return
		if key_event(event, "Rotate blueprint") and template_mode:
			template_rotation.select((template_rotation.selected + 1) % 4);return
		if key_event(event, "Hold") and is_instance_valid(gameplay):
			military.order(gameplay.selected_ids, "Hold", Vector2.ZERO);return
		if key_event(event, "View") and not direct_mode:
			strategy_top = not strategy_top;update_camera();return
		if key_event(event, "Kingdom"): open_kingdom();return
		if key_event(event, "Dungeons"): open_dungeon_panel();return
		if key_event(event, "Military"): toggle_military();return
		if direct_mode and character_play and key_event(event, "Jump"):
			if not paused and not view_panel_open(): begin_jump()
			return
		if key_event(event, "Attack") and direct_mode:
			attempt_direct_attack()
			return
		if key_event(event, "Interact") and direct_mode:
			interact_direct()
			return
		if key_event(event, "Economy"): toggle_economy();return
		if key_event(event, "People"): toggle_residents();return
		if key_event(event, "Direct control"):
			if direct_mode and character_play: start_direct()
			elif direct_mode: end_direct()
			elif build_view: close_build_view()
			else: start_direct()
			return
	if event is InputEventKey and event.pressed and not event.echo and key_event(event, "Build"):
		toggle_construction()
		return
	if direct_mode and event is InputEventMouseButton:
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			if not view_panel_open():
				character_camera_scale = Controls.character_zoom(character_camera_scale, event.button_index)
				update_camera()
			return
		if event.pressed and character_play:
			if event.button_index == MOUSE_BUTTON_LEFT: click_character_target(event.position)
			elif event.button_index == MOUSE_BUTTON_RIGHT: attempt_direct_attack()
		elif event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			attempt_direct_attack()
		return
	if template_mode and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		template_mode = false;feedback("Placement cancelled.", true);return
	if command_move_pending and event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			command_move_pending = false
			rally_site = -1
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			var destination:= strategy_point(event.position)
			if destination.is_finite() and gameplay.navigable_at(destination):
				if rally_site < 0 and movement_kind == "Patrol route":
					if not patrol_start.is_finite():
						patrol_start = destination
						feedback("Click a second patrol point at least 4 m away.", true)
						return
					if patrol_start.distance_to(destination) < 4.0:
						feedback("Choose a second point at least 4 m away.", false)
						return
					military.patrol(gameplay.selected_ids, patrol_start, destination)
					command_move_pending = false
					patrol_start = Vector2.INF
					feedback("Patrol ordered. Select the unit to see its route on the minimap.", true)
					return
				command_move_pending = false
				if rally_site >= 0:
					var site: Dictionary = gameplay.sites[rally_site]
					if site.complete and not site.destroyed:
						site.rally = destination
						feedback("Barracks rally point set.", true)
					rally_site = -1
				else:
					move_selected(destination, event.shift_pressed, movement_kind)
			else:
				feedback("Choose clear, dry ground within the map.", false)
			return
	if is_instance_valid(gameplay) and not direct_mode and not rally_pending:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				drag_start = event.position;dragging_units = not template_mode
				if template_mode: world_click(event)
			elif dragging_units:
				dragging_units = false;selection_box.hide()
				if drag_start.distance_to(event.position) > 12:
					var rect:= Rect2(drag_start, event.position - drag_start).abs()
					if not event.shift_pressed: gameplay.selected_ids.clear()
					for i in residents.actors.size():
						var p: Vector3 = residents.actors[i].position + Vector3.UP
						if not residents.away.has(i) and residents.profiles[i].health > 0 and not camera.is_position_behind(p) and rect.has_point(camera.unproject_position(p)) and i not in gameplay.selected_ids: gameplay.selected_ids.append(i)
					feedback("%d residents selected." % gameplay.selected_ids.size(), true)
				else: world_click(event)
			return
		if event is InputEventMouseMotion and dragging_units:
			var rect:= Rect2(drag_start, event.position - drag_start).abs()
			selection_box.position = rect.position;selection_box.size = rect.size;selection_box.show();return
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
			world_click(event);return
	if rally_pending and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var hit:= strategy_point(event.position)
		if hit.is_finite():
			military.order(military_selection(), "Rally", hit);rally_pending = false;military_notice.text = "Rally order issued."
		return
	if building and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		construction_click(event.position)
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP: distance = clampf(distance - 7, 18, 155)
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN: distance = clampf(distance + 7, 18, 155)
		update_camera()
	if event is InputEventKey and event.pressed and not event.echo:
		if key_event(event, "Save"): save_game()
		if key_event(event, "Pause"): paused = not paused
		for n in range(1, 4):
			if key_event(event, "Speed %d" % n): speed = n;paused = false
		if not direct_mode and (event.physical_keycode == KEY_F or event.keycode == KEY_F) and not event.ctrl_pressed and not event.alt_pressed:
			var strategy_keys: Dictionary = controls_config.bindings["Strategy"]
			if KEY_F not in strategy_keys.values():
				var direct_key:= OS.get_keycode_string(controls_config.key("Strategy", "Direct control"))
				feedback("Select a resident, then press %s to take control and attack." % direct_key, false)

func _unhandled_key_input(event: InputEvent) -> void:

	if not event is InputEventKey or not event.pressed or event.echo: return
	var living: Node3D = settlement_atmosphere()
	if living == null or not running: return
	if event.physical_keycode == KEY_F9:
		feedback("Weather test: " + living.next_test_weather(), true)
		get_viewport().set_input_as_handled()
	elif event.physical_keycode == KEY_F10:
		feedback("Season test: " + living.next_test_season(), true)
		get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if character_play: refresh_mouse_mode()
	if running and not paused and not saves_overlay.visible:
		fps_sample_elapsed += delta
		if fps_sample_elapsed >= 2.0:
			fps_sample_elapsed = 0.0
			recorded_fps = Engine.get_frames_per_second()
	if saves_overlay.visible: return
	update_world_light()
	level_wait -= delta
	if level_wait <= 0.0:
		level_wait = 0.5
		level_buildings()
	process_atmosphere(delta)
	refresh_placement_marker()
	if is_instance_valid(dungeons) and dungeons.active >= 0:
		process_dungeon(delta);return
	if not running and not editor_active: return
	var typing:= get_viewport().gui_get_focus_owner() is LineEdit
	var dir:= Vector3.ZERO
	if held("Forward"): dir.z -= 1
	if held("Back"): dir.z += 1
	if held("Left"): dir.x -= 1
	if held("Right"): dir.x += 1
	if not kingdom_panel.visible and not typing and held("Rotate left"): yaw += delta
	if not kingdom_panel.visible and not typing and held("Rotate right"): yaw -= delta
	if typing or kingdom_panel.visible or (character_play and direct_mode and view_panel_open()): dir = Vector3.ZERO
	if not direct_mode: focus += dir.normalized().rotated(Vector3.UP, 0.0 if (editor_active and top_view) or strategy_top else yaw) * delta * distance * 0.6
	if running and is_instance_valid(residents):
		var move:= dir.rotated(Vector3.UP, yaw) if direct_mode and not paused else Vector3.ZERO
		var sprinting:= update_sprint(delta, move.length_squared() > 0.001, Input.is_physical_key_pressed(KEY_SHIFT)) if not paused else false
		if is_instance_valid(gameplay): residents.physical_jobs = gameplay.jobs.duplicate();residents.physical_jobs.merge(gameplay.move_orders)
		if direct_mode and character_play:
			var actor: Node3D = residents.actors[residents.controlled]
			actor.position.y = world.height(actor.position.x, actor.position.z)
		var movement_speed:= 7.0 if sprinting else 4.5
		if direct_mode and character_play:
			if paused or view_panel_open(): character_motion = Vector3.ZERO
			else:
				var target:= move.normalized() * movement_speed
				character_motion = character_motion.move_toward(target, (30.0 if target.is_zero_approx() else 24.0) * delta)
			move = character_motion if character_motion.length_squared() > 0.01 else Vector3.ZERO
			movement_speed = move.length()
		residents.tick(delta, Vector2(move.x, move.z), not paused, movement_speed, paused)
		if direct_mode and character_play:
			if not paused: update_jump(delta)
			var actor: Node3D = residents.actors[residents.controlled]
			actor.position.y += jump_height
			var body:= actor.get_node_or_null("Body")
			if body != null and body.has_method("jump_pose"): body.jump_pose(jump_height > 0.0)
		if resident_panel.visible: refresh_resident_stats()
	var limit: float = editor_world.map_size / 2.0 if editor_active else float(custom_map.get("size", 256)) / 2.0
	focus.x = clampf(focus.x, - limit, limit)
	focus.z = clampf(focus.z, - limit, limit)
	update_camera()
	if editor_active: return
	if not paused:
		if autosave_enabled and not legacy_test and manual_save_paths.has(save_path):
			autosave_elapsed += delta
			if autosave_elapsed >= AUTOSAVE_INTERVAL:
				autosave_elapsed = 0.0
				save_game(autosave_path, true)
		day_seconds += delta * speed
		economy.advance(delta * speed)
		if is_instance_valid(gameplay): gameplay.tick(delta * speed)
		military.tick(delta * speed)
		if kingdom != null: kingdom.tick(delta * speed)
		if is_instance_valid(frontier_holds): frontier_holds.advance_patrols(delta * speed)
		if scenario != null:
			var was_active: bool = scenario.result == "active"
			scenario.tick(gameplay, residents, military, kingdom)
			if was_active and scenario.result == "won":
				save_scenario_result()
			if was_active and scenario.id == "guided" and scenario.result == "won" and gameplay.difficulty > 0:
				military.auto_raids = true
				military.next_raid = military.raid_interval
		if direct_mode and residents.profiles[residents.controlled].health <= 0:
			end_direct()
			if character_play: return_to_character()
	update_frontier(delta)
	refresh_strategy_hud(delta)
	refresh_objectives()
	military_alert.text = military.message if military.enemies.size() > 0 else ("Next raid: %.0f s" % military.next_raid if military.auto_raids else "Automatic raids disabled")
	if military_panel.visible:
		refresh_military_stats();refresh_training()
	inspector_refresh_due -= delta
	if inspector_refresh_due <= 0.0:
		inspector_refresh_due = 0.2
		if economy_panel.visible: refresh_economy()
		if gameplay_panel.visible and site_idx >= 0: refresh_site()
	if construction_panel.visible: construction_resources.text = "Wood %d  |  Stone %d  |  Gold %d" % [construction.wood, construction.stone, construction.gold]
	resource_bar.text = "Wood %d   Stone %d   Gold %d   Food %d   Iron %d   Population %d/%d" % [construction.wood, construction.stone, construction.gold, economy.amount("food"), economy.amount("iron"), economy.living(), economy.housing()]
	if is_instance_valid(gameplay):
		for i in residents.actors.size():
			var a: Node3D = residents.actors[i]
			var ring:= a.get_node_or_null("Selection")
			if i in gameplay.selected_ids and ring == null:
				if selection_ring_mesh == null:
					selection_ring_mesh = TorusMesh.new()
					selection_ring_mesh.inner_radius = 0.45
					selection_ring_mesh.outer_radius = 0.53
					selection_ring_mesh.rings = 12
					selection_ring_mesh.ring_segments = 8
				ring = residents.mesh(a, selection_ring_mesh, Vector3(0, 0.05, 0), residents.material("#a7df76"));ring.name = "Selection"
				ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			elif i not in gameplay.selected_ids and ring != null: ring.queue_free()
	if kingdom_panel.visible: refresh_kingdom()
	if is_instance_valid(gameplay) and military.enemies.is_empty():
		if economy.amount("food") < economy.living() * 2:
			military_alert.text = "Low food reserves"
		elif gameplay.capacity_for("food") > 0 and economy.amount("food") >= gameplay.capacity_for("food"):
			military_alert.text = "Food storage is full"
		elif gameplay.message.contains("could not reach"):
			military_alert.text = gameplay.message
	clock_label.text = clock_text()

func smoke_test() -> void:
	assert (is_instance_valid(world))
	assert (world.get_node_or_null("Resident_09") != null)
	assert (world.forest_size() > 100)
	assert (world.siege_groups.size() >= 12)
	new_world(123)
	assert (current_seed == 123)
	save_path = "user://smoke_test.cfg"
	day_seconds = 321.0
	save_game()
	new_world(777)
	load_game()
	assert (current_seed == 123 and is_equal_approx(day_seconds, 321.0))
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(save_path + suffix)
	resume()
	assert (hud.visible and not menu.visible)
	show_menu()
	assert (menu.visible and not hud.visible)
	open_settings()
	assert (settings_panel.visible)
	print("PHASE1_SMOKE_PASS")
	get_tree().quit()

func persistence_write() -> void:
	save_path = "user://persistence_test.cfg"
	new_world(90821)
	day_seconds = 731.25
	focus = Vector3(17, 0, -24)
	yaw = 1.2
	distance = 43
	speed = 3
	save_game()
	assert (FileAccess.file_exists(save_path))
	save_game()
	assert (FileAccess.file_exists(save_path + ".bak"))
	print("PERSISTENCE_WRITE_PASS")
	get_tree().quit()

func persistence_read() -> void:
	save_path = "user://persistence_test.cfg"
	load_game()
	assert (current_seed == 90821 and is_equal_approx(day_seconds, 731.25))
	assert (focus.is_equal_approx(Vector3(17, 0, -24)) and is_equal_approx(yaw, 1.2) and is_equal_approx(distance, 43))
	assert (speed == 3 and paused and running and hud.visible)
	var broken:= FileAccess.open(save_path, FileAccess.WRITE)
	broken.store_string("corrupt")
	broken.close()
	new_world(555)
	load_game()
	assert (current_seed == 90821 and status.text.begins_with("Backup restored"))
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(save_path + suffix)
	print("PERSISTENCE_READ_PASS")
	get_tree().quit()

func choice(parent: Node, items: Array) -> OptionButton:
	var o:= OptionButton.new()
	for item in items: o.add_item(str(item))
	parent.add_child(o)
	return o

func spin(parent: Node, caption: String, lo: float, hi: float, step: float, val: float) -> SpinBox:
	label(parent, caption, 14)
	var s:= SpinBox.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = val
	parent.add_child(s)
	return s

func make_editor() -> void:
	editor_panel = panel_at(8, 8, 276, 690)
	var shell:= VBoxContainer.new()
	editor_panel.add_child(shell)
	editor_status = label(shell, "Click terrain to edit.", 14)
	editor_status.custom_minimum_size = Vector2(220, 48)
	editor_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var scroll:= ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(240, 565)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shell.add_child(scroll)
	var v:= VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	label(v, "MEDIEVAL MAP EDITOR", 19)
	editor_seed = LineEdit.new()
	editor_seed.text = "42"
	v.add_child(editor_seed)
	map_size_option = choice(v, ["256 m", "512 m", "1024 m"])
	biome_option = choice(v, MapEditor.BIOMES)
	button(v, "Generate new map", generate_editor)
	button(v, "Top-down / 3D", func(): top_view = not top_view;update_camera())
	tool_option = choice(v, ["Place", "Select", "Raise", "Lower", "Smooth", "Flatten"])
	asset_option = choice(v, MapEditor.ASSETS)
	brush_radius = spin(v, "Brush radius (m)", 4, 40, 4, 12)
	brush_strength = spin(v, "Brush strength (m)", 0.5, 6, 0.5, 1.5)
	asset_rotation = spin(v, "Rotation (degrees)", 0, 360, 15, 0)
	asset_scale = spin(v, "Scale", 0.25, 4, 0.25, 1)
	button(v, "Apply selected rotation / scale", apply_selected)
	button(v, "Move selected (next click)", func(): tool_option.select(1);editor_status.text = "Right-click terrain to move selected.")
	button(v, "Delete selected", delete_selected)
	var row:= HBoxContainer.new()
	v.add_child(row)
	button(row, "Undo", undo_map)
	button(row, "Redo", redo_map)
	button(v, "Save map / Export JSON", func(): map_file.file_mode = FileDialog.FILE_MODE_SAVE_FILE;map_file.current_file = "medieval-map.json";map_file.popup_centered_ratio(0.7))
	button(v, "Load map / Import JSON", func(): map_file.file_mode = FileDialog.FILE_MODE_OPEN_FILE;map_file.popup_centered_ratio(0.7))
	button(v, "Preview as settlement", play_editor)
	button(v, "Return to menu", close_editor)
	map_file = FileDialog.new()
	map_file.access = FileDialog.ACCESS_FILESYSTEM
	map_file.add_filter("*.json", "Medieval map")
	map_file.file_selected.connect(map_file_selected)
	ui.add_child(map_file)
	editor_panel.hide()

func open_editor() -> void:
	RenderingServer.global_shader_parameter_set("frontier_fog_enabled", false)
	parked_camera = {"focus": focus, "yaw": yaw, "distance": distance}
	running = false
	menu.hide()
	hud.hide()
	settings_panel.hide()
	world.hide()
	editor_active = true
	editor_panel.show()
	if not is_instance_valid(editor_world): generate_editor()
	else: editor_world.show()
	focus = Vector3.ZERO
	distance = 100
	update_camera()

func generate_editor() -> void:
	if not editor_seed.text.is_valid_int():
		editor_status.text = "Enter an integer seed."
		return
	if is_instance_valid(editor_world): remove_child(editor_world);editor_world.queue_free()
	editor_world = MapEditor.new()
	add_child(editor_world)
	editor_world.configure(editor_seed.text.to_int(), MapEditor.SIZES[map_size_option.selected], MapEditor.BIOMES[biome_option.selected])
	editor_world.build_map()
	editor_world.place_asset("Keep", Vector2(0, -10), 0, 1)
	editor_world.place_asset("Cottage", Vector2(-12, 7), 0, 1)
	editor_world.place_asset("Farm", Vector2(20, 8), 0, 1)
	undo_maps.clear()
	redo_maps.clear()
	selected_object = -1
	editor_status.text = "Generated %s • %d m" % [editor_world.biome, editor_world.map_size]
	focus = Vector3.ZERO
	distance = 100
	update_camera()

func close_editor() -> void:
	editor_active = false
	editor_panel.hide()
	editor_world.hide()
	world.show()
	focus = parked_camera.get("focus", Vector3.ZERO)
	yaw = parked_camera.get("yaw", 0.65)
	distance = parked_camera.get("distance", 72.0)
	update_camera()
	show_menu()

func remember_map() -> void:
	undo_maps.append(editor_world.snapshot())
	if undo_maps.size() > 20: undo_maps.pop_front()
	redo_maps.clear()

func undo_map() -> void:
	if undo_maps.is_empty(): return
	redo_maps.append(editor_world.snapshot())
	editor_world.restore(undo_maps.pop_back())
	selected_object = -1
	editor_status.text = "Undone"

func redo_map() -> void:
	if redo_maps.is_empty(): return
	undo_maps.append(editor_world.snapshot())
	editor_world.restore(redo_maps.pop_back())
	selected_object = -1
	editor_status.text = "Redone"

func apply_selected() -> void:
	if selected_object < 0 or selected_object >= editor_world.objects.size(): return
	remember_map()
	editor_world.objects[selected_object].rotation = asset_rotation.value
	editor_world.objects[selected_object].scale = asset_scale.value
	editor_world.rebuild_props()

func delete_selected() -> void:
	if selected_object < 0 or selected_object >= editor_world.objects.size(): return
	remember_map()
	editor_world.objects.remove_at(selected_object)
	editor_world.rebuild_props()
	selected_object = -1
	editor_status.text = "Object removed"

func editor_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE: close_editor()
		elif key_event(e, "View"): top_view = not top_view;update_camera()
		elif key_event(e, "Delete"): delete_selected()
		elif e.ctrl_pressed and e.keycode == KEY_Z: undo_map()
		elif e.ctrl_pressed and e.keycode == KEY_Y: redo_map()
	if not e is InputEventMouseButton or not e.pressed: return
	if e.button_index == MOUSE_BUTTON_WHEEL_UP or e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		distance = clampf(distance + (10 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -10), 18, editor_world.map_size * 1.2)
		update_camera()
		return
	if e.button_index not in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]: return
	var origin:= camera.project_ray_origin(e.position)
	var ray:= camera.project_ray_normal(e.position)
	if absf(ray.y) < 0.01: return
	var p:= origin + ray * ( - origin.y / ray.y)
	for i in range(4):
		p = origin + ray * ((editor_world.height(p.x, p.z) - origin.y) / ray.y)
	var pt:= Vector2(snappedf(p.x, 1), snappedf(p.z, 1))
	if maxf(absf(pt.x), absf(pt.y)) > editor_world.map_size / 2.0: return
	var mode:= tool_option.get_item_text(tool_option.selected)
	if mode == "Select":
		if e.button_index == MOUSE_BUTTON_RIGHT and selected_object >= 0:
			remember_map()
			editor_world.objects[selected_object].x = pt.x
			editor_world.objects[selected_object].z = pt.y
			editor_world.rebuild_props()
			return
		selected_object = -1
		var closest:= 8.0
		for i in editor_world.objects.size():
			var o: Dictionary = editor_world.objects[i]
			var d:= pt.distance_to(Vector2(o.x, o.z))
			if d < closest: closest = d;selected_object = i
		if selected_object >= 0:
			var o: Dictionary = editor_world.objects[selected_object]
			asset_rotation.value = o.rotation
			asset_scale.value = o.scale
			editor_status.text = "Selected: %s #%d" % [o.kind, selected_object + 1]
		else: editor_status.text = "No object selected."
	elif e.button_index == MOUSE_BUTTON_LEFT:
		if mode == "Place" and editor_world.objects.size() >= 500: return
		remember_map()
		if mode == "Place":
			editor_world.place_asset(asset_option.get_item_text(asset_option.selected), pt, asset_rotation.value, asset_scale.value)
			selected_object = editor_world.objects.size() - 1
			editor_status.text = "Placed " + asset_option.get_item_text(asset_option.selected)
		else:
			editor_world.sculpt(pt, brush_radius.value, brush_strength.value, mode)
			editor_status.text = mode + " terrain"

func map_file_selected(path: String) -> void:
	if map_file.file_mode == FileDialog.FILE_MODE_SAVE_FILE:
		var f:= FileAccess.open(path, FileAccess.WRITE)
		if f == null: editor_status.text = "Could not save file.";return
		f.store_string(JSON.stringify(editor_world.snapshot(), "  "))
		f.close()
		editor_status.text = "Map saved: " + path.get_file()
	else:
		if not FileAccess.file_exists(path): return
		var f:= FileAccess.open(path, FileAccess.READ)
		if f == null or f.get_length() > 12000000: editor_status.text = "Invalid map file.";return
		var data = JSON.parse_string(f.get_as_text())
		f.close()
		if not MapEditor.valid(data): editor_status.text = "Invalid or unsupported map.";return
		remember_map()
		editor_world.restore(data)
		editor_seed.text = data.seed
		map_size_option.select(MapEditor.SIZES.find(int(data.size)))
		biome_option.select(MapEditor.BIOMES.find(data.biome))
		selected_object = -1
		editor_status.text = "Map imported."

func install_custom_map(data: Dictionary) -> void:
	frontier_fog = null
	frontier_holds = null
	RenderingServer.global_shader_parameter_set("frontier_fog_enabled", false)
	scenario = null
	remove_child(world)
	world.queue_free()
	world = MapEditor.new()
	add_child(world)
	world.configure(str(data.seed).to_int(), int(data.size), data.biome)
	world.build_map()
	world.restore(data)
	reset_construction()
	reset_residents(str(data.seed).to_int())
	reset_economy()
	reset_military()
	reset_gameplay(str(data.seed).to_int(), true)
	reset_dungeons(str(data.seed).to_int())
	reset_kingdom(str(data.seed).to_int())
	custom_map = data.duplicate(true)
	current_seed = str(data.seed).to_int()

func play_editor() -> void:
	var data: Dictionary = editor_world.snapshot()
	close_editor()
	new_world(str(data.seed).to_int())
	install_custom_map(data)
	resume()
	enter_character_play()
	feedback("Custom map preview • Save settlement to keep it", true)

func map_test() -> void:
	open_editor()
	assert (editor_active and MapEditor.valid(editor_world.snapshot()))
	var old: float = editor_world.height(0, 0)
	remember_map()
	editor_world.sculpt(Vector2.ZERO, 12, 3, "Raise")
	assert (editor_world.height(0, 0) > old + 2)
	undo_map()
	assert (is_equal_approx(editor_world.height(0, 0), old))
	redo_map()
	assert (editor_world.height(0, 0) > old + 2)
	editor_world.place_asset("Tower", Vector2(30, 30), 90, 1.5)
	var snap: Dictionary = editor_world.snapshot()
	var parsed = JSON.parse_string(JSON.stringify(snap))
	assert (MapEditor.valid(parsed))
	play_editor()
	assert (custom_map.objects.size() == 4)
	save_path = "user://map_test.cfg"
	save_game()
	new_world(42)
	load_game()
	assert (custom_map.objects.size() == 4 and world.height(0, 0) > old + 2)
	for suffix in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(save_path + suffix)
	var probe = MapEditor.new()
	add_child(probe)
	probe.configure(99, 512, "Highlands")
	probe.build_map()
	for i in MapEditor.ASSETS.size(): probe.place_asset(MapEditor.ASSETS[i], Vector2(i * 8 - 60, 40), 15, 1)
	assert (MapEditor.valid(probe.snapshot()) and probe.props.get_child_count() == MapEditor.ASSETS.size())
	probe.configure(99, 1024, "Coastal")
	probe.rebuild()
	assert (probe.terrain_node.mesh.get_surface_count() == 1)
	probe.queue_free()
	print("MAP_EDITOR_PASS")
	get_tree().quit()

func reset_construction() -> void:
	if is_instance_valid(construction): construction.queue_free()
	construction = Construction.new()
	world.add_child(construction)
	construction.setup(world)
	if is_instance_valid(construction_resources): refresh_construction("Ready")

func make_construction() -> void:
	construction_panel = panel_at(950, 90, 320, 520)
	var v:= VBoxContainer.new()
	construction_panel.add_child(v)
	label(v, "CASTLE CONSTRUCTION", 20)
	construction_resources = label(v, "", 16)
	label(v, "Part", 14)
	part_picker = choice(v, Construction.PIECES)
	part_picker.item_selected.connect( func(_i): refresh_construction("Cost: %d wood / %d stone" % Construction.COSTS[part_picker.get_item_text(part_picker.selected)]))
	label(v, "Floor / story", 14)
	level_picker = choice(v, ["Ground", "Second", "Third", "Fourth"])
	label(v, "Wall side / stair direction", 14)
	side_picker = choice(v, ["North", "East", "South", "West"])
	label(v, "Action", 14)
	build_action = choice(v, ["Build", "Remove", "Assign room"])
	label(v, "Room purpose", 14)
	room_picker = choice(v, Construction.ROOMS)
	button(v, "Show selected floor and below", func(): construction.shown_floor = level_picker.selected;construction.rebuild())
	button(v, "Show all floors", func(): construction.shown_floor = 4;construction.rebuild())
	button(v, "Close construction", toggle_construction)
	construction_status = label(v, "Click a grid cell to build.", 14)
	construction_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	construction_panel.hide()

func toggle_construction() -> void:
	if not running: return
	if is_instance_valid(gameplay):
		if build_view: close_build_view()
		else: open_templates()
		return
	military_panel.hide();rally_pending = false
	if direct_mode: end_direct()
	economy_panel.hide()
	resident_panel.hide()
	building = not building
	construction_panel.visible = building
	refresh_construction("Click terrain to build on a 4 m grid.")

func refresh_construction(message: String) -> void:
	construction_resources.text = "Wood %d  |  Stone %d  |  Gold %d" % [construction.wood, construction.stone, construction.gold]
	construction_status.text = message

func construction_click(screen: Vector2) -> void:
	var origin:= camera.project_ray_origin(screen)
	var ray:= camera.project_ray_normal(screen)
	if absf(ray.y) < 0.01: return
	var elevation: float = level_picker.selected * Construction.STORY
	var p:= origin + ray * ((elevation - origin.y) / ray.y)
	for i in 4: p = origin + ray * ((world.height(p.x, p.z) + elevation - origin.y) / ray.y)
	var x:= roundi(p.x / Construction.STEP)
	var z:= roundi(p.z / Construction.STEP)
	var kind:= part_picker.get_item_text(part_picker.selected)
	var error: String
	match build_action.selected:
		0: error = construction.build_piece(kind, x, z, level_picker.selected, side_picker.selected)
		1: error = construction.remove_piece(x, z, level_picker.selected, kind, side_picker.selected)
		_: error = construction.assign_room(x, z, level_picker.selected, room_picker.get_item_text(room_picker.selected))
	refresh_construction("Completed at %d, %d" % [x, z] if error.is_empty() else error)

func construction_test() -> void:
	new_world(42)
	resume()
	toggle_construction()
	assert (building and construction_panel.visible)
	assert (construction.build_piece("Stone wall", 10, 10, 0, 0) != "")
	assert (construction.build_piece("Wood floor", 10, 10, 0, 0) == "")
	for side in 4: assert (construction.build_piece("Wood wall" if side != 2 else "Doorway", 10, 10, 0, side) == "")
	assert (construction.enclosed(10, 10, 0))
	assert (construction.assign_room(10, 10, 0, "Bedroom") == "")
	assert (construction.build_piece("Wood floor", 10, 10, 1, 0) == "")
	assert (construction.build_piece("Stairs", 10, 10, 0, 0) == "")
	assert (construction.remove_piece(10, 10, 0, "Wood floor", 0) != "")
	var data: Dictionary = construction.snapshot()
	save_path = "user://construction_test.cfg"
	save_game()
	new_world(123)
	load_game()
	assert (construction.snapshot() == data)
	assert (construction.remove_piece(10, 10, 0, "Wood wall", 0) == "")
	assert (construction.rooms.is_empty())
	for suffix in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(save_path + suffix)
	print("CONSTRUCTION_PASS")
	get_tree().quit()

func reset_residents(seed_value: int) -> void:
	direct_mode = false
	if is_instance_valid(residents): residents.queue_free()
	residents = Residents.new()
	world.add_child(residents)
	residents.setup(world, seed_value)
	if is_instance_valid(resident_picker): refresh_resident_picker()

func make_residents() -> void:
	resident_panel = panel_at(895, 80, 370, 452)
	var scroll:= ScrollContainer.new();scroll.custom_minimum_size = Vector2(320, 410);scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	resident_panel.add_child(scroll)
	var v:= VBoxContainer.new();v.size_flags_horizontal = Control.SIZE_EXPAND_FILL;scroll.add_child(v)
	label(v, "RESIDENTS / CHARACTER", 19)
	resident_picker = choice(v, [])
	resident_picker.item_selected.connect( func(_i): show_resident())
	label(v, "Name", 14);resident_name = LineEdit.new();resident_name.max_length = 40;v.add_child(resident_name)
	label(v, "Profession", 14);role_picker = choice(v, Residents.ROLES)
	label(v, "Clothing / armor", 14);outfit_picker = choice(v, Residents.OUTFITS)
	label(v, "Hair / hood", 14);hair_picker = choice(v, Residents.HAIR)
	label(v, "Clothing color", 14);color_picker = choice(v, ["Blue", "Red", "Ochre", "Green", "Purple", "Linen"])
	label(v, "Skin tone", 14);skin_picker = choice(v, ["Light", "Medium", "Dark"])
	height_picker = spin(v, "Height", 0.8, 1.2, 0.05, 1)
	width_picker = spin(v, "Body width", 0.8, 1.25, 0.05, 1)
	label(v, "Personality", 14);personality_picker = choice(v, Residents.PERSONALITIES)
	label(v, "Assignment", 14);job_picker = choice(v, ["Automatic", "Hold", "Patrol", "Rest", "Work"])
	resident_stats = label(v, "", 14)
	button(v, "Apply profile", apply_resident)
	button(v, "Control selected", start_direct)
	button(v, "Focus selected", func(): focus = residents.actors[resident_picker.selected].position;distance = 25;update_camera())
	button(v, "Close", toggle_residents)
	resident_panel.hide()

func refresh_resident_picker() -> void:
	var previous:= maxi(0, resident_picker.selected)
	resident_picker.clear()
	for i in residents.profiles.size():
		var p: Dictionary = residents.profiles[i]
		resident_picker.add_item(p.name + " • " + p.role + (" (fallen)" if p.health <= 0 else " (away)" if residents.away.has(i) else ""))
	resident_picker.select(mini(previous, residents.profiles.size() - 1))
	show_resident()

func show_resident() -> void:
	if not is_instance_valid(residents) or resident_picker.selected < 0: return
	var p: Dictionary = residents.profiles[resident_picker.selected]
	resident_name.text = p.name
	role_picker.select(Residents.ROLES.find(p.role));outfit_picker.select(Residents.OUTFITS.find(p.outfit));hair_picker.select(Residents.HAIR.find(p.hair));color_picker.select(Residents.COLORS.find(p.color));skin_picker.select(p.skin)
	var studio_appearance: bool = residents.actors[resident_picker.selected].has_node("Body/Rig")
	for picker in [hair_picker, color_picker, skin_picker]: picker.disabled = studio_appearance
	height_picker.value = p.height;width_picker.value = p.width
	personality_picker.select(Residents.PERSONALITIES.find(p.personality))
	job_picker.select(["Automatic", "Hold", "Patrol", "Rest", "Work"].find(p.job))
	refresh_resident_stats()

func refresh_resident_stats() -> void:
	if resident_picker.selected < 0: return
	var p: Dictionary = residents.profiles[resident_picker.selected]
	resident_stats.text = """Health %.0f • Energy %.0f
Food %.0f • Morale %.0f""" %[p.health, p.energy, p.hunger, p.morale]
	if residents.actors[resident_picker.selected].has_node("Body/Rig"): resident_stats.text += "\nAppearance from Character Studio"

func apply_resident() -> void:
	var i:= resident_picker.selected
	if i < 0: return
	var p: Dictionary = residents.profiles[i]
	if p.health <= 0 or residents.away.has(i): return
	if not resident_name.text.strip_edges().is_empty(): p.name = resident_name.text.strip_edges()
	var chosen_role: String = Residents.ROLES[role_picker.selected]
	if is_instance_valid(gameplay) and (gameplay.jobs.get(i, {}).get("kind") == "train" or (chosen_role in Gameplay.MILITARY and chosen_role != p.role)):
		feedback("Use the barracks to train soldiers.", false);return
	if chosen_role in Military.CLASSES and chosen_role != p.role:
		var err: String = military.train(i, chosen_role)
		if not err.is_empty(): feedback(err, false);return
	p.role = chosen_role;p.outfit = Residents.OUTFITS[outfit_picker.selected];p.hair = Residents.HAIR[hair_picker.selected];p.color = Residents.COLORS[color_picker.selected];p.skin = skin_picker.selected
	p.height = height_picker.value;p.width = width_picker.value;p.personality = Residents.PERSONALITIES[personality_picker.selected];p.job = job_picker.get_item_text(job_picker.selected)
	residents.update_model(i);refresh_resident_picker()
	feedback("Character profile updated", true)

func toggle_residents() -> void:
	dungeon_panel.hide()
	if not running: return
	gameplay_panel.hide();template_mode = false
	military_panel.hide();rally_pending = false
	if direct_mode and not character_play: end_direct()
	economy_panel.hide()
	building = false;construction_panel.hide()
	resident_panel.visible = not resident_panel.visible
	if resident_panel.visible: refresh_resident_picker()

func attempt_direct_attack() -> void:
	if not direct_mode:
		return
	if paused:
		feedback("Game paused. Resume to attack.", false)
		return
	var result: String = military.direct_attack(character_play)
	feedback(result, result == "Attack landed.")

func attempt_dungeon_attack() -> void:
	if dungeon_paused:
		dungeons.status = "Expedition paused. Resume to attack."
	else:
		dungeons.attack(character_play)

func make_stamina_meter(parent: Control) -> ProgressBar:
	var meter:= ProgressBar.new()
	meter.max_value = 100
	meter.value = 100
	meter.custom_minimum_size.y = 17
	meter.show_percentage = false
	meter.tooltip_text = "Sprint stamina"
	parent.add_child(meter)
	return meter

func update_sprint(delta: float, moving: bool, requested: bool) -> bool:
	if moving and requested and not sprint_recovering:
		sprint_stamina = maxf(0.0, sprint_stamina - delta * 26.0)
		sprint_recovering = sprint_stamina <= 0.0
		return true
	sprint_stamina = minf(100.0, sprint_stamina + delta * 18.0)
	if sprint_stamina >= 28.0:
		sprint_recovering = false
	return false

func interact_direct() -> void:
	if not direct_mode:
		return
	var actor: Node3D = residents.actors[residents.controlled]
	var point:= Vector2(actor.position.x, actor.position.z)
	if not is_instance_valid(gameplay) or not is_instance_valid(dungeons): return
	for i in dungeons.entrances.size():
		if point.distance_to(dungeons.entrances[i]) <= 5.0:
			dungeons.discover(i)
			open_dungeon_panel()
			dungeon_choice.select(i)
			refresh_dungeon_panel()
			return
	var nearest:= -1
	var distance_to_site:= 3.0
	for i in gameplay.sites.size():
		var site_distance: float = gameplay.target_distance(gameplay.sites[i], point)
		if site_distance < distance_to_site:
			nearest = i
			distance_to_site = site_distance
	if nearest >= 0:
		if not character_play:
			var position:= actor.position
			end_direct()
			focus = position
			update_camera()
		open_site(nearest)
	else:
		feedback("Move closer to a building, deposit, or dungeon entrance to interact.", false)

func start_direct() -> void:
	if not running: return
	var i:= maxi(0, resident_picker.selected)
	if residents.away.has(i): feedback("This resident is on expedition.", false);return
	if residents.profiles[i].health <= 0: feedback("This resident has fallen.", false);return
	if direct_mode:
		if not character_play: return
		if residents.controlled == i:
			resident_panel.hide()
			return
		end_direct()
	build_view = false
	military_panel.hide();rally_pending = false
	direct_camera = {"focus": focus, "yaw": yaw, "distance": distance}
	residents.controlled = i;direct_mode = true
	character_index = i
	character_motion = Vector3.ZERO
	clear_jump()
	character_look_pitch = 0.17
	yaw = residents.actors[i].rotation.y
	gameplay_panel.hide();template_mode = false;command_move_pending = false
	economy_panel.hide();resident_panel.hide();building = false;construction_panel.hide()
	feedback("Direct control: " + residents.profiles[i].name + " • Hold Shift to sprint", true)
	update_camera()
	if character_play: refresh_mouse_mode()

func end_direct() -> void:
	direct_mode = false
	if is_instance_valid(residents) and residents.controlled >= 0:
		var actor: Node3D = residents.actors[residents.controlled]
		actor.position.y = world.height(actor.position.x, actor.position.z)
		var body:= actor.get_node_or_null("Body")
		if body != null and body.has_method("jump_pose"): body.jump_pose(false)
		residents.controlled = -1
	clear_jump()
	focus = direct_camera.get("focus", focus);yaw = direct_camera.get("yaw", yaw);distance = direct_camera.get("distance", distance)
	update_camera()

func resident_test() -> void:
	new_world(42)
	resume()
	toggle_residents()
	assert (resident_panel.visible and residents.profiles.size() == 10)
	resident_picker.select(1);show_resident()
	resident_name.text = "Test Guard";outfit_picker.select(4);job_picker.select(1);apply_resident()
	assert (residents.profiles[1].name == "Test Guard" and residents.profiles[1].outfit == "Plate armor")
	start_direct()
	assert (direct_mode and residents.controlled == 1)
	paused = true
	await get_tree().physics_frame
	var before_pos: Vector3 = residents.actors[1].position
	residents.tick(0.2, Vector2(1, 0), false)
	assert (residents.actors[1].position.distance_to(before_pos) > 0.1)
	end_direct()
	assert ( not direct_mode and residents.controlled == -1)
	var data: Dictionary = residents.snapshot()
	assert (Residents.valid(data))
	save_path = "user://resident_test.cfg";save_game();new_world(123);load_game()
	assert (residents.profiles.size() == data.profiles.size())
	for i in residents.profiles.size():
		for k in data.profiles[i]:
			var before = data.profiles[i][k]
			var after = residents.profiles[i][k]
			if before is float: assert (is_equal_approx(before, float(after)))
			else: assert (before == after)
	for suffix in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(save_path + suffix)
	print("RESIDENTS_PASS")
	get_tree().quit()

func reset_economy() -> void:
	economy = Economy.new()
	economy.setup(construction, residents)
	if is_instance_valid(economy_panel): economy_panel.hide()

func make_economy() -> void:
	economy_panel = panel_at(895, 80, 370, 452)
	var scroll:= ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(320, 410)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	economy_panel.add_child(scroll)
	var v:= VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	label(v, "SETTLEMENT ECONOMY", 20)
	economy_stats = label(v, "", 16)
	label(v, "Food ration per resident / cycle", 14)
	ration_picker = choice(v, Economy.RATIONS)
	ration_picker.item_selected.connect( func(i): economy.ration = i)
	button(v, "Recruit resident (20 gold / 10 food)", func():
		var err: String = economy.recruit()
		economy_notice.text = err if not err.is_empty() else "New worker joined the settlement."
		refresh_resident_picker();refresh_economy())
	button(v, "Assign professions (People)", toggle_residents)
	economy_notice = label(v, "Resources arrive when workers deliver cargo.", 14)
	economy_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button(v, "Close", toggle_economy)
	economy_panel.hide()

func toggle_economy() -> void:
	dungeon_panel.hide()
	if not running: return
	gameplay_panel.hide();template_mode = false
	military_panel.hide();rally_pending = false
	if direct_mode and not character_play: end_direct()
	building = false;construction_panel.hide();resident_panel.hide()
	economy_panel.visible = not economy_panel.visible
	if economy_panel.visible:
		ration_picker.select(economy.ration)
		refresh_economy()

func refresh_economy() -> void:
	var lines: Array[String] = ["Population: %d / %d" % [economy.living(), economy.housing()], "Morale: %.0f%%  |  Cycle: %d" % [economy.morale(), economy.cycles], "Stock / capacity • being carried" if economy.physical else "Storage per resource: %d" % economy.capacity(), ""]
	var inbound: Dictionary = gameplay.inbound_resources() if is_instance_valid(gameplay) else {}
	for k in ["wood", "stone", "gold", "food", "grain", "ore", "iron", "cloth", "leather", "tools", "research", "gold_ore", "silver_ore", "copper_ore", "silver", "copper", "clay", "fish"]:
		var change: int = economy.report.get(k, 0)
		if economy.physical:
			var capacity: int = gameplay.capacity_for(k)
			var label_text:= "%s: %d / %d" % [k.capitalize(), economy.amount(k), capacity]
			if inbound.has(k): label_text += " • %d inbound" % inbound[k]
			if capacity == 0: label_text += " • no storage"
			elif economy.amount(k) >= capacity: label_text += " • full"
			lines.append(label_text)
		else:
			lines.append("%s: %d  (%+d)" % [k.capitalize(), economy.amount(k), change])
	lines.append("Next cycle: %.0f s" % (Economy.INTERVAL - economy.elapsed))
	economy_stats.text = "\n".join(lines)

func economy_test() -> void:
	new_world(42)
	resume()
	paused = true
	toggle_economy()
	assert (economy_panel.visible)
	residents.profiles[3].role = "Farmer"
	residents.profiles[4].role = "Lumberjack"
	residents.profiles[5].role = "Miner"
	residents.profiles[6].role = "Cook"
	residents.profiles[7].role = "Blacksmith"
	residents.profiles[8].role = "Scholar"
	var before: int = construction.wood
	economy.advance(9.0)
	assert (construction.wood == before and economy.cycles == 0)
	economy.advance(1.0)
	assert (construction.wood > before and economy.stock.research > 0 and economy.stock.tools > 0)
	assert (economy.recruit() == "" and residents.profiles.size() == 11)
	assert (economy.recruit() == "" and residents.profiles.size() == 12)
	assert (economy.recruit() != "")
	var cap: int = economy.capacity()
	economy.stock.cloth = cap - 1
	assert (economy.produce("cloth", 5) == 1 and economy.stock.cloth == cap)
	var old_wood: int = construction.wood
	assert (construction.build_piece("Wood floor", 20, 20, 0, 0) == "")
	assert (economy.amount("wood") == old_wood - 6)
	for side in 4: assert (construction.build_piece("Wood wall", 20, 20, 0, side) == "")
	assert (construction.assign_room(20, 20, 0, "Bedroom") == "")
	assert (construction.build_piece("Bed", 20, 20, 0, 0) == "")
	assert (economy.housing() == 14)
	economy.stock.food = 0
	for p in residents.profiles: p.job = "Hold"
	var morale_before: float = economy.morale()
	economy.advance(10.0)
	assert (economy.morale() < morale_before and economy.stock.food == 0)
	economy.ration = 2
	economy.advance(3.0)
	var data: Dictionary = economy.snapshot()
	var wood: int = construction.wood
	save_path = "user://economy_test.cfg";save_game();new_world(123);load_game()
	assert (economy.snapshot() == data and construction.wood == wood and residents.profiles.size() == 12)
	for suffix in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(save_path + suffix)
	print("ECONOMY_PASS")
	get_tree().quit()

func reset_military() -> void:
	military = Military.new()
	world.add_child(military)
	military.setup(world, residents, economy)
	military_panel.hide();rally_pending = false
	training_picker.clear();military_picker.clear()

func make_military() -> void:
	military_panel = panel_at(895, 80, 370, 452)
	var scroll:= ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(320, 410)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	military_panel.add_child(scroll)
	var v:= VBoxContainer.new();v.size_flags_horizontal = Control.SIZE_EXPAND_FILL;scroll.add_child(v)
	label(v, "MILITARY / DEFENSE", 20)
	military_stats = label(v, "", 15)
	label(v, "TRAINING", 16)
	label(v, "Choose a living resident", 14)
	training_picker = choice(v, [])
	class_picker = choice(v, Military.CLASSES)
	training_cost = label(v, "", 14)
	training_cost.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	training_picker.item_selected.connect( func(_i): refresh_training())
	class_picker.item_selected.connect( func(_i): refresh_training())
	training_button = button(v, "Train selected resident", train_selected)
	military_notice = label(v, "Select a resident and class.", 14)
	military_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	starter_button = button(v, "Claim starter equipment (once)", claim_training_kit)
	label(v, "40 gold / 10 wood / 6 iron / 4 cloth", 13)
	label(v, "COMMANDS", 16)
	military_picker = choice(v, [])
	button(v, "Defend settlement", func(): military.order(military_selection(), "Defend", Vector2(0, 18));military_notice.text = "Defend order issued.")
	button(v, "Hold position", func(): military.order(military_selection(), "Hold", Vector2.ZERO);military_notice.text = "Hold order issued.")
	button(v, "Rally to map location", func(): rally_pending = true;military_notice.text = "Click dry terrain to issue rally order.")
	auto_raid_check = CheckButton.new();auto_raid_check.text = "Automatic raids";v.add_child(auto_raid_check)
	auto_raid_check.toggled.connect( func(on): military.auto_raids = on)
	button(v, "Start siege test raid", func():
		military_notice.text = "Siege raid started." if military.spawn_raid(true) else "Raid already active.")
	button(v, "Start test raid", func(): military_notice.text = "Raid started." if military.spawn_raid() else "Raid already active.")
	button(v, "Close", toggle_military)
	military_panel.hide()

func military_selection() -> Array:
	if military_picker.selected <= 0: return military.soldiers()
	return [military_picker.get_selected_id()]

func refresh_military_picker() -> void:
	var previous_id:= military_picker.get_selected_id() if military_picker.selected >= 0 else -1
	var previous_trainee:= training_picker.get_selected_id() if training_picker.selected >= 0 else -1
	military_picker.clear();military_picker.add_item("All soldiers", 999)
	training_picker.clear()
	var selected_training:= -1
	var first_civilian:= -1
	var selected_command:= 0
	for i in residents.profiles.size():
		var p: Dictionary = residents.profiles[i]
		if p.health <= 0: continue
		if p.role in Military.ROLES:
			military_picker.add_item(p.name + " / " + p.role, i)
			if i == previous_id: selected_command = military_picker.item_count - 1
		if p.role == "Ruler": continue
		training_picker.add_item(p.name + " / " + p.role, i)
		if i == previous_trainee: selected_training = training_picker.item_count - 1
		if first_civilian < 0 and p.role not in Military.ROLES: first_civilian = training_picker.item_count - 1
	military_picker.select(selected_command)
	if training_picker.item_count > 0:
		training_picker.select(selected_training if selected_training >= 0 else maxi(0, first_civilian))
	refresh_training()

func refresh_training() -> void:
	if not is_instance_valid(military) or not is_instance_valid(training_cost): return
	var role: String = Military.CLASSES[class_picker.selected]
	var costs: Array[String] = []
	for k in Military.COSTS[role]:
		costs.append("%s: %d required / %d available" % [k.capitalize(), Military.COSTS[role][k], economy.amount(k)])
	var i:= training_picker.get_selected_id() if training_picker.selected >= 0 else -1
	var err: String = military.training_error(i, role)
	costs.append("Ready to train." if err.is_empty() else err)
	training_cost.text = "\n".join(costs)
	training_button.disabled = training_picker.selected < 0 or is_instance_valid(gameplay)
	if is_instance_valid(gameplay): training_cost.text = "Train troops by clicking a completed Barracks."
	for widget in [training_picker, class_picker, training_button, starter_button]: widget.visible = not is_instance_valid(gameplay)
	starter_button.disabled = military.starter_claimed or is_instance_valid(gameplay)
	starter_button.text = "Starter equipment claimed" if military.starter_claimed else "Claim starter equipment (once)"

func claim_training_kit() -> void:
	var err: String = military.claim_starter()
	military_notice.text = "Starter equipment received." if err.is_empty() else err
	refresh_training()

func train_selected() -> void:
	var i:= training_picker.get_selected_id() if training_picker.selected >= 0 else -1
	var role: String = Military.CLASSES[class_picker.selected]
	var err: String = military.train(i, role)
	military_notice.text = residents.profiles[i].name + " trained as " + role + "." if err.is_empty() else err
	feedback(military_notice.text, err.is_empty())
	refresh_military_picker();refresh_resident_picker()

func refresh_military_stats() -> void:
	military_stats.text = "Soldiers: %d  |  Fallen: %d\nRaid: %d  |  Enemies: %d\nDefeated: %d  |  Next: %.0f s\n%s" % [military.soldiers().size(), residents.profiles.size() - economy.living(), military.raids, military.enemies.size(), military.defeated, military.next_raid, military.message]
	military_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func toggle_military() -> void:
	dungeon_panel.hide()
	if not running: return
	gameplay_panel.hide();template_mode = false
	if direct_mode and not character_play: end_direct()
	economy_panel.hide();resident_panel.hide();construction_panel.hide();building = false;rally_pending = false
	military_panel.visible = not military_panel.visible
	if military_panel.visible:
		refresh_military_picker();auto_raid_check.set_pressed_no_signal(military.auto_raids);refresh_military_stats()

func strategy_point(screen: Vector2, require_dry: bool = true) -> Vector2:
	var origin:= camera.project_ray_origin(screen)
	var ray:= camera.project_ray_normal(screen)
	if absf(ray.y) < 0.001: return Vector2.INF
	var t:= - origin.y / ray.y
	for _i in 5:
		var p:= origin + ray * t
		t = (world.height(p.x, p.z) - origin.y) / ray.y
	var hit:= origin + ray * t
	var point:= Vector2(hit.x, hit.z)
	var bound: float = float(custom_map.get("size", 256)) / 2 - 2
	if t < 0 or absf(point.x) > bound or absf(point.y) > bound or (require_dry and not military.dry(point)): return Vector2.INF
	return point

func military_test() -> void:
	new_world(42);resume();paused = true
	toggle_military();assert (military_panel.visible)
	assert (training_picker.get_selected_id() == 3)
	var old_gold: int = construction.gold
	class_picker.select(0);training_button.pressed.emit()
	assert (residents.profiles[3].role == "Worker" and construction.gold == old_gold)
	assert ("Not enough iron" in military_notice.text)
	starter_button.pressed.emit()
	assert (military.starter_claimed and economy.stock.iron == 6 and construction.gold == old_gold + 40)
	starter_button.pressed.emit()
	assert (economy.stock.iron == 6 and construction.gold == old_gold + 40)
	for entry in [[3, 2], [4, 0], [5, 1]]:
		for j in training_picker.item_count:
			if training_picker.get_item_id(j) == entry[0]: training_picker.select(j)
		class_picker.select(entry[1]);training_button.pressed.emit()
		assert (residents.profiles[entry[0]].role == Military.CLASSES[entry[1]])
	assert (construction.gold == old_gold + 40 - 39 and economy.stock.iron == 3)
	assert (military_picker.item_count == 6)
	assert (military_selection().size() == 5)
	military_picker.select(1);assert (military_selection() == [1]);military_picker.select(0)
	military.order(military.soldiers(), "Hold", Vector2.ZERO)
	assert (military.orders.size() == 5)
	assert (military.spawn_raid() and military.enemies.size() == 3)
	assert ( not military.spawn_raid())
	await get_tree().physics_frame
	var a: Node3D = residents.actors[3]
	var target: Node3D = military.actors[0]
	target.position = a.position + Vector3(1, 0, 0)
	military.enemies[0].x = target.position.x;military.enemies[0].z = target.position.z
	assert (military.strike(3, 0))
	assert (military.enemies[0].health == 52.0)
	assert ( not military.strike(3, 0))
	residents.profiles[6].health = 0.0
	economy.cycle()
	assert (residents.profiles[6].health == 0.0)
	var data: Dictionary = military.snapshot()
	assert (Military.valid(data))
	save_path = "user://military_test.cfg";save_game();new_world(123);load_game()
	var restored: Dictionary = military.snapshot()
	for k in data:
		if k != "enemies": assert (restored[k] == data[k])
	for i in data.enemies.size():
		for k in data.enemies[i]: assert (is_equal_approx(float(restored.enemies[i][k]), float(data.enemies[i][k])))
	assert (residents.profiles[6].health == 0.0)
	assert (military.starter_claimed and military.claim_starter() != "")
	assert (military.enemies.size() == 3)
	military.enemies[0].health = 1.0
	military.cooldowns.clear()
	residents.controlled = 3
	assert (military.direct_attack() == "Attack landed.")
	assert (military.defeated == 1 and military.enemies.size() == 2)
	residents.controlled = -1

	await get_tree().physics_frame
	for p in residents.profiles: p.job = "Rest"
	var victim: Node3D = residents.actors[4]
	victim.position = Vector3(0, world.height(0, 15), 15)
	military.actors[0].position = victim.position + Vector3(0.6, 0, 0)
	military.enemies[0].cooldown = 0.0
	var hp: float = residents.profiles[4].health
	military.tick(0.1)
	assert (is_equal_approx(residents.profiles[4].health, hp - 7.2))
	residents.profiles[4].health = 1.0
	military.enemies[0].cooldown = 0.0
	military.tick(0.1)
	assert (residents.profiles[4].health == 0 and not victim.visible)
	new_world(42);paused = true
	await get_tree().physics_frame
	military.next_raid = 0.1;military.tick(0.2)
	assert (military.raids == 1 and military.enemies.size() == 3)
	for suffix in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(save_path + suffix)
	print("MILITARY_PASS")
	get_tree().quit()

func reset_gameplay(seed_value: int, fresh: bool) -> void:
	gameplay = null
	control_groups.clear();dragging_units = false;selection_box.hide()
	gameplay_panel.hide();site_idx = -1;template_mode = false
	if legacy_test: return
	gameplay = Gameplay.new();world.add_child(gameplay)
	gameplay.setup(world, residents, economy, military, seed_value, fresh)
	residents.physical_jobs = gameplay.jobs
	refresh_resident_picker()

func make_gameplay() -> void:
	gameplay_panel = panel_at(895, 80, 370, 452)
	var scroll:= ScrollContainer.new();scroll.custom_minimum_size = Vector2(320, 410);scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED;gameplay_panel.add_child(scroll)
	var v:= VBoxContainer.new();v.size_flags_horizontal = Control.SIZE_EXPAND_FILL;scroll.add_child(v)
	gameplay_title = label(v, "BUILDING", 20)
	gameplay_details = label(v, "", 15);gameplay_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	auto_builders_check = CheckButton.new()
	auto_builders_check.text = "Automatically assign builders"
	v.add_child(auto_builders_check)
	auto_builders_check.toggled.connect( func(enabled): gameplay.auto_builders = enabled)
	template_category = choice(v, ["All buildings"] + BUILD_CATEGORIES.keys())
	template_picker = choice(v, Gameplay.TEMPLATES.keys())
	template_category.item_selected.connect( func(_index): filter_build_templates())
	template_picker.item_selected.connect( func(_i): refresh_template())
	template_rotation = choice(v, ["0°", "90°", "180°", "270°"])
	template_place = button(v, "Place selected blueprint", func(): template_mode = true;gameplay_notice.text = "Click open terrain to place.")
	site_crop = choice(v, Gameplay.CROPS.keys())
	site_crop.item_selected.connect( func(i):
		if site_idx >= 0 and gameplay.sites[site_idx].kind == "Farmland": gameplay.sites[site_idx].crop = site_crop.get_item_text(i))
	site_troop = choice(v, Military.CLASSES)
	site_count = spin(v, "Quantity / workers", 0, 10, 1, 1)
	site_troop.item_selected.connect( func(_index): refresh_site())
	construction_priority = choice(v, ["Low priority", "Normal priority", "High priority"])
	construction_priority.item_selected.connect( func(priority): gameplay.sites[site_idx].priority = priority)
	barracks_rally = button(v, "Set rally point", func():
		command_move_pending = true
		rally_site = site_idx
		feedback("Click dry ground for the barracks rally point.", true))
	clear_barracks_rally = button(v, "Clear rally point", func(): gameplay.sites[site_idx].erase("rally"))
	site_assign = button(v, "Assign workers", func():
		var s: Dictionary = gameplay.sites[site_idx]
		if not s.complete or s.get("repair", false): s.manual_staffing = true
		var cap: int = Gameplay.TEMPLATES[s.kind][3] if not s.complete else 6
		var count: int = gameplay.assign_count(site_idx, mini(cap, int(site_count.value)), gameplay.required_role(s))
		gameplay_notice.text = "%d assigned to nearest deposit." % count if s.complete and s.kind in ["Mining camp", "Lumber camp"] else "%d assigned. Unassigned matching professions only." % count)
	site_repair = button(v, "Repair / rebuild", func():
		var err: String = gameplay.repair_site(site_idx)
		gameplay_notice.text = "Repair queued; builders assigned." if err.is_empty() else err)
	site_pause = button(v, "Pause site work", func():
		var index: int = gameplay.assigned_site(site_idx)
		if index < 0: return
		var site: Dictionary = gameplay.sites[index]
		site.work_paused = not site.get("work_paused", false)
		refresh_site())
	site_train = button(v, "Queue training", func():
		var err: String = gameplay.queue_training(site_idx, site_troop.get_item_text(site_troop.selected), int(site_count.value))
		gameplay_notice.text = "Training queued." if err.is_empty() else err)
	gameplay_notice = label(v, "", 14);gameplay_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button(v, "Close", func():
		if build_view: close_build_view()
		else: gameplay_panel.hide();template_mode = false;site_idx = -1)
	gameplay_panel.hide()

func open_templates() -> void:
	dungeon_panel.hide()
	if direct_mode:
		var actor_position: Vector3 = residents.actors[residents.controlled].position
		end_direct()
		if character_play:
			build_view = true
			focus = actor_position
			update_camera()
	military_panel.hide();resident_panel.hide();economy_panel.hide();construction_panel.hide();building = false;rally_pending = false
	gameplay_panel.show();site_idx = -1;template_mode = false
	gameplay_title.text = "BUILD TEMPLATES"
	auto_builders_check.set_pressed_no_signal(gameplay.auto_builders)
	auto_builders_check.show()
	construction_priority.hide()
	barracks_rally.hide()
	clear_barracks_rally.hide()
	template_category.show();template_picker.show();template_rotation.show();template_place.show()
	site_crop.hide();site_troop.hide();site_assign.hide();site_train.hide();site_repair.hide();site_count.hide();site_pause.hide()
	refresh_template();gameplay_notice.text = "Select a structure, then place its blueprint."

func filter_build_templates() -> void:
	var category:= template_category.get_item_text(template_category.selected)
	var kinds: Array = BUILD_CATEGORIES.get(category, Gameplay.TEMPLATES.keys())
	template_picker.clear()
	for kind in kinds:
		template_picker.add_item(kind)
	template_picker.select(0)
	refresh_template()

func refresh_placement_marker() -> void:
	if not is_instance_valid(placement_marker):
		placement_marker = MeshInstance3D.new()
		var outline:= BoxMesh.new()
		outline.size = Vector3(7.5, 0.08, 6.0)
		placement_marker.mesh = outline
		placement_material = StandardMaterial3D.new()
		placement_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		placement_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		placement_marker.material_override = placement_material
		placement_marker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(placement_marker)
		placement_marker.hide()
	if not running or not template_mode or not gameplay_panel.visible or kingdom_panel.visible or direct_mode:
		placement_marker.hide()
		return
	var point:= strategy_point(get_viewport().get_mouse_position(), false)
	if not point.is_finite():
		placement_marker.hide()
		return
	var kind:= template_picker.get_item_text(template_picker.selected)
	var valid: bool = frontier_known(point) and gameplay.placement_error(kind, point).is_empty()
	placement_material.albedo_color = Color(0.45, 0.84, 0.43, 0.48) if valid else Color(0.86, 0.27, 0.24, 0.52)
	placement_marker.position = Vector3(point.x, world.height(point.x, point.y) + 0.4, point.y)
	placement_marker.rotation.y = float(template_rotation.selected) * PI / 2
	placement_marker.show()

func refresh_template() -> void:
	if not is_instance_valid(gameplay) or site_idx >= 0: return
	var kind:= template_picker.get_item_text(template_picker.selected)
	var c: Array = Gameplay.TEMPLATES[kind]
	gameplay_details.text = "%s\nWood %d • Stone %d\nBuild work: %d seconds • up to %d workers" % [kind, c[0], c[1], c[2], c[3]]

func open_site(idx: int) -> void:
	site_idx = idx;template_mode = false
	military_panel.hide();resident_panel.hide();economy_panel.hide();construction_panel.hide();building = false
	gameplay_panel.show()
	auto_builders_check.hide()
	template_category.hide();template_picker.hide();template_rotation.hide();template_place.hide()
	var s: Dictionary = gameplay.sites[idx]
	site_crop.visible = s.kind == "Farmland" and s.complete
	if site_crop.visible: site_crop.select(Gameplay.CROPS.keys().find(s.crop))
	construction_priority.visible = not s.complete or s.get("repair", false)
	construction_priority.select(s.get("priority", 1))
	site_troop.visible = s.kind == "Barracks" and s.complete and not s.destroyed
	barracks_rally.visible = site_troop.visible
	clear_barracks_rally.visible = barracks_rally.visible and s.has("rally")
	site_train.visible = site_troop.visible
	site_assign.visible = not gameplay.required_role(s).is_empty()
	site_repair.visible = s.complete and not Gameplay.RESOURCES.has(s.kind) and s.health < gameplay.max_health(s.kind)
	site_repair.disabled = s.repair
	site_count.visible = site_assign.visible or site_train.visible
	site_count.value = 1
	gameplay_notice.text = "Select a quantity and assign." if site_assign.visible or site_train.visible else "Operational storage or housing."
	refresh_site()

func refresh_site() -> void:
	if site_idx < 0 or site_idx >= gameplay.sites.size(): return
	var s: Dictionary = gameplay.sites[site_idx]
	gameplay_title.text = gameplay.site_name(s)
	var count:= 0; var cargo:= 0
	var assigned_index: int = gameplay.assigned_site(site_idx)
	for j in gameplay.jobs.values():
		if j.site == assigned_index: count += 1;cargo += j.cargo
	var detail:= "Assigned: %d  |  In transit: %d" % [count, cargo]
	site_pause.visible = assigned_index >= 0 and ( not gameplay.required_role(s).is_empty() or s.kind == "Barracks")
	if site_pause.visible:
		var paused_site: bool = gameplay.sites[assigned_index].get("work_paused", false)
		site_pause.text = "Resume site work" if paused_site else "Pause site work"
		if paused_site: detail += "\nWork paused • crews stay assigned"
	if assigned_index >= 0 and assigned_index != site_idx:
		detail += "\nLinked deposit: " + gameplay.site_name(gameplay.sites[assigned_index])
	var worker_lines:= 0
	for id in gameplay.jobs:
		if gameplay.jobs[id].site != assigned_index or id >= residents.profiles.size(): continue
		if worker_lines >= 5:
			detail += "\n… more assigned"
			break
		var job_state: String = gameplay.job_status(id)
		detail += "\n%s — %s" % [residents.profiles[id].name, job_state]
		worker_lines += 1
	if not Gameplay.RESOURCES.has(s.kind):
		detail += "\nHealth: %.0f / %.0f" % [s.health, gameplay.max_health(s.kind)]
		if s.destroyed: detail += " • DESTROYED"
		if s.repair: detail += " • Repair underway"
		if s.complete and s.health < gameplay.max_health(s.kind):
			var c: Array = Gameplay.TEMPLATES[s.kind]
			var fraction: float = 1 - s.health / gameplay.max_health(s.kind)
			detail += "\nRepair: %d wood / %d stone" % [ceili(c[0] * fraction), ceili(c[1] * fraction)]
		site_repair.visible = s.complete and s.health < gameplay.max_health(s.kind)
		site_repair.disabled = s.repair
		site_assign.visible = not gameplay.required_role(s).is_empty()
		site_count.visible = site_assign.visible or site_train.visible
		if s.destroyed: site_train.hide();site_troop.hide();site_crop.hide()
		if Gameplay.SIEGE.has(s.kind) and s.complete: detail += "\nAssign builders as crew. Automatic defense; stone ammunition for ranged siege."
	construction_priority.visible = not s.complete or s.get("repair", false)
	barracks_rally.visible = s.kind == "Barracks" and s.complete and not s.destroyed
	clear_barracks_rally.visible = barracks_rally.visible and s.has("rally")
	if not s.complete:
		detail += "\nBuild progress: %.0f%%" % (100 * s.progress / Gameplay.TEMPLATES[s.kind][2])
		if count == 0: detail += "\nWaiting for a builder."
	elif Gameplay.RESOURCES.has(s.kind): detail += "\nDeposit: %d / 120 (regenerates)" % s.remaining
	elif s.kind == "Barracks":
		detail += "\nTraining queue: %d • Eligible civilians: %d" % [s.queue.size(), gameplay.available_trainees().size()]
		detail += "\nRally point set" if s.has("rally") else "\nNo rally point"
		var role: String = Military.CLASSES[site_troop.selected]
		for k in Military.COSTS[role]: detail += "\n%s: %d required / %d available" % [k.capitalize(), Military.COSTS[role][k] * int(site_count.value), economy.amount(k)]
	elif s.kind == "Farmland": detail += "\nCrop: " + s.crop
	if s.complete and not s.destroyed and ((s.kind == "Barracks" and not site_train.visible) or (s.kind == "Farmland" and not site_crop.visible) or (site_assign.visible and gameplay.required_role(s).is_empty())): open_site(site_idx);return
	gameplay_details.text = detail

func move_selected(p: Vector2, append: bool = false, kind: String = "Rally") -> void:
	var formation:= formation_picker.get_item_text(formation_picker.selected)
	military.order(gameplay.selected_ids, kind, p, append, formation)
	if kind == "Rally":
		for i in gameplay.selected_ids:
			if i < 0 or i >= residents.profiles.size() or residents.away.has(i) or residents.profiles[i].health <= 0 or residents.profiles[i].role in Gameplay.MILITARY: continue
			if gameplay.jobs.get(i, {}).get("cargo", 0) > 0 or gameplay.jobs.get(i, {}).get("kind") == "train": continue
			if append and gameplay.move_orders.has(i):
				var pending: Array = gameplay.move_queue.get(i, [])
				if pending.size() < 8:
					pending.append(p)
					gameplay.move_queue[i] = pending
				continue
			gameplay.move_queue.erase(i)
			gameplay.jobs.erase(i)
			gameplay.clear_travel(i)
			gameplay.move_orders[i] = p
			residents.profiles[i].job = "Hold"
	feedback("Waypoint queued." if append else kind + " order issued.", true)

func world_click(e: InputEventMouseButton) -> void:
	var p:= strategy_point(e.position)
	if not p.is_finite(): return
	if not template_mode and e.button_index == MOUSE_BUTTON_LEFT and is_instance_valid(dungeons):
		for i in dungeons.entrances.size():
			if p.distance_to(dungeons.entrances[i]) < 6 and frontier_known(dungeons.entrances[i]):
				dungeons.discover(i);open_dungeon_panel();dungeon_choice.select(i);refresh_dungeon_panel();return
	if template_mode and e.button_index == MOUSE_BUTTON_LEFT:
		if not frontier_known(p): gameplay_notice.text = "Scout this area before building.";return
		var err: String = gameplay.place(template_picker.get_item_text(template_picker.selected), p, template_rotation.selected)
		if err.is_empty():
			if not e.shift_pressed: open_site(gameplay.sites.size() - 1)
			gameplay_notice.text = "Blueprint placed. Builders are on their way."
		else: gameplay_notice.text = err
		return
	var nearest:= -1; var dist:= 6.0
	for i in gameplay.sites.size():
		if not frontier_known(gameplay.sites[i].pos): continue
		var d: float = gameplay.target_distance(gameplay.sites[i], p)
		if d < dist: nearest = i;dist = d

	var person:= -1; var pixels:= 24.0
	for i in residents.actors.size():
		if residents.profiles[i].health <= 0 or residents.away.has(i): continue
		var a: Node3D = residents.actors[i]
		if camera.is_position_behind(a.position + Vector3.UP): continue
		var d:= camera.unproject_position(a.position + Vector3.UP).distance_to(e.position)
		if d < pixels: person = i;pixels = d
	if e.button_index == MOUSE_BUTTON_RIGHT:
		if gameplay.selected_ids.is_empty(): return
		if nearest >= 0:
			var assigned:= 0
			for i in gameplay.selected_ids:
				if gameplay.assign_one(i, nearest): assigned += 1
			feedback("%d residents assigned." % assigned, assigned > 0)
		elif gameplay.navigable_at(p):
			move_selected(p, e.shift_pressed)
		else:
			feedback("Choose clear, dry ground.", false)
		return
	if person >= 0 and pixels <= 16.0 and not e.shift_pressed and residents.profiles[person].role == "Ruler":
		gameplay.selected_ids = [person]
		resident_picker.select(person)
		start_direct()
		return
	if person >= 0 and (nearest < 0 or e.shift_pressed):
		if not e.shift_pressed: gameplay.selected_ids.clear()
		if e.shift_pressed and person in gameplay.selected_ids: gameplay.selected_ids.erase(person)
		elif person not in gameplay.selected_ids: gameplay.selected_ids.append(person)
		if e.double_click:
			for i in residents.profiles.size():
				if not residents.away.has(i) and residents.profiles[i].health > 0 and residents.profiles[i].role == residents.profiles[person].role and i not in gameplay.selected_ids: gameplay.selected_ids.append(i)
		feedback("Selected: " + residents.profiles[person].name + " • Shift-click adds units; right-click a work site.", true)
		resident_picker.select(person);show_resident()
		return
	if nearest >= 0: open_site(nearest)
	else: gameplay.selected_ids.clear();gameplay_panel.hide();site_idx = -1

func gameplay_test() -> void:
	new_world(42);resume();paused = true
	assert (is_instance_valid(gameplay) and economy.physical)
	assert (residents.profiles[3].role == "Worker" and residents.profiles[7].role == "Gatherer")
	assert (gameplay.first_site("Barracks") == -1)
	await get_tree().physics_frame
	var start_wood: int = construction.wood
	for _step in 1100:
		gameplay.tick(0.15)
		if construction.wood > start_wood: break
	assert (construction.wood > start_wood, "Gatherers must actually travel and deliver wood.")
	new_world(42);paused = true
	await get_tree().physics_frame
	assert (gameplay.queue_training(-1, "Archer", 1) != "")
	assert (gameplay.place("Barracks", Vector2(30, 30)) == "")
	var idx: int = gameplay.sites.size() - 1
	assert ( not gameplay.sites[idx].complete)

	for _step in 1200:
		gameplay.tick(0.15)
		if gameplay.sites[idx].complete: break
	assert (gameplay.sites[idx].complete, "Builders must reach and finish a blueprint.")
	await get_tree().physics_frame
	open_site(idx);site_troop.select(2);site_count.value = 1;site_train.pressed.emit()
	assert (gameplay.sites[idx].queue.size() == 1)
	var trainee: int = gameplay.sites[idx].queue[0]
	for _step in 1200:
		gameplay.tick(0.15)
		if residents.profiles[trainee].role == "Archer": break
	assert (residents.profiles[trainee].role == "Archer", "Trainee must reach barracks and finish training.")

	assert (gameplay.queue_training(idx, "Swordsman", 1) == "")
	var sword: int = gameplay.sites[idx].queue[0]
	for _step in 1200:
		gameplay.tick(0.15)
		if residents.profiles[sword].role == "Swordsman": break
	assert (residents.profiles[sword].role == "Swordsman")
	assert (gameplay.queue_training(idx, "Spearman", 1) == "")
	var spear: int = gameplay.sites[idx].queue[0]
	for _step in 1200:
		gameplay.tick(0.15)
		if residents.profiles[spear].role == "Spearman": break
	assert (residents.profiles[spear].role == "Spearman")

	var farm: int = gameplay.first_site("Farmland")
	var before_food: int = economy.amount("food")
	gameplay.sites[farm].crop = "Vegetables"
	for _step in 800:
		gameplay.tick(0.15)
		if economy.amount("food") > before_food: break
	assert (economy.amount("food") > before_food or economy.amount("food") == gameplay.capacity_for("food"))
	var vein: int = gameplay.first_site("ore")
	gameplay.sites[vein].remaining = 0;gameplay.sites[vein].progress = 0.0
	gameplay.tick(15.0);assert (gameplay.sites[vein].remaining > 0)
	var node: int = gameplay.first_site("wood")
	var gatherer:= -1
	for i in gameplay.jobs:
		if gameplay.jobs[i].site == node: gatherer = i;break
	assert (gatherer >= 0)
	var pos: Vector2 = gameplay.sites[node].pos
	residents.actors[gatherer].position = Vector3(pos.x, world.height(pos.x, pos.y), pos.y)
	var old: int = construction.wood
	gameplay.jobs[gatherer].stage = "travel";gameplay.jobs[gatherer].cargo = 0;gameplay.jobs[gatherer].timer = 0.0
	gameplay.tick(5.0);assert (gameplay.jobs[gatherer].cargo > 0 and construction.wood == old)
	var store: int = gameplay.storage_for("wood");pos = gameplay.sites[store].pos
	residents.actors[gatherer].position = Vector3(pos.x, world.height(pos.x, pos.y), pos.y)
	gameplay.tick(0.1);assert (construction.wood > old and gameplay.jobs[gatherer].cargo == 0)
	gameplay.set_difficulty(0);assert ( not military.auto_raids)
	save_path = "user://gameplay_test.cfg";save_game();new_world(123);load_game()
	assert (gameplay.sites[idx].complete and residents.profiles[trainee].role == "Archer" and gameplay.difficulty == 0)
	for suffix in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(save_path + suffix)
	print("GAMEPLAY_PASS");get_tree().quit()

func siege_test() -> void:
	new_world(42);resume();paused = true
	gameplay.set_difficulty(0)
	await get_tree().physics_frame
	var wall:= -1
	for i in gameplay.sites.size():
		if gameplay.sites[i].kind == "Wall section" and not gameplay.sites[i].native.is_empty():
			wall = i;break
	assert (wall >= 0)
	var s: Dictionary = gameplay.sites[wall]
	assert (gameplay.damage_site(wall, 100.0) and s.health == 80.0 and not s.destroyed)
	assert (gameplay.damage_site(wall, 100.0) and s.destroyed and s.health == 0)
	for n in world.siege_groups[s.native].nodes:
		assert ( not n.visible)
		for child in n.get_children():
			if child is StaticBody3D: assert (child.collision_layer == 0)
	assert (gameplay.visuals[wall].get_child_count() >= 9)
	save_path = "user://siege_test.cfg";save_game();new_world(77);load_game()
	assert (gameplay.sites[wall].destroyed and gameplay.sites[wall].health == 0)
	s = gameplay.sites[wall]
	open_site(wall);assert (site_repair.visible)
	var wood: int = construction.wood; var stone: int = construction.stone
	site_repair.pressed.emit()
	assert (s.repair and construction.wood == wood - 5 and construction.stone == stone - 18)
	await get_tree().physics_frame
	for _step in 1400:
		gameplay.tick(0.15)
		if not s.destroyed: break
	assert ( not s.destroyed and s.health == 180.0 and not s.repair)
	for n in world.siege_groups[s.native].nodes:
		assert (n.visible)
		for child in n.get_children():
			if child is StaticBody3D: assert (child.collision_layer == 1)

	assert (gameplay.place("Catapult", Vector2(30, 30)) == "")
	var engine: int = gameplay.sites.size() - 1
	await get_tree().physics_frame
	for _step in 1400:
		gameplay.tick(0.15)
		if gameplay.sites[engine].complete: break
	assert (gameplay.sites[engine].complete)
	assert (gameplay.assign_count(engine, 1, "Worker") == 1)
	assert (military.spawn_raid(true) and military.enemies[0].kind != "Raider")
	var e: Node3D = military.actors[0]
	e.position = Vector3(30, world.height(30, 35), 35)
	var previous: float = military.enemies[0].health
	for _step in 500:
		gameplay.tick(0.15)
		if military.enemies[0].health < previous: break
	assert (military.enemies[0].health < previous)

	var target: int = gameplay.nearest_structure(Vector2(0, 28))
	var old_hp: float = gameplay.sites[target].health
	e.position = Vector3(0, world.height(0, 28), 28)
	military.enemies[0].cooldown = 0.0
	await get_tree().physics_frame
	military.tick(0.1)
	assert (gameplay.sites[target].health < old_hp)
	save_game();new_world(42);load_game()
	assert (gameplay.sites[engine].complete and military.enemies[0].kind != "Raider")
	for suffix in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(save_path + suffix)
	print("SIEGE_PASS");get_tree().quit()

func reset_dungeons(seed_value: int) -> void:
	dungeons = null;dungeon_panel.hide();dungeon_hud.hide()
	if legacy_test: return
	dungeons = Dungeons.new();world.add_child(dungeons);dungeons.setup(world, residents, economy, seed_value)

func make_dungeons() -> void:
	dungeon_panel = panel_at(895, 80, 370, 452)
	var scroll:= ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(320, 410)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dungeon_panel.add_child(scroll)
	var v:= VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	label(v, "DUNGEON EXPEDITIONS", 20)
	dungeon_choice = choice(v, Dungeons.TIERS)
	dungeon_choice.item_selected.connect( func(_i): refresh_dungeon_panel())
	dungeon_info = label(v, "", 15);dungeon_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label(v, "Choose 1–4 residents (Ctrl-click)", 14)
	dungeon_party = ItemList.new();dungeon_party.select_mode = ItemList.SELECT_MULTI;dungeon_party.custom_minimum_size = Vector2(300, 180);v.add_child(dungeon_party)
	button(v, "Locate entrance", func():
		if not is_instance_valid(dungeons): return
		var p: Vector2 = dungeons.entrances[dungeon_choice.selected]
		if not frontier_known(p): dungeon_info.text = "Scout the frontier to locate this dungeon.";return
		focus = Vector3(p.x, world.height(p.x, p.y), p.y);distance = 55;update_camera())
	button(v, "Enter discovered dungeon", enter_dungeon)
	button(v, "Close", func(): dungeon_panel.hide())
	dungeon_panel.hide()
	dungeon_hud = panel_at(14, 14, 740, 125)
	var dh:= VBoxContainer.new();dungeon_hud.add_child(dh)
	label(dh, "UNDERGROUND EXPEDITION", 20)
	dungeon_status = label(dh, "", 15);dungeon_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var row:= HBoxContainer.new();dh.add_child(row)
	button(row, "Attack (%s)" % OS.get_keycode_string(controls_config.key("Dungeon", "Attack")), attempt_dungeon_attack)
	button(row, "Interact (E)", func(): if not dungeon_paused: dungeons.status = dungeons.interact())
	button(row, "Switch leader (Tab)", func(): dungeons.switch_leader())
	var retreat:= ConfirmationDialog.new()
	retreat.title = "Leave expedition?"
	retreat.dialog_text = "The party will return without its current loot. The unbanked chests can be recovered on another visit."
	retreat.ok_button_text = "Leave expedition"
	retreat.confirmed.connect( func():
		if dungeons.active >= 0: leave_dungeon(false))
	add_child(retreat)
	retreat.canceled.connect( func(): dungeon_paused = dungeon_pause_before_retreat)
	button(row, "Abandon expedition", func():
		dungeon_pause_before_retreat = dungeon_paused
		dungeon_paused = true
		retreat.popup_centered())
	label(dh, "WASD move • Mouse look • Wheel zoom • Space jump • Shift sprint", 13)
	label(dh, "Left click loot • Right click attack • P pause", 13)
	dungeon_stamina_meter = make_stamina_meter(dh)
	dungeon_hud.hide()

func open_dungeon_panel() -> void:
	kingdom_panel.hide()
	if not is_instance_valid(dungeons) or not running: return
	if direct_mode and not character_play: end_direct()
	gameplay_panel.hide();military_panel.hide();resident_panel.hide();economy_panel.hide();construction_panel.hide();building = false;template_mode = false
	dungeon_panel.show()
	if scenario != null and scenario.id == "dungeon" and scenario.result == "active":
		dungeon_choice.select(clampi(gameplay.difficulty - 1, 0, 2))
	dungeon_party.clear()
	for i in residents.profiles.size():
		var p: Dictionary = residents.profiles[i]
		if residents.away.has(i) or p.health <= 0 or gameplay.jobs.get(i, {}).get("kind") == "train": continue
		dungeon_party.add_item("%s • %s • %.0f HP" % [p.name, p.role, p.health]);dungeon_party.set_item_metadata(dungeon_party.item_count - 1, i)
		if i in gameplay.selected_ids and dungeon_party.get_selected_items().size() < 4: dungeon_party.select(dungeon_party.item_count - 1, false)
	if dungeon_party.get_selected_items().is_empty() and dungeon_party.item_count > 0: dungeon_party.select(0)
	refresh_dungeon_panel()

func refresh_dungeon_panel() -> void:
	if not is_instance_valid(dungeons): return
	var i:= dungeon_choice.selected
	if i < 0: return
	var r: Dictionary = dungeons.records[i]
	dungeon_info.text = ["Tier I — Easy", "Tier II — Moderate", "Tier III — Hard"][i] + "\n" + ("Discovered" if r.discovered else "Undiscovered — locate, then click the entrance.") + "\nChests banked: %d • %s" % [r.opened.size(), "Guardian defeated" if r.cleared else "Guardian alive"]
	dungeon_info.text += "\nVisits %d • Returns %d • Retreats %d • Gold banked %d" % [r.visits, r.get("returns", 0), r.get("retreats", 0), r.get("recovered_gold", 0)]

func enter_dungeon() -> void:
	var ids: Array = []
	for row in dungeon_party.get_selected_items(): ids.append(dungeon_party.get_item_metadata(row))
	var err: String = dungeons.begin(dungeon_choice.selected, ids)
	if not err.is_empty(): dungeon_info.text = err;return
	dungeon_parked = {"focus": focus, "yaw": yaw, "turn_pitch": character_look_pitch, "distance": distance, "paused": paused, "top": strategy_top}
	clear_jump()
	character_look_pitch = 0.17
	RenderingServer.global_shader_parameter_set("frontier_fog_enabled", false)
	dungeon_yaw = 0;dungeon_paused = false
	sprint_stamina = 100.0
	sprint_recovering = false

	dungeon_hidden.clear()
	for child in world.get_children():
		if child is Node3D and child != dungeons and child.visible: child.hide();dungeon_hidden.append(child)
	for child in dungeons.get_children():
		if child is Node3D and child != dungeons.chamber and child.visible: child.hide();dungeon_hidden.append(child)
	hud.hide();dungeon_panel.hide();dungeon_hud.show()
	process_dungeon(0)

func dungeon_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if character_play and not dungeon_paused and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			character_camera_scale = Controls.character_zoom(character_camera_scale, event.button_index)
		elif event.button_index == MOUSE_BUTTON_RIGHT and character_play: attempt_dungeon_attack()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if character_play and not dungeon_paused: click_dungeon_target(event.position)
			elif not character_play: attempt_dungeon_attack()
	if event is InputEventMouseMotion:
		if character_play and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			dungeon_yaw -= event.relative.x * mouse_sensitivity * 0.42
			character_look_pitch = clampf(character_look_pitch + event.relative.y * mouse_sensitivity * 0.35, - 0.3, 0.62)
		elif not character_play and Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE): dungeon_yaw -= event.relative.x * mouse_sensitivity
	if event is InputEventKey and event.pressed and not event.echo:
		if key_event(event, "Attack"): attempt_dungeon_attack()
		elif key_event(event, "Interact") and not dungeon_paused: dungeons.status = dungeons.interact()
		elif key_event(event, "Jump") and character_play and not dungeon_paused: begin_jump()
		elif key_event(event, "View"):
			dungeons.members[dungeons.leader].position.y = 0.0
			clear_jump()
			dungeons.switch_leader()
		elif key_event(event, "Pause") or event.keycode == KEY_ESCAPE: dungeon_paused = not dungeon_paused
		elif event.keycode == KEY_F5: dungeons.status = "Return to settlement before saving."

func click_dungeon_target(screen: Vector2) -> void:
	var point:= use_point(screen)
	var exit: Vector2 = dungeons.point(dungeons.rooms[0])
	var best:= aimed_distance(point, Vector3(exit.x, 0.8, exit.y), 1.25)
	var room:= -1 if is_finite(best) else -2
	for i in range(1, dungeons.rooms.size()):
		var chest: Node3D = dungeons.chamber.get_node_or_null("Chest%d" % i)
		if chest == null or chest.is_queued_for_deletion(): continue
		var distance:= aimed_distance(point, chest.global_position + Vector3.UP * 0.3, 0.78)
		if distance < best: best = distance;room = i
	if room != -2: dungeons.status = dungeons.interact(room)

func update_dungeon_camera(actor: Node3D) -> void:
	if not character_play:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.position = actor.position + Vector3(sin(dungeon_yaw) * 8, 11, cos(dungeon_yaw) * 8)
		camera.look_at(actor.position + Vector3.UP)
		return
	actor.rotation.y = dungeon_yaw
	var back:= Vector3(sin(dungeon_yaw), 0, cos(dungeon_yaw))
	var right:= Vector3(cos(dungeon_yaw), 0, - sin(dungeon_yaw))
	var anchor:= actor.global_position + Vector3.UP * 1.45
	var offset:= (right * 0.51 + back * 2.8 * cos(character_look_pitch) + Vector3.UP * 2.8 * sin(character_look_pitch)) * character_camera_scale
	var clearance:= 1.0
	while clearance > 0.12 and not dungeons.sight(anchor, anchor + offset * clearance):
		clearance -= 0.1
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 66.0
	camera.position = anchor + offset * clearance
	camera.look_at(camera.position - back * cos(character_look_pitch) - Vector3.UP * sin(character_look_pitch))

func process_dungeon(delta: float) -> void:
	var dir:= Vector2.ZERO
	if held("Forward"): dir.y -= 1
	if held("Back"): dir.y += 1
	if held("Left"): dir.x -= 1
	if held("Right"): dir.x += 1
	if held("Rotate left"): dungeon_yaw += delta
	if held("Rotate right"): dungeon_yaw -= delta
	if not dungeon_paused:
		if character_play: dungeons.members[dungeons.leader].position.y = 0.0
		var sprinting:= update_sprint(delta, dir.length_squared() > 0.001, Input.is_physical_key_pressed(KEY_SHIFT))
		var old_leader: int = dungeons.leader
		dungeons.tick(delta, dir.rotated( - dungeon_yaw), 6.0 if sprinting else 4.0)
		if character_play:
			if old_leader != dungeons.leader: clear_jump()
			update_jump(delta)
			var actor: Node3D = dungeons.members[dungeons.leader]
			actor.position.y = jump_height
			var body:= actor.get_node_or_null("Body")
			if body != null and body.has_method("jump_pose"): body.jump_pose(jump_height > 0.0)
	else:
		for member in dungeons.members:
			var visual: Node3D = member.get_node_or_null("Body")
			if visual != null and visual.has_method("play_motion"):
				visual.play_motion(false, false, true)
	dungeon_stamina_meter.value = sprint_stamina
	if dungeons.exit_requested:
		leave_dungeon(dungeons.party.any( func(i): return residents.profiles[i].health > 0));return
	update_dungeon_camera(dungeons.members[dungeons.leader])
	var profile: Dictionary = residents.profiles[dungeons.party[dungeons.leader]]
	dungeon_status.text = "%s • %s • %.0f HP • Loot: %s\n%s%s" % [Dungeons.TIERS[dungeons.active], profile.name, profile.health, str(dungeons.pending), dungeons.status, " • PAUSED" if dungeon_paused else ""]

func leave_dungeon(bank: bool) -> void:
	if scenario != null and scenario.id == "dungeon" and dungeons.active == clampi(gameplay.difficulty - 1, 0, 2):
		var has_final_cache: bool = not dungeons.gear.is_empty()
		var survived: bool = dungeons.party.any( func(id): return residents.profiles[id].health > 0)
		scenario.dungeon_return(has_final_cache, bank and survived)
		save_scenario_result()
	var report: String = dungeons.finish(bank)
	for child in dungeon_hidden:
		if is_instance_valid(child): child.show()
	dungeon_hidden.clear()
	for i in residents.actors.size():
		residents.actors[i].visible = residents.profiles[i].health > 0

	for s in gameplay.sites:
		if not str(s.native).is_empty(): gameplay.set_native_state(s)
	focus = dungeon_parked.get("focus", Vector3.ZERO);yaw = dungeon_parked.get("yaw", 0.65);distance = dungeon_parked.get("distance", 72.0);paused = dungeon_parked.get("paused", false);strategy_top = dungeon_parked.get("top", false)
	character_look_pitch = dungeon_parked.get("turn_pitch", 0.17)
	clear_jump()
	dungeon_hud.hide();hud.show();update_camera();refresh_resident_picker();feedback(report, true)
	if character_play and not direct_mode: return_to_character()
	RenderingServer.global_shader_parameter_set("frontier_fog_enabled", frontier_fog != null)
	update_frontier(0.0, true)

func dungeon_test() -> void:
	new_world(42);resume();paused = true
	assert (is_instance_valid(dungeons) and dungeons.entrances.size() == 3)
	assert (dungeons.begin(0, [1]) != "")
	dungeons.discover(0);open_dungeon_panel();dungeon_choice.select(0)

	dungeon_party.deselect_all()
	for i in dungeon_party.item_count:
		if dungeon_party.get_item_metadata(i) in [1, 2]: dungeon_party.select(i, false)
	enter_dungeon()
	assert (dungeons.active == 0 and dungeons.party.size() == 2 and dungeon_hud.visible)
	for tier in 3:
		dungeons.layout(tier)
		assert (dungeons.nav.get_point_path(dungeons.rooms[0], dungeons.rooms[-1]).size() > 1)
	dungeons.layout(0)
	var a: Node3D = dungeons.members[0]
	var start: Vector3 = a.position
	assert (dungeons.move_on_floor(a, Vector2(1, 0), 0.5) and a.position.distance_to(start) > 0.4)
	assert ( not dungeons.move_on_floor(a, Vector2(-100, -100), 200))
	dungeons.switch_leader();assert (dungeons.leader == 1);dungeons.switch_leader();assert (dungeons.leader == 0)

	var foe: Node3D = dungeons.foes[0]
	var path: PackedVector2Array = dungeons.nav.get_point_path(dungeons.rooms[0], dungeons.rooms[1])
	a.position = Vector3(path[0].x, 0, path[0].y)
	for n in range(1, path.size()):
		var waypoint:= path[n]
		for step in 20:
			var here:= Vector2(a.position.x, a.position.z)
			if here.distance_to(waypoint) < 0.05: break
			assert (dungeons.move_on_floor(a, here.direction_to(waypoint), minf(0.4, here.distance_to(waypoint))))
	assert (a.position.distance_to(foe.position) < 0.1)
	var attack_key:= InputEventKey.new()
	attack_key.pressed = true
	attack_key.physical_keycode = controls_config.key("Dungeon", "Attack")
	var previous_health: float = foe.get_meta("health")
	_unhandled_input(attack_key)
	assert (float(foe.get_meta("health")) < previous_health)
	dungeons.damage_foe(foe, 1000)
	var chest: Node3D = dungeons.chamber.get_node("Chest1")
	dungeons.members[0].position = chest.position
	var before: int = economy.amount("gold")
	assert ("Chest looted" in dungeons.interact())
	assert (economy.amount("gold") == before and dungeons.pending.gold > 0)
	var treasure: int = dungeons.pending.gold
	dungeons.interact();assert (dungeons.pending.gold == treasure)
	var boss: Node3D = dungeons.foes[-1]
	dungeons.damage_foe(boss, 1000)
	chest = dungeons.chamber.get_node("Chest%d" % (dungeons.rooms.size() - 1))
	dungeons.members[0].position = chest.position
	assert ("Chest looted" in dungeons.interact() and dungeons.records[0].cleared)
	var p: Vector2 = dungeons.point(dungeons.rooms[0]);dungeons.members[0].position = Vector3(p.x, 0, p.y)
	assert ("Returning" in dungeons.interact())
	process_dungeon(0)
	assert (dungeons.active == -1 and economy.amount("gold") > before and residents.profiles[1].get("weapon_bonus", 0) == 3)
	save_path = "user://dungeon_test.cfg";save_game();new_world(77);load_game()
	assert (dungeons.records[0].cleared and dungeons.records[0].opened.size() == 2 and residents.profiles[1].weapon_bonus == 3)
	assert (dungeons.begin(0, [1]) == "")
	assert (dungeons.chamber.get_node_or_null("Chest1") == null)
	dungeons.finish(false)
	for suffix in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(save_path + suffix)
	print("DUNGEON_PASS");get_tree().quit()

func reset_kingdom(seed_value: int) -> void:
	kingdom = null
	if not is_instance_valid(gameplay): return
	kingdom = Kingdom.new();kingdom.setup(seed_value, residents, economy, gameplay, military)
	kingdom_target = 1

func make_kingdom() -> void:
	kingdom_panel = panel_at(20, 140, 1220, 540)
	var row:= HBoxContainer.new();kingdom_panel.add_child(row)
	var left:= VBoxContainer.new();row.add_child(left)
	label(left, "KINGDOM MAP • select a territory", 20)
	kingdom_map = Control.new();kingdom_map.custom_minimum_size = Vector2(650, 460);left.add_child(kingdom_map)
	kingdom_map.draw.connect(draw_kingdom)
	var right_scroll:= ScrollContainer.new()
	right_scroll.custom_minimum_size = Vector2(490, 490)
	right_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	row.add_child(right_scroll)
	var right:= VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_scroll.add_child(right)
	var header:= HBoxContainer.new();right.add_child(header)
	label(header, "Territory management", 20)
	button(header, "Close (L)", func(): kingdom_panel.hide())
	kingdom_info = label(right, "", 15);kingdom_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	kingdom_info.custom_minimum_size = Vector2(460, 125)
	var actions:= HBoxContainer.new();right.add_child(actions)
	button(actions, "Alliance • 20 gold", func(): kingdom_action("Alliance"))
	button(actions, "Build outpost", func(): kingdom_action("Outpost"))
	kingdom_war = button(actions, "Declare war", func(): kingdom_action("War"))
	kingdom_truce = button(actions, "Truce • %d gold" % Kingdom.TRUCE_COST, func(): kingdom_action("Truce"))
	kingdom_war.tooltip_text = "Hostile rivals can send raids against your settlement."
	kingdom_truce.tooltip_text = "Stops future raids from this rival. Raiders already in the field will continue fighting."
	var trade_row:= HBoxContainer.new();right.add_child(trade_row)
	kingdom_goods = choice(trade_row, Kingdom.GOODS)
	kingdom_quantity = SpinBox.new()
	kingdom_quantity.min_value = 5
	kingdom_quantity.max_value = 50
	kingdom_quantity.step = 5
	kingdom_quantity.value = 20
	kingdom_quantity.tooltip_text = "Units to trade"
	trade_row.add_child(kingdom_quantity)
	kingdom_buy = button(trade_row, "Buy", func(): kingdom_action("Buy"))
	kingdom_sell = button(trade_row, "Sell", func(): kingdom_action("Sell"))
	label(right, "Expedition army • select soldiers (5 food each)", 15)
	kingdom_army = ItemList.new();kingdom_army.select_mode = ItemList.SELECT_MULTI;kingdom_army.custom_minimum_size.y = 95;right.add_child(kingdom_army)
	button(right, "Send army to rival", func(): kingdom_action("Attack"))
	label(right, "Kingdom-wide mission board", 15)
	kingdom_mission_board = ItemList.new()
	kingdom_mission_board.custom_minimum_size.y = 100
	kingdom_mission_board.item_activated.connect( func(index):
		kingdom_target = kingdom_mission_board.get_item_metadata(index)
		refresh_kingdom())
	right.add_child(kingdom_mission_board)
	kingdom_panel.hide()

func draw_kingdom() -> void:
	if kingdom == null: return
	var size_v:= kingdom_map.size
	kingdom_map.draw_rect(Rect2(Vector2.ZERO, size_v), Color("#27392e"))
	for a in kingdom.regions.size():
		for b in range(a + 1, kingdom.regions.size()):
			if kingdom.known(a) and kingdom.known(b) and kingdom.adjacent(a, b): kingdom_map.draw_line(kingdom.regions[a].pos * size_v, kingdom.regions[b].pos * size_v, Color("#8d9273"), 2)
	for m in kingdom.missions:
		var t:= clampf(float(m.time) / (45.0 if m.kind == "Outpost" else 35.0 if m.kind in ["Attack", "Return"] else 30.0), 0, 1)
		var a: Vector2 = kingdom.regions[0].pos * size_v
		var b: Vector2 = kingdom.regions[m.target].pos * size_v
		kingdom_map.draw_circle(a.lerp(b, t if m.kind in ["Return", "Supply", "Buy", "Sell"] else 1 - t), 5, Color("#ffd267"))

func open_kingdom() -> void:
	if not running or kingdom == null: return
	if direct_mode and not character_play: end_direct()
	dungeon_panel.hide();gameplay_panel.hide();military_panel.hide();resident_panel.hide();economy_panel.hide();construction_panel.hide()
	building = false;template_mode = false;dragging_units = false;selection_box.hide();rally_pending = false
	kingdom_panel.show()
	if not kingdom.known(kingdom_target): kingdom_target = 0
	for b in kingdom_buttons: kingdom_map.remove_child(b);b.queue_free()
	kingdom_buttons.clear()
	for i in kingdom.regions.size():
		var b:= button(kingdom_map, "", func(): kingdom_target = i;refresh_kingdom())
		b.custom_minimum_size = Vector2(105, 32);b.size = Vector2(105, 32)
		kingdom_buttons.append(b)
	refresh_kingdom_army()
	refresh_kingdom()

func refresh_kingdom_army() -> void:
	kingdom_army.clear()
	for id in military.soldiers():
		var p: Dictionary = residents.profiles[id]
		kingdom_army.add_item("%s • %s • %.0f HP" % [p.name, p.role, p.health])
		kingdom_army.set_item_metadata(kingdom_army.item_count - 1, id)

func refresh_kingdom() -> void:
	if kingdom == null or kingdom_buttons.size() != kingdom.regions.size(): return
	var existing: Array = []
	for i in kingdom_army.item_count: existing.append(kingdom_army.get_item_metadata(i))
	if existing != military.soldiers(): refresh_kingdom_army()
	for i in kingdom.regions.size():
		var r: Dictionary = kingdom.regions[i]; var b: Button = kingdom_buttons[i]
		b.visible = kingdom.known(i)
		b.text = r.name
		b.position = r.pos * kingdom_map.size - b.size / 2
		b.modulate = Color("#a6e6a3") if r.owner == "Home" else Color("#e7bc86") if r.owner == "Neutral" else Color("#efa0a0")
		if r.relation == "Allied": b.modulate = Color("#a4d9ed")
		elif r.relation == "Hostile": b.modulate = Color("#ff7b6c")
		elif frontier_fog != null and r.owner == "Rival": b.modulate = Color("#e6cd94")
		b.disabled = i == kingdom_target
	if not kingdom.known(kingdom_target): kingdom_target = 0
	var r: Dictionary = kingdom.regions[kingdom_target]
	var rival: bool = frontier_fog != null and kingdom.available(kingdom_target) and r.owner == "Rival"
	kingdom_war.visible = rival and r.relation == "Neutral"
	kingdom_war.disabled = gameplay.difficulty == 0 or kingdom.busy(kingdom_target)
	kingdom_truce.visible = rival and r.relation == "Hostile"
	kingdom_truce.disabled = kingdom.busy(kingdom_target)
	var report: String = "%s • %s • %s\nDefense %d • Regional supply: %s\nOwned: %d/%d • Active missions: %d\n" % [r.name, r.owner, r.relation, r.defense, r.good, kingdom.regions.filter( func(x): return x.owner == "Home").size(), kingdom.regions.size(), kingdom.missions.size()]
	if rival and r.relation == "Hostile":
		if gameplay.difficulty == 0 or not military.auto_raids:
			report += "Rival raids disabled\n"
		elif military.enemies.any( func(enemy): return enemy.get("source", "") == r.name):
			report += "Rival raid in progress\n"
		elif r.raid_timer <= 0:
			report += "Rival raid ready to depart\n"
		else:
			report += "Rival raid ready in %d s\n" % ceili(r.raid_timer)
	for m in kingdom.missions:
		if m.target == kingdom_target: report += "%s: %.0fs • %d units/cargo\n" % [m.kind, m.time, m.ids.size() + m.amount]
	var good: String = kingdom_goods.get_item_text(kingdom_goods.selected)
	var quantity:= int(kingdom_quantity.value)
	kingdom_buy.text = "Buy • %dg" % kingdom.trade_price(good, quantity, true)
	kingdom_sell.text = "Sell • %dg" % kingdom.trade_price(good, quantity, false)
	if frontier_fog != null and kingdom.discovered.size() == 1:
		report += "Move a resident into the dark frontier to discover kingdoms.\n"
	kingdom_info.text = report + "Outpost: 40 wood, 30 stone, 20 gold\n" + kingdom.notice
	var mission_rows: Array = []
	for mission in kingdom.missions:
		var timing:= "At storage" if mission.time <= 0.0 else "%d s" % ceili(mission.time)
		var cargo:= " • %d %s" % [mission.amount, mission.good] if mission.amount > 0 else ""
		mission_rows.append([mission.target, "%s • %s • %s%s" % [kingdom.regions[mission.target].name, mission.kind, timing, cargo]])
	if mission_rows != kingdom_board_signature or kingdom_mission_board.item_count == 0:
		kingdom_board_signature = mission_rows
		kingdom_mission_board.clear()
		if mission_rows.is_empty():
			kingdom_mission_board.add_item("No active expeditions or shipments.")
			kingdom_mission_board.set_item_disabled(0, true)
		for item in mission_rows:
			kingdom_mission_board.add_item(item[1])
			kingdom_mission_board.set_item_metadata(kingdom_mission_board.item_count - 1, item[0])
	kingdom_map.queue_redraw()

func kingdom_action(action: String) -> void:
	var err:= ""
	match action:
		"Alliance": err = kingdom.negotiate(kingdom_target)
		"Outpost": err = kingdom.establish(kingdom_target)
		"War": err = kingdom.declare_war(kingdom_target)
		"Truce": err = kingdom.truce(kingdom_target)
		"Buy", "Sell": err = kingdom.trade(kingdom_target, kingdom_goods.get_item_text(kingdom_goods.selected), action == "Buy", int(kingdom_quantity.value))
		"Attack":
			var ids: Array = []
			for i in kingdom_army.get_selected_items(): ids.append(kingdom_army.get_item_metadata(i))
			err = kingdom.invade(kingdom_target, ids)
	if not err.is_empty(): kingdom.notice = err
	refresh_kingdom_army();refresh_kingdom()

func kingdom_test() -> void:
	new_world(42);resume()
	economy.set_amount("gold", 100);economy.set_amount("food", 180);economy.set_amount("wood", 100);economy.set_amount("stone", 100)
	open_kingdom()
	assert (kingdom_buttons.size() == kingdom.regions.size())
	assert (kingdom.establish(1) == "")
	assert (economy.amount("wood") == 60)
	kingdom.tick(45)
	assert (kingdom.regions[1].owner == "Home")
	assert (kingdom.negotiate(2) == "")
	assert (kingdom.trade(2, "wood", true) == "")
	kingdom.tick(30)
	assert (economy.amount("wood") == 80)
	kingdom.regions[3].defense = 18
	assert (kingdom.invade(3, [1, 2]) == "")
	assert (residents.away.has(1) and 1 not in military.soldiers())
	assert (Kingdom.valid(kingdom.snapshot()))
	save_path = "user://kingdom-test.cfg";save_game();load_game()
	assert (residents.away.has(1) and kingdom.missions.size() > 0)
	kingdom.tick(35)
	assert (kingdom.regions[3].owner == "Home")
	kingdom.tick(35)
	assert ( not residents.away.has(1) and 1 in military.soldiers())

	assert (kingdom.invade(2, [1]) != "")
	gameplay.set_difficulty(0)
	assert (kingdom.invade(5, [1]) != "")
	gameplay.set_difficulty(1)
	kingdom.regions[5].defense = 100
	var hp: float = residents.profiles[1].health
	assert (kingdom.invade(5, [1]) == "")
	kingdom.tick(35)
	assert (kingdom.regions[5].owner == "Rival" and residents.profiles[1].health < hp)
	kingdom.tick(35)
	assert ( not residents.away.has(1))

	var good: String = kingdom.regions[1].good
	economy.set_amount(good, gameplay.capacity_for(good))
	kingdom.regions[1].timer = 0
	kingdom.tick(30)
	assert (kingdom.missions.any( func(m): return m.kind == "Supply" and m.target == 1))
	economy.set_amount(good, 0)
	kingdom.tick(1)
	assert (economy.amount(good) >= 15)
	print("KINGDOM_PASS")
	get_tree().quit()

func input_context() -> String:
	if is_instance_valid(dungeons) and dungeons.active >= 0: return "Dungeon"
	if editor_active: return "Editor"
	if direct_mode: return "Character"
	return "Strategy"

func key_event(event: InputEventKey, action: String) -> bool:
	var k: int = controls_config.key(input_context(), action)
	return k != 0 and (event.physical_keycode if event.physical_keycode != 0 else event.keycode) == k

func held(action: String) -> bool:
	var k: int = controls_config.key(input_context(), action)
	return k != 0 and Input.is_physical_key_pressed(k)

func make_controls_settings() -> void:
	controls_panel = panel_at(390, 125, 510, 470)
	var v:= VBoxContainer.new();controls_panel.add_child(v)
	label(v, "CUSTOMIZE CONTROLS", 24)
	label(v, "Default shortcut labels remain in the HUD.", 13)
	label(v, "Gameplay context", 15)
	controls_mode = choice(v, Controls.DEFAULTS.keys())
	controls_mode.item_selected.connect( func(_i): refresh_controls_actions())
	label(v, "Action", 15)
	controls_action = choice(v, [])
	controls_action.item_selected.connect( func(_i): refresh_control_notice(""))
	controls_notice = label(v, "", 16);controls_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button(v, "Change selected key", func(): capturing_key = true;get_viewport().gui_release_focus();controls_notice.text = "Press a new key (Escape cancels).")
	label(v, "Mouse camera sensitivity", 15)
	var sensitivity:= HSlider.new();sensitivity.min_value = 0.002;sensitivity.max_value = 0.02;sensitivity.step = 0.001;sensitivity.value = mouse_sensitivity;v.add_child(sensitivity)
	sensitivity.value_changed.connect( func(value): mouse_sensitivity = value;save_controls())
	button(v, "Restore default controls", func(): controls_config.bindings = Controls.DEFAULTS.duplicate(true);mouse_sensitivity = 0.008;sensitivity.value = 0.008;save_controls();refresh_controls_actions())
	button(v, "Back", func(): capturing_key = false;controls_panel.hide();settings_panel.show())
	controls_panel.hide()

func open_controls_settings() -> void:
	settings_panel.hide();controls_panel.show();refresh_controls_actions()

func refresh_controls_actions() -> void:
	controls_action.clear()
	for a in Controls.DEFAULTS[controls_mode.get_item_text(controls_mode.selected)]: controls_action.add_item(a)
	controls_action.select(0);refresh_control_notice("")

func refresh_control_notice(err: String) -> void:
	var mode:= controls_mode.get_item_text(controls_mode.selected)
	var action:= controls_action.get_item_text(controls_action.selected)
	controls_notice.text = "Current: " + OS.get_keycode_string(controls_config.key(mode, action)) + "\n" + err

func save_controls() -> void:
	config.set_value("controls", "bindings", controls_config.bindings)
	config.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	config.save(SETTINGS)

func controls_test() -> void:
	var legacy:= ConfigFile.new()
	legacy.set_value("controls", "bindings", {"Character": {"Rotate right": KEY_E, "Attack": KEY_V}})
	var upgraded = Controls.new()
	upgraded.load_config(legacy)
	assert (upgraded.key("Character", "Interact") == KEY_E and upgraded.key("Character", "Attack") == KEY_V)
	assert (upgraded.key("Character", "Rotate right") == KEY_R)
	new_world(42);resume()
	assert (controls_config.change("Strategy", "Build", KEY_W) != "")
	assert (controls_config.change("Strategy", "Build", KEY_1) != "")
	assert (controls_config.change("Strategy", "Build", KEY_V).is_empty())
	var e:= InputEventKey.new();e.physical_keycode = KEY_V;e.pressed = true
	assert (key_event(e, "Build"))
	var isolated:= ConfigFile.new();isolated.set_value("controls", "bindings", controls_config.bindings)
	var restored = Controls.new();restored.load_config(isolated);assert (restored.key("Strategy", "Build") == KEY_V)
	e.physical_keycode = KEY_F2;_unhandled_input(e);assert (speed == 2)
	e.physical_keycode = KEY_V;_unhandled_input(e);assert (gameplay_panel.visible)
	template_mode = true;e.physical_keycode = KEY_R;_unhandled_input(e);assert (template_rotation.selected == 1)
	e.keycode = KEY_ESCAPE;e.physical_keycode = KEY_ESCAPE;_unhandled_input(e);assert ( not template_mode and running)
	controls_config.bindings = Controls.DEFAULTS.duplicate(true)
	var actor: Node3D = residents.actors[1]
	var farm: int = gameplay.first_site("Farmland")
	var point: Vector2 = gameplay.sites[farm].pos
	actor.position = Vector3(point.x, world.height(point.x, point.y), point.y)
	resident_picker.select(1)
	start_direct()
	assert (update_sprint(1, true, true) and sprint_stamina < 100)
	assert (update_sprint(5, true, true) and sprint_recovering)
	assert ( not update_sprint(2, true, true) and not sprint_recovering)
	e.keycode = KEY_E
	e.physical_keycode = KEY_E
	_unhandled_input(e)
	assert ( not direct_mode and site_idx == farm and gameplay_panel.visible)
	print("CONTROLS_PASS");get_tree().quit()


func interface_test() -> void:
	new_world(42)
	resume()
	paused = true
	await get_tree().process_frame
	await get_tree().process_frame
	assert (minimap.terrain != null and minimap.size.x > 0)
	assert (minimap.get_parent().get_parent().get_rect().end.y <= 720)
	assert (command_row.get_parent().get_parent().get_parent().get_rect().end.y <= 720)
	assert (resource_bar.get_parent().get_parent().get_rect().end.x <= 1280)
	assert (command_row.get_parent().get_parent().get_parent().get_rect().end.x <= 1280)
	var click:= InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = minimap.size * Vector2(0.75, 0.25)
	minimap._gui_input(click)
	assert (Vector2(focus.x, focus.z).is_equal_approx(Vector2(64, -64)))
	gameplay.selected_ids = [1, 2]
	refresh_strategy_hud(0.2)
	assert (unit_strip.get_child_count() == 2)
	assert ( not command_row.get_child(1).disabled)
	command_row.get_child(1).pressed.emit()
	assert (military.orders[1].kind == "Hold")
	open_templates()
	template_category.select(2)
	filter_build_templates()
	assert (template_picker.get_item_text(0) == "Farmland")
	assert (gameplay.placement_error("House", Vector2.ZERO) != "")
	await get_tree().process_frame
	assert (gameplay_panel.get_rect().end.y <= 544)
	resident_picker.select(1)
	start_direct()
	var attack_key:= InputEventKey.new()
	attack_key.pressed = true
	attack_key.physical_keycode = controls_config.key("Character", "Attack")
	_unhandled_input(attack_key)
	assert (hud_status.text == "Game paused. Resume to attack.")
	paused = false
	_unhandled_input(attack_key)
	assert (hud_status.text == "Attack missed. No enemy in range.")
	assert (military.cooldowns.get(1, 0.0) > 0)
	paused = true
	assert (military.spawn_raid())
	var actor: Node3D = residents.actors[1]
	actor.position = Vector3(70, world.height(70, 65), 65)
	military.actors[0].position = actor.position + Vector3.RIGHT
	await get_tree().physics_frame
	military.cooldowns.clear()
	var health: float = military.enemies[0].health
	paused = false
	_unhandled_input(attack_key)
	assert (hud_status.text == "Attack landed.")
	assert (military.enemies[0].health < health)
	paused = true
	print("INTERFACE_PASS")
	get_tree().quit()

func orders_test() -> void:
	new_world(42)
	resume()
	paused = true
	military.auto_raids = false
	var soldiers: Array = military.soldiers()
	assert (soldiers.size() >= 2)
	var first: int = soldiers[0]
	var second: int = soldiers[1]
	gameplay.selected_ids = [first, second, 3]
	formation_picker.select(0)
	move_selected(Vector2(55, 55))
	assert (military.orders[first].point != military.orders[second].point)
	move_selected(Vector2(70, 70), true)
	assert (military.orders[first].pending.size() == 1 and gameplay.move_queue[3].size() == 1)
	var first_stop: Vector2 = military.orders[first].point
	residents.actors[first].position = Vector3(first_stop.x, world.height(first_stop.x, first_stop.y), first_stop.y)
	military.tick(0.05)
	assert (military.orders[first].pending.is_empty())
	assert (military.orders[first].point.distance_to(Vector2(70, 70)) < 2)
	move_selected(Vector2(76, 76), true, "Attack move")
	assert (military.orders[first].pending[0].kind == "Attack move")
	var low: int = gameplay.add_site("House", Vector2(-75, 58), false)
	var high: int = gameplay.add_site("House", Vector2(-60, 58), false)
	gameplay.sites[low].priority = 0
	gameplay.sites[high].priority = 2
	gameplay.staff_construction()
	assert (gameplay.jobs.values().any( func(job): return job.site == high))
	assert ( not gameplay.jobs.values().any( func(job): return job.site == low))
	var barracks: int = gameplay.add_site("Barracks", Vector2(42, 47), true)
	gameplay.sites[barracks].rally = Vector2(50, 55)
	gameplay.auto_builders = false
	save_path = "user://orders-test.cfg"
	save_game()
	load_game()
	assert ( not gameplay.auto_builders)
	assert (gameplay.sites[barracks].rally == Vector2(50, 55))
	assert (gameplay.sites[high].priority == 2)
	assert (military.orders[first].pending[0].kind == "Attack move")
	assert (gameplay.move_queue[3].size() == 1)
	gameplay.selected_ids = [first, 3]
	stop_selected()
	assert (military.orders[first].kind == "Hold" and not military.orders[first].has("pending"))
	assert ( not gameplay.move_orders.has(3) and not gameplay.move_queue.has(3))

	military.auto_raids = false
	assert (military.spawn_raid())
	var actor: Node3D = residents.actors[first]
	actor.position = Vector3(70, world.height(70, 65), 65)
	military.actors[0].position = actor.position + Vector3.RIGHT
	await get_tree().physics_frame
	military.cooldowns.clear()
	military.order([first], "Attack move", Vector2(80, 75))
	var enemy_health: float = military.enemies[0].health
	military.tick(0.05)
	assert (military.enemies[0].health < enemy_health)
	print("ORDERS_PASS")
	get_tree().quit()

func visual_test() -> void:
	new_world(42)
	resume()
	paused = true
	day_seconds = 300
	update_world_light(true)
	var noon:= sun.light_energy
	assert (noon > 1.0 and world.forest_size() > 100)
	for i in range(residents.profiles.size(), 75):
		assert (residents.recruit())
	assert (residents.actors.size() == 75)
	focus = Vector3(0, 0, 8)
	distance = 42
	update_camera()
	for i in 4:
		await get_tree().process_frame
	day_seconds = 30
	update_world_light(true)
	assert (sun.light_energy < noon * 0.5)
	var coastal: Node3D = MapEditor.new()
	add_child(coastal)
	coastal.configure(42, 256, "Coastal")
	coastal.build_map()
	install_custom_map(coastal.snapshot())
	coastal.queue_free()
	assert (world.generated.get_node("NaturalWater").material_override.shader == Visuals.WATER)
	focus = Vector3(87, 0, 0)
	distance = 85
	day_seconds = 300
	update_camera()
	for i in 4:
		await get_tree().process_frame
	Visuals.set_detail(false)
	assert ( not world.terrain_node.material_override.get_shader_parameter("detailed"))
	Visuals.set_detail(true)
	dungeons.discover(0)
	open_dungeon_panel()
	dungeon_choice.select(0)
	enter_dungeon()
	update_world_light(true)
	assert ( not sun.visible and not scene_environment.fog_enabled)
	for i in 4:
		await get_tree().process_frame
	leave_dungeon(false)
	update_world_light(true)
	assert (sun.visible)
	print("VISUAL_PASS")
	get_tree().quit()

func reliability_test() -> void:
	manual_save_paths.assign(["user://reliability-1.cfg", "user://reliability-2.cfg", "user://reliability-3.cfg"])
	autosave_path = "user://reliability-auto.cfg"
	for path in manual_save_paths + [autosave_path]:
		for suffix in ["", ".bak", ".tmp", ".bak.tmp"]: DirAccess.remove_absolute(path + suffix)
	save_path = manual_save_paths[0]
	new_world(42)
	resume()
	paused = true
	save_game()
	new_world(99)
	resume()
	save_game(manual_save_paths[1])
	assert (read_valid(ConfigFile.new(), manual_save_paths[0]))
	open_saves_panel()
	save_slot_picker.select(1)
	refresh_save_slot()
	assert ( not slot_load_button.disabled and save_slot_info.text.contains("Seed 99"))
	save_slot_picker.select(2)
	refresh_save_slot()
	assert (slot_load_button.disabled)
	saves_overlay.hide()
	autosave_enabled = true
	autosave_elapsed = AUTOSAVE_INTERVAL - 0.01
	paused = false
	_process(0.05)
	var autosaved:= ConfigFile.new()
	assert (read_valid(autosaved, autosave_path) and autosaved.get_value("settlement", "seed") == 99)
	load_game(manual_save_paths[0])
	assert (current_seed == 42 and paused)
	assert (save_path == manual_save_paths[0])
	day_seconds = 280
	save_game(autosave_path, true)
	var corrupt:= FileAccess.open(autosave_path, FileAccess.WRITE)
	corrupt.store_string("invalid save")
	corrupt.close()
	open_saves_panel()
	save_slot_picker.select(3)
	refresh_save_slot()
	assert (save_slot_info.text.contains("Backup available") and slot_save_button.disabled)
	load_selected_slot()
	assert (current_seed == 99 and paused)
	assert (save_path == manual_save_paths[0])
	corrupt = FileAccess.open(autosave_path, FileAccess.WRITE)
	corrupt.store_string("invalid save again")
	corrupt.close()
	save_game(autosave_path, true)
	var backup:= ConfigFile.new()
	assert (read_valid(backup, autosave_path + ".bak"))
	assert (backup.get_value("settlement", "seed") == 99)

	new_world(42)
	resume()
	paused = true
	military.auto_raids = false
	var soldier: int = military.soldiers()[0]
	var unit: Node3D = residents.actors[soldier]
	unit.position = Vector3(60, world.height(60, 60), 60)
	military.order([soldier], "Rally", Vector2(61.2, 60))
	military.order([soldier], "Rally", Vector2(65, 60), true)
	military.tick(0.05)
	assert (military.orders[soldier].point == Vector2(65, 60))
	gameplay.travel_goal[soldier] = Vector2(65, 60)
	gameplay.travel_delay[soldier] = gameplay.BLOCKED_ORDER_SECONDS
	military.tick(0.05)
	assert (military.orders[soldier].kind == "Hold")
	assert (gameplay.message.contains("could not reach"))
	var barracks: int = gameplay.add_site("Barracks", Vector2(55, 44), true)
	gameplay.sites[barracks].rally = Vector2(66, 50)
	economy.set_amount("gold", 80)
	economy.set_amount("iron", 30)
	assert (gameplay.queue_training(barracks, "Swordsman", 1) == "")
	var trainee: int = gameplay.sites[barracks].queue[0]
	assert (gameplay.job_status(trainee) == "Heading to barracks")
	var point: Vector2 = gameplay.work_point(gameplay.sites[barracks])
	residents.actors[trainee].position = Vector3(point.x, world.height(point.x, point.y), point.y)
	gameplay.jobs[trainee].timer = gameplay.TRAIN_SECONDS - 0.01
	gameplay.tick(0.05)
	assert (residents.profiles[trainee].role == "Swordsman")
	assert (military.orders[trainee].point == Vector2(66, 50))
	for path in manual_save_paths + [autosave_path]:
		for suffix in ["", ".bak", ".tmp", ".bak.tmp"]: DirAccess.remove_absolute(path + suffix)
	print("RELIABILITY_PASS")
	get_tree().quit()

func scenario_test() -> void:
	scenario_record_path = "user://scenario-record-test.cfg"
	scenario_records.clear()
	assert (Scenarios.next_unfinished(scenario_records) == "guided")
	open_scenario_menu()
	assert (scenario_menu.visible and not menu.visible)
	scenario_selection.select(0)
	scenario_difficulty.select(0)
	start_selected_scenario()
	assert (scenario.id == "guided" and objective_panel.visible and not military.auto_raids)
	paused = true
	gameplay.add_site("House", Vector2(50, 40), true)
	_process(0.0)
	scenario.tick(gameplay, residents, military, kingdom)
	assert (scenario.step == 1)
	var barracks: int = gameplay.add_site("Barracks", Vector2(63, 42), true)
	scenario.tick(gameplay, residents, military, kingdom)
	assert (scenario.step == 2)
	var path:= "user://scenario-test.cfg"
	assert (save_game(path))
	load_game(path)
	assert (scenario.id == "guided" and scenario.step == 2)
	assert (gameplay.queue_training(barracks, "Swordsman", 1) == "")
	var trainee: int = gameplay.sites[barracks].queue[0]
	var entrance: Vector2 = gameplay.work_point(gameplay.sites[barracks])
	residents.actors[trainee].position = Vector3(entrance.x, world.height(entrance.x, entrance.y), entrance.y)
	gameplay.jobs[trainee].timer = gameplay.TRAIN_SECONDS
	gameplay.tick(0.05)
	scenario.tick(gameplay, residents, military, kingdom)
	assert (scenario.result == "won")
	assert (save_game(path))
	load_game(path)
	assert (scenario.result == "won")
	assert (scenario_records.guided == 0)
	var local_records:= ConfigFile.new()
	assert (local_records.load(scenario_record_path) == OK)
	assert (Scenarios.read_records(local_records.get_value("scenarios", "best_difficulty")) == scenario_records)
	assert (Scenarios.next_unfinished(scenario_records) == "siege")
	assert ( not Scenarios.record_win(scenario_records, "guided", 0))

	setup_scenario("siege", 3)
	assert (siege_start_button.visible and military.soldiers().size() == 4)
	siege_start_button.pressed.emit()
	paused = true
	assert (scenario.step == 1 and military.enemies.size() == 5)
	assert (military.enemies.any( func(enemy): return enemy.kind != "Raider"))
	while not military.enemies.is_empty(): military.siege_hit(0, 200, Vector3.ZERO)
	scenario.tick(gameplay, residents, military, kingdom)
	assert (scenario.result == "won")
	setup_scenario("siege", 0)
	begin_scenario_siege()
	paused = true
	var keep: int = gameplay.first_site("Keep")
	assert (gameplay.damage_site(keep, 999))
	scenario.tick(gameplay, residents, military, kingdom)
	assert (scenario.result == "lost")

	setup_scenario("dungeon", 2)
	open_dungeon_panel()
	assert (dungeon_choice.selected == 1 and dungeon_party.get_selected_items().size() == 4)
	enter_dungeon()
	assert (dungeons.active == 1)
	var guardian: Node3D = dungeons.foes.back()
	dungeons.damage_foe(guardian, 2000)
	var chest: Node3D = dungeons.chamber.get_node("Chest%d" % (dungeons.rooms.size() - 1))
	dungeons.members[dungeons.leader].position = chest.position
	assert (dungeons.interact().contains("Chest looted"))
	var gold: int = economy.amount("gold")
	leave_dungeon(true)
	assert (scenario.result == "won" and economy.amount("gold") > gold)

	setup_scenario("kingdom", 1)
	assert (kingdom.negotiate(2) == "")
	scenario.tick(gameplay, residents, military, kingdom)
	assert (scenario.step == 1 and kingdom.establish(1) == "")
	kingdom.tick(46)
	scenario.tick(gameplay, residents, military, kingdom)
	assert (scenario.step == 2 and kingdom.trade(2, "wood", true) == "")
	kingdom.tick(31)
	scenario.tick(gameplay, residents, military, kingdom)
	assert (scenario.result == "won")
	for suffix in ["", ".bak", ".tmp", ".bak.tmp"]: DirAccess.remove_absolute(path + suffix)
	DirAccess.remove_absolute(scenario_record_path)
	print("SCENARIOS_PASS")
	get_tree().quit()

func field_build_test() -> void:
	new_world(42)
	resume()
	var original_shadows:= high_quality
	var original_detail:= enhanced_detail

	high_quality = false
	enhanced_detail = false
	show_graphics_preferences()
	assert (graphics_picker.selected == 0 and not shadows_check.button_pressed and not detail_check.button_pressed)
	high_quality = false
	enhanced_detail = true
	show_graphics_preferences()
	assert (graphics_picker.selected == 1 and detail_check.button_pressed)
	high_quality = true
	enhanced_detail = true
	show_graphics_preferences()
	assert (graphics_picker.selected == 2 and shadows_check.button_pressed)
	setup_scenario("siege", 1)
	var report:= diagnostic_text()
	assert (report.contains(FIELD_BUILD) and report.contains("Hold the Keep") and report.contains("Seed: 42"))
	assert (report.contains("Shadows: On | Surface detail: On"))
	start_direct()
	for i in 4: await get_tree().process_frame
	assert ( not strategy_navigation.visible)
	assert (camera.fov == 66.0)
	assert (camera.position.distance_to(residents.actors[residents.controlled].position) < 9.0)
	var actor: Node3D = residents.actors[residents.controlled]
	var position_before:= camera.position
	var wheel:= InputEventMouseButton.new()
	wheel.pressed = true
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	for tick in 8:
		_unhandled_input(wheel)
	assert (is_equal_approx(character_camera_scale, 0.5))
	wheel.button_index = MOUSE_BUTTON_WHEEL_DOWN
	for tick in 8:
		_unhandled_input(wheel)
	assert (is_equal_approx(character_camera_scale, 1.0))
	assert (camera.position.is_equal_approx(position_before))
	var tab:= InputEventKey.new()
	tab.pressed = true
	tab.physical_keycode = KEY_TAB
	_unhandled_input(tab)
	assert (direct_mode and camera.projection == Camera3D.PROJECTION_PERSPECTIVE)
	actor.rotation.y = yaw + 1.0
	update_camera()
	assert (is_equal_approx(actor.rotation.y, yaw))
	assert (camera.position.is_equal_approx(position_before))
	assert (direct_interact_button.get_global_rect().end.x <= 1266)
	assert (command_row.get_parent().get_parent().get_parent().get_rect().end.x <= 1280)
	end_direct()
	assert (camera.fov == 55.0)
	var click:= InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = camera.unproject_position(residents.actors[0].position + Vector3.UP)
	world_click(click)
	assert (direct_mode and residents.controlled == 0)
	end_direct()
	high_quality = original_shadows
	enhanced_detail = original_detail
	show_graphics_preferences()
	print("FIELD_BUILD_PASS")
	get_tree().quit()

func continuity_test() -> void:
	new_world(42)
	resume()
	paused = true
	military.auto_raids = false
	var soldier: int = military.soldiers()[0]
	var actor: Node3D = residents.actors[soldier]
	var first:= Vector2(50, 53)
	var second:= Vector2(62, 53)
	actor.position = Vector3(first.x, world.height(first.x, first.y), first.y)
	gameplay.selected_ids = [soldier]
	military.patrol([soldier], first, second)
	military.tick(0.05)
	assert (military.orders[soldier].point == second)
	actor.position = Vector3(second.x, world.height(second.x, second.y), second.y)
	military.tick(0.05)
	assert (military.orders[soldier].point == first)
	var farm: int = gameplay.first_site("Farmland")
	var worker:= -1
	for id in gameplay.jobs:
		if gameplay.jobs[id].site == farm: worker = id;break
	assert (worker >= 0)
	open_site(farm)
	assert (site_pause.visible)
	site_pause.pressed.emit()
	assert (gameplay.sites[farm].work_paused)
	var previous: float = gameplay.jobs[worker].timer
	gameplay.tick(0.5)
	assert (gameplay.jobs[worker].timer == previous)
	assert (gameplay.job_status(worker) == "Site work paused")
	var camp: int = gameplay.add_site("Lumber camp", Vector2(58, 35), true)
	open_site(camp)
	assert (gameplay.assigned_site(camp) != camp and gameplay_details.text.contains("Linked deposit"))

	assert (kingdom.negotiate(2) == "")
	var gold: int = economy.amount("gold")
	var wood: int = economy.amount("wood")
	assert (kingdom.trade(2, "wood", true, 35) == "")
	assert (economy.amount("gold") == gold - kingdom.trade_price("wood", 35, true))
	open_kingdom()
	assert (kingdom_mission_board.item_count == 1 and kingdom_mission_board.get_item_text(0).contains("35 wood"))
	for i in 3: await get_tree().process_frame
	assert (kingdom_panel.get_rect().end.x <= 1280 and kingdom_panel.get_rect().end.y <= 720)
	assert (kingdom.trade(2, "wood", true, 200) != "")
	var path:= "user://continuity-test.cfg"
	assert (save_game(path))
	load_game(path)
	assert (military.orders[soldier].route == [first, second] and gameplay.sites[farm].work_paused)
	assert (kingdom.missions[0].amount == 35)
	kingdom.tick(31)
	assert (economy.amount("wood") == wood + 35)

	dungeons.discover(0)
	open_dungeon_panel()
	dungeon_choice.select(0)
	enter_dungeon()
	assert (dungeons.active == 0)
	var chest: Node3D = dungeons.chamber.get_node("Chest1")
	dungeons.damage_foe(dungeons.foes[0], 2000)
	dungeons.members[dungeons.leader].position = chest.position
	assert (dungeons.interact().contains("Chest looted") and 1 in dungeons.records[0].opened)
	leave_dungeon(false)
	assert (1 not in dungeons.records[0].opened and 1 in dungeons.records[0].defeated)
	assert (dungeons.records[0].retreats == 1)
	open_dungeon_panel()
	enter_dungeon()
	chest = dungeons.chamber.get_node("Chest1")
	dungeons.members[dungeons.leader].position = chest.position
	assert (dungeons.interact().contains("Chest looted"))
	leave_dungeon(true)
	assert (1 in dungeons.records[0].opened and dungeons.records[0].recovered_gold == 12)
	for suffix in ["", ".bak", ".tmp", ".bak.tmp"]: DirAccess.remove_absolute(path + suffix)
	print("CONTINUITY_PASS")
	get_tree().quit()

func frontier_test() -> void:
	var initial_signature: Array = []
	for seed in [42, 73, 90]:
		new_world(seed, true)
		resume()
		paused = true
		var counts:= [0, 0, 0]
		var places: Array = []
		for site in gameplay.sites:
			if not Gameplay.RESOURCES.has(site.kind): continue
			places.append(site.pos)
			var distance: float = site.pos.length()
			var band:= 0 if distance < 50 else 1 if distance < 85 else 2
			counts[band] += 1
		assert (counts == [8, 14, 18])
		if seed == 42: initial_signature = places
		else: assert (places != initial_signature)
		assert (kingdom.discovered.size() == 1)
		for region in kingdom.regions.slice(1):
			assert (region.has("world_position"))
			for site in gameplay.sites: assert (region.world_position.distance_to(site.pos) > 8.8)
	new_world(42, true)
	resume()
	paused = true
	assert (kingdom.requires_discovery and not kingdom.known(2))
	assert ( not frontier_holds.markers[2].visible and kingdom.trade(2, "wood", true) != "")
	assert (kingdom.declare_war(2) != "")
	for i in 4: await get_tree().process_frame
	var location: Vector2 = kingdom.regions[2].world_position
	var actor: Node3D = residents.actors[1]
	var original: Vector3 = actor.position
	actor.position = Vector3(location.x, world.height(location.x, location.y), location.y)
	update_frontier(0.0, true)
	assert (kingdom.known(2) and frontier_fog.state_at(location) == FrontierFog.VISIBLE)
	assert (frontier_holds.markers[2].visible and frontier_holds.sentries[2].visible)
	assert (kingdom.regions[2].relation == "Neutral")
	kingdom.tick(125.0)
	assert (military.enemies.is_empty())
	var guard: Node3D = frontier_holds.sentries[2].get_child(0)
	var patrol_start:= guard.position
	frontier_holds.advance_patrols(1.0)
	assert (guard.position.distance_to(patrol_start) > 0.5)
	focus = Vector3(location.x, world.height(location.x, location.y), location.y)
	update_camera()
	for i in 3: await get_tree().process_frame
	actor.position = original
	update_frontier(0.0, true)
	assert (kingdom.known(2) and frontier_fog.state_at(location) == FrontierFog.EXPLORED)
	assert ( not frontier_holds.sentries[2].visible)
	open_kingdom()
	assert (kingdom_buttons[2].visible and not kingdom_buttons[3].visible)
	kingdom_target = 2
	var original_difficulty: int = gameplay.difficulty
	gameplay.difficulty = 0
	refresh_kingdom()
	assert (kingdom_war.visible and kingdom_war.disabled and kingdom.declare_war(2) != "")
	gameplay.difficulty = original_difficulty
	kingdom_action("War")
	assert (kingdom.regions[2].relation == "Hostile" and kingdom_truce.visible)
	var delay: float = kingdom.regions[2].raid_timer
	military.auto_raids = false
	kingdom.tick(5.0)
	assert (kingdom.regions[2].raid_timer == delay)
	military.auto_raids = true
	var saved_timer:= 1.0
	kingdom.tick(delay - saved_timer)
	assert (military.enemies.is_empty() and kingdom.regions[2].raid_timer == saved_timer)
	var path:= "user://frontier-test.cfg"
	assert (save_game(path))
	load_game(path)
	assert (frontier_fog != null and kingdom.known(2) and not kingdom.known(3))
	assert (frontier_fog.state_at(location) == FrontierFog.EXPLORED)
	assert (kingdom.regions[2].relation == "Hostile" and kingdom.regions[2].raid_timer == saved_timer)
	kingdom.tick(saved_timer)
	assert ( not military.enemies.is_empty())
	for enemy in military.enemies:
		assert (enemy.source == kingdom.regions[2].name)
		assert (Vector2(enemy.x, enemy.z).normalized().dot(location.normalized()) > 0.8)
	assert (save_game(path))
	load_game(path)
	var active_count: int = military.enemies.size()
	assert (active_count > 0 and military.enemies[0].source == kingdom.regions[2].name)
	var gold: int = economy.amount("gold")
	assert (kingdom.negotiate(2) != "" and kingdom.truce(2) == "")
	assert (economy.amount("gold") == gold - Kingdom.TRUCE_COST)
	assert (kingdom.regions[2].relation == "Neutral" and not kingdom.regions[2].has("raid_timer"))
	kingdom.tick(125.0)
	assert (military.enemies.size() == active_count)
	for suffix in ["", ".bak", ".tmp", ".bak.tmp"]: DirAccess.remove_absolute(path + suffix)
	print("FRONTIER_PASS")
	get_tree().quit()
