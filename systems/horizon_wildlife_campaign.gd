extends "res://systems/shattered_horizon.gd"

const Wildlife = preload("res://systems/horizon_wildlife.gd")
const WideTerrain = preload("res://systems/horizon_wide_terrain.gd")
const Journal = preload("res://systems/horizon_journal.gd")
const COURTYARD_MIN := Vector2(-13.8,-10.8)
const COURTYARD_MAX := Vector2(13.8,11.15)

var wildlife: Wildlife
var aim_dot: Label
var book: Button
var explored := {}
var previous_reveal := Vector2.INF
var tracked := ""
var cooked_meat := false
var journal_cursor := false
var journal_tab := "Quests"
var journal_hints := {}

func _ready() -> void:
	world.free()
	world = WideTerrain.new()
	super._ready()
	if tutorial_locked() and not actor_point(0).is_equal_approx(actor_point(0).clamp(COURTYARD_MIN,COURTYARD_MAX)):
		place_actor(0,CAMP)
		place_actor(1,CAMP+Vector2(2,0))
	tracked = state.journal.get("tracked","")
	cooked_meat = state.journal.get("cooked",false)
	for key in state.journal.get("seen",PackedInt32Array()):
		explored[key] = true
	wildlife = Wildlife.new()
	wildlife.name = "Wildlife"
	world.add_child(wildlife)
	wildlife.initialize(world,state.wildlife)
	wildlife.notice.connect(announce)
	wildlife.player_downed.connect(recover_player_at_camp)
	aim_dot = hud_label()
	aim_dot.text = "+"
	interface.add_child(aim_dot)
	aim_dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	aim_dot.grow_horizontal = Control.GROW_DIRECTION_BOTH
	aim_dot.grow_vertical = Control.GROW_DIRECTION_BOTH
	aim_dot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	aim_dot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	aim_dot.hide()
	book = Journal.BookButton.new()
	interface.add_child(book)
	book.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	book.offset_left = -67
	book.offset_right = -22
	book.offset_top = 18
	book.offset_bottom = 60
	book.pressed.connect(show_journal)
	reveal_walking_area()
	update_hud()

func make_world() -> void:
	super.make_world()
	(world as WideTerrain).add_outer_forest()

func tutorial_locked() -> bool:
	return state.stage in [Stage.GATHER,Stage.BUILD]

func move_player(delta: float) -> void:
	if journal_cursor:
		return
	super.move_player(delta)
	if tutorial_locked():
		var point := actor_point(0)
		var allowed := point.clamp(COURTYARD_MIN,COURTYARD_MAX)
		if not point.is_equal_approx(allowed):
			var height_above := lift
			place_actor(0,allowed)
			residents.actors[0].position.y += height_above
			if notification_seconds<0.1:
				announce("Finish the courtyard tutorial before exploring the valley.")

func reveal_walking_area() -> void:
	if state.stage<Stage.WRECK:
		return
	var point := actor_point(0)
	if previous_reveal.distance_squared_to(point)<16.0:
		return
	previous_reveal = point
	Journal.reveal(point,explored)

func checkpoint() -> bool:
	if is_instance_valid(wildlife):
		state.wildlife = wildlife.snapshot()
		state.journal = {"tracked":tracked,"seen":PackedInt32Array(explored.keys()),"cooked":cooked_meat}
	return super.checkpoint()

func available_targets() -> Array:
	var points := super.available_targets()
	if is_instance_valid(wildlife) and state.stage>=Stage.GATHER:
		points.append_array(wildlife.targets(actor_point(0)))
	return points

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if modal.is_empty():
		reveal_walking_area()
	if is_instance_valid(wildlife) and modal.is_empty() and state.stage>=Stage.GATHER:
		wildlife.tick(delta,actor_point(0),Input.is_physical_key_pressed(KEY_SHIFT))

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_TAB and state.stage>=Stage.SHELTER and modal.is_empty():
		journal_cursor = not journal_cursor
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if journal_cursor else Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
		return
	super._input(event)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and state.stage>=Stage.SHELTER:
		match event.physical_keycode:
			KEY_J:
				if modal=="journal":
					close_panel()
					return
				if modal.is_empty():
					show_journal()
					return
			KEY_ESCAPE:
				if modal=="journal" or journal_cursor:
					close_panel()
					return
	if journal_cursor and event is InputEventMouse:
		return
	if event is InputEventKey and event.pressed and not event.echo and state.stage>=Stage.GATHER:
		if event.physical_keycode==KEY_X and modal.is_empty():
			wildlife.tool = "Bow" if wildlife.tool=="Spear" else "Spear"
			announce("Equipped %s."%wildlife.tool)
			return
		if event.keycode==KEY_ESCAPE and modal in ["wild_hearth","wild_pen"]:
			close_panel()
			return
	super._unhandled_input(event)

