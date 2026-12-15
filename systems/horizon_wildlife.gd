extends Node3D

signal notice(message: String)
signal player_downed

const DAY := 1080.0
const HEARTH := Vector2(-4, 4)
const PEN := Vector2(7, -6)
const BAG := 16
const STEP := 0.12
const FAUNA := {
	"rabbit": {"name":"Rabbit","hp":16.0,"walk":0.8,"run":5.0,"height":0.1125,"food":2,"days":2.5},
	"deer": {"name":"Deer","hp":42.0,"walk":1.25,"run":7.0,"height":0.79,"food":8,"days":6.0},
	"boar": {"name":"Wild boar","hp":56.0,"walk":0.9,"run":5.8,"height":0.59,"food":10,"days":7.0},
	"wolf": {"name":"Wolf","hp":46.0,"walk":1.45,"run":7.65,"height":0.58,"food":0,"days":7.0},
	"goat": {"name":"Goat","hp":36.0,"walk":1.14,"run":4.9,"height":0.63,"food":4,"days":6.0},
}
const HABITATS := [
	["rabbit", Vector2(-35, 43), 5, 9.0],
	["rabbit", Vector2(-47, -25), 4, 9.0],
	["deer", Vector2(55, 21), 4, 10.0],
	["deer", Vector2(-66, -62), 3, 9.0],
	["boar", Vector2(83, -12), 3, 9.0],
	["wolf", Vector2(79, 10), 2, 7.0],
	["goat", Vector2(67, -72), 3, 8.0],
]

var world: Node3D
var records: Array = []
var displays := {}
var scenes := {}
var goals := {}
var attack_at := {}
var tracks: Array = []
var retreating := {}
var sheltered := {}
var last_track := {}
var follow_path: Array[Vector2] = []
var random := RandomNumberGenerator.new()
var elapsed := 0.0
var step_time := 0.0
var raw := 0
var cooked := 0
var hides := 0
var arrows := 12
var hp := 100.0
var tool := "Spear"
var milk_at := 0.0
var hunt_at := 0.0
var cooldown := 0.0

func initialize(terrain: Node3D, saved: Dictionary) -> void:
	world = terrain
	random.seed = 4821
	for region in HABITATS.size():
		for ordinal in HABITATS[region][2]:
			records.append(make_animal(region, ordinal))
	if valid_snapshot(saved) and not saved.is_empty():
		for key in ["records","elapsed","raw","cooked","hides","arrows","hp","tool","milk_at","hunt_at"]:
			set(key, saved[key])
	add_sites()
	for habitat in HABITATS:
		if habitat[0]=="rabbit":
			add_burrow(habitat[1])
	hide()

func make_animal(region: int, ordinal: int) -> Dictionary:
	var habitat: Array = HABITATS[region]
	var kind: String = habitat[0]
	var angle := float(ordinal)*2.39996 + float(region)*0.51
	var radius := float(habitat[3]) * (0.35 + 0.14*(ordinal%5))
	return {"kind":kind, "region":region, "ordinal":ordinal, "point":habitat[1]+Vector2.from_angle(angle)*radius,
		"hp":FAUNA[kind].hp, "yaw":angle, "dead":-1.0, "food":0, "fed":false, "penned":false, "threat":0.0}

func tick(delta: float, player: Vector2, running: bool) -> void:
	show()
	elapsed += delta
	cooldown = maxf(0.0, cooldown-delta)
	step_time += delta
	if step_time < STEP:
		return
	var dt := minf(step_time, 0.25)
	step_time = 0.0
	if follow_path.is_empty() or follow_path.back().distance_to(player)>1.15:
		follow_path.append(player)
		if follow_path.size()>50:
			follow_path.pop_front()
	for id in records.size():
		update_animal(id, player, running, dt)
	update_models(player)
	while not tracks.is_empty() and (tracks.size()>96 or elapsed-tracks[0].time>47.0):
		tracks.pop_front().node.queue_free()

