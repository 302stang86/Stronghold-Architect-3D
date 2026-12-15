extends Node3D

const ARRIVAL_DISTANCE = 1.5
const BLOCKED_ORDER_SECONDS = 12.0
const TRAIN_SECONDS = 15.0
const TEMPLATES = {"House": [25, 10, 30, 2], "Barracks": [35, 25, 40, 3], "Farmland": [15, 0, 20, 2], "Stockpile": [20, 5, 20, 2], "Granary": [20, 10, 25, 2], "Treasury": [25, 20, 30, 2], "Smelter": [25, 20, 30, 2], "Blacksmith": [25, 20, 30, 2], "Kitchen": [20, 10, 25, 2], "Library": [25, 15, 30, 2], "Mining camp": [15, 5, 20, 2], "Lumber camp": [15, 5, 20, 2], "Wall section": [5, 18, 20, 2], "Watchtower": [10, 25, 30, 2], "Gatehouse": [20, 30, 40, 3], "Keep": [40, 60, 60, 4], "Battering ram": [30, 5, 30, 2], "Catapult": [45, 10, 40, 3], "Trebuchet": [65, 20, 50, 3]}
const SIEGE = {"Battering ram": [5.0, 32.0, 3.0], "Catapult": [30.0, 26.0, 4.0], "Trebuchet": [45.0, 38.0, 6.0]}
const STRUCTURE_HP = {"Wall section": 180.0, "Watchtower": 220.0, "Gatehouse": 180.0, "Keep": 300.0, "Barracks": 160.0}
const Nature = preload("res://systems/nature_models.gd")
const RESOURCES = {"wood": [10, 5], "stone": [8, 8], "ore": [6, 10], "gold_ore": [4, 12], "silver_ore": [4, 12], "copper_ore": [6, 10], "clay": [8, 8], "food": [8, 5], "fish": [8, 5]}
const CROPS = {"Wheat": "grain", "Vegetables": "food", "Barley": "food", "Flax": "cloth"}
const DIFFICULTIES = ["Peaceful", "Easy", "Normal", "Hard"]
const MILITARY = ["Guard", "Swordsman", "Spearman", "Archer"]
var sites: Array = []
var visuals: Array[Node3D] = []
var jobs: Dictionary = {}
var paths: Dictionary = {}
var retry: Dictionary = {}
var ground: Node3D
var residents: Node3D
var economy: RefCounted
var military: Node3D
var difficulty:= 1
var message:= "Select a building or resource to assign residents."
var selected_ids: Array = []
var move_orders: Dictionary = {}
var move_queue: Dictionary = {}
var travel_delay: Dictionary = {}
var travel_goal: Dictionary = {}
var auto_builders:= true
var deposit_discovered: Callable
var staffing_timer:= 0.0
var rng:= RandomNumberGenerator.new()
var clock:= 0.0
var next_id:= 0

func setup(w: Node3D, r: Node3D, e: RefCounted, m: Node3D, seed_value: int, fresh: bool) -> void:
	ground = w;residents = r;economy = e;military = m;rng.seed = seed_value
	economy.physical = true;economy.gameplay = self;military.physical = true;military.gameplay = self
	set_difficulty(1)
	if fresh:
		var roles = ["Ruler", "Guard", "Guard", "Worker", "Worker", "Farmer", "Farmer", "Gatherer", "Gatherer", "Gatherer"]
		for i in roles.size():
			residents.profiles[i].role = roles[i]
			residents.profiles[i].x = -7.0 + float(i) * 1.5
			residents.profiles[i].z = 12.0 + float(i % 2) * 2.0
			residents.update_model(i)
		economy.stock.food = 180;economy.stock.iron = 6

	add_site("Stockpile", safe_point(Vector2(-5, 16)), true)
	add_site("Granary", safe_point(Vector2(8, 16)), true)
	add_site("Treasury", safe_point(Vector2(0, 7)), true)
	add_site("Farmland", safe_point(Vector2(0, 32)), true)
	if ground.frontier:
		generate_frontier_deposits()
	else:
		generate_classic_deposits()
	register_native_sites()
	if fresh:
		assign_count(3, 2, "Farmer")
		var wood:= first_site("wood")
		var stone:= first_site("stone")
		assign_count(wood, 1, "Gatherer");assign_count(stone, 1, "Gatherer")

func generate_frontier_deposits() -> void:

	var nearby:= ["wood", "stone", "ore", "food", "wood", "stone", "food", "clay"]
	var common:= ["wood", "wood", "stone", "stone", "ore", "ore", "food", "food", "clay", "copper_ore", "silver_ore", "gold_ore"]
	var outer:= ["wood", "stone", "ore", "food", "clay", "copper_ore", "copper_ore", "silver_ore", "silver_ore", "gold_ore", "gold_ore"]
	for order in nearby.size():
		var point:= frontier_deposit_position(35.0, 42.0 if order < 2 else 49.0)
		if point.is_finite(): add_site(nearby[order], point, true)
	for order in 14:
		var kind: String = common[order] if order < common.size() else common[rng.randi_range(0, common.size() - 1)]
		var point:= frontier_deposit_position(50.0, 84.0)
		if point.is_finite(): add_site(kind, point, true)
	for order in 18:
		var kind: String = outer[order] if order < outer.size() else outer[rng.randi_range(0, outer.size() - 1)]
		var point:= frontier_deposit_position(85.0, 165.0)
		if point.is_finite(): add_site(kind, point, true)

func frontier_deposit_position(near: float, far: float) -> Vector2:
	for attempt in 240:
		var angle:= rng.randf_range(0, TAU)
		var radius:= sqrt(rng.randf_range(near * near, far * far))
		var point:= Vector2.from_angle(angle) * radius
		if frontier_deposit_clear(point): return point

	for x in range(-116, 117, 4):
		for z in range(-116, 117, 4):
			var point:= Vector2(x, z)
			if point.length() >= near and point.length() <= far and frontier_deposit_clear(point): return point
	return Vector2.INF

