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
	menu=panel_at(28,110,410,490)
	var v:=VBoxContainer.new()
	v.add_theme_constant_override("separation",12)
	menu.add_child(v)
	label(v,"STRONGHOLD",38)
	label(v,"ARCHITECT 3D",30)
	label(v,"FOUNDATION ALPHA  •  v0.01",14)
	label(v,"Establish your medieval settlement.",17)
	label(v,"World seed",16)
	seed_input=LineEdit.new()
	seed_input.text="42"
	seed_input.placeholder_text="Integer seed"
	v.add_child(seed_input)
	button(v,"New settlement",start_from_seed)
	button(v,"Resume current settlement",resume)
	button(v,"Load saved settlement",load_game)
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
	var bottom:=panel_at(14,605,600,80)
	bottom.reparent(hud)
	var v:=VBoxContainer.new()
	bottom.add_child(v)
	label(v,"WASD pan   •   Q/E rotate   •   Scroll zoom   •   Esc menu",15)
	var controls:=HBoxContainer.new()
	v.add_child(controls)
	button(controls,"Pause / Resume",func(): paused=not paused)
	for s in [1,2,3]:
		button(controls,"%dx"%s,func(): speed=s; paused=false)
	button(controls,"Save",save_game)
	button(controls,"Center camera",func(): focus=Vector3.ZERO; distance=72; yaw=0.65; update_camera())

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

func save_game() -> void:
	var snapshot:=ConfigFile.new()
	snapshot.set_value("settlement","version",1)
	snapshot.set_value("settlement","seed",current_seed)
	snapshot.set_value("settlement","day_seconds",day_seconds)
	snapshot.set_value("camera","focus",focus)
	snapshot.set_value("camera","yaw",yaw)
	snapshot.set_value("camera","distance",distance)
	if snapshot.save(SAVE)==OK:
		status.text="Settlement saved locally."
	else:
		status.text="Save failed."
		
func load_game() -> void:
	var snapshot:=ConfigFile.new()
	if snapshot.load(SAVE)!=OK or snapshot.get_value("settlement","version",0)!=1:
		status.text="No compatible local save found."
		return
	var saved_seed= snapshot.get_value("settlement","seed",42)
	var saved_seconds= snapshot.get_value("settlement","day_seconds",200.0)
	if not saved_seed is int or not (saved_seconds is float or saved_seconds is int) or saved_seconds<0:
		status.text="Invalid save."
		return
	new_world(saved_seed)
	day_seconds=saved_seconds
	var saved_focus= snapshot.get_value("camera","focus",Vector3.ZERO)
	if saved_focus is Vector3 and saved_focus.is_finite(): focus=saved_focus
	yaw=float(snapshot.get_value("camera","yaw",0.65))
	distance=clampf(float(snapshot.get_value("camera","distance",72)),18,155)
	seed_input.text=str(current_seed)
	update_camera()
	resume()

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
	var day:=int(day_seconds/600)+1
	var minutes:=int(fmod(day_seconds,600)*2.4)
	clock_label.text="Day %d  •  %02d:%02d%s"%[day,minutes/60,minutes%60," (paused)" if paused else ""]

func smoke_test() -> void:
	assert(is_instance_valid(world))
	assert(world.get_node_or_null("Resident_09")!=null)
	assert(world.get_child_count()>300)
	new_world(123)
	assert(current_seed==123)
	var test_path:="user://settlement.cfg"
	# Preserve any existing save during the smoke test.
	var backup:=FileAccess.get_file_as_bytes(test_path) if FileAccess.file_exists(test_path) else PackedByteArray()
	var existed:=FileAccess.file_exists(test_path)
	day_seconds=321.0
	save_game()
	new_world(777)
	load_game()
	assert(current_seed==123 and is_equal_approx(day_seconds,321.0))
	if existed:
		var backup_file:=FileAccess.open(test_path,FileAccess.WRITE)
		backup_file.store_buffer(backup)
		backup_file.close()
	else:
		DirAccess.remove_absolute(test_path)
	resume()
	assert(hud.visible and not menu.visible)
	show_menu()
	assert(menu.visible and not hud.visible)
	open_settings()
	assert(settings_panel.visible)
	print("PHASE1_SMOKE_PASS")
	get_tree().quit()
