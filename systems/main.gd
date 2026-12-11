extends Node3D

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
var rally_pending:=false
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
var direct_mode := false
var direct_camera := {}
var construction: Node3D
var construction_panel: Control
var construction_status: Label
var construction_resources: Label
var part_picker: OptionButton
var level_picker: OptionButton
var side_picker: OptionButton
var room_picker: OptionButton
var build_action: OptionButton
var building := false
var editor_world: Node3D
var editor_panel: Control
var editor_status: Label
var editor_active := false
var top_view := true
var map_size_option: OptionButton
var biome_option: OptionButton
var tool_option: OptionButton
var asset_option: OptionButton
var brush_radius: SpinBox
var brush_strength: SpinBox
var asset_rotation: SpinBox
var asset_scale: SpinBox
var editor_seed: LineEdit
var selected_object := -1
var undo_maps: Array = []
var redo_maps: Array = []
var map_file: FileDialog
var custom_map := {}
var parked_camera := {}
var camera: Camera3D
var sun: DirectionalLight3D
var ui: CanvasLayer
var menu: Control
var hud: Control
var settings_panel: Control
var focus := Vector3.ZERO
var yaw := 0.65
var distance := 72.0
var seed_input: LineEdit
var status: Label
var hud_status: Label
var load_button: Button
var save_path := SAVE
var running := false
var paused := false
var speed := 1
var day_seconds := 200.0
var current_seed := 42
var clock_label: Label
var config := ConfigFile.new()
var fullscreen := false
var high_quality := true
var volume := 0.8

func _ready() -> void:
	config.load(SETTINGS)
	fullscreen=config.get_value("display","fullscreen",false)
	high_quality=config.get_value("display","shadows",true)
	volume=config.get_value("audio","volume",0.8)
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("#9aabbb")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#e0e7e8")
	env.ambient_light_energy=0.65
	var we:=WorldEnvironment.new()
	we.environment=env
	add_child(we)
	sun=DirectionalLight3D.new()
	sun.rotation_degrees=Vector3(-52,-32,0)
	sun.light_color=Color("#fff0d9")
	sun.light_energy=1.25
	add_child(sun)
	camera=Camera3D.new()
	camera.fov=55
	camera.far=650
	add_child(camera)
	camera.current=true
	ui=CanvasLayer.new()
	add_child(ui)
	make_menu()
	make_hud()
	make_settings()
	make_editor()
	make_construction()
	make_residents()
	make_economy()
	make_military()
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

func label(parent: Node,text_value: String, size: int=18) -> Label:
	var l:=Label.new()
	l.text=text_value
	l.add_theme_font_size_override("font_size",size)
	parent.add_child(l)
	return l

func button(parent: Node, text_value: String, action: Callable) -> Button:
	var b:=Button.new()
	b.text=text_value
	b.custom_minimum_size.y=42
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func panel_at(x: float,y: float,w: float,h: float) -> PanelContainer:
	var p:=PanelContainer.new()
	p.position=Vector2(x,y)
	p.custom_minimum_size=Vector2(w,h)
	var style:=StyleBoxFlat.new()
	style.bg_color=Color(0.055,0.085,0.075,0.96)
	style.border_color=Color("#a48c5e")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left=22
	style.content_margin_right=22
	style.content_margin_top=18
	style.content_margin_bottom=18
	p.add_theme_stylebox_override("panel",style)
	ui.add_child(p)
	return p

func make_menu() -> void:
	menu=panel_at(28,35,410,490)
	var v:=VBoxContainer.new()
	v.add_theme_constant_override("separation",12)
	menu.add_child(v)
	label(v,"STRONGHOLD",38)
	label(v,"ARCHITECT 3D",30)
	label(v,"FOUNDATION ALPHA  •  v0.30",14)
	label(v,"Establish your medieval settlement.",17)
	label(v,"World seed",16)
	seed_input=LineEdit.new()
	seed_input.text="42"
	seed_input.placeholder_text="Integer seed"
	v.add_child(seed_input)
	button(v,"New settlement",start_from_seed)
	button(v,"Resume current settlement",resume)
	load_button=button(v,"Load saved settlement",load_game)
	button(v,"Map editor",open_editor)
	button(v,"Settings",open_settings)
	button(v,"Exit game",func(): get_tree().quit())
	status=label(v,"Offline • Native Godot",14)
	status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

func make_hud() -> void:
	hud=Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(hud)
	var top:=panel_at(14,14,1000,55)
	top.reparent(hud)
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",16)
	top.add_child(row)
	label(row,"STRONGHOLD  /  PHASE 6.1",17)
	clock_label=label(row,"Day 1  •  08:00",17)
	button(row,"Build (B)",toggle_construction)
	button(row,"People (N)",toggle_residents)
	button(row,"Economy (M)",toggle_economy)
	button(row,"Military (K)",toggle_military)
	button(row,"Menu",show_menu)
	var bottom:=panel_at(14,550,700,125)
	bottom.reparent(hud)
	var v:=VBoxContainer.new()
	bottom.add_child(v)
	label(v,"WASD pan   •   Q/E rotate   •   Scroll zoom   •   Esc menu",15)
	var controls:=HBoxContainer.new()
	v.add_child(controls)
	button(controls,"Pause / Resume",func(): paused=not paused)
	for s in [1,2,3]:
		button(controls,"%dx"%s,func(): speed=s; paused=false)
	button(controls,"Save settlement",save_game)
	button(controls,"Center camera",func(): focus=Vector3.ZERO; distance=72; yaw=0.65; update_camera())
	hud_status=label(v,"Use Save settlement or F5 to save.",15)
	military_alert=label(v,"",14)
	military_alert.modulate=Color("#ffcb91")

func make_settings() -> void:
	settings_panel=panel_at(450,145,410,415)
	var v:=VBoxContainer.new()
	v.add_theme_constant_override("separation",12)
	settings_panel.add_child(v)
	label(v,"Settings",32)
	var f:=CheckButton.new()
	f.text="Fullscreen"
	f.button_pressed=fullscreen
	f.toggled.connect(func(value): fullscreen=value; apply_settings())
	v.add_child(f)
	var quality:=CheckButton.new()
	quality.text="Dynamic shadows"
	quality.button_pressed=high_quality
	quality.toggled.connect(func(value): high_quality=value; apply_settings())
	v.add_child(quality)
	label(v,"Master volume",16)
	var slider:=HSlider.new()
	slider.min_value=0
	slider.max_value=1
	slider.step=0.05
	slider.value=volume
	slider.value_changed.connect(func(value): volume=value; apply_settings())
	v.add_child(slider)
	button(v,"Back",func(): settings_panel.hide(); menu.show())
	settings_panel.hide()

func apply_settings() -> void:
	sun.shadow_enabled=high_quality
	if DisplayServer.get_name()!="headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	AudioServer.set_bus_volume_db(0,linear_to_db(maxf(volume,0.001)))
	AudioServer.set_bus_mute(0,volume==0)
	config.set_value("display","fullscreen",fullscreen)
	config.set_value("display","shadows",high_quality)
	config.set_value("audio","volume",volume)
	config.save(SETTINGS)