func frontier_deposit_clear(point: Vector2) -> bool:
	if absf(point.x) > 116 or absf(point.y) > 116 or not military.dry(point): return false
	for site in sites:
		if site.pos.distance_squared_to(point) < 81.0: return false
	return true

func generate_classic_deposits() -> void:
	for k in RESOURCES:
		var copies: int = 3 if k in ["wood", "stone", "ore"] else 1
		var biome: String = str(ground.get("biome")) if ground.get("biome") != null else "Plains"
		if biome == "Highlands" and k in ["stone", "ore", "silver_ore", "copper_ore"]: copies += 2
		if biome in ["Riverlands", "Coastal"] and k in ["clay", "fish", "food"]: copies += 2
		if k == "fish" and biome not in ["Riverlands", "Coastal"]: continue
		for j in copies:
			var angle:= rng.randf_range(0, TAU)
			var radius:= rng.randf_range(38, 60)
			var pos:= safe_point(Vector2(cos(angle), sin(angle)) * radius)
			if k == "fish":
				var found:= false
				for x in range(-100, 101, 4):
					if found: break
					for z in range(-100, 101, 4):
						var q:= Vector2(x, z)
						if not military.dry(q): continue
						if military.dry(q + Vector2(5, 0)) and military.dry(q - Vector2(5, 0)) and military.dry(q + Vector2(0, 5)) and military.dry(q - Vector2(0, 5)): continue
						var used:= false
						for s in sites:
							if q.distance_to(s.pos) < 9: used = true;break
						if not used: pos = q;found = true;break
				if not found: continue
			add_site(k, pos, true)
func set_difficulty(i: int) -> void:
	difficulty = clampi(i, 0, 3);military.auto_raids = difficulty != 0
	military.raid_interval = [600.0, 600.0, 360.0, 180.0][difficulty]
	military.next_raid = [600.0, 600.0, 360.0, 180.0][difficulty]
	military.raid_size = [0, 3, 4, 6][difficulty]

func safe_point(p: Vector2) -> Vector2:
	for n in 100:
		var q:= p + Vector2(rng.randf_range(-10, 10), rng.randf_range(-10, 10)) if n > 0 else p
		if absf(q.x) > 120 or absf(q.y) > 120 or not military.dry(q): continue
		var occupied:= false
		for s in sites:
			if q.distance_to(s.pos) < 9: occupied = true;break
		if not occupied: return q
	for x in range(-100, 101, 10):
		for z in range(-100, 101, 10):
			var point:= Vector2(x, z)
			if not military.dry(point): continue
			var used:= false
			for s in sites:
				if point.distance_to(s.pos) < 9: used = true;break
			if not used: return point
	return p

func first_site(kind: String) -> int:
	for i in sites.size():
		if sites[i].kind == kind and sites[i].complete and not sites[i].get("destroyed", false): return i
	return -1

func add_site(kind: String, p: Vector2, complete: bool) -> int:
	var s = {"id": next_id, "kind": kind, "pos": p, "complete": complete, "progress": 0.0, "remaining": 120, "crop": "Vegetables", "queue": [], "rotation": 0, "health": max_health(kind), "destroyed": false, "repair": false, "native": "", "siege_cd": 0.0}
	next_id += 1;sites.append(s);visuals.append(render_site(s))
	return sites.size() - 1