func close_panel() -> void:
	journal_cursor = false
	super.close_panel()

func try_strike() -> void:
	if state.stage<Stage.GATHER or not is_instance_valid(wildlife):
		super.try_strike()
		return
	if wildlife.cooldown>0.0:
		return
	if wildlife.tool=="Spear":
		super.try_strike()
	if wildlife.hunt(actor_point(0),Vector2(-sin(yaw),-cos(yaw)),camera):
		checkpoint()

func interact(target: String) -> void:
	if not target.begins_with("wild_"):
		super.interact(target)
		return
	if not is_instance_valid(wildlife) or state.stage<Stage.GATHER:
		return
	if target.begins_with("wild_carcass_"):
		if wildlife.harvest(int(target.trim_prefix("wild_carcass_")),actor_point(0)):
			checkpoint()
	elif target.begins_with("wild_goat_"):
		if state.berries<2:
			announce("Collect two berries in the courtyard to coax the goat.")
		elif wildlife.tame(int(target.trim_prefix("wild_goat_")),actor_point(0)):
			state.berries -= 2
			checkpoint()
	elif target=="wild_hearth":
		show_food_menu()
	elif target=="wild_pen":
		show_pen_menu()

func show_food_menu() -> void:
	var view := open_panel("Camp hearth","%d raw servings in your bag. %d prepared servings and %d hides at camp."%[wildlife.raw,wildlife.cooked,wildlife.hides],"wild_hearth")
	var cook := action(view,"Cook %d raw servings"%wildlife.raw,func():
		cooked_meat = cooked_meat or wildlife.raw>0
		wildlife.cooked += wildlife.raw
		wildlife.raw = 0
		checkpoint()
		show_food_menu())
	cook.disabled = wildlife.raw==0
	var eat := action(view,"Eat one serving · restore 20 health",func():
		wildlife.cooked -= 1
		wildlife.hp = minf(100,wildlife.hp+20.0)
		checkpoint()
		show_food_menu())
	eat.disabled = wildlife.cooked==0 or wildlife.hp>=100.0
	var arrows := action(view,"Make 6 arrows · 2 timber",func():
		state.wood -= 2
		wildlife.arrows += 6
		checkpoint()
		show_food_menu())
	arrows.disabled = state.wood<2
	action(view,"Back",close_panel)

func show_pen_menu() -> void:
	var drink := "Milk is ready." if wildlife.elapsed>=wildlife.milk_at else "The goats need time before they can be milked again."
	var view := open_panel("Goat pen",drink,"wild_pen")
	var tend := action(view,"Feed and milk · 2 berries",func():
		if state.berries>=2 and wildlife.feed_goats():
			state.berries -= 2
			checkpoint()
		show_pen_menu())
	tend.disabled = state.berries<2 or wildlife.elapsed<wildlife.milk_at
	action(view,"Back",close_panel)

func recover_player_at_camp() -> void:
	place_actor(0,CAMP+Vector2(1.5,2))
	announce("You recovered at camp and lost half your carried raw meat.")
	checkpoint()

func update_hud() -> void:
	super.update_hud()
	if is_instance_valid(book):
		book.visible = modal.is_empty() and state.stage>=Stage.SHELTER
	if not is_instance_valid(wildlife) or state.stage<Stage.GATHER:
		return
	hud.text += "\n"+wildlife.summary()
	if modal.is_empty() and tracked!="":
		for quest in quests():
			if quest.id==tracked and quest.status=="Active":
				hud.text += "\nTracking · "+quest.title
				break
	if is_instance_valid(aim_dot):
		aim_dot.visible = modal.is_empty() and wildlife.tool=="Bow"
	if modal.is_empty() and nearby_target().is_empty():
		prompt.text = "WASD Move   ·   Wheel Zoom   ·   Shift Run   ·   Space Jump   ·   F Hunt   ·   X Spear/Bow   ·   J Journal   ·   Tab Cursor"