func update_animal(id: int, player: Vector2, running: bool, dt: float) -> void:
	var animal: Dictionary = records[id]
	var spec: Dictionary = FAUNA[animal.kind]
	var point: Vector2 = animal.point
	var distance := player.distance_to(point)
	if animal.hp<=0.0:
		if elapsed-animal.dead>=spec.days*DAY and distance>18.0:
			records[id] = make_animal(animal.region, animal.ordinal)
			goals.erase(id)
			last_track.erase(id)
			retreating.erase(id)
			sheltered.erase(id)
		return
	if sheltered.has(id):
		if elapsed<sheltered[id] or distance<9.0 or nearby_danger("rabbit",point,player,running).is_finite():
			return
		sheltered.erase(id)
	var destination := wander(id, point, HABITATS[animal.region])
	var speed: float = spec.walk
	if animal.penned:
		destination = PEN+Vector2.from_angle(float(id)*2.39996)*1.2
	elif animal.fed:
		destination = follow_point(point, player)
		speed = 4.3 if distance < 9.0 else 6.9
		if point.distance_to(PEN)<3.5 and player.distance_to(PEN)<4.5:
			animal.penned = true
			milk_at = maxf(milk_at, elapsed+DAY)
			notice.emit("The goat is home. Check the pen tomorrow for milk.")
	elif animal.kind=="wolf":
		var prey := best_prey(point)
		if distance<13.0 and player.length()>27.0 and (animal.threat>elapsed or guards_kill(point,player)):
			destination = player
			speed = spec.run
			if distance<1.75:
				bite(id,13.0)
		elif prey>=0 and elapsed>=hunt_at:
			destination = records[prey].point
			speed = spec.run
			if point.distance_to(destination)<1.55 and elapsed>=attack_at.get(id,0.0):
				attack_at[id] = elapsed+1.1
				damage(prey,11.0,true)
	elif animal.kind=="boar" and distance<13.0 and player.length()>26.0 and (distance<3.0 or animal.threat>elapsed):
		destination = player
		speed = spec.run
		if distance<1.6:
			bite(id,18.0)
	else:
		var danger := nearby_danger(animal.kind, point, player, running)
		if animal.kind=="rabbit" and (danger.is_finite() or retreating.has(id)):
			retreating[id] = true
			destination = HABITATS[animal.region][1]
			if point.distance_to(destination)<0.72:
				animal.point = destination
				retreating.erase(id)
				sheltered[id] = elapsed+random.randf_range(12.0,22.0)
				return
			speed = spec.run
		elif danger.is_finite():
			destination = point+danger.direction_to(point)*12.0
			speed = spec.run
	if point.distance_to(destination)<(1.0 if animal.fed and not animal.penned else 0.65):
		return
	for angle in [0.0,0.84,-0.84,1.45,-1.45]:
		var direction := point.direction_to(destination).rotated(angle)
		var candidate := (point+direction*speed*dt).clamp(Vector2(-120,-120),Vector2(120,120))
		if candidate.distance_to(point)<0.025:
			continue
		if distance<65.0 and blocked(at_ground(point)+Vector3.UP*0.64, at_ground(candidate)+Vector3.UP*0.64):
			continue
		animal.point = candidate
		animal.yaw = atan2(direction.x,direction.y)
		if distance<25.0:
			leave_tracks(id, animal)
		break

func follow_point(from: Vector2, player: Vector2) -> Vector2:
	if not blocked(at_ground(from)+Vector3.UP*0.64,at_ground(player)+Vector3.UP*0.64):
		return player
	for i in range(follow_path.size()-1,-1,-1):
		var point := follow_path[i]
		if point.distance_to(from)>1.2 and not blocked(at_ground(from)+Vector3.UP*0.64,at_ground(point)+Vector3.UP*0.64):
			return point
	return player

func blocked(from: Vector3, to: Vector3) -> bool:
	return not world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from,to)).is_empty()

func at_ground(point: Vector2) -> Vector3:
	return Vector3(point.x, world.height(point.x,point.y), point.y)

func wander(id: int, point: Vector2, habitat: Array) -> Vector2:
	var target: Vector2 = goals.get(id,Vector2.INF)
	if not target.is_finite() or point.distance_to(target)<0.8:
		target = habitat[1]+Vector2.from_angle(random.randf_range(0,TAU))*random.randf_range(2.0,habitat[3])
		goals[id] = target
	return target

func best_prey(point: Vector2) -> int:
	var best := -1
	var reach := 29.0
	for id in records.size():
		var animal: Dictionary = records[id]
		if sheltered.has(id) or animal.kind not in ["rabbit","deer","goat"] or animal.fed or animal.hp<=0 or animal.point.length()<29.0:
			continue
		var distance := point.distance_to(animal.point)
		if distance<reach:
			best = id
			reach = distance
	return best