func render_site(s: Dictionary) -> Node3D:
	var a:= Node3D.new();add_child(a);a.position = Vector3(s.pos.x, ground.height(s.pos.x, s.pos.y), s.pos.y)
	a.rotation.y = float(s.rotation) * PI / 2
	if s.get("destroyed", false):
		var extent:= Vector2(5, 4)
		if not str(s.get("native", "")).is_empty() and ground.get("siege_groups") != null and ground.siege_groups.has(s.native):
			var size: Vector3 = ground.siege_groups[s.native].size
			extent = Vector2(size.x, size.z)
		var count:= clampi(int(maxf(extent.x, extent.y) * 2), 9, 80)
		for i in count:
			var t:= float(i) / maxi(1, count - 1) - 0.5
			var point:= Vector3(t * extent.x, 0.35, sin(float(i) * 2.7) * extent.y * 0.38) if extent.x > extent.y else Vector3(sin(float(i) * 2.7) * extent.x * 0.38, 0.35, t * extent.y)
			var debris: Node3D = residents.box(a, point, Vector3(1.1, 0.6, 0.8), residents.material("#76736a"));debris.rotation.y = float(i) * 0.73
		add_tag(a, s);return a
	if not str(s.get("native", "")).is_empty():
		set_native_state(s);add_tag(a, s);return a
	var mat: Material = residents.material("#997b4b" if s.complete else "#b8b08b")
	if RESOURCES.has(s.kind):
		Nature.resource(s.kind, a)
	elif s.kind == "Farmland":
		residents.box(a, Vector3(0, 0.1, 0), Vector3(7, 0.2, 7), residents.material("#72583c"))
		if s.complete:
			var field:= Nature.wheat(Vector2(6, 6.4))
			field.position.y = 0.2
			a.add_child(field)
		else:
			for i in 5: residents.box(a, Vector3(i * 1.2 - 2.4, 0.25, 0), Vector3(0.55, 0.2, 6), residents.material("#5c432c"))
	elif s.kind in ["Stockpile", "Treasury", "Granary"]:
		residents.box(a, Vector3(0, 0.15, 0), Vector3(5, 0.3, 5), mat)
		for i in 3: residents.box(a, Vector3(i * 1.4 - 1.4, 0.8, 0), Vector3(1.2, 1.2, 1.2), mat)
	else:
		residents.box(a, Vector3(0, 0.12, 0), Vector3(7, 0.24, 6), mat)
		if s.complete and SIEGE.has(s.kind):
			for side in [-1, 1]:
				residents.box(a, Vector3(side * 1.3, 0.6, 0), Vector3(0.45, 1.1, 3.5), mat)
				for z in [-1.4, 1.4]: residents.ball(a, Vector3(side * 1.5, 0.6, z), 0.55, residents.material("#544331"))
			if s.kind == "Battering ram": residents.box(a, Vector3(0, 1.5, 0), Vector3(0.55, 0.55, 4.8), residents.material("#83603a"))
			else:
				residents.box(a, Vector3(0, 1.6, 0), Vector3(0.6, 3.0, 0.65), mat)
				var arm: Node3D = residents.box(a, Vector3(0, 2.3, 0), Vector3(0.4, 0.4, 5 if s.kind == "Trebuchet" else 3.6), mat);arm.rotation.x = - 0.55
				residents.ball(a, Vector3(0, 3.4, 1.3), 0.55, residents.material("#66625a"))
		elif s.complete and s.kind == "Wall section":
			var wall: MeshInstance3D = residents.box(a, Vector3(0, 1.8, 0), Vector3(7, 3.6, 1.2), ground.mat("stone"));wall.create_convex_collision()
		elif s.complete and s.kind == "Gatehouse":
			for side in [-1, 1]:
				var post: MeshInstance3D = residents.box(a, Vector3(side * 2.6, 2, 0), Vector3(2.0, 4, 2), ground.mat("stone"));post.create_convex_collision()
			residents.box(a, Vector3(0, 4, 0), Vector3(7, 1, 2), mat)
		elif s.complete and s.kind == "Watchtower":
			var tower: MeshInstance3D = residents.box(a, Vector3(0, 3, 0), Vector3(4, 6, 4), ground.mat("stone"));tower.create_convex_collision()
			residents.box(a, Vector3(0, 6, 0), Vector3(5, 0.6, 5), mat)
		elif s.complete:
			var featured_stone: bool = s.kind in ["Keep", "Barracks", "Blacksmith", "Smelter"]
			var shell: MeshInstance3D = residents.box(a, Vector3(0, 1.5, 0), Vector3(6, 3, 5), ground.mat("stone" if featured_stone else "plaster"))
			shell.create_convex_collision()
			for side in [-1.0, 1.0]:
				var roof: Node3D = residents.box(a, Vector3(0, 3.61, side * 1.48), Vector3(7, 0.22, 3.4), ground.mat("roof"))
				roof.rotation.x = side * 0.43
				for x in [-1.9, 1.9]:
					residents.box(a, Vector3(x, 1.89, side * 2.56), Vector3(0.72, 0.75, 0.1), residents.material("#302b27"))
					residents.box(a, Vector3(x, 1.48, side * 2.6), Vector3(0.98, 0.13, 0.29), ground.mat("wood"))
			if s.kind in ["House", "Blacksmith", "Smelter", "Kitchen"]:
				residents.box(a, Vector3(2.0, 3.85, -1.25), Vector3(0.75, 2, 0.75), ground.mat("stone"))
			if s.kind == "Barracks":
				residents.box(a, Vector3(0, 2.2, 2.63), Vector3(0.9, 0.94, 0.08), residents.material("#663e3c"))
			residents.box(a, Vector3(0, 1, 2.53), Vector3(1.4, 2, 0.1), residents.material("#533b28"))
		else:
			for side in [-1, 1]: residents.box(a, Vector3(side * 3, 0.8, 0), Vector3(0.18, 1.6, 5), mat)
	add_tag(a, s)
	if s.get("health", max_health(s.kind)) < max_health(s.kind) * 0.5: tint_damage(a)
	return a

func site_name(s: Dictionary) -> String:
	var names = {"ore": "Iron vein", "gold_ore": "Gold vein", "silver_ore": "Silver vein", "copper_ore": "Copper vein", "wood": "Timber grove", "stone": "Stone quarry", "food": "Wild berries", "fish": "Fishing spot", "clay": "Clay deposit"}
	return names.get(s.kind, s.kind) + (" • rubble" if s.get("destroyed", false) else " • blueprint" if not s.complete else " • damaged" if s.get("health", max_health(s.kind)) < max_health(s.kind) * 0.5 and not RESOURCES.has(s.kind) else "")

func placement_error(kind: String, p: Vector2) -> String:
	if not TEMPLATES.has(kind): return "Unknown template."
	if sites.size() >= 150: return "Site limit reached."
	if not military.dry(p): return "Choose dry land."
	for s in sites:
		if p.distance_to(s.pos) < (6.9 if kind in ["Wall section", "Gatehouse"] and s.kind in ["Wall section", "Gatehouse"] else 9.0): return "Too close to another site."

	if not ground.has_method("has_natural_water") and absf(p.x) < 25 and absf(p.y) < 25: return "Place templates outside the existing keep walls."
	var cost: Array = TEMPLATES[kind]
	if economy.amount("wood") < cost[0] or economy.amount("stone") < cost[1]: return "Need %d wood and %d stone." % [cost[0], cost[1]]
	return ""

func place(kind: String, p: Vector2, rotation: int = 0) -> String:
	var error:= placement_error(kind, p)
	if not error.is_empty():
		return error
	var cost: Array = TEMPLATES[kind]
	economy.spend("wood", cost[0]);economy.spend("stone", cost[1])
	var idx:= add_site(kind, p, false)
	sites[idx].rotation = posmod(rotation, 4);visuals[idx].rotation.y = float(sites[idx].rotation) * PI / 2
	if auto_builders: staff_construction()
	return ""

func role_matches(p: Dictionary, role: String) -> bool:
	if role == "Worker": return p.role in ["Worker", "Builder"]
	if role == "Gatherer": return p.role in ["Gatherer", "Miner", "Lumberjack"]
	return p.role == role

func assigned_site(idx: int) -> int:
	if idx < 0 or idx >= sites.size(): return -1
	var site: Dictionary = sites[idx]
	if not site.complete or site.kind not in ["Mining camp", "Lumber camp"]: return idx
	var best:= -1
	var distance:= INF
	for n in sites.size():
		var kind: String = sites[n].kind
		var matches: bool = kind == "wood" if site.kind == "Lumber camp" else kind in ["stone", "ore", "gold_ore", "silver_ore", "copper_ore", "clay"]
		if matches and ( not deposit_discovered.is_valid() or deposit_discovered.call(sites[n].pos)) and site.pos.distance_to(sites[n].pos) < distance:
			best = n
			distance = site.pos.distance_to(sites[n].pos)
	return best