func open_settings() -> void:
	menu.hide()
	settings_panel.show()

func new_world(value: int) -> void:
	custom_map={}
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
	world=Settlement.new()
	add_child(world)
	world.build(value)
	reset_construction()
	reset_residents(value)
	reset_economy()
	reset_military()
	current_seed=value
	focus=Vector3.ZERO
	yaw=0.65
	distance=72
	day_seconds=200.0
	speed=1
	paused=false
	update_camera()

func start_from_seed() -> void:
	if not seed_input.text.is_valid_int():
		status.text="Enter a valid integer seed."
		return
	new_world(seed_input.text.to_int())
	resume()

func feedback(message: String, success: bool) -> void:
	status.text=message
	hud_status.text=message
	var color:=Color("#b4e1a0") if success else Color("#ffb8a6")
	status.modulate=color
	hud_status.modulate=color
	load_button.disabled=not FileAccess.file_exists(save_path) and not FileAccess.file_exists(save_path+".bak")

func save_game() -> void:
	var snapshot:=ConfigFile.new()
	snapshot.set_value("settlement","version",7)
	snapshot.set_value("settlement","military",military.snapshot())
	snapshot.set_value("settlement","economy",economy.snapshot())
	snapshot.set_value("settlement","residents",residents.snapshot())
	snapshot.set_value("settlement","construction",construction.snapshot())
	if not custom_map.is_empty(): snapshot.set_value("settlement","map",custom_map)
	snapshot.set_value("settlement","seed",current_seed)
	snapshot.set_value("settlement","day_seconds",day_seconds)
	snapshot.set_value("settlement","speed",speed)
	snapshot.set_value("settlement","paused",paused)
	snapshot.set_value("camera","focus",focus)
	snapshot.set_value("camera","yaw",yaw)
	snapshot.set_value("camera","distance",distance)
	var temp:=save_path+".tmp"
	var err:=snapshot.save(temp)
	if err==OK:
		var check:=ConfigFile.new()
		err=check.load(temp)
		if err==OK and check.get_value("settlement","seed",null)!=current_seed: err=ERR_FILE_CORRUPT
	if err==OK and FileAccess.file_exists(save_path):
		err=DirAccess.copy_absolute(save_path,save_path+".bak")
	if err==OK:
		err=DirAccess.rename_absolute(temp,save_path)
	if err!=OK:
		feedback("Save failed: "+error_string(err),false)
		return
	feedback("Saved • Seed %d • %s"%[current_seed,clock_text()],true)

func load_game() -> void:
	var snapshot:=ConfigFile.new()
	var recovered:=false
	if not read_valid(snapshot,save_path):
		snapshot=ConfigFile.new()
		if not read_valid(snapshot,save_path+".bak"):
			feedback("No valid local settlement save found.",false)
			return
		recovered=true
	new_world(snapshot.get_value("settlement","seed"))
	if snapshot.has_section_key("settlement","map"):
		install_custom_map(snapshot.get_value("settlement","map"))
	if snapshot.get_value("settlement","version")>=4:
		construction.restore(snapshot.get_value("settlement","construction"))
	if snapshot.get_value("settlement","version")>=5:
		residents.restore(snapshot.get_value("settlement","residents"))
		refresh_resident_picker()
	if snapshot.get_value("settlement","version")>=6:
		economy.restore(snapshot.get_value("settlement","economy"))
	if snapshot.get_value("settlement","version")>=7:military.restore(snapshot.get_value("settlement","military"))
	day_seconds=float(snapshot.get_value("settlement","day_seconds"))
	focus=snapshot.get_value("camera","focus")
	yaw=float(snapshot.get_value("camera","yaw"))
	distance=float(snapshot.get_value("camera","distance"))
	speed=clampi(int(snapshot.get_value("settlement","speed",1)),1,3)
	# Hold the restored clock until the player resumes it.
	paused=true
	seed_input.text=str(current_seed)
	update_camera()
	resume()
	clock_label.text=clock_text()
	feedback(("Backup restored" if recovered else "Settlement loaded")+" • Seed %d • Press Space to resume"%current_seed,true)

func read_valid(snapshot: ConfigFile,path: String) -> bool:
	if snapshot.load(path)!=OK or snapshot.get_value("settlement","version",0) not in [1,2,3,4,5,6,7]: return false
	if snapshot.get_value("settlement","version")==7 and not Military.valid(snapshot.get_value("settlement","military",null)): return false
	if snapshot.get_value("settlement","version")>=6 and not Economy.valid(snapshot.get_value("settlement","economy",null)): return false
	if snapshot.get_value("settlement","version")>=5 and not Residents.valid(snapshot.get_value("settlement","residents",null)): return false
	if snapshot.get_value("settlement","version")>=4 and not Construction.valid(snapshot.get_value("settlement","construction",null)): return false
	if (snapshot.get_value("settlement","version")==3 or snapshot.has_section_key("settlement","map")) and not MapEditor.valid(snapshot.get_value("settlement","map",null)): return false
	var saved_seed= snapshot.get_value("settlement","seed",null)
	var seconds= snapshot.get_value("settlement","day_seconds",null)
	var pos= snapshot.get_value("camera","focus",null)
	var angle= snapshot.get_value("camera","yaw",null)
	var zoom= snapshot.get_value("camera","distance",null)
	return saved_seed is int and numeric(seconds) and seconds>=0 and pos is Vector3 and pos.is_finite() and numeric(angle) and numeric(zoom) and zoom>=18 and zoom<=155

func numeric(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))

func clock_text() -> String:
	var day:=int(day_seconds/600)+1
	var minutes:=int(fmod(day_seconds,600)*2.4)
	return "Day %d  •  %02d:%02d%s"%[day,minutes/60,minutes%60," (paused)" if paused else ""]

func resume() -> void:
	running=true
	menu.hide()
	settings_panel.hide()
	hud.show()

func show_menu() -> void:
	military_panel.hide();rally_pending=false
	if direct_mode: end_direct()
	economy_panel.hide()
	resident_panel.hide()
	building=false
	construction_panel.hide()
	running=false
	hud.hide()
	settings_panel.hide()
	menu.show()
	load_button.disabled=not FileAccess.file_exists(save_path) and not FileAccess.file_exists(save_path+".bak")

func update_camera() -> void:
	if direct_mode and is_instance_valid(residents) and residents.controlled>=0:
		var a:Node3D=residents.actors[residents.controlled]
		camera.projection=Camera3D.PROJECTION_PERSPECTIVE
		camera.position=a.position+Vector3(sin(yaw)*7,4,cos(yaw)*7)
		camera.look_at(a.position+Vector3.UP*1.15)
		return
	camera.far=2500 if editor_active else 1000
	if editor_active and top_view:
		camera.projection=Camera3D.PROJECTION_ORTHOGONAL
		camera.size=distance
		camera.position=focus+Vector3(0,200,0)
		camera.look_at(focus,Vector3.FORWARD)
		return
	camera.projection=Camera3D.PROJECTION_PERSPECTIVE
	camera.position=focus+Vector3(sin(yaw)*distance*0.75,distance*0.80,cos(yaw)*distance*0.75)
	camera.look_at(focus)

