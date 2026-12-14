extends Node3D
const RulerVisual=preload("res://systems/ruler_visual.gd")
const ROLES=["Ruler","Guard","Worker","Servant","Scout","Farmer","Builder","Lumberjack","Miner","Blacksmith","Cook","Healer","Scholar","Archer","Swordsman","Spearman","Gatherer"]
const OUTFITS=["Tunic","Robe","Leather armor","Chainmail","Plate armor"]
const HAIR=["Short","Long","Bald","Hood"]
const PERSONALITIES=["Calm","Brave","Diligent","Curious"]
const COLORS=["#455c7c","#925346","#87734a","#596f42","#74546e","#b9a17b"]
const STUDIO_NPCS=["","cedric","elara","rowan","mira","gareth","lysa","bran","nessa","finch"]
const NAMES=["Aldric","Cedric","Elara","Rowan","Mira","Gareth","Lysa","Bran","Nessa","Finch"]
var studio_slots:Dictionary={}
var profiles:Array=[]
var actors:Array[Node3D]=[]
var ground:Node3D
var controlled:=-1
var away:Dictionary={}
var physical_jobs:Dictionary={}
var elapsed:=0.0
var targets:Array[Vector2]=[]
var rng:=RandomNumberGenerator.new()

func setup(w:Node3D,seed_value:int,population:int=10)->void:
	ground=w
	rng.seed=seed_value
	for n in w.get_children():
		if str(n.name).begins_with("Resident_"):w.remove_child(n);n.queue_free()
	for i in range(clampi(population,1,NAMES.size())):
		var role:String=["Ruler","Guard","Guard","Worker","Worker","Worker","Worker","Servant","Servant","Scout"][i]
		var pos:=Vector2(-8+i*1.7,9+sin(i*2.0)*4)
		profiles.append({"name":NAMES[i],"role":role,"outfit":"Chainmail" if role=="Guard" else "Tunic","hair":HAIR[i%HAIR.size()],"color":COLORS[i%COLORS.size()],"height":1.0,"width":1.0,"skin":i%3,"personality":PERSONALITIES[i%4],"health":100.0,"energy":100.0,"hunger":100.0,"morale":90.0,"x":pos.x,"z":pos.y,"job":"Automatic"})
	rebuild()
	add_world_collisions()

func add_world_collisions()->void:
	# Prototype static colliders for starter building and placed map geometry.
	for child in ground.get_children():
		if child is MeshInstance3D and child.mesh is BoxMesh and child.mesh.size.y>0.5:
			child.create_convex_collision()
		elif child.name=="PlacedObjects":
			for prop in child.get_children():
				for part in prop.get_children():
					if part is MeshInstance3D and part.mesh is BoxMesh and part.mesh.size.y>0.5:part.create_convex_collision()

var material_cache:Dictionary={}
var box_cache:Dictionary={}
var sphere_cache:Dictionary={}

func material(color:String,metallic:float=0)->StandardMaterial3D:
	var key:=[color,metallic]
	if not material_cache.has(key):
		var surface:=StandardMaterial3D.new()
		surface.albedo_color=Color(color)
		surface.roughness=.85
		surface.metallic=metallic
		material_cache[key]=surface
	return material_cache[key]

func mesh(parent:Node3D,shape:Mesh,pos:Vector3,m:Material)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=shape
	n.material_override=m
	parent.add_child(n)
	n.position=pos
	return n

func box(parent:Node3D,pos:Vector3,size:Vector3,m:Material)->MeshInstance3D:
	var shape:BoxMesh=box_cache.get(size)
	if shape==null:
		shape=BoxMesh.new()
		shape.size=size
		if box_cache.size()<256:box_cache[size]=shape
	return mesh(parent,shape,pos,m)

func ball(parent:Node3D,pos:Vector3,r:float,m:Material)->MeshInstance3D:
	var shape:SphereMesh=sphere_cache.get(r)
	if shape==null:
		shape=SphereMesh.new()
		shape.radius=r
		shape.height=r*2
		shape.radial_segments=12
		shape.rings=8
		if sphere_cache.size()<64:sphere_cache[r]=shape
	return mesh(parent,shape,pos,m)

func studio_scene(i:int)->PackedScene:
	return studio_asset(int(studio_slots.get(i,i)))

static func studio_asset(i:int)->PackedScene:
	if i==0:return RulerVisual.MODEL
	if i<0 or i>=STUDIO_NPCS.size():return null
	return load("res://assets/characters/npcs/%s.glb"%STUDIO_NPCS[i]) as PackedScene