func assign_count(idx: int, count: int, role: String) -> int:
	idx = assigned_site(idx)
	if idx < 0: return 0

	var current: Array = []
	for i in jobs:
		if jobs[i].site == idx and jobs[i].kind != "train" and role_matches(residents.profiles[i], role): current.append(i)
	for i in current.duplicate():
		if current.size() <= count: break
		if jobs[i].get("cargo", 0) > 0: continue
		jobs.erase(i);paths.erase(i);current.erase(i)
	for i in residents.profiles.size():
		if current.size() >= count: break
		var p: Dictionary = residents.profiles[i]
		if residents.away.has(i) or p.health <= 0 or not role_matches(p, role) or jobs.has(i) or move_orders.has(i) or residents.controlled == i: continue
		jobs[i] = {"site": idx, "kind": "work", "stage": "travel", "timer": 0.0, "cargo": 0, "resource": "", "dest": -1}
		residents.profiles[i].job = "Work";paths.erase(i);current.append(i)
	return current.size()

func assign_one(i: int, idx: int) -> bool:
	if i < 0 or i >= residents.profiles.size() or idx < 0 or idx >= sites.size(): return false
	var p: Dictionary = residents.profiles[i]
	if residents.away.has(i) or p.health <= 0 or jobs.get(i, {}).get("cargo", 0) > 0 or jobs.get(i, {}).get("kind") == "train": return false
	idx = assigned_site(idx)
	if idx < 0: return false
	var s: Dictionary = sites[idx]
	var role:= required_role(s)
	if not role_matches(p, role): return false
	var count:= 0
	for j in jobs.values():
		if j.site == idx: count += 1
	if count >= (TEMPLATES[s.kind][3] if not s.complete else 6) and jobs.get(i, {}).get("site", -1) != idx: return false
	jobs[i] = {"site": idx, "kind": "work", "stage": "travel", "timer": 0.0, "cargo": 0, "resource": "", "dest": -1};move_orders.erase(i);move_queue.erase(i);residents.profiles[i].job = "Work";clear_travel(i)
	return true

func required_role(s: Dictionary) -> String:
	if s.get("repair", false): return "Worker"
	if s.get("destroyed", false): return ""
	if not s.complete: return "Worker"
	if SIEGE.has(s.kind): return "Worker"
	if RESOURCES.has(s.kind) or s.kind in ["Mining camp", "Lumber camp"]: return "Gatherer"
	match s.kind:
		"Farmland": return "Farmer"
		"Smelter", "Blacksmith": return "Blacksmith"
		"Kitchen": return "Cook"
		"Library": return "Scholar"
		_: return ""

func storage_for(k: String, from: Vector2 = Vector2.ZERO) -> int:
	var kind: String = "Granary" if k in ["food", "grain", "fish"] else "Treasury" if k in ["gold", "gold_ore", "silver", "silver_ore"] else "Stockpile"
	var nearest:= -1
	var dist:= INF
	for i in sites.size():
		var s: Dictionary = sites[i]
		if s.kind == kind and s.complete and not s.get("destroyed", false) and from.distance_to(s.pos) < dist:
			nearest = i;dist = from.distance_to(s.pos)
	return nearest

func inbound_resources() -> Dictionary:
	var totals: Dictionary = {}
	for job in jobs.values():
		if job.stage == "deliver" and job.cargo > 0:
			totals[job.resource] = int(totals.get(job.resource, 0)) + job.cargo
	return totals

func capacity_for(k: String) -> int:
	var kind: String = "Granary" if k in ["food", "grain", "fish"] else "Treasury" if k in ["gold", "gold_ore", "silver", "silver_ore"] else "Stockpile"
	var cap:= 0
	for s in sites:
		if s.kind == kind and s.complete and not s.get("destroyed", false): cap += 250
	return cap

func housing() -> int:
	var cap:= 12
	for p in economy.construction.pieces:
		if p.kind == "Bed" and economy.construction.rooms.get(economy.construction.cell_key(p.x, p.z, p.level)) in ["Bedroom", "Barracks"]: cap += 2
	for s in sites:
		if s.kind == "House" and s.complete:
			if not str(s.get("native", "")).is_empty() and s.get("destroyed", false): cap -= 3
			elif str(s.get("native", "")).is_empty() and not s.get("destroyed", false): cap += 6
	return mini(75, cap)

func navigable_at(point: Vector2) -> bool:
	var bound: float = float(ground.get("map_size")) / 2.0 - 2.0 if ground.get("map_size") != null else 126.0
	if absf(point.x) > bound or absf(point.y) > bound or not military.dry(point): return false
	var query:= PhysicsPointQueryParameters3D.new()
	query.position = Vector3(point.x, ground.height(point.x, point.y) + 0.8, point.y)
	return get_world_3d().direct_space_state.intersect_point(query, 1).is_empty()

func route(i: int, start: Vector2, dest: Vector2) -> Array:
	var grid:= AStarGrid2D.new()
	var st:= Vector2i(roundi(start.x / 2), roundi(start.y / 2))
	var en:= Vector2i(roundi(dest.x / 2), roundi(dest.y / 2))
	var lo:= Vector2i(mini(st.x, en.x) - 14, mini(st.y, en.y) - 14)
	var hi:= Vector2i(maxi(st.x, en.x) + 14, maxi(st.y, en.y) + 14)
	grid.region = Rect2i(lo, hi - lo + Vector2i.ONE);grid.cell_size = Vector2(2, 2)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	var space:= get_world_3d().direct_space_state
	var bound: float = float(ground.get("map_size")) / 2 - 2 if ground.get("map_size") != null else 126
	var query:= PhysicsPointQueryParameters3D.new()
	for x in range(lo.x, hi.x + 1):
		for z in range(lo.y, hi.y + 1):
			var at:= Vector2(x * 2, z * 2)
			var blocked: bool = absf(at.x) > bound or absf(at.y) > bound or not military.dry(at)
			if not blocked:
				query.position = Vector3(at.x, ground.height(at.x, at.y) + 0.8, at.y)
				blocked = not space.intersect_point(query, 1).is_empty()
			if blocked: grid.set_point_solid(Vector2i(x, z))
	grid.set_point_solid(st, false);grid.set_point_solid(en, false)
	var points: Array = Array(grid.get_point_path(st, en, true))
	if not points.is_empty(): points.pop_front()
	return points

