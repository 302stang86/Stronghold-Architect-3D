extends Node3D
const FORMATIONS=["Line","Column","Wedge","Box"]
const CLASSES=["Swordsman","Spearman","Archer"]
const ROLES=["Guard","Swordsman","Spearman","Archer"]
const COSTS={"Swordsman":{"gold":15,"iron":2},"Spearman":{"gold":12,"wood":3,"iron":1},"Archer":{"gold":12,"wood":4,"cloth":2}}
const RANGE={"Guard":2.2,"Swordsman":2.2,"Spearman":3.2,"Archer":15.0}
const DAMAGE={"Guard":14.0,"Swordsman":20.0,"Spearman":17.0,"Archer":13.0}
var residents:Node3D
var ground:Node3D
var economy:RefCounted
var enemies:Array=[]
var actors:Array[Node3D]=[]
var orders:Dictionary={}
var cooldowns:Dictionary={}
var next_raid:=60.0
var raids:=0
var defeated:=0
var elapsed:=0.0
var message:="First raid in 60 simulated seconds."
var auto_raids:=true
var physical:=false
var gameplay:Node3D
var raid_interval:=120.0
var raid_size:=6
var starter_claimed:=false
const STARTER_KIT={"gold":40,"wood":10,"iron":6,"cloth":4}

func setup(w:Node3D,r:Node3D,e:RefCounted)->void:
	ground=w;residents=r;economy=e

func soldiers()->Array:
	var result:Array=[]
	for i in residents.profiles.size():
		if not residents.away.has(i) and residents.profiles[i].health>0 and residents.profiles[i].role in ROLES:result.append(i)
	return result

func claim_starter()->String:
	if physical:return "Build a barracks; standard starter equipment is provided."
	if starter_claimed:return "Starter equipment already claimed."
	# One-time delivery may temporarily exceed normal production storage.
	for k in STARTER_KIT:economy.set_amount(k,mini(1000000,economy.amount(k)+STARTER_KIT[k]))
	starter_claimed=true
	return ""

func training_error(i:int,role:String)->String:
	if i<0 or i>=residents.profiles.size() or role not in CLASSES:return "Select a resident and class."
	var p:Dictionary=residents.profiles[i]
	if p.health<=0 or p.role=="Ruler":return "Select a living non-ruler resident."
	if p.role==role:return "Already trained in this class."
	for k in COSTS[role]:
		if economy.amount(k)<COSTS[role][k]:return "Not enough %s (need %d, have %d)." %[k,COSTS[role][k],economy.amount(k)]
	return ""

func train(i:int,role:String)->String:
	if physical:return "Train troops at a completed barracks."
	var err:=training_error(i,role)
	if not err.is_empty():return err
	var p:Dictionary=residents.profiles[i]
	for k in COSTS[role]:economy.spend(k,COSTS[role][k])
	finish_training(i,role)
	return ""

func finish_training(i:int,role:String)->void:
	var p:Dictionary=residents.profiles[i]
	p.role=role;p.job="Patrol";p.outfit="Leather armor" if role=="Archer" else "Chainmail"
	residents.update_model(i);orders.erase(i)

func order(indices:Array,kind:String,point:Vector2,append:bool=false,formation:String="Line")->void:
	var available:=soldiers()
	var selected:=indices.filter(func(id):return id in available)
	var center:=Vector2.ZERO
	for id in selected:
		center+=position2(residents.actors[id])
	if not selected.is_empty():
		center/=selected.size()
	var forward:=center.direction_to(point)
	if forward.is_zero_approx():
		forward=Vector2.UP
	var lateral:=forward.orthogonal()
	for slot in selected.size():
		var id:int=selected[slot]
		var destination:=point
		if kind in ["Rally","Attack move"]:
			var offset:=formation_offset(slot,selected.size(),formation)
			var candidate:=point+lateral*offset.x+forward*offset.y
			var bound:float=float(ground.get("map_size"))*.5-2 if ground.has_method("has_natural_water") else 126.0
			if absf(candidate.x)<=bound and absf(candidate.y)<=bound and dry(candidate):
				destination=candidate
		var command:={"kind":kind,"point":destination}
		if append and orders.get(id,{}).get("kind") in ["Rally","Attack move"]:
			var pending:Array=orders[id].get("pending",[])
			if pending.size()<8:
				pending.append(command)
				orders[id].pending=pending
		else:
			orders[id]=command

