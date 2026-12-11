extends Node3D

const Settlement = preload("res://systems/settlement.gd")
const SETTINGS = "user://settings.cfg"
const SAVE = "user://settlement.cfg"
var world: Node3D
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
	menu=panel_at(28,65,410,490)
	var v:=VBoxContainer.new()
	v.add_theme_constant_override("separation",12)
	menu.add_child(v)
	label(v,"STRONGHOLD",38)
	label(v,"ARCHITECT 3D",30)
	label(v,"FOUNDATION ALPHA  •  v0.01.1",14)
	label(v,"Establish your medieval settlement.",17)
	label(v,"World seed",16)
	seed_input=LineEdit.new()
	seed_input.text="42"
	seed_input.placeholder_text="Integer seed"
	v.add_child(seed_input)
	button(v,"New settlement",start_from_seed)
	button(v,"Resume current settlement",resume)
	load_button=button(v,"Load saved settlement",load_game)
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
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
	world=Settlement.new()
	add_child(world)
	world.build(value)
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
	snapshot.set_value("settlement","version",2)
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
	if snapshot.load(path)!=OK or snapshot.get_value("settlement","version",0) not in [1,2]: return false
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
	running=false
	hud.hide()
	settings_panel.hide()
	menu.show()
	load_button.disabled=not FileAccess.file_exists(save_path) and not FileAccess.file_exists(save_path+".bak")

func update_camera() -> void:
	camera.position=focus+Vector3(sin(yaw)*distance*0.75,distance*0.80,cos(yaw)*distance*0.75)
	camera.look_at(focus)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_ESCAPE:
		if settings_panel.visible: settings_panel.hide(); menu.show()
		elif running: show_menu()
		else: resume()
	if not running: return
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
	if not running: return
	var dir:=Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W): dir.z-=1
	if Input.is_physical_key_pressed(KEY_S): dir.z+=1
	if Input.is_physical_key_pressed(KEY_A): dir.x-=1
	if Input.is_physical_key_pressed(KEY_D): dir.x+=1
	if Input.is_physical_key_pressed(KEY_Q): yaw+=delta
	if Input.is_physical_key_pressed(KEY_E): yaw-=delta
	focus+=dir.normalized().rotated(Vector3.UP,yaw)*delta*distance*0.6
	focus.x=clampf(focus.x,-120,120)
	focus.z=clampf(focus.z,-120,120)
	update_camera()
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