func approach(i: int, dest: Vector2, dt: float) -> bool:
	var actor: Node3D = residents.actors[i]
	var pos:= Vector2(actor.position.x, actor.position.z)
	if travel_goal.get(i, Vector2.INF) != dest:
		travel_goal[i] = dest
		travel_delay.erase(i)
	if pos.distance_to(dest) <= ARRIVAL_DISTANCE:
		clear_travel(i)
		return true
	var step:= minf(dt * 3.6, pos.distance_to(dest))
	var cached: Dictionary = paths.get(i, {})
	if cached.get("dest", Vector2.INF) != dest:
		cached = {"dest": dest, "points": route(i, pos, dest)};paths[i] = cached
	var points: Array = cached.points
	while not points.is_empty() and pos.distance_to(points[0]) < 0.7: points.pop_front()
	var waypoint: Vector2 = points[0] if not points.is_empty() else dest
	var dir:= pos.direction_to(waypoint)
	step = minf(step, pos.distance_to(waypoint))
	if step < 0.001: return false
	for a in [0.0, 0.55, - 0.55, 1.1, -1.1, 1.57, -1.57]:
		if residents.move_actor(i, dir.rotated(a), step):
			residents.animate(i, true)
			if a == 0.0:
				retry.erase(i)
				travel_delay[i] = maxf(0.0, float(travel_delay.get(i, 0.0)) - dt)
			else:
				retry[i] = float(retry.get(i, 0.0)) + dt
				travel_delay[i] = float(travel_delay.get(i, 0.0)) + dt
			if float(retry.get(i, 0.0)) > 3: paths.erase(i);retry.erase(i)
			return false
	travel_delay[i] = float(travel_delay.get(i, 0.0)) + dt
	retry[i] = float(retry.get(i, 0.0)) + dt
	if retry[i] > 2: paths.erase(i);retry.erase(i)
	return false

func clear_travel(i: int) -> void:
	paths.erase(i)
	retry.erase(i)
	travel_delay.erase(i)
	travel_goal.erase(i)

func route_blocked(i: int, seconds: float = 4.0) -> bool:
	return float(travel_delay.get(i, 0.0)) >= seconds

func dispatch_blocked_order(i: int) -> void:
	message = "%s could not reach the waypoint." % residents.profiles[i].name
	clear_travel(i)

func available_trainees() -> Array:
	var candidates: Array = []
	for i in residents.profiles.size():
		var profile: Dictionary = residents.profiles[i]
		if i != residents.controlled and not residents.away.has(i) and profile.health > 0 and profile.role != "Ruler" and profile.role not in MILITARY and not jobs.has(i) and not move_orders.has(i):
			candidates.append(i)
	return candidates

func job_status(i: int) -> String:
	if not jobs.has(i): return ""
	var job: Dictionary = jobs[i]
	var site: Dictionary = sites[job.site]
	if i == residents.controlled: return "Paused during direct control"
	if residents.profiles[i].job in ["Rest", "Hold"]: return "Assignment paused"
	if job.stage == "deliver":
		if capacity_for(job.resource) <= 0: return "Waiting for %s storage" % job.resource
		if economy.amount(job.resource) >= capacity_for(job.resource): return "%s storage full" % job.resource.capitalize()
		if route_blocked(i): return "Route to storage blocked"
		return "Delivering %d %s" % [job.cargo, job.resource]
	if site.get("work_paused", false): return "Site work paused"
	if route_blocked(i): return "Route blocked"
	if job.kind == "train":
		if site.queue.is_empty() or site.queue[0] != i: return "Waiting in training queue"
		if job.timer <= 0.0: return "Heading to barracks"
		return "%s in training · %d s left" % [job.resource, ceili(TRAIN_SECONDS - float(job.timer))]
	if site.get("destroyed", false) and not site.get("repair", false): return "Work site destroyed"
	var actor: Node3D = residents.actors[i]
	var position:= Vector2(actor.position.x, actor.position.z)
	return "Working" if position.distance_to(work_point(site)) <= ARRIVAL_DISTANCE else "Traveling to site"

func queue_training(idx: int, role: String, count: int) -> String:
	if idx < 0 or idx >= sites.size() or sites[idx].kind != "Barracks" or not sites[idx].complete or sites[idx].get("destroyed", false): return "Build a completed barracks first."
	if role not in military.CLASSES or count < 1 or count > 10: return "Choose a troop type and quantity."
	var candidates:= available_trainees()
	if candidates.size() < count: return "Need %d unassigned civilians. Release them from work first." % count
	for k in military.COSTS[role]:
		if economy.amount(k) < military.COSTS[role][k] * count: return "Not enough " + k + "."
	for k in military.COSTS[role]: economy.spend(k, military.COSTS[role][k] * count)
	for j in count:
		var i: int = candidates[j]
		jobs[i] = {"site": idx, "kind": "train", "stage": "travel", "timer": 0.0, "cargo": 0, "resource": role, "dest": -1}
		residents.profiles[i].job = "Work";sites[idx].queue.append(i)
	return ""

func work_point(s: Dictionary) -> Vector2:
	if not str(s.get("native", "")).is_empty(): return native_approach(s, Vector2(0, 16), 2.0)
	if s.complete and s.kind not in ["Farmland", "Stockpile", "Granary", "Treasury"] and not RESOURCES.has(s.kind):
		var entrance: Vector2 = s.pos + Vector2(0, 4).rotated( - float(s.rotation) * PI / 2)
		if s.kind == "Barracks" and not navigable_at(entrance):
			for quarter in [1, 3, 2]:
				var alternate: Vector2 = s.pos + Vector2(0, 4.4).rotated( - float(s.rotation + quarter) * PI / 2)
				if navigable_at(alternate): return alternate
		return entrance
	return s.pos