func _unhandled_input(event: InputEvent) -> void:
	if editor_active:
		editor_input(event)
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
		if settings_panel.visible: settings_panel.hide(); menu.show()
		elif running: show_menu()
		else: resume()
	if not running: return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_K: toggle_military(); return
		if event.keycode==KEY_F and direct_mode:
			if not paused:feedback(military.direct_attack(),true)
			return
		if event.keycode==KEY_M: toggle_economy(); return
		if event.keycode==KEY_N: toggle_residents(); return
		if event.keycode==KEY_C:
			if direct_mode: end_direct()
			else: start_direct()
			return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_B:
		toggle_construction()
		return
	if rally_pending and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		var hit:=strategy_point(event.position)
		if hit.is_finite():
			military.order(military_selection(),"Rally",hit);rally_pending=false;military_notice.text="Rally order issued."
		return
	if building and event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		construction_click(event.position)
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_WHEEL_UP: distance=clampf(distance-7,18,155)
		if event.button_index==MOUSE_BUTTON_WHEEL_DOWN: distance=clampf(distance+7,18,155)
		update_camera()
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_F5: save_game()
		if event.keycode==KEY_SPACE: paused=not paused
		if event.keycode in [KEY_1,KEY_2,KEY_3]:
			speed=event.keycode-KEY_1+1
			paused=false

func _process(delta: float) -> void:
	if not running and not editor_active: return
	var typing:=get_viewport().gui_get_focus_owner() is LineEdit
	var dir:=Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W): dir.z-=1
	if Input.is_physical_key_pressed(KEY_S): dir.z+=1
	if Input.is_physical_key_pressed(KEY_A): dir.x-=1
	if Input.is_physical_key_pressed(KEY_D): dir.x+=1
	if not typing and Input.is_physical_key_pressed(KEY_Q): yaw+=delta
	if not typing and Input.is_physical_key_pressed(KEY_E): yaw-=delta
	if typing: dir=Vector3.ZERO
	if not direct_mode: focus+=dir.normalized().rotated(Vector3.UP,0.0 if editor_active and top_view else yaw)*delta*distance*0.6
	if running and is_instance_valid(residents):
		var move:=dir.rotated(Vector3.UP,yaw) if direct_mode else Vector3.ZERO
		residents.tick(delta,Vector2(move.x,move.z),not paused)
		if resident_panel.visible: refresh_resident_stats()
	var limit: float = editor_world.map_size/2.0 if editor_active else float(custom_map.get("size",256))/2.0
	focus.x=clampf(focus.x,-limit,limit)
	focus.z=clampf(focus.z,-limit,limit)
	update_camera()
	if editor_active: return
	if not paused:
		day_seconds+=delta*speed
		economy.advance(delta*speed)
		military.tick(delta*speed)
		if direct_mode and residents.profiles[residents.controlled].health<=0:end_direct()
	military_alert.text=military.message if military.enemies.size()>0 else ("Next raid: %.0f s"%military.next_raid if military.auto_raids else "Automatic raids disabled")
	if military_panel.visible:
		refresh_military_stats();refresh_training()
	if economy_panel.visible: refresh_economy()
	if construction_panel.visible: construction_resources.text="Wood %d  |  Stone %d  |  Gold %d"%[construction.wood,construction.stone,construction.gold]
	clock_label.text=clock_text()

func smoke_test() -> void:
	assert(is_instance_valid(world))
	assert(world.get_node_or_null("Resident_09")!=null)
	assert(world.get_child_count()>300)
	new_world(123)
	assert(current_seed==123)
	save_path="user://smoke_test.cfg"
	day_seconds=321.0
	save_game()
	new_world(777)
	load_game()
	assert(current_seed==123 and is_equal_approx(day_seconds,321.0))
	for suffix in ["",".bak",".tmp"]:
		DirAccess.remove_absolute(save_path+suffix)
	resume()
	assert(hud.visible and not menu.visible)
	show_menu()
	assert(menu.visible and not hud.visible)
	open_settings()
	assert(settings_panel.visible)
	print("PHASE1_SMOKE_PASS")
	get_tree().quit()

func persistence_write() -> void:
	save_path="user://persistence_test.cfg"
	new_world(90821)
	day_seconds=731.25
	focus=Vector3(17,0,-24)
	yaw=1.2
	distance=43
	speed=3
	save_game()
	assert(FileAccess.file_exists(save_path))
	save_game()
	assert(FileAccess.file_exists(save_path+".bak"))
	print("PERSISTENCE_WRITE_PASS")
	get_tree().quit()

func persistence_read() -> void:
	save_path="user://persistence_test.cfg"
	load_game()
	assert(current_seed==90821 and is_equal_approx(day_seconds,731.25))
	assert(focus.is_equal_approx(Vector3(17,0,-24)) and is_equal_approx(yaw,1.2) and is_equal_approx(distance,43))
	assert(speed==3 and paused and running and hud.visible)
	var broken:=FileAccess.open(save_path,FileAccess.WRITE)
	broken.store_string("corrupt")
	broken.close()
	new_world(555)
	load_game()
	assert(current_seed==90821 and status.text.begins_with("Backup restored"))
	for suffix in ["",".bak",".tmp"]:
		DirAccess.remove_absolute(save_path+suffix)
	print("PERSISTENCE_READ_PASS")
	get_tree().quit()

func choice(parent: Node,items: Array) -> OptionButton:
	var o:=OptionButton.new()
	for item in items: o.add_item(str(item))
	parent.add_child(o)
	return o

func spin(parent: Node,caption: String,lo: float,hi: float,step: float,val: float) -> SpinBox:
	label(parent,caption,14)
	var s:=SpinBox.new()
	s.min_value=lo
	s.max_value=hi
	s.step=step
	s.value=val
	parent.add_child(s)
	return s

