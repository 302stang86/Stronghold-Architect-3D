extends SceneTree
const Act = preload("res://systems/horizon_act_one.gd")
const Wild = preload("res://systems/horizon_wildlife.gd")
const Journal = preload("res://systems/horizon_journal.gd")
const Main = preload("res://scenes/main.tscn")
const MapEditor = preload("res://systems/medieval_map.gd")
const Campaign = preload("res://scenes/shattered_horizon.tscn")
var failure := false

func _initialize() -> void:
	create_timer(75).timeout.connect(func(): quit(1))
	call_deferred("run")

func verify(value: bool, detail: String) -> void:
	if not value:
		failure = true
		push_error("Wildlife test: "+detail)

func run() -> void:
	verify(str(ProjectSettings.get_setting("application/config/version"))=="2.41","current release retained")
	var app := Campaign.instantiate()
	root.add_child(app)
	current_scene = app
	app.begin_arrival()
	app.begin_wreck()
	app.close_panel()
	app.advance(Act.Stage.GATHER)
	app.set_physics_process(false)
	verify(app.world.map_size==2048,"campaign has 2 km map")
	app.place_actor(0,Vector2(40,18))
	app.move_player(0.016)
	verify(app.actor_point(0).is_equal_approx(Vector2(13.8,11.15)),"tutorial confines the player to the courtyard")
	verify(app.actor_point(0).distance_to(app.BREACH)<3.5 or Vector2(13.8,-1).distance_to(app.BREACH)<3.5,"breach remains reachable")
	app.advance(Act.Stage.SMOKE)
	app.place_actor(0,Vector2(226,121))
	app.move_player(0.016)
	verify(app.actor_point(0).is_equal_approx(Vector2(226,121)),"can move into expanded valley after tutorial")
	app.place_actor(0,app.CAMP)
	app.show_journal()
	verify(app.modal=="journal" and app.quests().filter(func(quest): return quest.status=="Active").size()==3,"parallel quests available")
	verify(app.panel.find_children("*","Button",true,false).any(func(button):return button.text=="Show hint"),"quest hints available")
	app.journal_tab = "World map"
	app.show_journal()
	var map = app.panel.find_children("*","Control",true,false).filter(func(item):return item is Journal.MapView)[0]
	verify(map.seen.has(Journal.cell_id(app.CAMP)) and not map.seen.has(Journal.cell_id(Vector2(700,700))),"fog reveals visited land only")
	map.queue_redraw()
	await process_frame
	app.close_panel()
	var wild = app.wildlife
	verify(wild.records.size()==24,"population")
	for kind in Wild.FAUNA:
		var model := (load("res://assets/wildlife/%s.glb"%kind) as PackedScene).instantiate()
		var clips := model.find_children("*","AnimationPlayer",true,false)
		verify(not clips.is_empty() and clips[0].has_animation("Idle") and clips[0].has_animation("Walk") and clips[0].has_animation("Hop" if kind=="rabbit" else "Run"),"clips for "+kind)
		model.free()
	await physics_frame
	var rabbit: Dictionary = wild.records[0]
	var start: Vector2 = rabbit.point
	app.place_actor(0,start-Vector2(0,1.3))
	wild.update_models(app.actor_point(0))
	verify(wild.displays.has(0),"nearby model instantiated")
	var figure: Node3D = wild.displays[0].root.get_child(0)
	verify(is_equal_approx(figure.scale.x,0.45),"rabbit is 55 percent smaller")
	var uses_color := false
	var fur_triangles := false
	for model in figure.find_children("*","MeshInstance3D",true,false):
		for surface in model.mesh.get_surface_count():
			var material := model.get_active_material(surface) as StandardMaterial3D
			if material and material.vertex_color_use_as_albedo:
				uses_color = true
			if material and material.cull_mode==BaseMaterial3D.CULL_DISABLED and model.mesh.surface_get_array_len(surface)>10000:
				fur_triangles = true
	verify(uses_color and fur_triangles,"rabbit runtime material uses color and has dense fur mesh")
	rabbit.point = start
	verify(wild.hunt(app.actor_point(0),Vector2.DOWN,null) and rabbit.hp==0,"spear hunts a rabbit")
	app.interact("wild_carcass_0")
	verify(wild.raw==2 and wild.hides==1,"harvest meat and hide")
	app.interact("wild_carcass_0")
	verify(wild.raw==2,"no duplicate harvest")
	app.show_food_menu()
	var options: Array = app.panel.find_children("*","Button",true,false)
	options[0].pressed.emit()
	verify(wild.raw==0 and wild.cooked==2,"cook at hearth")
	app.close_panel()
	var event := InputEventKey.new()
	event.physical_keycode = KEY_X
	event.pressed = true
	app._unhandled_input(event)
	verify(wild.tool=="Bow","equip Bow from key")
	var deer: Dictionary = wild.records[9]
	app.place_actor(0,deer.point-Vector2(0,6))
	var look := app.camera as Camera3D
	var aim: Vector3 = wild.at_ground(deer.point)+Vector3.UP*Wild.FAUNA.deer.height
	look.global_position = aim+Vector3(0,0.7,-7)
	look.look_at(aim,Vector3.UP)
	wild.cooldown = 0.0
	var arrows: int = wild.arrows
	verify(wild.hunt(app.actor_point(0),Vector2.DOWN,look) and wild.arrows==arrows-1 and deer.hp==20.0,"aimed bow hits deer and spends arrow")
	var wolf: Dictionary = wild.records[19]
	wolf.point = deer.point+Vector2(0.48,0)
	for i in 4:
		wild.elapsed += 1.2
		wild.update_animal(19,Vector2.ZERO,false,Wild.STEP)
	verify(deer.hp==0 and deer.food>0 and deer.food<8,"wolf kills prey and leaves edible carcass")
	wild.elapsed = Wild.DAY*2.6
	wild.update_animal(0,Vector2.ZERO,false,Wild.STEP)
	verify(wild.records[0].hp>0.0,"rabbit replenishes")
	var burrow: Vector2 = Wild.HABITATS[0][1]
	wild.records[0].point = burrow+Vector2(0.55,0)
	wild.update_animal(0,burrow+Vector2(2,0),false,Wild.STEP)
	verify(wild.sheltered.has(0),"rabbit hides in nearby burrow")
	wild.update_models(burrow)
	verify(not wild.displays.has(0),"rabbit disappears into the burrow")
	wild.elapsed+=30.0
	wild.update_animal(0,burrow+Vector2(16,0),false,Wild.STEP)
	verify(not wild.sheltered.has(0),"rabbit re-emerges when the threat passes")
	var goat: Dictionary = wild.records[21]
	app.place_actor(0,goat.point+Vector2.RIGHT)
	app.state.berries = 2
	app.interact("wild_goat_21")
	verify(goat.fed and app.state.berries==0,"tamed goat via campaign")
	app.place_actor(0,Wild.PEN)
	goat.point = Wild.PEN
	wild.update_animal(21,Wild.PEN,false,Wild.STEP)
	verify(goat.penned and not wild.feed_goats(),"pen and daily milk cooldown")
	wild.elapsed += Wild.DAY
	verify(wild.feed_goats() and wild.cooked==3,"milk supplies food")
	app.place_actor(0,Vector2(355.5,462.1))
	app.reveal_walking_area()
	app.tracked = "smoke"
	verify(app.checkpoint(),"write campaign checkpoint")
	var saved := Act.new()
	verify(saved.restore() and saved.wildlife.records[21].penned and saved.wildlife.cooked==3,"restore wildlife and food")
	verify(saved.player_position.distance_to(Vector2(355.5,462.1))<0.01 and saved.journal.cooked and saved.journal.tracked=="smoke" and saved.journal.seen.has(Journal.cell_id(saved.player_position)),"save and restore the expanded world, journal and fog")
	var pre_journal := saved.snapshot()
	pre_journal.erase("journal")
	var v3 := ConfigFile.new()
	v3.set_value("campaign","version",3)
	v3.set_value("campaign","state",pre_journal)
	verify(v3.save("user://legacy-v3-test.cfg")==OK,"write v3 fixture")
	var v3_state := Act.read_checkpoint("user://legacy-v3-test.cfg")
	verify(not v3_state.is_empty() and v3_state.journal.is_empty() and v3_state.wildlife.records[21].penned,"migration keeps old wildlife")
	var legacy := saved.snapshot()
	legacy.erase("wildlife")
	var old := ConfigFile.new()
	old.set_value("campaign","version",2)
	old.set_value("campaign","state",legacy)
	verify(old.save("user://legacy-wildlife-test.cfg")==OK,"write legacy fixture")
	var read := Act.read_checkpoint("user://legacy-wildlife-test.cfg")
	verify(not read.is_empty() and read.wildlife.is_empty(),"read pre-wildlife campaign checkpoint")
	app.queue_free()
	await process_frame
	var main := Main.instantiate()
	root.add_child(main)
	verify(main.menu.find_children("*","Button",true,false).any(func(button):return button.text=="Frontier sandbox · New settlement"),"sandbox label")
	main.open_editor()
	verify(main.editor_world.map_size==2048 and not main.map_size_option.visible and main.editor_world.terrain_chunks.size()==256,"new editor map is 2048 m, with no size selection")
	var tile: MeshInstance3D = main.editor_world.terrain_chunks[Vector2i(384,384)]
	var before: float = main.editor_world.height(400,400)
	var old_mesh: Mesh = tile.mesh
	var untouched: Mesh = main.editor_world.terrain_chunks[Vector2i(-1024,-1024)].mesh
	main.editor_world.sculpt(Vector2(400,400),12,3,"Raise")
	verify(main.editor_world.height(400,400)>before+2.9 and tile.mesh!=old_mesh and untouched==main.editor_world.terrain_chunks[Vector2i(-1024,-1024)].mesh,"brush updates local terrain without rebuilding far chunks")
	var data: Dictionary = main.editor_world.snapshot()
	verify(MapEditor.valid(data),"new map validates for export")
	data.size = 256
	data.terrain.clear()
	verify(MapEditor.valid(data),"old small map validates for import")
	main.editor_world.restore(data)
	verify(main.editor_world.map_size==256 and main.editor_world.terrain_node.mesh!=null,"legacy map opens at original size")
	main.queue_free()
	await create_timer(0.25).timeout
	if not failure:
		print("SHATTERED_WILDLIFE_PASS")
	quit(int(failure))