func idle_workers() -> Array:
	var idle: Array = []
	for i in residents.profiles.size():
		var profile: Dictionary = residents.profiles[i]
		if profile.health > 0 and profile.role in ["Worker", "Builder", "Farmer", "Gatherer", "Miner", "Lumberjack", "Cook", "Blacksmith", "Scholar"] and not jobs.has(i) and not move_orders.has(i) and not residents.away.has(i) and i != residents.controlled:
			idle.append(i)
	return idle

func staff_construction() -> void:
	var candidates: Array = []
	for i in sites.size():
		var site: Dictionary = sites[i]
		if ( not site.complete or site.get("repair", false)) and not site.get("manual_staffing", false) and not site.get("work_paused", false):
			candidates.append(i)
	candidates.sort_custom( func(a, b): return sites[a].get("priority", 1) > sites[b].get("priority", 1))
	for index in candidates:
		var kind: String = sites[index].kind
		assign_count(index, TEMPLATES[kind][3], "Worker")

func tick(dt: float) -> void:
	clock += dt
	staffing_timer -= dt
	if auto_builders and staffing_timer <= 0:
		staff_construction()
		staffing_timer = 1.0
	for s in sites: s.siege_cd = maxf(0.0, float(s.get("siege_cd", 0.0)) - dt)
	for i in move_orders.keys():
		if i >= residents.profiles.size() or residents.profiles[i].health <= 0 or jobs.has(i) or residents.away.has(i):
			move_orders.erase(i)
			move_queue.erase(i)
			continue
		if i == residents.controlled: continue
		var arrived:= approach(i, move_orders[i], dt)
		var blocked:= route_blocked(i, BLOCKED_ORDER_SECONDS)
		if blocked: dispatch_blocked_order(i)
		if arrived or blocked:
			var pending: Array = move_queue.get(i, [])
			if pending.is_empty():
				move_orders.erase(i)
				move_queue.erase(i)
			else:
				move_orders[i] = pending.pop_front()
				paths.erase(i)

	for i in residents.actors.size():
		var a: Node3D = residents.actors[i]
		var marker:= a.get_node_or_null("Cargo")
		var carried: int = jobs.get(i, {}).get("cargo", 0)
		if carried > 0 and marker == null:
			marker = residents.box(a, Vector3(0, 1.1, 0.42), Vector3(0.55, 0.5, 0.35), residents.material("#b39662"));marker.name = "Cargo"
		elif carried <= 0 and marker != null: marker.queue_free()

	for s in sites:
		if RESOURCES.has(s.kind):
			s.progress += dt
			if s.progress >= 15: s.remaining = mini(120, s.remaining + 8);s.progress = 0.0
	for i in jobs.keys():
		if not jobs.has(i): continue
		if i >= residents.profiles.size() or residents.profiles[i].health <= 0:
			if i < residents.profiles.size() and jobs[i].kind == "train": sites[jobs[i].site].queue.erase(i)
			jobs.erase(i);continue
		if i == residents.controlled or residents.profiles[i].job == "Rest" or residents.profiles[i].job == "Hold": continue
		var j: Dictionary = jobs[i]
		var s: Dictionary = sites[j.site]
		if s.get("work_paused", false) and j.stage != "deliver": continue
		if s.get("destroyed", false) and not s.get("repair", false) and j.stage != "deliver": continue
		if j.kind == "train":
			if not approach(i, work_point(s), dt): continue
			if s.queue.is_empty() or s.queue[0] != i: continue
			j.timer += dt
			if j.timer >= TRAIN_SECONDS:
				military.finish_training(i, j.resource);s.queue.pop_front();jobs.erase(i);message = "Troop training completed."
				if s.has("rally"):
					military.order([i], "Rally", s.rally)
			continue
		if j.stage == "deliver":
			var dest: int = storage_for(j.resource, s.pos)
			if dest < 0: continue
			if not approach(i, sites[dest].pos, dt): continue
			var added: int = economy.produce(j.resource, j.cargo)
			j.cargo -= added
			if j.cargo <= 0: j.stage = "travel";j.timer = 0.0
			continue
		if not role_matches(residents.profiles[i], required_role(s)):
			jobs.erase(i);continue
		if not approach(i, work_point(s), dt): continue
		residents.animate_work(i, s.kind)
		if s.get("repair", false):
			s.health = minf(max_health(s.kind), s.health + dt * 12)
			if s.health >= max_health(s.kind):
				s.repair = false;s.destroyed = false;s.complete = true;rebuild_site(j.site);message = s.kind + " repaired."
				for k in jobs.keys():
					if jobs[k].site == j.site and jobs[k].kind == "work" and jobs[k].stage != "deliver" and role_matches(residents.profiles[k], "Worker"): jobs.erase(k)
			continue
		if not s.complete:
			s.progress += dt
			visuals[j.site].get_node("Tag").text = "%s • %.0f%%" % [s.kind, 100 * s.progress / TEMPLATES[s.kind][2]]
			if s.progress >= TEMPLATES[s.kind][2]:
				s.complete = true;s.progress = 0.0;s.health = max_health(s.kind)
				visuals[j.site].queue_free();visuals[j.site] = render_site(s)
				message = s.kind + " completed."
				for k in jobs.keys():
					if jobs[k].site == j.site and role_matches(residents.profiles[k], "Worker"): jobs.erase(k)
			continue
		if SIEGE.has(s.kind):
			if s.get("siege_cd", 0.0) <= 0:
				var spec: Array = SIEGE[s.kind]
				var target: int = military.nearest_enemy(s.pos, spec[0])
				if target >= 0 and (s.kind != "Battering ram" or military.clear_shot(residents.actors[i], military.actors[target])):
					if s.kind == "Battering ram" or economy.spend("stone", 1):
						military.siege_hit(target, spec[1], visuals[j.site].position + Vector3.UP * 2.0)
						s.siege_cd = spec[2]
			continue
		j.timer += dt
		var resource: String = ""
		var qty:= 0
		if RESOURCES.has(s.kind):
			if j.timer < RESOURCES[s.kind][1]: continue
			resource = "food" if s.kind == "fish" else s.kind;qty = mini(s.remaining, RESOURCES[s.kind][0]);s.remaining -= qty
		elif s.kind == "Farmland":
			if j.timer < 8: continue
			resource = CROPS[s.crop];qty = 12
		elif s.kind == "Smelter":
			if j.timer < 8: continue
			if economy.spend("ore", 2): resource = "iron";qty = 3
			elif economy.spend("gold_ore", 2): resource = "gold";qty = 4
			elif economy.spend("silver_ore", 2): resource = "silver";qty = 3
			elif economy.spend("copper_ore", 2): resource = "copper";qty = 3
		elif s.kind == "Blacksmith":
			if j.timer < 10: continue
			if economy.amount("iron") >= 2 and economy.amount("wood") >= 1:
				economy.spend("iron", 2);economy.spend("wood", 1);resource = "tools";qty = 1
		elif s.kind == "Kitchen":
			if j.timer < 8: continue
			if economy.spend("grain", 3): resource = "food";qty = 10
		elif s.kind == "Library":
			if j.timer < 10: continue
			resource = "research";qty = 3
		j.timer = 0.0
		if qty > 0: j.resource = resource;j.cargo = qty;j.stage = "deliver"