func guards_kill(point: Vector2, player: Vector2) -> bool:
	for animal in records:
		if animal.dead>=0.0 and elapsed-animal.dead<32.0 and animal.food>0 and point.distance_to(animal.point)<10.0 and player.distance_to(animal.point)<7.0:
			return true
	return false

func nearby_danger(kind: String, point: Vector2, player: Vector2, running: bool) -> Vector2:
	for animal in records:
		if animal.kind=="wolf" and animal.hp>0 and point.distance_to(animal.point)<8.5:
			return animal.point
	var radius := (8.0 if running else 2.65) if kind=="goat" else (15.0 if running else 7.0)
	return player if player.distance_to(point)<radius else Vector2.INF

func bite(id: int, amount: float) -> void:
	if elapsed<attack_at.get(id,0.0):
		return
	attack_at[id] = elapsed+1.5
	hp = maxf(0,hp-amount)
	if hp==0.0:
		hp = 56.0
		raw = floori(raw*0.5)
		player_downed.emit()
	else:
		notice.emit("%s hit you. Health %d."%[FAUNA[records[id].kind].name,roundi(hp)])

func damage(id: int, amount: float, predator: bool = false) -> void:
	var animal: Dictionary = records[id]
	if animal.hp<=0:
		return
	animal.hp = maxf(0.0,animal.hp-amount)
	animal.threat = elapsed+9.0
	if animal.hp==0.0:
		animal.dead = elapsed
		animal.food = FAUNA[animal.kind].food
		if predator:
			animal.food = ceili(animal.food*0.42)
			hunt_at = elapsed + DAY*0.16
		else:
			notice.emit("%s down. Approach it to harvest."%FAUNA[animal.kind].name)

func hunt(point: Vector2, heading: Vector2, camera: Camera3D) -> bool:
	if cooldown>0.0:
		return false
	var ranged := tool=="Bow"
	cooldown = 0.85 if ranged else 0.5
	if ranged and arrows==0:
		notice.emit("No arrows. Make more at the camp hearth.")
		return false
	var best := -1
	var best_score := INF
	for id in records.size():
		var animal: Dictionary = records[id]
		if animal.hp<=0 or animal.fed or sheltered.has(id):
			continue
		var offset: Vector2 = animal.point-point
		var distance := offset.length()
		if distance<0.04 or distance>(32.0 if ranged else 2.6) or offset.normalized().dot(heading)<(0.81 if ranged else 0.25):
			continue
		var target: Vector3 = at_ground(animal.point)+Vector3.UP*FAUNA[animal.kind].height
		var score := distance
		if ranged and camera!=null:
			if camera.is_position_behind(target):
				continue
			var error := camera.get_viewport().get_visible_rect().get_center().distance_to(camera.unproject_position(target))
			if error>maxf(13.0,160.0/distance):
				continue
			score = error+distance*0.15
		if score<best_score and not blocked(at_ground(point)+Vector3.UP*1.18,target):
			best = id
			best_score = score
	if ranged:
		arrows -= 1
	if best>=0:
		damage(best,22.0 if ranged else 20.0)
	elif ranged:
		notice.emit("Arrow missed.")
	return ranged or best>=0

func has_goat() -> bool:
	return records.any(func(animal): return animal.penned and animal.hp>0)

func targets(player: Vector2) -> Array:
	var available := [["wild_hearth",HEARTH,"Cook and manage food"]]
	if has_goat():
		available.append(["wild_pen",PEN,"Tend goat pen"])
	for id in records.size():
		var animal: Dictionary = records[id]
		if player.distance_to(animal.point)>3.55:
			continue
		if animal.dead>=0 and animal.food>=0 and elapsed-animal.dead<DAY:
			available.append(["wild_carcass_%d"%id,animal.point,"Harvest %s"%FAUNA[animal.kind].name.to_lower()])
		elif animal.kind=="goat" and not animal.fed and animal.hp>0:
			available.append(["wild_goat_%d"%id,animal.point,"Offer berries to the goat"])
	return available

func harvest(id: int, player: Vector2) -> bool:
	var animal: Dictionary = records[id]
	if animal.dead<0 or animal.food<0 or elapsed-animal.dead>=DAY or player.distance_to(animal.point)>3.55:
		return false
	var amount := mini(animal.food,BAG-raw)
	if amount==0 and animal.food>0:
		notice.emit("Your bag is full. Bring the meat to camp.")
		return false
	raw += amount
	animal.food -= amount
	if animal.food==0:
		animal.food = -1
		hides += 1
	notice.emit("Harvested %d raw servings. Cook them at the camp hearth."%amount if amount>0 else "Collected a hide.")
	return true