func make_editor() -> void:
	editor_panel=panel_at(8,8,276,690)
	var shell:=VBoxContainer.new()
	editor_panel.add_child(shell)
	editor_status=label(shell,"Click terrain to edit.",14)
	editor_status.custom_minimum_size=Vector2(220,48)
	editor_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	var scroll:=ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(240,565)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	shell.add_child(scroll)
	var v:=VBoxContainer.new()
	v.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	label(v,"MEDIEVAL MAP EDITOR",19)
	editor_seed=LineEdit.new()
	editor_seed.text="42"
	v.add_child(editor_seed)
	map_size_option=choice(v,["256 m","512 m","1024 m"])
	biome_option=choice(v,MapEditor.BIOMES)
	button(v,"Generate new map",generate_editor)
	button(v,"Top-down / 3D",func(): top_view=not top_view; update_camera())
	tool_option=choice(v,["Place","Select","Raise","Lower","Smooth","Flatten"])
	asset_option=choice(v,MapEditor.ASSETS)
	brush_radius=spin(v,"Brush radius (m)",4,40,4,12)
	brush_strength=spin(v,"Brush strength (m)",0.5,6,0.5,1.5)
	asset_rotation=spin(v,"Rotation (degrees)",0,360,15,0)
	asset_scale=spin(v,"Scale",0.25,4,0.25,1)
	button(v,"Apply selected rotation / scale",apply_selected)
	button(v,"Move selected (next click)",func(): tool_option.select(1); editor_status.text="Right-click terrain to move selected.")
	button(v,"Delete selected",delete_selected)
	var row:=HBoxContainer.new()
	v.add_child(row)
	button(row,"Undo",undo_map)
	button(row,"Redo",redo_map)
	button(v,"Save map / Export JSON",func(): map_file.file_mode=FileDialog.FILE_MODE_SAVE_FILE; map_file.current_file="medieval-map.json"; map_file.popup_centered_ratio(0.7))
	button(v,"Load map / Import JSON",func(): map_file.file_mode=FileDialog.FILE_MODE_OPEN_FILE; map_file.popup_centered_ratio(0.7))
	button(v,"Preview as settlement",play_editor)
	button(v,"Return to menu",close_editor)
	map_file=FileDialog.new()
	map_file.access=FileDialog.ACCESS_FILESYSTEM
	map_file.add_filter("*.json","Medieval map")
	map_file.file_selected.connect(map_file_selected)
	ui.add_child(map_file)
	editor_panel.hide()

func open_editor() -> void:
	parked_camera={"focus":focus,"yaw":yaw,"distance":distance}
	running=false
	menu.hide()
	hud.hide()
	settings_panel.hide()
	world.hide()
	editor_active=true
	editor_panel.show()
	if not is_instance_valid(editor_world): generate_editor()
	else: editor_world.show()
	focus=Vector3.ZERO
	distance=100
	update_camera()

func generate_editor() -> void:
	if not editor_seed.text.is_valid_int():
		editor_status.text="Enter an integer seed."
		return
	if is_instance_valid(editor_world): remove_child(editor_world); editor_world.queue_free()
	editor_world=MapEditor.new()
	add_child(editor_world)
	editor_world.configure(editor_seed.text.to_int(),MapEditor.SIZES[map_size_option.selected],MapEditor.BIOMES[biome_option.selected])
	editor_world.build_map()
	editor_world.place_asset("Keep",Vector2(0,-10),0,1)
	editor_world.place_asset("Cottage",Vector2(-12,7),0,1)
	editor_world.place_asset("Farm",Vector2(20,8),0,1)
	undo_maps.clear()
	redo_maps.clear()
	selected_object=-1
	editor_status.text="Generated %s • %d m"%[editor_world.biome,editor_world.map_size]
	focus=Vector3.ZERO
	distance=100
	update_camera()

func close_editor() -> void:
	editor_active=false
	editor_panel.hide()
	editor_world.hide()
	world.show()
	focus=parked_camera.get("focus",Vector3.ZERO)
	yaw=parked_camera.get("yaw",0.65)
	distance=parked_camera.get("distance",72.0)
	update_camera()
	show_menu()

func remember_map() -> void:
	undo_maps.append(editor_world.snapshot())
	if undo_maps.size()>20: undo_maps.pop_front()
	redo_maps.clear()

func undo_map() -> void:
	if undo_maps.is_empty(): return
	redo_maps.append(editor_world.snapshot())
	editor_world.restore(undo_maps.pop_back())
	selected_object=-1
	editor_status.text="Undone"

func redo_map() -> void:
	if redo_maps.is_empty(): return
	undo_maps.append(editor_world.snapshot())
	editor_world.restore(redo_maps.pop_back())
	selected_object=-1
	editor_status.text="Redone"

func apply_selected() -> void:
	if selected_object<0 or selected_object>=editor_world.objects.size(): return
	remember_map()
	editor_world.objects[selected_object].rotation=asset_rotation.value
	editor_world.objects[selected_object].scale=asset_scale.value
	editor_world.rebuild_props()

func delete_selected() -> void:
	if selected_object<0 or selected_object>=editor_world.objects.size(): return
	remember_map()
	editor_world.objects.remove_at(selected_object)
	editor_world.rebuild_props()
	selected_object=-1
	editor_status.text="Object removed"

func editor_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode==KEY_ESCAPE: close_editor()
		elif e.keycode==KEY_TAB: top_view=not top_view; update_camera()
		elif e.keycode==KEY_DELETE: delete_selected()
		elif e.ctrl_pressed and e.keycode==KEY_Z: undo_map()
		elif e.ctrl_pressed and e.keycode==KEY_Y: redo_map()
	if not e is InputEventMouseButton or not e.pressed: return
	if e.button_index==MOUSE_BUTTON_WHEEL_UP or e.button_index==MOUSE_BUTTON_WHEEL_DOWN:
		distance=clampf(distance+(10 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -10),18,editor_world.map_size*1.2)
		update_camera()
		return
	if e.button_index not in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]: return
	var origin:=camera.project_ray_origin(e.position)
	var ray:=camera.project_ray_normal(e.position)
	if absf(ray.y)<0.01: return
	var p:=origin+ray*(-origin.y/ray.y)
	for i in range(4):
		p=origin+ray*((editor_world.height(p.x,p.z)-origin.y)/ray.y)
	var pt:=Vector2(snappedf(p.x,1),snappedf(p.z,1))
	if maxf(absf(pt.x),absf(pt.y))>editor_world.map_size/2.0: return
	var mode:=tool_option.get_item_text(tool_option.selected)
	if mode=="Select":
		if e.button_index==MOUSE_BUTTON_RIGHT and selected_object>=0:
			remember_map()
			editor_world.objects[selected_object].x=pt.x
			editor_world.objects[selected_object].z=pt.y
			editor_world.rebuild_props()
			return
		selected_object=-1
		var closest:=8.0
		for i in editor_world.objects.size():
			var o:Dictionary=editor_world.objects[i]
			var d:=pt.distance_to(Vector2(o.x,o.z))
			if d<closest: closest=d; selected_object=i
		if selected_object>=0:
			var o:Dictionary=editor_world.objects[selected_object]
			asset_rotation.value=o.rotation
			asset_scale.value=o.scale
			editor_status.text="Selected: %s #%d"%[o.kind,selected_object+1]
		else: editor_status.text="No object selected."
	elif e.button_index==MOUSE_BUTTON_LEFT:
		if mode=="Place" and editor_world.objects.size()>=500: return
		remember_map()
		if mode=="Place":
			editor_world.place_asset(asset_option.get_item_text(asset_option.selected),pt,asset_rotation.value,asset_scale.value)
			selected_object=editor_world.objects.size()-1
			editor_status.text="Placed "+asset_option.get_item_text(asset_option.selected)
		else:
			editor_world.sculpt(pt,brush_radius.value,brush_strength.value,mode)
			editor_status.text=mode+" terrain"