func patrol(indices:Array,first:Vector2,second:Vector2)->void:
	for id in soldiers():
		if id not in indices:continue
		orders[id]={"kind":"Patrol route","point":first,"route":[first,second],"leg":0,"missed":0}
		if physical:gameplay.clear_travel(id)

func formation_offset(slot:int,count:int,formation:String)->Vector2:
	match formation:
		"Column":
			return Vector2(0,-float(slot)*1.5)
		"Wedge":
			var rank:=ceili(slot/2.0)
			return Vector2(rank*1.5*(1 if slot%2==1 else -1),-rank*1.5)
		"Box":
			var width:=ceili(sqrt(count))
			return Vector2((slot%width-(width-1)*.5)*1.5,-floorf(float(slot)/width)*1.5)
	return Vector2((slot-(count-1)*.5)*1.5,0)

func position2(a:Node3D)->Vector2:
	return Vector2(a.position.x,a.position.z)

func dry(point:Vector2)->bool:
	return not (ground.has_method("has_natural_water") and ground.has_natural_water() and ground.height(point.x,point.y)<.2)

func spawnpoint(i:int)->Vector2:
	for radius in [32.0,24.0,18.0,12.0]:
		for n in 16:
			var a:=PI/2+float(i-2)*.07+float(n)*TAU/16
			var p:Vector2=Vector2(cos(a),sin(a))*radius+Vector2(0,12)
			if dry(p):return p
	return Vector2(0,12)

func make_enemy(p:Dictionary)->Node3D:
	var a:=Node3D.new()
	add_child(a)
	var red:Material=residents.material("#952e28")
	var steel:Material=residents.material("#74777a",.7)
	residents.box(a,Vector3(0,.85,0),Vector3(.55,.9,.35),red)
	residents.ball(a,Vector3(0,1.52,0),.22,steel)
	for side in [-1,1]:
		residents.box(a,Vector3(side*.16,.3,0),Vector3(.24,.6,.25),red)
	residents.box(a,Vector3(.4,.8,0),Vector3(.08,.9,.1),steel)
	var kind:String=p.get("kind","Raider")
	if kind!="Raider":
		var timber:Material=residents.material("#785430")
		for x in [-1.0,1.0]:
			residents.box(a,Vector3(x,.5,0),Vector3(.35,.6,2.8),timber)
			for z in [-1.0,1.0]:residents.ball(a,Vector3(x,.45,z),.45,timber)
		if kind=="Battering ram":residents.box(a,Vector3(0,1,0),Vector3(.5,.5,3.5),timber)
		else:
			var arm:Node3D=residents.box(a,Vector3(0,2,0),Vector3(.4,.4,3.8),timber);arm.rotation.x=-.65
	var tag:=Label3D.new();tag.text=kind;tag.font_size=26;tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED;tag.modulate=Color("#ff8278");tag.position.y=2.2;a.add_child(tag)
	a.position=Vector3(p.x,ground.height(p.x,p.z),p.z)
	if p.has("source"):a.hide()
	return a

func rival_spawnpoint(origin:Vector2,index:int)->Vector2:
	var direction:=origin.normalized()
	for radius in [48.0,42.0,36.0]:
		for angle in [0.0,.14,-.14,.28,-.28,.42,-.42]:
			var offset:=direction.orthogonal()*float(index-2)*1.25
			var point:Vector2=direction.rotated(angle)*radius+offset
			if dry(point):return point
	return Vector2.INF

