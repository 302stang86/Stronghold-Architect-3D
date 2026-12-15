extends "res://systems/main.gd"

const WORLD_SIZE := 2048

func make_menu() -> void:
	super.make_menu()
	for entry in menu.find_children("*","Button",true,false):
		if entry.text=="New frontier settlement":
			entry.text = "Frontier sandbox · New settlement"
			entry.tooltip_text = "Starts a separate strategy settlement with a seed, residents, fog of war and rival strongholds."
			break

func make_editor() -> void:
	super.make_editor()
	# Keep the internal selection for importing existing maps.
	map_size_option.add_item("2048 m")
	map_size_option.hide()
	var controls := map_size_option.get_parent()
	var size_label := Label.new()
	size_label.text = "New map  ·  2,048 × 2,048 m"
	controls.add_child(size_label)
	controls.move_child(size_label,map_size_option.get_index())

func generate_editor() -> void:
	map_size_option.select(MapEditor.SIZES.find(WORLD_SIZE))
	super.generate_editor()
	if is_instance_valid(editor_world) and editor_world.map_size==WORLD_SIZE:
		frame_editor_world()

func open_editor() -> void:
	super.open_editor()
	if is_instance_valid(editor_world) and editor_world.map_size==WORLD_SIZE:
		frame_editor_world()

func frame_editor_world() -> void:
	var size := get_viewport().get_visible_rect().size
	distance = minf(WORLD_SIZE*1.2, WORLD_SIZE*1.08*maxf(1.0,size.y/maxf(size.x-292,1.0)))
	update_camera()

func update_camera() -> void:
	super.update_camera()
	if editor_active and is_instance_valid(editor_world) and editor_world.map_size==WORLD_SIZE:
		camera.far = 4500.0
		if top_view:
			camera.position.y = maxf(camera.position.y, distance*0.58)