func tame(id: int, player: Vector2) -> bool:
	var animal: Dictionary = records[id]
	if animal.kind!="goat" or animal.hp<=0 or animal.fed or player.distance_to(animal.point)>3.55:
		return false
	animal.fed = true
	follow_path.clear()
	notice.emit("The goat will follow you. Lead it to the pen in the stronghold.")
	return true

func feed_goats() -> bool:
	if elapsed<milk_at or not has_goat():
		return false
	milk_at = elapsed+DAY
	cooked += 1
	notice.emit("Collected one milk serving and added it to camp food.")
	return true

func leave_tracks(id: int, animal: Dictionary) -> void:
	var point: Vector2 = animal.point
	if point.distance_to(last_track.get(id,Vector2.INF))<2.25:
		return
	last_track[id] = point
	var mark := Node3D.new()
	add_child(mark)
	mark.position = at_ground(point)+Vector3.UP*0.025
	mark.rotation.y = animal.yaw
	var size := 0.046 if animal.kind=="rabbit" else 0.078
	for side in [-1.0,1.0]:
		box(mark,Vector3(side*size*0.8,0,side*size*0.68),Vector3(size,0.011,size*1.35),Color("#514232"))
	tracks.append({"node":mark,"time":elapsed})

func update_models(player: Vector2) -> void:
	for id in records.size():
		var animal: Dictionary = records[id]
		var dead: bool = animal.hp<=0.0
		var visible_now: bool = not sheltered.has(id) and player.distance_to(animal.point)<58.0 and (not dead or (animal.food>=0 and elapsed-animal.dead<DAY))
		if not visible_now:
			if displays.has(id):
				displays[id].root.queue_free()
				displays.erase(id)
			continue
		if not displays.has(id):
			if not scenes.has(animal.kind):
				scenes[animal.kind] = load("res://assets/wildlife/%s.glb"%animal.kind)
			var root := Node3D.new()
			add_child(root)
			var figure: Node3D = scenes[animal.kind].instantiate()
			root.add_child(figure)
			if animal.kind=="rabbit":
				figure.scale *= 0.45
			use_creature_colors(figure)
			var animations := figure.find_children("*","AnimationPlayer",true,false)
			root.position = at_ground(animal.point)
			root.rotation.y = animal.yaw
			displays[id] = {"root":root,"animation":animations[0] if not animations.is_empty() else null,"last":animal.point,"tween":null}
		var display: Dictionary = displays[id]
		var moved: float = display.last.distance_to(animal.point)
		display.last = animal.point
		var root: Node3D = display.root
		if display.tween!=null and display.tween.is_valid():
			display.tween.kill()
		var tween := create_tween().bind_node(root).set_parallel(true)
		display.tween = tween
		tween.tween_property(root,"position",at_ground(animal.point)+Vector3.UP*(FAUNA[animal.kind].height*0.25 if dead else 0.0),STEP)
		tween.tween_property(root,"rotation:y",root.rotation.y+angle_difference(root.rotation.y,animal.yaw),STEP)
		tween.tween_property(root,"rotation:z",1.38 if dead else 0.0,STEP)
		var animation: AnimationPlayer = display.animation
		if animation==null:
			continue
		if dead:
			animation.pause()
			continue
		var clip := "Idle"
		if moved>0.18:
			clip = "Hop" if animal.kind=="rabbit" else "Run"
		elif moved>0.025:
			clip = "Walk"
		if animation.has_animation(clip) and animation.current_animation!=clip:
			animation.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
			animation.play(clip,0.12)

func use_creature_colors(figure: Node3D) -> void:
	for child in figure.find_children("*","MeshInstance3D",true,false):
		var mesh_instance := child as MeshInstance3D
		if mesh_instance.mesh==null:
			continue
		for surface in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.get_active_material(surface) as StandardMaterial3D
			if material!=null and mesh_instance.mesh.surface_get_format(surface)&Mesh.ARRAY_FORMAT_COLOR:
				material.vertex_color_use_as_albedo = true