func map_file_selected(path: String) -> void:
	if map_file.file_mode==FileDialog.FILE_MODE_SAVE_FILE:
		var f:=FileAccess.open(path,FileAccess.WRITE)
		if f==null: editor_status.text="Could not save file."; return
		f.store_string(JSON.stringify(editor_world.snapshot(),"  "))
		f.close()
		editor_status.text="Map saved: "+path.get_file()
	else:
		if not FileAccess.file_exists(path): return
		var f:=FileAccess.open(path,FileAccess.READ)
		if f==null or f.get_length()>12000000: editor_status.text="Invalid map file."; return
		var data=JSON.parse_string(f.get_as_text())
		f.close()
		if not MapEditor.valid(data): editor_status.text="Invalid or unsupported map."; return
		remember_map()
		editor_world.restore(data)
		editor_seed.text=data.seed
		map_size_option.select(MapEditor.SIZES.find(int(data.size)))
		biome_option.select(MapEditor.BIOMES.find(data.biome))
		selected_object=-1
		editor_status.text="Map imported."

func install_custom_map(data: Dictionary) -> void:
	remove_child(world)
	world.queue_free()
	world=MapEditor.new()
	add_child(world)
	world.configure(str(data.seed).to_int(),int(data.size),data.biome)
	world.build_map()
	world.restore(data)
	reset_construction()
	reset_residents(str(data.seed).to_int())
	reset_economy()
	reset_military()
	custom_map=data.duplicate(true)
	current_seed=str(data.seed).to_int()

func play_editor() -> void:
	var data:Dictionary=editor_world.snapshot()
	close_editor()
	new_world(str(data.seed).to_int())
	install_custom_map(data)
	resume()
	feedback("Custom map preview • Save settlement to keep it",true)

func map_test() -> void:
	open_editor()
	assert(editor_active and MapEditor.valid(editor_world.snapshot()))
	var old:float=editor_world.height(0,0)
	remember_map()
	editor_world.sculpt(Vector2.ZERO,12,3,"Raise")
	assert(editor_world.height(0,0)>old+2)
	undo_map()
	assert(is_equal_approx(editor_world.height(0,0),old))
	redo_map()
	assert(editor_world.height(0,0)>old+2)
	editor_world.place_asset("Tower",Vector2(30,30),90,1.5)
	var snap:Dictionary=editor_world.snapshot()
	var parsed=JSON.parse_string(JSON.stringify(snap))
	assert(MapEditor.valid(parsed))
	play_editor()
	assert(custom_map.objects.size()==4)
	save_path="user://map_test.cfg"
	save_game()
	new_world(42)
	load_game()
	assert(custom_map.objects.size()==4 and world.height(0,0)>old+2)
	for suffix in ["",".bak",".tmp"]: DirAccess.remove_absolute(save_path+suffix)
	var probe=MapEditor.new()
	add_child(probe)
	probe.configure(99,512,"Highlands")
	probe.build_map()
	for i in MapEditor.ASSETS.size(): probe.place_asset(MapEditor.ASSETS[i],Vector2(i*8-60,40),15,1)
	assert(MapEditor.valid(probe.snapshot()) and probe.props.get_child_count()==MapEditor.ASSETS.size())
	probe.configure(99,1024,"Coastal")
	probe.rebuild()
	assert(probe.terrain_node.mesh.get_surface_count()==1)
	probe.queue_free()
	print("MAP_EDITOR_PASS")
	get_tree().quit()

func reset_construction() -> void:
	if is_instance_valid(construction): construction.queue_free()
	construction=Construction.new()
	world.add_child(construction)
	construction.setup(world)
	if is_instance_valid(construction_resources): refresh_construction("Ready")

func make_construction() -> void:
	construction_panel=panel_at(950,90,320,520)
	var v:=VBoxContainer.new()
	construction_panel.add_child(v)
	label(v,"CASTLE CONSTRUCTION",20)
	construction_resources=label(v,"",16)
	label(v,"Part",14)
	part_picker=choice(v,Construction.PIECES)
	part_picker.item_selected.connect(func(_i): refresh_construction("Cost: %d wood / %d stone"%Construction.COSTS[part_picker.get_item_text(part_picker.selected)]))
	label(v,"Floor / story",14)
	level_picker=choice(v,["Ground","Second","Third","Fourth"])
	label(v,"Wall side / stair direction",14)
	side_picker=choice(v,["North","East","South","West"])
	label(v,"Action",14)
	build_action=choice(v,["Build","Remove","Assign room"])
	label(v,"Room purpose",14)
	room_picker=choice(v,Construction.ROOMS)
	button(v,"Show selected floor and below",func(): construction.shown_floor=level_picker.selected; construction.rebuild())
	button(v,"Show all floors",func(): construction.shown_floor=4; construction.rebuild())
	button(v,"Close construction",toggle_construction)
	construction_status=label(v,"Click a grid cell to build.",14)
	construction_status.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	construction_panel.hide()

func toggle_construction() -> void:
	if not running:return
	military_panel.hide();rally_pending=false
	if direct_mode: end_direct()
	economy_panel.hide()
	resident_panel.hide()
	building=not building
	construction_panel.visible=building
	refresh_construction("Click terrain to build on a 4 m grid.")

func refresh_construction(message:String) -> void:
	construction_resources.text="Wood %d  |  Stone %d  |  Gold %d"%[construction.wood,construction.stone,construction.gold]
	construction_status.text=message

func construction_click(screen:Vector2) -> void:
	var origin:=camera.project_ray_origin(screen)
	var ray:=camera.project_ray_normal(screen)
	if absf(ray.y)<0.01:return
	var elevation:float=level_picker.selected*Construction.STORY
	var p:=origin+ray*((elevation-origin.y)/ray.y)
	for i in 4:p=origin+ray*((world.height(p.x,p.z)+elevation-origin.y)/ray.y)
	var x:=roundi(p.x/Construction.STEP)
	var z:=roundi(p.z/Construction.STEP)
	var kind:=part_picker.get_item_text(part_picker.selected)
	var error:String
	match build_action.selected:
		0:error=construction.build_piece(kind,x,z,level_picker.selected,side_picker.selected)
		1:error=construction.remove_piece(x,z,level_picker.selected,kind,side_picker.selected)
		_:error=construction.assign_room(x,z,level_picker.selected,room_picker.get_item_text(room_picker.selected))
	refresh_construction("Completed at %d, %d"%[x,z] if error.is_empty() else error)

func construction_test() -> void:
	new_world(42)
	resume()
	toggle_construction()
	assert(building and construction_panel.visible)
	assert(construction.build_piece("Stone wall",10,10,0,0)!="")
	assert(construction.build_piece("Wood floor",10,10,0,0)=="")
	for side in 4: assert(construction.build_piece("Wood wall" if side!=2 else "Doorway",10,10,0,side)=="")
	assert(construction.enclosed(10,10,0))
	assert(construction.assign_room(10,10,0,"Bedroom")=="")
	assert(construction.build_piece("Wood floor",10,10,1,0)=="")
	assert(construction.build_piece("Stairs",10,10,0,0)=="")
	assert(construction.remove_piece(10,10,0,"Wood floor",0)!="")
	var data:Dictionary=construction.snapshot()
	save_path="user://construction_test.cfg"
	save_game()
	new_world(123)
	load_game()
	assert(construction.snapshot()==data)
	assert(construction.remove_piece(10,10,0,"Wood wall",0)=="")
	assert(construction.rooms.is_empty())
	for suffix in ["",".bak",".tmp"]:DirAccess.remove_absolute(save_path+suffix)
	print("CONSTRUCTION_PASS")
	get_tree().quit()