func spawn_raid(force_siege:bool=false,siege_size:int=3,origin:Vector2=Vector2.INF,source:String="")->bool:
	if not enemies.is_empty() or (raid_size==0 and not force_siege):return false
	var count:=clampi(siege_size,3,6) if force_siege else mini(raid_size,3+raids)
	var positions:Array[Vector2]=[]
	for i in count:
		var point:=rival_spawnpoint(origin,i) if origin.is_finite() else spawnpoint(i)
		if not point.is_finite():return false
		positions.append(point)
	raids+=1
	for i in positions.size():
		var pos:=positions[i]
		var kind: String="Raider"
		if physical and (force_siege or raids>=2) and i==0:kind="Battering ram" if raids%2==0 else "Catapult"
		var p:Dictionary={"x":pos.x,"z":pos.y,"health":65.0 if kind=="Raider" else 120.0,"cooldown":0.0,"kind":kind}
		if not source.is_empty():p.source=source
		enemies.append(p);actors.append(make_enemy(p))
	next_raid=raid_interval
	message="Raid %d: %d enemies approaching!"%[raids,enemies.size()] if source.is_empty() else "%s is raiding with %d enemies!"%[source,enemies.size()]
	return true

func nearest_visible_enemy(actor:Node3D,max_range:float)->int:
	var best:=-1
	var distance:=max_range
	for index in actors.size():
		var gap:=position2(actor).distance_to(position2(actors[index]))
		if gap<=distance and clear_shot(actor,actors[index]):
			best=index
			distance=gap
	return best

func nearest_enemy(pos:Vector2,max_range:float)->int:
	var best:=-1
	for i in actors.size():
		var d:=pos.distance_to(position2(actors[i]))
		if d<=max_range:best=i;max_range=d
	return best

func nearest_resident(pos:Vector2)->int:
	var best:=-1
	var dist:=INF
	for i in residents.profiles.size():
		if residents.profiles[i].health<=0 or residents.away.has(i):continue
		var d:=pos.distance_to(position2(residents.actors[i]))
		if d<dist:best=i;dist=d
	return best

func clear_shot(a:Node3D,b:Node3D)->bool:
	if not a.is_inside_tree():return false
	return a.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a.position+Vector3.UP,b.position+Vector3.UP)).is_empty()

func strike(i:int,target:int)->bool:
	if i<0 or i>=residents.profiles.size() or target<0 or target>=enemies.size():return false
	var p:Dictionary=residents.profiles[i]
	var role:String=p.role
	if p.health<=0 or cooldowns.get(i,0.0)>0:return false
	var a:Node3D=residents.actors[i]
	var b:=actors[target]
	var reach:float=RANGE.get(role,2.0)
	if position2(a).distance_to(position2(b))>reach or not clear_shot(a,b):return false
	var dmg:float=DAMAGE.get(role,8.0)+float(p.get("weapon_bonus",0))
	enemies[target].health=maxf(0,enemies[target].health-dmg)
	cooldowns[i]=1.5 if role=="Archer" else 1.0
	a.rotation.y=atan2(a.position.x-b.position.x,a.position.z-b.position.z)
	var beam:=MeshInstance3D.new()
	var shape:=BoxMesh.new();shape.size=Vector3(.07,.07,maxf(.1,a.position.distance_to(b.position)))
	beam.mesh=shape;beam.material_override=residents.material("#e6bd68" if role=="Archer" else "#dfe4eb")
	add_child(beam);beam.position=(a.position+b.position)*.5+Vector3.UP
	if a.position.distance_to(b.position)>.01:beam.look_at(b.position+Vector3.UP)
	get_tree().create_timer(.12).timeout.connect(beam.queue_free)
	if enemies[target].health<=0:
		actors[target].queue_free();actors.remove_at(target);enemies.remove_at(target);defeated+=1
		if enemies.is_empty():message="Raid repelled.";economy.produce("gold",15)
	return true