func model(i:int)->Node3D:
	var p:Dictionary=profiles[i]
	var a:=Node3D.new();a.name="Resident_%02d"%i
	ground.add_child(a)
	var studio:=studio_scene(i)
	var body:Node3D
	if studio!=null:
		var avatar:=RulerVisual.new()
		avatar.model=studio
		body=avatar
	else:
		body=Node3D.new()
	body.name="Body"
	body.scale=Vector3(p.width,p.height,p.width)
	a.add_child(body)
	a.position=Vector3(p.x,ground.height(p.x,p.z),p.z)
	a.visible=p.health>0
	if studio!=null:return a
	var cloth:=material(p.color)
	var skin:=material(["#d7ab87","#aa7754","#765038"][int(p.skin)])
	var leather:=material("#59402d")
	var iron:=material("#8b9096",.7)
	var hair:=material("#443021")
	var torso:=CapsuleMesh.new();torso.radius=.25;torso.height=.78
	mesh(body,torso,Vector3(0,1.1,0),cloth)
	ball(body,Vector3(0,1.68,0),.18,skin)
	if p.hair!="Bald":
		var cap:=ball(body,Vector3(0,1.78,0),.185,cloth if p.hair=="Hood" else hair)
		cap.scale.y=.6
		if p.hair=="Long":box(body,Vector3(0,1.57,.13),Vector3(.25,.38,.13),hair)
	box(body,Vector3(0,.86,0),Vector3(.48,.1,.3),leather)
	box(body,Vector3(0,.86,-.165),Vector3(.115,.105,.045),material("#aa8b55",.35))
	for side in [-1,1]:
		box(body,Vector3(side*.225,.84,.02),Vector3(.095,.2,.18),leather)
	if p.outfit=="Robe":
		var robe:=CylinderMesh.new();robe.top_radius=.23;robe.bottom_radius=.38;robe.height=.75;robe.radial_segments=12
		mesh(body,robe,Vector3(0,.64,0),cloth)
	elif p.outfit!="Tunic":
		var armor:=leather if p.outfit=="Leather armor" else iron
		box(body,Vector3(0,1.18,-.18),Vector3(.45,.5,.13),armor)
		if p.outfit=="Plate armor":
			for side in [-1,1]:ball(body,Vector3(side*.32,1.37,0),.17,iron)
	for side in [-1,1]:
		var leg:=Node3D.new();leg.name="LegL" if side<0 else "LegR";body.add_child(leg);leg.position=Vector3(side*.14,.8,0)
		box(leg,Vector3(0,-.28,0),Vector3(.22,.58,.24),leather)
		box(leg,Vector3(0,-.62,-.05),Vector3(.24,.18,.35),leather)
		box(leg,Vector3(0,-.46,-.09),Vector3(.23,.09,.11),material("#725747"))
		var arm:=Node3D.new();arm.name="ArmL" if side<0 else "ArmR";body.add_child(arm);arm.position=Vector3(side*.32,1.35,0)
		box(arm,Vector3(0,-.24,0),Vector3(.19,.48,.2),cloth)
		ball(arm,Vector3(0,-.5,0),.095,skin)
	if p.role in ["Guard","Archer","Swordsman","Spearman"]:
		if p.role=="Archer":
			var bow:=TorusMesh.new();bow.inner_radius=.29;bow.outer_radius=.34
			var bow_mesh:=mesh(body,bow,Vector3(.43,.95,-.12),leather)
			bow_mesh.rotation.x=PI/2;bow_mesh.scale=Vector3(.65,1,1.6)
		elif p.role=="Spearman":
			box(body,Vector3(.42,1.1,.1),Vector3(.07,1.85,.07),leather)
			box(body,Vector3(.42,2.08,.1),Vector3(.12,.28,.09),iron)
		else:box(body,Vector3(.4,.85,.1),Vector3(.07,.85,.09),iron)
	return a

func rebuild()->void:
	for a in actors:
		if is_instance_valid(a):ground.remove_child(a);a.queue_free()
	actors.clear();targets.clear()
	for i in profiles.size():
		actors.append(model(i))
		targets.append(Vector2(profiles[i].x,profiles[i].z))

func update_model(i:int)->void:
	var a:=actors[i]
	ground.remove_child(a);a.queue_free()
	actors[i]=model(i)

func snapshot()->Dictionary:
	return {"version":1,"profiles":profiles.duplicate(true)}

static func valid(d:Variant)->bool:
	if not d is Dictionary or d.get("version")!=1 or not d.get("profiles") is Array or d.profiles.size()<1 or d.profiles.size()>75:return false
	for p in d.profiles:
		if p is Dictionary and p.has("weapon_bonus") and (not p.weapon_bonus is int or p.weapon_bonus<0 or p.weapon_bonus>5):return false
		if not p is Dictionary or not p.get("name") is String or p.name.length()>40:return false
		if p.get("role") not in ROLES or p.get("outfit") not in OUTFITS or p.get("hair") not in HAIR or p.get("color") not in COLORS or p.get("personality") not in PERSONALITIES:return false
		if p.get("job") not in ["Automatic","Hold","Patrol","Rest","Work"]:return false
		if not p.get("skin") is int or p.skin<0 or p.skin>2:return false
		for k in ["height","width","health","energy","hunger","morale","x","z"]:
			var v=p.get(k)
			if not (v is float or v is int) or not is_finite(float(v)):return false
		if p.height<.8 or p.height>1.2 or p.width<.8 or p.width>1.25 or absf(p.x)>512 or absf(p.z)>512:return false
		for k in ["health","energy","hunger","morale"]:
			if p[k]<0 or p[k]>100:return false
	return true