func snapshot() -> Dictionary:
	return {"version": 2, "sites": sites.duplicate(true), "jobs": jobs.duplicate(true), "next_id": next_id, "difficulty": difficulty, "auto_builders": auto_builders, "moves": move_orders.duplicate(), "move_queue": move_queue.duplicate(true)}

static func valid(d: Variant) -> bool:
	if not d is Dictionary or d.get("version") not in [1, 2] or not d.get("sites") is Array or d.sites.size() > 150 or not d.get("jobs") is Dictionary or not d.get("difficulty") is int or d.difficulty < 0 or d.difficulty > 3: return false
	if not d.get("next_id") is int or d.next_id < 0: return false
	if not d.get("auto_builders", true) is bool: return false
	var moves: Variant = d.get("moves", {})
	var queued: Variant = d.get("move_queue", {})
	if not moves is Dictionary or not queued is Dictionary: return false
	for id in moves:
		if not id is int or id < 0 or id >= 75 or not valid_destination(moves[id]): return false
	for id in queued:
		if not moves.has(id) or not queued[id] is Array or queued[id].size() > 8: return false
		for point in queued[id]:
			if not valid_destination(point): return false
	for s in d.sites:
		if not s is Dictionary or ( not TEMPLATES.has(s.get("kind")) and not RESOURCES.has(s.get("kind"))): return false
		if not s.get("pos") is Vector2 or not s.pos.is_finite() or s.pos.length() > 730 or not s.get("complete") is bool or not s.get("queue") is Array: return false
		if not s.get("remaining") is int or s.remaining < 0 or s.remaining > 120 or not s.get("crop") in CROPS: return false
		if not (s.get("progress") is float or s.get("progress") is int) or not is_finite(float(s.progress)) or s.progress < 0: return false
		if not s.get("rotation") is int or not s.get("id") is int: return false
		if d.version == 2:
			if not military_number(s.get("health"), 0, 300) or not s.get("destroyed") is bool or not s.get("repair") is bool or not s.get("native") is String or not military_number(s.get("siege_cd"), 0, 10): return false
		if s.has("rally") and (s.kind != "Barracks" or not valid_destination(s.rally)): return false
		if not s.get("priority", 1) is int or s.get("priority", 1) not in [0, 1, 2]: return false
		if not s.get("manual_staffing", false) is bool or not s.get("work_paused", false) is bool: return false
		for i in s.queue:
			if not i is int or i < 0 or i >= 75: return false
	for i in d.jobs:
		if not i is int or i < 0 or i >= 75: return false
		var j = d.jobs[i]
		if not j is Dictionary or not j.get("site") is int or j.site < 0 or j.site >= d.sites.size() or j.get("kind") not in ["work", "train"] or j.get("stage") not in ["travel", "deliver"]: return false
		if not j.get("cargo") is int or j.cargo < 0 or j.cargo > 20 or not (j.get("timer") is float or j.get("timer") is int) or not is_finite(float(j.timer)): return false
		if not j.get("resource") is String: return false
		if j.kind == "train" and (j.resource not in ["Swordsman", "Spearman", "Archer"] or d.sites[j.site].kind != "Barracks"): return false
		if j.stage == "deliver" and j.resource not in ["wood", "stone", "gold", "food", "grain", "ore", "iron", "cloth", "leather", "tools", "research", "gold_ore", "silver_ore", "copper_ore", "silver", "copper", "clay", "fish"]: return false
	return true

static func valid_destination(point: Variant) -> bool:
	return point is Vector2 and point.is_finite() and point.length() <= 730

func restore(d: Dictionary) -> void:
	auto_builders = d.get("auto_builders", true)
	move_orders = d.get("moves", {}).duplicate()
	move_queue = d.get("move_queue", {}).duplicate(true)
	for a in visuals: a.queue_free()
	visuals.clear();sites = d.sites.duplicate(true);jobs = d.jobs.duplicate(true);next_id = d.next_id
	difficulty = d.difficulty;military.raid_interval = [600.0, 600.0, 360.0, 180.0][difficulty];military.raid_size = [0, 3, 4, 6][difficulty]
	for s in sites:
		s.merge({"health": max_health(s.kind), "destroyed": false, "repair": false, "native": "", "siege_cd": 0.0}, false)
		if not str(s.native).is_empty(): set_native_state(s)
		visuals.append(render_site(s))
	if d.version == 1: register_native_sites()


static func military_number(v: Variant, lo: float, hi: float) -> bool:
	return (v is int or v is float) and is_finite(float(v)) and v >= lo and v <= hi