func direct_attack(facing_only:bool=false)->String:
	var i:int=residents.controlled
	if i<0:
		return "Enter direct control first."
	if cooldowns.get(i,0.0)>0:
		return "Weapon recovering."
	var actor:Node3D=residents.actors[i]
	var role:String=residents.profiles[i].role
	var reach:float=RANGE.get(role,2.0)
	var target:=nearest_visible_enemy(actor,reach)
	if facing_only:
		target=-1
		var closest:=reach
		for j in actors.size():
			var enemy:=actors[j]
			var direction:=position2(enemy)-position2(actor)
			var forward:=Vector2(-actor.basis.z.x,-actor.basis.z.z)
			if direction.length()<=closest and forward.dot(direction.normalized())>=.30 and clear_shot(actor,enemy):
				target=j
				closest=direction.length()
	var obstructed:=target<0 and nearest_enemy(position2(actor),reach)>=0
	residents.show_attack(actor)
	if strike(i,target):
		return "Attack landed."
	cooldowns[i]=1.5 if role=="Archer" else 1.0
	return "Attack blocked by an obstacle." if obstructed else "Attack missed. No enemy in range."

func enemy_move(i:int,dest:Vector2,dt:float)->void:
	var a:=actors[i]
	var start:=position2(a)
	var dir:=start.direction_to(dest)
	for angle in [0.0,.65,-.65,1.3,-1.3]:
		var p:=start+dir.rotated(angle)*minf(2.1*dt,start.distance_to(dest))
		if not dry(p):continue
		var y:float=ground.height(p.x,p.y)
		if absf(y-a.position.y)>1.1:continue
		var candidate:=Vector3(p.x,y,p.y)
		if not a.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a.position+Vector3.UP,candidate+Vector3.UP)).is_empty():continue
		a.position=candidate;enemies[i].x=p.x;enemies[i].z=p.y
		a.rotation.y=atan2(-dir.x,-dir.y)
		return