func quests() -> Array:
	var supplies := "Ask %s to scavenge timber. Collect scrap stone and berries in the courtyard."%state.companion_name
	if state.stage==Stage.BUILD:
		supplies = "Press B by the eastern breach. Place the barricade, then work on it or ask your companion to help."
	var smoke_hint := "Exit through the south gate and follow the road around the wall to the northeast overlook."
	if state.stage==Stage.VILLAGE:
		smoke_hint = "Examine the well, the storehouse ledger, and the abandoned wagon."
	elif state.stage==Stage.RETURN:
		smoke_hint = "Bring the water and your findings to the courtyard campfire."
	var entries := []
	if state.stage>=Stage.SHELTER:
		entries.append({"id":"shelter","title":"Shelter for the Night","status":"Completed" if state.stage>Stage.SHELTER else "Active",
			"hint":"Follow the courtyard campfire marker and interact with the fire."})
	if state.stage>=Stage.GATHER:
		var tutorial_status := "Completed" if state.repaired else ("Skipped" if state.stage>=Stage.SMOKE else "Active")
		entries.append({"id":"tutorial","title":"Survival & Command","status":tutorial_status,"hint":supplies})
	if state.stage>=Stage.SMOKE:
		entries.append({"id":"smoke","title":"Follow the Smoke","status":"Completed" if state.stage>=Stage.COMPLETE else "Active","hint":smoke_hint})
		entries.append({"id":"hunt","title":"Meat for Camp","status":"Completed" if cooked_meat else "Active",
			"hint":"Look for tracks outside the walls. Equip a hunting tool with X, attack with F, harvest and cook the meat at the hearth."})
		entries.append({"id":"goats","title":"Start a Goat Herd","status":"Completed" if wildlife.has_goat() else "Active",
			"hint":"Take two berries to a wild goat. Lead it to the courtyard pen. Check on it after a day for milk."})
	return entries

func show_journal() -> void:
	reveal_walking_area()
	var view := open_panel("Field journal","","journal")
	view.custom_minimum_size.x = clampf(get_viewport().get_visible_rect().size.x-110.0,440.0,590.0)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation",8)
	view.add_child(tabs)
	for page in ["Quests","World map","Supplies","Controls"]:
		var tab := action(tabs,page,func():
			journal_tab = page
			show_journal())
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.disabled = page==journal_tab
	match journal_tab:
		"Quests":
			show_quest_list(view)
		"World map":
			show_explored_map(view)
		"Supplies":
			journal_text(view,"Camp and carried supplies",18)
			journal_text(view,"Timber %d  ·  Stone %d  ·  Berries %d  ·  Meds %d  ·  Water %d"%[state.wood,state.stone,state.berries,state.meds,state.water])
			journal_text(view,wildlife.summary()+"  ·  Hides %d"%wildlife.hides)
		"Controls":
			journal_text(view,"WASD move · Mouse look · Shift run · Space jump\nE or click interact · B build · X swap hunting tool · F attack\nJ journal · Tab release or recapture mouse · Esc close")
	action(view,"Close journal",close_panel)

func journal_text(parent: Control, value: String, point_size: int = 15) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size",point_size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	return label

func show_quest_list(parent: Control) -> void:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = minf(350.0,get_viewport().get_visible_rect().size.y*0.47)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation",8)
	scroll.add_child(list)
	var entries := quests()
	for status in ["Active","Completed","Skipped"]:
		for quest in entries:
			if quest.status!=status:
				continue
			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel",card_style(Color("#202d33"),10))
			list.add_child(card)
			var details := VBoxContainer.new()
			card.add_child(details)
			journal_text(details,"%s  ·  %s"%[quest.title,status],17)
			if status=="Active":
				var buttons := HBoxContainer.new()
				details.add_child(buttons)
				var id: String = quest.id
				action(buttons,"Hide hint" if journal_hints.get(id,false) else "Show hint",func():
					journal_hints[id] = not journal_hints.get(id,false)
					show_journal())
				action(buttons,"Stop tracking" if tracked==id else "Track quest",func():
					tracked = "" if tracked==id else id
					checkpoint()
					show_journal())
				if journal_hints.get(id,false):
					journal_text(details,quest.hint)

func show_explored_map(parent: Control) -> void:
	var map := Journal.MapView.new()
	map.clip_contents = true
	map.ground = world
	map.player = actor_point(0)
	map.center = map.player
	map.seen = explored
	map.sites = [[CAMP,"Stronghold"],[WRECK,"Wreck"],[Village.OVERLOOK,"Overlook"],[Village.WELL,"Village"]]
	for site in map.sites:
		site.append(Journal.cell_id(site[0]))
	parent.add_child(map)
	var row := HBoxContainer.new()
	parent.add_child(row)
	action(row,"Zoom in",func():map.change_zoom(0.8))
	action(row,"Zoom out",func():map.change_zoom(1.25))
	action(row,"Center on player",func():
		map.center = map.player
		map.queue_redraw())
	journal_text(parent,"Drag to pan · Scroll to zoom · Blue dot is your position")