func max_health(kind: String) -> float:
	return STRUCTURE_HP.get(kind, 140.0 if SIEGE.has(kind) else 100.0)

func add_tag(a: Node3D, s: Dictionary) -> void:
	var tag:= Label3D.new();tag.name = "Tag";tag.text = site_name(s);tag.position.y = 4.1 if not RESOURCES.has(s.kind) else 3.8;tag.font_size = 24;tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED;tag.modulate = Color("#f2e5b9");a.add_child(tag)

func tint_damage(a: Node3D) -> void:
	for n in a.get_children():
		if n is MeshInstance3D: n.material_override = residents.material("#6d625b")

func register_native_sites() -> void:
	if ground.get("siege_groups") == null: return
	for key in ground.siege_groups:
		if sites.any( func(s): return s.get("native", "") == key): continue
		if sites.size() >= 150: break
		var g: Dictionary = ground.siege_groups[key]
		var idx:= add_site(g.kind, g.pos, true)
		sites[idx].native = key
		rebuild_site(idx)

func set_native_state(s: Dictionary) -> void:
	if ground.get("siege_groups") == null or not ground.siege_groups.has(s.native): return
	for n in ground.siege_groups[s.native].nodes:
		if n is MeshInstance3D and n.mesh is CylinderMesh and n.get_child_count() == 0: n.create_convex_collision()
		n.visible = not s.destroyed
		for child in n.get_children():
			if child is StaticBody3D: child.collision_layer = 0 if s.destroyed else 1
		if not n.has_meta("original_material"): n.set_meta("original_material", n.material_override)
		n.material_override = residents.material("#6d625b") if s.health < max_health(s.kind) * 0.5 else n.get_meta("original_material")

func rebuild_site(idx: int) -> void:
	var s: Dictionary = sites[idx]
	if not str(s.get("native", "")).is_empty(): set_native_state(s)
	var old: Node3D = visuals[idx];remove_child(old);old.queue_free()
	visuals[idx] = render_site(s);paths.clear()

func native_approach(s: Dictionary, from: Vector2, margin: float) -> Vector2:
	if str(s.get("native", "")).is_empty() or ground.get("siege_groups") == null or not ground.siege_groups.has(s.native):
		return s.pos + from.direction_to(s.pos) * - margin
	var size: Vector3 = ground.siege_groups[s.native].size
	var delta:= from - Vector2(s.pos)
	var half:= Vector2(size.x, size.z) * 0.5
	var q:= delta.clamp( - half, half)
	if absf(delta.x) > half.x or absf(delta.y) > half.y:
		var dir:= q.direction_to(delta)
		return s.pos + q + dir * margin
	return s.pos + Vector2(0, half.y + margin)

func target_distance(s: Dictionary, p: Vector2) -> float:
	if not str(s.get("native", "")).is_empty() and ground.get("siege_groups") != null and ground.siege_groups.has(s.native):
		var size: Vector3 = ground.siege_groups[s.native].size
		var half:= Vector2(size.x, size.z) * 0.5
		var delta:= p - Vector2(s.pos)
		return delta.distance_to(delta.clamp( - half, half))
	return p.distance_to(s.pos)

func nearest_structure(p: Vector2) -> int:
	var best:= -1; var distance:= INF
	for i in sites.size():
		var s: Dictionary = sites[i]
		if RESOURCES.has(s.kind) or not s.complete or s.destroyed: continue
		var d:= target_distance(s, p)
		if s.kind not in ["Wall section", "Gatehouse", "Watchtower"]: d += 12
		if d < distance: distance = d;best = i
	return best

func damage_site(idx: int, amount: float) -> bool:
	if idx < 0 or idx >= sites.size(): return false
	var s: Dictionary = sites[idx]
	if RESOURCES.has(s.kind) or not s.complete or s.destroyed: return false
	var previous: float = s.health
	s.health = maxf(0, s.health - amount)
	if s.health <= 0:
		s.destroyed = true;s.repair = false
		for i in jobs.keys():
			if jobs[i].site == idx:

				if jobs[i].stage == "deliver": continue
				jobs.erase(i)
		s.queue.clear();rebuild_site(idx)
		message = s.kind + " destroyed — breach!"
	elif previous >= max_health(s.kind) * 0.5 and s.health < max_health(s.kind) * 0.5: rebuild_site(idx)
	return true

func repair_site(idx: int) -> String:
	if idx < 0 or idx >= sites.size(): return "Select a structure."
	var s: Dictionary = sites[idx]
	if RESOURCES.has(s.kind) or not s.complete or s.health >= max_health(s.kind) or s.repair: return "No repair needed or already queued."
	var c: Array = TEMPLATES[s.kind]
	var fraction: float = 1 - s.health / max_health(s.kind)
	var wood:= ceili(c[0] * fraction); var stone:= ceili(c[1] * fraction)
	if economy.amount("wood") < wood or economy.amount("stone") < stone: return "Need %d wood / %d stone." % [wood, stone]
	economy.spend("wood", wood);economy.spend("stone", stone)
	s.repair = true
	for i in jobs.keys():
		if jobs[i].site == idx and jobs[i].stage != "deliver" and jobs[i].kind != "train" and not role_matches(residents.profiles[i], "Worker"): jobs.erase(i)
	s.manual_staffing = false
	if auto_builders: staff_construction()
	return ""


func breach_route(pos: Vector2, destination: Vector2) -> Vector2:
	var best:= Vector2.INF
	var distance:= INF
	for s in sites:
		if not s.destroyed or s.kind not in ["Wall section", "Gatehouse"]: continue
		var q:= Vector2(s.pos)
		if not str(s.native).is_empty() and ground.get("siege_groups") != null and ground.siege_groups.has(s.native):
			var size: Vector3 = ground.siege_groups[s.native].size
			var half:= Vector2(size.x, size.z) * 0.5
			q = s.pos + (pos - Vector2(s.pos)).clamp( - half * 0.8, half * 0.8)
		var score:= pos.distance_to(q) + q.distance_to(destination)
		if score < distance: distance = score;best = q
	return best