func tick(dt:float)->void:
	elapsed+=dt
	for key in cooldowns.keys():cooldowns[key]=maxf(0,cooldowns[key]-dt)
	var garrison:=soldiers()
	for key in orders.keys():
		if key not in garrison:orders.erase(key)
	if enemies.is_empty() and auto_raids:
		next_raid=maxf(0,next_raid-dt)
		if next_raid<=0:spawn_raid()
	for i in garrison:
		if i==residents.controlled:continue
		var a:Node3D=residents.actors[i]
		var p:Dictionary=residents.profiles[i]
		if p.job=="Rest" or (p.job=="Hold" and not orders.has(i)):continue
		var pos:=position2(a)
		var patrol_points: Array[Vector2]=[Vector2(-7,17),Vector2(0,19),Vector2(7,17),Vector2(0,13)]
		var default_point:Vector2=patrol_points[(int(elapsed/8)+i)%4] if p.job=="Patrol" else Vector2(0,18)
		var cmd:Dictionary=orders.get(i,{"kind":"Defend","point":default_point})
		var target:=nearest_enemy(pos,25.0 if cmd.kind!="Hold" else RANGE[p.role])
		if cmd.kind in ["Attack move","Patrol route"]:
			target=nearest_visible_enemy(a,maxf(12.0,RANGE[p.role]))
		var arrival:float=gameplay.ARRIVAL_DISTANCE if physical else .8
		if cmd.kind=="Patrol route":
			var patrol_blocked:bool=physical and gameplay.travel_goal.get(i)==cmd.point and gameplay.route_blocked(i,gameplay.BLOCKED_ORDER_SECONDS)
			if pos.distance_to(cmd.point)<=arrival or patrol_blocked:
				if physical:gameplay.clear_travel(i)
				cmd.missed=int(cmd.missed)+1 if patrol_blocked else 0
				if cmd.missed>=2:
					orders[i]={"kind":"Hold","point":pos}
					message="%s stopped after both patrol points were blocked."%p.name
					continue
				cmd.leg=1-int(cmd.leg)
				cmd.point=cmd.route[cmd.leg]
		var moving_order:bool=cmd.kind in ["Rally","Attack move"]
		var blocked:bool=physical and moving_order and gameplay.travel_goal.get(i)==cmd.point and gameplay.route_blocked(i,gameplay.BLOCKED_ORDER_SECONDS)
		if moving_order and (pos.distance_to(cmd.point)<=arrival or blocked):
			if blocked:
				gameplay.dispatch_blocked_order(i)
				message=gameplay.message
			elif physical:
				gameplay.clear_travel(i)
			var pending:Array=cmd.get("pending",[])
			if not pending.is_empty():
				cmd=pending.pop_front()
				cmd.pending=pending
			else:
				cmd={"kind":"Hold","point":pos}
			orders[i]=cmd
			if cmd.kind=="Hold":
				target=nearest_enemy(pos,RANGE[p.role])
			elif cmd.kind=="Attack move":
				target=nearest_visible_enemy(a,maxf(12.0,RANGE[p.role]))
		if cmd.kind=="Rally" or (cmd.kind in ["Attack move","Patrol route"] and target<0):
			if physical and is_instance_valid(gameplay):gameplay.approach(i,cmd.point,dt*.67)
			else:
				var moving:bool=residents.move_actor(i,pos.direction_to(cmd.point),minf(2.4*dt,pos.distance_to(cmd.point)))
				residents.animate(i,moving)
			continue
		if target>=0:
			if not strike(i,target) and cmd.kind!="Hold" and pos.distance_to(position2(actors[target]))>RANGE[p.role]*.85:
				residents.animate(i,residents.move_actor(i,pos.direction_to(position2(actors[target])),minf(2.4*dt,pos.distance_to(position2(actors[target])))))
		elif cmd.kind!="Hold" and pos.distance_to(cmd.point)>.5:
			residents.animate(i,residents.move_actor(i,pos.direction_to(cmd.point),minf(2.4*dt,pos.distance_to(cmd.point))))
	for i in enemies.size():
		var p:Dictionary=enemies[i]
		p.cooldown=maxf(0,p.cooldown-dt)
		var pos:=position2(actors[i])
		if physical and is_instance_valid(gameplay) and p.get("kind","Raider")!="Raider":
			var site:int=gameplay.nearest_structure(pos)
			if site>=0:
				var structure:Dictionary=gameplay.sites[site]
				var reach:float=3.0 if p.kind=="Battering ram" else 24.0
				if gameplay.target_distance(structure,pos)>reach:
					enemy_move(i,gameplay.native_approach(structure,pos,1.2),dt)
				elif p.cooldown<=0:
					gameplay.damage_site(site,34.0 if p.kind=="Battering ram" else 26.0)
					siege_effect(actors[i].position+Vector3.UP*2,gameplay.visuals[site].position+Vector3.UP)
					p.cooldown=1.8;message="Siege attack on "+structure.kind+"!"
				continue
		var target:=nearest_resident(pos)
		if target<0:continue
		var a:Node3D=residents.actors[target]
		if pos.distance_to(position2(a))>1.9:
			var destination:=position2(a)
			if not ground.has_method("has_natural_water") and (absf(pos.x)>23 or absf(pos.y)>23) and absf(destination.x)<22 and absf(destination.y)<22:
				var breach:Vector2=gameplay.breach_route(pos,destination) if physical and is_instance_valid(gameplay) else Vector2.INF
				if breach.is_finite() and pos.distance_to(breach)>1.5:destination=breach
				elif not breach.is_finite() and pos.y>23:destination=Vector2(0,20) if absf(pos.x)<2.0 else Vector2(0,25)
			enemy_move(i,destination,dt)
		elif p.cooldown<=0 and clear_shot(actors[i],a):
			var person:Dictionary=residents.profiles[target]
			var protection:float={"Tunic":1.0,"Robe":1.0,"Leather armor":.8,"Chainmail":.6,"Plate armor":.4}.get(person.outfit,1.0)
			person.health=maxf(0,person.health-12*protection);p.cooldown=1.4
			if person.health<=0:
				orders.erase(target);cooldowns.erase(target)
				a.hide();message=person.name+" fell in battle."