func add_burrow(point: Vector2) -> void:
	var burrow := Node3D.new()
	add_child(burrow)
	burrow.name = "RabbitBurrow"
	burrow.position = at_ground(point)
	var mound := MeshInstance3D.new()
	var mound_mesh := SphereMesh.new()
	mound_mesh.radial_segments = 14
	mound_mesh.rings = 7
	mound_mesh.radius = 0.62
	mound_mesh.height = 0.26
	mound.mesh = mound_mesh
	mound.scale.z = 0.78
	mound.position.y = 0.03
	var soil := StandardMaterial3D.new()
	soil.albedo_color = Color("#70533c")
	soil.roughness = 1.0
	mound.material_override = soil
	burrow.add_child(mound)
	var mouth := MeshInstance3D.new()
	var opening := SphereMesh.new()
	opening.radial_segments = 12
	opening.rings = 6
	opening.radius = 0.23
	opening.height = 0.035
	mouth.mesh = opening
	mouth.scale.z = 0.65
	mouth.position = Vector3(0,0.167,0)
	var shadow := StandardMaterial3D.new()
	shadow.albedo_color = Color("#18120e")
	shadow.roughness = 1.0
	mouth.material_override = shadow
	burrow.add_child(mouth)

func box(parent: Node3D, point: Vector3, size: Vector3, color: Color) -> void:
	var prop := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	prop.mesh = mesh
	var surface := StandardMaterial3D.new()
	surface.albedo_color = color
	surface.roughness = 0.85
	prop.material_override = surface
	parent.add_child(prop)
	prop.position = point

func add_sites() -> void:
	var hearth := Node3D.new()
	add_child(hearth)
	hearth.position = at_ground(HEARTH)
	box(hearth,Vector3(0,0.25,0),Vector3(1.08,0.48,0.82),Color("#53443c"))
	box(hearth,Vector3(0,0.51,0),Vector3(1.02,0.08,0.75),Color("#292c2e"))
	box(hearth,Vector3(0.33,0.57,0.13),Vector3(0.27,0.07,0.30),Color("#766c58"))
	var pen := Node3D.new()
	add_child(pen)
	pen.position = at_ground(PEN)
	var timber := Color("#66523c")
	for x in [-2.0,2.0]:
		for z in [-1.8,1.8]:
			box(pen,Vector3(x,0.56,z),Vector3(0.2,1.12,0.18),timber)
		for y in [0.4,0.77]:
			box(pen,Vector3(x,y,0),Vector3(0.13,0.12,3.6),timber)
	box(pen,Vector3(0,0.66,-1.8),Vector3(4.0,0.12,0.13),timber)

func summary() -> String:
	return "%s · Arrows %d · Raw %d/%d · Camp food %d · HP %d"%[tool,arrows,raw,BAG,cooked,roundi(hp)]

func snapshot() -> Dictionary:
	return {"records":records.duplicate(true),"elapsed":elapsed,"raw":raw,"cooked":cooked,"hides":hides,
		"arrows":arrows,"hp":hp,"tool":tool,"milk_at":milk_at,"hunt_at":hunt_at}

static func valid_snapshot(value: Variant) -> bool:
	if not value is Dictionary:
		return false
	if value.is_empty():
		return true
	for key in ["raw","cooked","hides","arrows"]:
		if not value.get(key) is int or value[key]<0:
			return false
	for key in ["elapsed","hp","milk_at","hunt_at"]:
		if not value.get(key) is float or not is_finite(value[key]) or value[key]<0:
			return false
	if value.raw>BAG or value.hp<1.0 or value.hp>100.0 or value.get("tool") not in ["Spear","Bow"]:
		return false
	if not value.get("records") is Array or value.records.size()!=24:
		return false
	for animal in value.records:
		if not animal is Dictionary or animal.get("kind") not in FAUNA or not animal.get("region") is int:
			return false
		if animal.region<0 or animal.region>=HABITATS.size() or HABITATS[animal.region][0]!=animal.kind:
			return false
		if not animal.get("ordinal") is int or animal.ordinal<0 or animal.ordinal>=HABITATS[animal.region][2]:
			return false
		if not animal.get("point") is Vector2 or not animal.point.is_finite() or animal.point.abs().length()>180:
			return false
		for key in ["hp","yaw","dead","threat"]:
			if not animal.get(key) is float or not is_finite(animal[key]):
				return false
		if not animal.get("food") is int or animal.food< -1 or animal.food>10 or not animal.get("fed") is bool or not animal.get("penned") is bool:
			return false
	return true