func reset_residents(seed_value:int)->void:
	direct_mode=false
	if is_instance_valid(residents):residents.queue_free()
	residents=Residents.new()
	world.add_child(residents)
	residents.setup(world,seed_value)
	if is_instance_valid(resident_picker):refresh_resident_picker()

func make_residents()->void:
	resident_panel=panel_at(940,80,330,630)
	var scroll:=ScrollContainer.new();scroll.custom_minimum_size=Vector2(280,575);scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	resident_panel.add_child(scroll)
	var v:=VBoxContainer.new();v.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(v)
	label(v,"RESIDENTS / CHARACTER",19)
	resident_picker=choice(v,[])
	resident_picker.item_selected.connect(func(_i):show_resident())
	label(v,"Name",14);resident_name=LineEdit.new();resident_name.max_length=40;v.add_child(resident_name)
	label(v,"Profession",14);role_picker=choice(v,Residents.ROLES)
	label(v,"Clothing / armor",14);outfit_picker=choice(v,Residents.OUTFITS)
	label(v,"Hair / hood",14);hair_picker=choice(v,Residents.HAIR)
	label(v,"Clothing color",14);color_picker=choice(v,["Blue","Red","Ochre","Green","Purple","Linen"])
	label(v,"Skin tone",14);skin_picker=choice(v,["Light","Medium","Dark"])
	height_picker=spin(v,"Height",.8,1.2,.05,1)
	width_picker=spin(v,"Body width",.8,1.25,.05,1)
	label(v,"Personality",14);personality_picker=choice(v,Residents.PERSONALITIES)
	label(v,"Assignment",14);job_picker=choice(v,["Automatic","Hold","Patrol","Rest","Work"])
	resident_stats=label(v,"",14)
	button(v,"Apply profile",apply_resident)
	button(v,"Control selected (C)",start_direct)
	button(v,"Focus selected",func(): focus=residents.actors[resident_picker.selected].position;distance=25;update_camera())
	button(v,"Close",toggle_residents)
	resident_panel.hide()

func refresh_resident_picker()->void:
	var previous:=maxi(0,resident_picker.selected)
	resident_picker.clear()
	for p in residents.profiles:resident_picker.add_item(p.name+" • "+p.role+(" (fallen)" if p.health<=0 else ""))
	resident_picker.select(mini(previous,residents.profiles.size()-1))
	show_resident()

func show_resident()->void:
	if not is_instance_valid(residents) or resident_picker.selected<0:return
	var p:Dictionary=residents.profiles[resident_picker.selected]
	resident_name.text=p.name
	role_picker.select(Residents.ROLES.find(p.role));outfit_picker.select(Residents.OUTFITS.find(p.outfit));hair_picker.select(Residents.HAIR.find(p.hair));color_picker.select(Residents.COLORS.find(p.color));skin_picker.select(p.skin)
	height_picker.value=p.height;width_picker.value=p.width
	personality_picker.select(Residents.PERSONALITIES.find(p.personality))
	job_picker.select(["Automatic","Hold","Patrol","Rest","Work"].find(p.job))
	refresh_resident_stats()

func refresh_resident_stats()->void:
	if resident_picker.selected<0:return
	var p:Dictionary=residents.profiles[resident_picker.selected]
	resident_stats.text="Health %.0f • Energy %.0f
Food %.0f • Morale %.0f"%[p.health,p.energy,p.hunger,p.morale]

func apply_resident()->void:
	var i:=resident_picker.selected
	if i<0:return
	var p:Dictionary=residents.profiles[i]
	if p.health<=0:return
	if not resident_name.text.strip_edges().is_empty():p.name=resident_name.text.strip_edges()
	var chosen_role:String=Residents.ROLES[role_picker.selected]
	if chosen_role in Military.CLASSES and chosen_role!=p.role:
		var err:String=military.train(i,chosen_role)
		if not err.is_empty():feedback(err,false);return
	p.role=chosen_role;p.outfit=Residents.OUTFITS[outfit_picker.selected];p.hair=Residents.HAIR[hair_picker.selected];p.color=Residents.COLORS[color_picker.selected];p.skin=skin_picker.selected
	p.height=height_picker.value;p.width=width_picker.value;p.personality=Residents.PERSONALITIES[personality_picker.selected];p.job=job_picker.get_item_text(job_picker.selected)
	residents.update_model(i);refresh_resident_picker()
	feedback("Character profile updated",true)

func toggle_residents()->void:
	if not running:return
	military_panel.hide();rally_pending=false
	if direct_mode:end_direct()
	economy_panel.hide()
	building=false;construction_panel.hide()
	resident_panel.visible=not resident_panel.visible
	if resident_panel.visible:refresh_resident_picker()

func start_direct()->void:
	if not running or direct_mode:return
	var i:=maxi(0,resident_picker.selected)
	if residents.profiles[i].health<=0:feedback("This resident has fallen.",false);return
	military_panel.hide();rally_pending=false
	direct_camera={"focus":focus,"yaw":yaw,"distance":distance}
	residents.controlled=i;direct_mode=true
	economy_panel.hide();resident_panel.hide();building=false;construction_panel.hide()
	feedback("Direct control: "+residents.profiles[i].name+" • WASD move, Q/E rotate, F attack, C return",true)
	update_camera()

func end_direct()->void:
	direct_mode=false
	if is_instance_valid(residents):residents.controlled=-1
	focus=direct_camera.get("focus",focus);yaw=direct_camera.get("yaw",yaw);distance=direct_camera.get("distance",distance)
	update_camera()

func resident_test()->void:
	new_world(42)
	resume()
	toggle_residents()
	assert(resident_panel.visible and residents.profiles.size()==10)
	resident_picker.select(1);show_resident()
	resident_name.text="Test Guard";outfit_picker.select(4);job_picker.select(1);apply_resident()
	assert(residents.profiles[1].name=="Test Guard" and residents.profiles[1].outfit=="Plate armor")
	start_direct()
	assert(direct_mode and residents.controlled==1)
	paused=true
	await get_tree().physics_frame
	var before_pos: Vector3=residents.actors[1].position
	residents.tick(.2,Vector2(1,0),false)
	assert(residents.actors[1].position.distance_to(before_pos)>.1)
	end_direct()
	assert(not direct_mode and residents.controlled==-1)
	var data:Dictionary=residents.snapshot()
	assert(Residents.valid(data))
	save_path="user://resident_test.cfg";save_game();new_world(123);load_game()
	assert(residents.profiles.size()==data.profiles.size())
	for i in residents.profiles.size():
		for k in data.profiles[i]:
			var before=data.profiles[i][k]
			var after=residents.profiles[i][k]
			if before is float: assert(is_equal_approx(before,float(after)))
			else: assert(before==after)
	for suffix in ["",".bak",".tmp"]:DirAccess.remove_absolute(save_path+suffix)
	print("RESIDENTS_PASS")
	get_tree().quit()