func snapshot()->Dictionary:
	return {"version":2,"starter_claimed":starter_claimed,"enemies":enemies.duplicate(true),"orders":orders.duplicate(true),"cooldowns":cooldowns.duplicate(true),"next_raid":next_raid,"raids":raids,"defeated":defeated,"auto_raids":auto_raids}

static func valid(d:Variant)->bool:
	if not d is Dictionary or d.get("version") not in [1,2] or not d.get("enemies") is Array or d.enemies.size()>6 or not d.get("orders") is Dictionary or not d.get("cooldowns") is Dictionary:return false
	if not d.get("auto_raids") is bool:return false
	if d.version==2 and not d.get("starter_claimed") is bool:return false
	for k in ["raids","defeated"]:
		if not d.get(k) is int or d[k]<0:return false
	if not number(d.get("next_raid"),0,600):return false
	for p in d.enemies:
		if not p is Dictionary or not number(p.get("x"),-512,512) or not number(p.get("z"),-512,512) or not number(p.get("health"),.001,120) or not number(p.get("cooldown"),0,2):return false
		if p.get("kind","Raider") not in ["Raider","Battering ram","Catapult"]:return false
		if not p.get("source","") is String or p.get("source","").length()>50:return false
	for i in d.orders:
		if not i is int or i<0 or i>=75:return false
		var o=d.orders[i]
		if not o is Dictionary or o.get("kind") not in ["Hold","Defend","Rally","Attack move","Patrol route"] or not o.get("point") is Vector2 or not o.point.is_finite() or o.point.length()>730:return false
		if o.kind=="Patrol route":
			if not o.get("route") is Array or o.route.size()!=2 or not o.get("leg") is int or o.leg not in [0,1] or not o.get("missed") is int or o.missed not in [0,1]:return false
			for point in o.route:
				if not point is Vector2 or not point.is_finite() or point.length()>730:return false
			if o.point!=o.route[o.leg]:return false
		var pending:Variant=o.get("pending",[])
		if not pending is Array or pending.size()>8:return false
		for next in pending:
			if not next is Dictionary or next.get("kind") not in ["Rally","Attack move"]:return false
			var point:Variant=next.get("point")
			if not point is Vector2 or not point.is_finite() or point.length()>730:return false
	for i in d.cooldowns:
		if not i is int or i<0 or i>=75 or not number(d.cooldowns[i],0,2):return false
	return true

static func number(v:Variant,lo:float,hi:float)->bool:
	return (v is float or v is int) and is_finite(float(v)) and v>=lo and v<=hi

func restore(d:Dictionary)->void:
	for a in actors:a.queue_free()
	actors.clear()
	enemies=d.enemies.duplicate(true);orders=d.orders.duplicate(true);cooldowns=d.cooldowns.duplicate(true)
	next_raid=d.next_raid;raids=d.raids;defeated=d.defeated;auto_raids=d.auto_raids
	starter_claimed=d.get("starter_claimed",false)
	for p in enemies:actors.append(make_enemy(p))
	var source:String=enemies[0].get("source","") if not enemies.is_empty() else ""
	message="Military progress restored." if source.is_empty() else "%s raid in progress."%source


func siege_hit(target:int,damage:float,origin:Vector3)->void:
	if target<0 or target>=enemies.size():return
	siege_effect(origin,actors[target].position+Vector3.UP)
	enemies[target].health=maxf(0,enemies[target].health-damage)
	if enemies[target].health<=0:
		actors[target].queue_free();actors.remove_at(target);enemies.remove_at(target);defeated+=1
		if enemies.is_empty():message="Raid repelled.";economy.produce("gold",15)

func siege_effect(origin:Vector3,dest:Vector3)->void:
	var rock:MeshInstance3D=residents.ball(self,origin,.28,residents.material("#77736a"))
	var tween:=create_tween()
	tween.tween_property(rock,"position",(origin+dest)*.5+Vector3.UP*4,.15)
	tween.tween_property(rock,"position",dest,.15)
	tween.tween_callback(rock.queue_free)
