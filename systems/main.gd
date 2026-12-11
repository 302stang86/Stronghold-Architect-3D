extends Node3D

const Construction = preload("res://systems/construction.gd")
const MapEditor = preload("res://systems/medieval_map.gd")
const Settlement = preload("res://systems/settlement.gd")
const SETTINGS = "user://settings.cfg"
const SAVE = "user://settlement.cfg"
var world: Node3D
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
	label(v,"FOUNDATION ALPHA  •  v0.20",14)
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
	var top:=panel_at(14,14,600,55)
	top.reparent(hud)
	var row:=HBoxContainer.new()
	row.add_theme_constant_override("separation",16)
	top.add_child(row)
	label(row,"STRONGHOLD  /  FOUNDATION",17)
	clock_label=label(row,"Day 1  •  08:00",17)
	button(row,"Build (B)",toggle_construction)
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
	snapshot.set_value("settlement","version",4)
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
	if snapshot.get_value("settlement","version")==4:
		construction.restore(snapshot.get_value("settlement","construction"))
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
	if snapshot.load(path)!=OK or snapshot.get_value("settlement","version",0) not in [1,2,3,4]: return false
	if snapshot.get_value("settlement","version")==4 and not Construction.valid(snapshot.get_value("settlement","construction",null)): return false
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
	building=false
	construction_panel.hide()
	running=false
	hud.hide()
	settings_panel.hide()
	menu.show()
	load_button.disabled=not FileAccess.file_exists(save_path) and not FileAccess.file_exists(save_path+".bak")

func update_camera() -> void:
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
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_B:
		toggle_construction()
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
	var dir:=Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W): dir.z-=1
	if Input.is_physical_key_pressed(KEY_S): dir.z+=1
	if Input.is_physical_key_pressed(KEY_A): dir.x-=1
	if Input.is_physical_key_pressed(KEY_D): dir.x+=1
	if Input.is_physical_key_pressed(KEY_Q): yaw+=delta
	if Input.is_physical_key_pressed(KEY_E): yaw-=delta
	focus+=dir.normalized().rotated(Vector3.UP,0.0 if editor_active and top_view else yaw)*delta*distance*0.6
	var limit: float = editor_world.map_size/2.0 if editor_active else float(custom_map.get("size",256))/2.0
	focus.x=clampf(focus.x,-limit,limit)
	focus.z=clampf(focus.z,-limit,limit)
	update_camera()
	if editor_active: return
	if not paused: day_seconds+=delta*speed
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
	if editor_world.biome=="Riverlands": editor_world.place_asset("River",Vector2(45,0),0,3)
	if editor_world.biome=="Coastal": editor_world.place_asset("Pond",Vector2(65,0),0,4)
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