func reset_economy()->void:
	economy=Economy.new()
	economy.setup(construction,residents)
	if is_instance_valid(economy_panel):economy_panel.hide()

func make_economy()->void:
	economy_panel=panel_at(930,80,340,600)
	var scroll:=ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(310,560)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	economy_panel.add_child(scroll)
	var v:=VBoxContainer.new()
	v.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	scroll.add_child(v)
	label(v,"SETTLEMENT ECONOMY",20)
	economy_stats=label(v,"",16)
	label(v,"Food ration per resident / cycle",14)
	ration_picker=choice(v,Economy.RATIONS)
	ration_picker.item_selected.connect(func(i):economy.ration=i)
	button(v,"Recruit resident (20 gold / 10 food)",func():
		var err:String=economy.recruit()
		economy_notice.text=err if not err.is_empty() else "New worker joined the settlement."
		refresh_resident_picker();refresh_economy())
	button(v,"Assign professions (People)",toggle_residents)
	economy_notice=label(v,"Production runs every 10 simulated seconds.",14)
	economy_notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	button(v,"Close",toggle_economy)
	economy_panel.hide()

func toggle_economy()->void:
	if not running:return
	military_panel.hide();rally_pending=false
	if direct_mode:end_direct()
	building=false;construction_panel.hide();resident_panel.hide()
	economy_panel.visible=not economy_panel.visible
	if economy_panel.visible:
		ration_picker.select(economy.ration)
		refresh_economy()

func refresh_economy()->void:
	var lines:Array[String]=["Population: %d / %d"%[economy.living(),economy.housing()],"Morale: %.0f%%  |  Cycle: %d"%[economy.morale(),economy.cycles],"Storage per resource: %d"%economy.capacity(),""]
	for k in ["wood","stone","gold","food","grain","ore","iron","cloth","leather","tools","research"]:
		var change:int=economy.report.get(k,0)
		lines.append("%s: %d  (%+d)"%[k.capitalize(),economy.amount(k),change])
	lines.append("Next cycle: %.0f s"%(Economy.INTERVAL-economy.elapsed))
	economy_stats.text="\n".join(lines)

func economy_test()->void:
	new_world(42)
	resume()
	paused=true
	toggle_economy()
	assert(economy_panel.visible)
	residents.profiles[3].role="Farmer"
	residents.profiles[4].role="Lumberjack"
	residents.profiles[5].role="Miner"
	residents.profiles[6].role="Cook"
	residents.profiles[7].role="Blacksmith"
	residents.profiles[8].role="Scholar"
	var before:int=construction.wood
	economy.advance(9.0)
	assert(construction.wood==before and economy.cycles==0)
	economy.advance(1.0)
	assert(construction.wood>before and economy.stock.research>0 and economy.stock.tools>0)
	assert(economy.recruit()=="" and residents.profiles.size()==11)
	assert(economy.recruit()=="" and residents.profiles.size()==12)
	assert(economy.recruit()!="")
	var cap:int=economy.capacity()
	economy.stock.cloth=cap-1
	assert(economy.produce("cloth",5)==1 and economy.stock.cloth==cap)
	var old_wood:int=construction.wood
	assert(construction.build_piece("Wood floor",20,20,0,0)=="")
	assert(economy.amount("wood")==old_wood-6)
	for side in 4:assert(construction.build_piece("Wood wall",20,20,0,side)=="")
	assert(construction.assign_room(20,20,0,"Bedroom")=="")
	assert(construction.build_piece("Bed",20,20,0,0)=="")
	assert(economy.housing()==14)
	economy.stock.food=0
	for p in residents.profiles:p.job="Hold"
	var morale_before:float=economy.morale()
	economy.advance(10.0)
	assert(economy.morale()<morale_before and economy.stock.food==0)
	economy.ration=2
	economy.advance(3.0)
	var data:Dictionary=economy.snapshot()
	var wood:int=construction.wood
	save_path="user://economy_test.cfg";save_game();new_world(123);load_game()
	assert(economy.snapshot()==data and construction.wood==wood and residents.profiles.size()==12)
	for suffix in ["",".bak",".tmp"]:DirAccess.remove_absolute(save_path+suffix)
	print("ECONOMY_PASS")
	get_tree().quit()

func reset_military()->void:
	military=Military.new()
	world.add_child(military)
	military.setup(world,residents,economy)
	military_panel.hide();rally_pending=false
	training_picker.clear();military_picker.clear()

func make_military()->void:
	military_panel=panel_at(900,80,370,600)
	var scroll:=ScrollContainer.new()
	scroll.custom_minimum_size=Vector2(310,560)
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
	military_panel.add_child(scroll)
	var v:=VBoxContainer.new();v.size_flags_horizontal=Control.SIZE_EXPAND_FILL;scroll.add_child(v)
	label(v,"MILITARY / DEFENSE",20)
	military_stats=label(v,"",15)
	label(v,"TRAINING",16)
	label(v,"Choose a living resident",14)
	training_picker=choice(v,[])
	class_picker=choice(v,Military.CLASSES)
	training_cost=label(v,"",14)
	training_cost.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	training_picker.item_selected.connect(func(_i):refresh_training())
	class_picker.item_selected.connect(func(_i):refresh_training())
	training_button=button(v,"Train selected resident",train_selected)
	military_notice=label(v,"Select a resident and class.",14)
	military_notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	starter_button=button(v,"Claim starter equipment (once)",claim_training_kit)
	label(v,"40 gold / 10 wood / 6 iron / 4 cloth",13)
	label(v,"COMMANDS",16)
	military_picker=choice(v,[])
	button(v,"Defend settlement",func():military.order(military_selection(),"Defend",Vector2(0,18));military_notice.text="Defend order issued.")
	button(v,"Hold position",func():military.order(military_selection(),"Hold",Vector2.ZERO);military_notice.text="Hold order issued.")
	button(v,"Rally to map location",func():rally_pending=true;military_notice.text="Click dry terrain to issue rally order.")
	auto_raid_check=CheckButton.new();auto_raid_check.text="Automatic raids";v.add_child(auto_raid_check)
	auto_raid_check.toggled.connect(func(on):military.auto_raids=on)
	button(v,"Start test raid",func():military_notice.text="Raid started." if military.spawn_raid() else "Raid already active.")
	button(v,"Close",toggle_military)
	military_panel.hide()

func military_selection()->Array:
	if military_picker.selected<=0:return military.soldiers()
	return [military_picker.get_selected_id()]