func restore(d:Dictionary)->void:
	profiles=d.profiles.duplicate(true)
	controlled=-1
	rebuild()

func move_actor(i:int,dir:Vector2,delta:float)->bool:
	if away.has(i) or dir.length_squared()<.001:return false
	var a:=actors[i]
	var pos:=Vector2(a.position.x,a.position.z)+dir.normalized()*delta
	var limit:float=128
	if ground.get("map_size")!=null:limit=float(ground.get("map_size"))/2
	pos=pos.clamp(Vector2.ONE*(-limit+2),Vector2.ONE*(limit-2))
	if ground.has_method("has_natural_water") and ground.has_natural_water() and ground.height(pos.x,pos.y)<.2:return false
	if absf(ground.height(pos.x,pos.y)-a.position.y)>1.1:return false
	# Check constructed collision bodies by ray in the movement direction.
	var from:=a.position+Vector3.UP*.8
	var to:=Vector3(pos.x,ground.height(pos.x,pos.y)+.8,pos.y)
	if a.is_inside_tree() and a.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from,to)).size()>0:return false
	a.position=Vector3(pos.x,ground.height(pos.x,pos.y),pos.y)
	a.rotation.y=atan2(-dir.x,-dir.y)
	profiles[i].x=pos.x;profiles[i].z=pos.y
	return true

func show_attack(actor:Node3D)->void:
	var ruler:=actor.get_node_or_null("Body") as RulerVisual
	if ruler!=null:
		ruler.swing()
		return
	var arm:=actor.get_node_or_null("Body/ArmR") as Node3D
	if arm==null:
		return
	arm.rotation.z=0.35
	var swing:=arm.create_tween()
	swing.tween_property(arm,"rotation:z",1.7,0.09)
	swing.tween_property(arm,"rotation:z",0.0,0.22)

func animate(i:int,moving:bool,sprinting:bool=false,frozen:bool=false)->void:
	var body:=actors[i].get_node("Body")
	if body is RulerVisual:
		body.play_motion(moving,sprinting,frozen)
		return
	var swing:=sin(elapsed*10+i)*.55 if moving else sin(elapsed*2+i)*.025
	body.get_node("LegL").rotation.x=swing
	body.get_node("LegR").rotation.x=-swing
	body.get_node("ArmL").rotation.x=-swing*.7
	body.get_node("ArmR").rotation.x=swing*.7

func animate_work(i:int,kind:String)->void:
	var body:=actors[i].get_node("Body")
	if body is RulerVisual:
		body.work()
		return
	var strike:=sin(elapsed*7.0+i)
	if kind=="Farmland":
		body.get_node("ArmL").rotation.x=-.6+strike*.33
		body.get_node("ArmR").rotation.x=-.65-strike*.35
	else:
		body.get_node("ArmL").rotation.x=-.36+strike*.25
		body.get_node("ArmR").rotation.x=-.72+strike*.65

func tick(delta:float,direct_dir:Vector2,simulation:bool,direct_speed:float=4.5,frozen:bool=false)->void:
	elapsed+=delta
	for i in actors.size():
		var p:Dictionary=profiles[i]
		var walking:=false
		if p.health<=0 or away.has(i):
			actors[i].hide();continue
		if i==controlled:
			walking=move_actor(i,direct_dir,delta*direct_speed)
		elif simulation and not physical_jobs.has(i) and p.job!="Hold" and p.role not in ["Guard","Archer","Swordsman","Spearman"]:
			var a:=actors[i]
			var pos:=Vector2(a.position.x,a.position.z)
			if pos.distance_to(targets[i])<.8:
				# Courtyard-only routes by default; assigned roles use distinct rally points.
				var center:=Vector2(0,12)
				if p.job=="Rest":center=Vector2(-5,12)
				elif p.job=="Work" or p.role in ["Worker","Builder","Farmer"]:center=Vector2(6,13)
				elif p.role=="Guard" or p.job=="Patrol":center=Vector2(0,18)
				targets[i]=center+Vector2(rng.randf_range(-3,3),rng.randf_range(-1.5,1.5))
			walking=move_actor(i,targets[i]-pos,delta*1.5)
			if not walking:targets[i]=pos
		animate(i,walking,i==controlled and direct_speed>4.5,frozen)

func recruit()->bool:
	var i:=profiles.size()
	for j in profiles.size():
		if profiles[j].health<=0 and not away.has(j):i=j;break
	if i>=75:return false
	var p:Dictionary=profiles[0].duplicate(true)
	p.erase("weapon_bonus")
	p.merge({"name":"Settler %02d"%(i+1),"role":"Worker","outfit":"Tunic","hair":"Short","color":COLORS[i%COLORS.size()],"height":1.0,"width":1.0,"skin":i%3,"personality":"Calm","health":100.0,"energy":100.0,"hunger":80.0,"morale":80.0,"x":-8.0+float(i%10)*1.5,"z":12.0,"job":"Automatic"},true)
	if i<profiles.size():
		profiles[i]=p;update_model(i);targets[i]=Vector2(p.x,p.z)
	else:
		profiles.append(p);actors.append(model(i));targets.append(Vector2(p.x,p.z))
	return true