func refresh_military_picker()->void:
	var previous_id:=military_picker.get_selected_id() if military_picker.selected>=0 else -1
	var previous_trainee:=training_picker.get_selected_id() if training_picker.selected>=0 else -1
	military_picker.clear();military_picker.add_item("All soldiers",999)
	training_picker.clear()
	var selected_training:=-1
	var first_civilian:=-1
	var selected_command:=0
	for i in residents.profiles.size():
		var p:Dictionary=residents.profiles[i]
		if p.health<=0:continue
		if p.role in Military.ROLES:
			military_picker.add_item(p.name+" / "+p.role,i)
			if i==previous_id:selected_command=military_picker.item_count-1
		if p.role=="Ruler":continue
		training_picker.add_item(p.name+" / "+p.role,i)
		if i==previous_trainee:selected_training=training_picker.item_count-1
		if first_civilian<0 and p.role not in Military.ROLES:first_civilian=training_picker.item_count-1
	military_picker.select(selected_command)
	if training_picker.item_count>0:
		training_picker.select(selected_training if selected_training>=0 else maxi(0,first_civilian))
	refresh_training()

func refresh_training()->void:
	if not is_instance_valid(military) or not is_instance_valid(training_cost):return
	var role:String=Military.CLASSES[class_picker.selected]
	var costs:Array[String]=[]
	for k in Military.COSTS[role]:
		costs.append("%s: %d required / %d available"%[k.capitalize(),Military.COSTS[role][k],economy.amount(k)])
	var i:=training_picker.get_selected_id() if training_picker.selected>=0 else -1
	var err:String=military.training_error(i,role)
	costs.append("Ready to train." if err.is_empty() else err)
	training_cost.text="\n".join(costs)
	training_button.disabled=training_picker.selected<0
	starter_button.disabled=military.starter_claimed
	starter_button.text="Starter equipment claimed" if military.starter_claimed else "Claim starter equipment (once)"

func claim_training_kit()->void:
	var err:String=military.claim_starter()
	military_notice.text="Starter equipment received." if err.is_empty() else err
	refresh_training()

func train_selected()->void:
	var i:=training_picker.get_selected_id() if training_picker.selected>=0 else -1
	var role:String=Military.CLASSES[class_picker.selected]
	var err:String=military.train(i,role)
	military_notice.text=residents.profiles[i].name+" trained as "+role+"." if err.is_empty() else err
	feedback(military_notice.text,err.is_empty())
	refresh_military_picker();refresh_resident_picker()

func refresh_military_stats()->void:
	military_stats.text="Soldiers: %d  |  Fallen: %d\nRaid: %d  |  Enemies: %d\nDefeated: %d  |  Next: %.0f s\n%s"%[military.soldiers().size(),residents.profiles.size()-economy.living(),military.raids,military.enemies.size(),military.defeated,military.next_raid,military.message]
	military_stats.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART

func toggle_military()->void:
	if not running:return
	if direct_mode:end_direct()
	economy_panel.hide();resident_panel.hide();construction_panel.hide();building=false;rally_pending=false
	military_panel.visible=not military_panel.visible
	if military_panel.visible:
		refresh_military_picker();auto_raid_check.set_pressed_no_signal(military.auto_raids);refresh_military_stats()

func strategy_point(screen:Vector2)->Vector2:
	var origin:=camera.project_ray_origin(screen)
	var ray:=camera.project_ray_normal(screen)
	if absf(ray.y)<.001:return Vector2.INF
	var t:=-origin.y/ray.y
	for _i in 5:
		var p:=origin+ray*t
		t=(world.height(p.x,p.z)-origin.y)/ray.y
	var hit:=origin+ray*t
	var point:=Vector2(hit.x,hit.z)
	var bound:float=float(custom_map.get("size",256))/2-2
	if t<0 or absf(point.x)>bound or absf(point.y)>bound or not military.dry(point):return Vector2.INF
	return point

func military_test()->void:
	new_world(42);resume();paused=true
	toggle_military();assert(military_panel.visible)
	assert(training_picker.get_selected_id()==3)
	var old_gold:int=construction.gold
	class_picker.select(0);training_button.pressed.emit()
	assert(residents.profiles[3].role=="Worker" and construction.gold==old_gold)
	assert("Not enough iron" in military_notice.text)
	starter_button.pressed.emit()
	assert(military.starter_claimed and economy.stock.iron==6 and construction.gold==old_gold+40)
	starter_button.pressed.emit()
	assert(economy.stock.iron==6 and construction.gold==old_gold+40)
	for entry in [[3,2],[4,0],[5,1]]:
		for j in training_picker.item_count:
			if training_picker.get_item_id(j)==entry[0]:training_picker.select(j)
		class_picker.select(entry[1]);training_button.pressed.emit()
		assert(residents.profiles[entry[0]].role==Military.CLASSES[entry[1]])
	assert(construction.gold==old_gold+40-39 and economy.stock.iron==3)
	assert(military_picker.item_count==6)
	assert(military_selection().size()==5)
	military_picker.select(1);assert(military_selection()==[1]);military_picker.select(0)
	military.order(military.soldiers(),"Hold",Vector2.ZERO)
	assert(military.orders.size()==5)
	assert(military.spawn_raid() and military.enemies.size()==3)
	assert(not military.spawn_raid())
	await get_tree().physics_frame
	var a:Node3D=residents.actors[3]
	var target:Node3D=military.actors[0]
	target.position=a.position+Vector3(1,0,0)
	military.enemies[0].x=target.position.x;military.enemies[0].z=target.position.z
	assert(military.strike(3,0))
	assert(military.enemies[0].health==52.0)
	assert(not military.strike(3,0))
	residents.profiles[6].health=0.0
	economy.cycle()
	assert(residents.profiles[6].health==0.0)
	var data:Dictionary=military.snapshot()
	assert(Military.valid(data))
	save_path="user://military_test.cfg";save_game();new_world(123);load_game()
	var restored:Dictionary=military.snapshot()
	for k in data:
		if k!="enemies":assert(restored[k]==data[k])
	for i in data.enemies.size():
		for k in data.enemies[i]:assert(is_equal_approx(float(restored.enemies[i][k]),float(data.enemies[i][k])))
	assert(residents.profiles[6].health==0.0)
	assert(military.starter_claimed and military.claim_starter()!="")
	assert(military.enemies.size()==3)
	military.enemies[0].health=1.0
	military.cooldowns.clear()
	residents.controlled=3
	assert(military.direct_attack()=="Attack landed.")
	assert(military.defeated==1 and military.enemies.size()==2)
	residents.controlled=-1
	# Enemy attack verifies armor mitigation, actual casualty, and automatic raid countdown.
	await get_tree().physics_frame
	for p in residents.profiles:p.job="Rest"
	var victim:Node3D=residents.actors[4]
	victim.position=Vector3(0,world.height(0,15),15)
	military.actors[0].position=victim.position+Vector3(.6,0,0)
	military.enemies[0].cooldown=0.0
	var hp:float=residents.profiles[4].health
	military.tick(.1)
	assert(is_equal_approx(residents.profiles[4].health,hp-7.2))
	residents.profiles[4].health=1.0
	military.enemies[0].cooldown=0.0
	military.tick(.1)
	assert(residents.profiles[4].health==0 and not victim.visible)
	new_world(42);paused=true
	await get_tree().physics_frame
	military.next_raid=.1;military.tick(.2)
	assert(military.raids==1 and military.enemies.size()==3)
	for suffix in ["",".bak",".tmp"]:DirAccess.remove_absolute(save_path+suffix)
	print("MILITARY_PASS")
	get_tree().quit()
