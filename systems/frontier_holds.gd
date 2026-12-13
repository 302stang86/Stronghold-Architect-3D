extends Node3D

const Visuals=preload("res://systems/visuals.gd")
var markers:Array[Node3D]=[]
var sentries:Array[Node3D]=[]
var banners:Array[Label3D]=[]
var terrain:Node3D
var patrol_time:=0.0

func create(ground:Node3D,regions:Array,seed_value:int,sites:Array,entrances:Array)->void:
	terrain=ground
	var random:=RandomNumberGenerator.new()
	random.seed=seed_value+2135
	var rotation_offset:=random.randf_range(0,TAU)
	var locations:Array[Vector2]=[]
	for i in regions.size():
		var marker:=Node3D.new()
		add_child(marker)
		markers.append(marker)
		var guard_group:=Node3D.new()
		marker.add_child(guard_group)
		sentries.append(guard_group)
		var tag:=Label3D.new()
		tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		tag.position.y=7.5
		tag.font_size=34
		marker.add_child(tag)
		banners.append(tag)
		if i==0:
			marker.hide()
			continue
		var heading:=rotation_offset+TAU*float(i-1)/float(regions.size()-1)
		var location:=select_location(random,heading,locations,sites,entrances)
		locations.append(location)
		regions[i].world_position=location
		regions[i].pos=(location/256.0+Vector2(.5,.5)).clamp(Vector2(.10,.10),Vector2(.90,.90))
		marker.position=Vector3(location.x,ground.height(location.x,location.y),location.y)
		if regions[i].owner=="Rival":
			build_rival(marker,guard_group,regions[i].defense)
		else:
			build_outpost(marker)
		marker.hide()

func select_location(random:RandomNumberGenerator,heading:float,locations:Array[Vector2],sites:Array,entrances:Array)->Vector2:
	var best:=Vector2.from_angle(heading)*98.0
	var best_clearance:=-INF
	for attempt in 100:
		var spread:=.27 if attempt<52 else PI
		var location:=Vector2.from_angle(heading+random.randf_range(-spread,spread))*random.randf_range(80.0,112.0)
		var clearance:=INF
		for site in sites:
			clearance=minf(clearance,location.distance_to(site.pos)-12.0)
		for gate in entrances:
			clearance=minf(clearance,location.distance_to(gate)-15.0)
		for previous in locations:
			clearance=minf(clearance,location.distance_to(previous)-25.0)
		if clearance>=0.0:return location
		if clearance>best_clearance:
			best=location
			best_clearance=clearance
	return best

func block(parent:Node3D,offset:Vector3,dimensions:Vector3,kind:String,solid:bool=false)->MeshInstance3D:
	var shape:=BoxMesh.new()
	shape.size=dimensions
	var piece:=MeshInstance3D.new()
	piece.mesh=shape
	piece.material_override=Visuals.surface(kind)
	parent.add_child(piece)
	piece.position=offset
	if solid:
		piece.create_convex_collision()
	return piece

func build_rival(marker:Node3D,guards:Node3D,defense:int)->void:
	var width:=6.5 if defense>=30 else 5.4
	block(marker,Vector3(0,1.45,-width),Vector3(width*2,3.3,.9),"stone",true)
	for side in [-1.0,1.0]:
		block(marker,Vector3(side*width,1.45,0),Vector3(.9,3.3,width*2),"stone",true)
		block(marker,Vector3(side*width*.61,1.4,width),Vector3(width*.76,3.2,.9),"stone",true)
		for depth in [-1.0,1.0]:
			block(marker,Vector3(side*width,2.3,depth*width),Vector3(2.2,5.0,2.2),"stone",true)
			block(marker,Vector3(side*width,4.9,depth*width),Vector3(2.5,.35,2.5),"wood")
	block(marker,Vector3(0,1.5,-1.8),Vector3(5,3.5,4),"stone",true)
	for side in [-1.0,1.0]:
		var roof:=block(marker,Vector3(0,3.7,-1.8+side),Vector3(5.7,.2,2.35),"roof")
		roof.rotation.x=side*.42
	var cloth:=StandardMaterial3D.new()
	cloth.albedo_color=Color("#994e41")
	for i in range(3 if defense>=30 else 2):
		var guard:=Node3D.new()
		guards.add_child(guard)
		guard.position=Vector3(-1.6+i*1.6,0,width+1.8)
		guard.set_meta("patrol_start",guard.position)
		var body:=block(guard,Vector3(0,.8,0),Vector3(.5,1.45,.38),"plaster")
		body.material_override=cloth
		block(guard,Vector3(.37,.85,0),Vector3(.08,1.65,.08),"wood")

func build_outpost(marker:Node3D)->void:
	block(marker,Vector3.ZERO,Vector3(7,.3,7),"dirt")
	block(marker,Vector3(0,1.05,0),Vector3(4,2.35,3),"wood",true)
	for side in [-1.0,1.0]:
		var roof:=block(marker,Vector3(0,2.45,side*.76),Vector3(4.5,.2,1.94),"roof")
		roof.rotation.x=side*.42

func advance_patrols(dt:float)->void:
	patrol_time=fmod(patrol_time+dt,TAU*8.0)
	for group in sentries:
		if not group.is_visible_in_tree():continue
		for guard:Node3D in group.get_children():
			var start:Vector3=guard.get_meta("patrol_start")
			var phase:=patrol_time*.5
			var offset:=Vector3(sin(phase)*3.0,0,cos(phase)*.6)
			var destination:=group.to_global(start+offset)
			destination.y=terrain.height(destination.x,destination.z)
			guard.global_position=destination
			guard.rotation.y=atan2(-cos(phase)*3.0,sin(phase)*.6)

func update_visibility(fog:RefCounted,regions:Array)->void:
	for i in range(1,markers.size()):
		var region:Dictionary=regions[i]
		var knowledge:int=fog.state_at(region.world_position)
		markers[i].visible=knowledge>0
		sentries[i].visible=knowledge==2 and region.owner=="Rival"
		banners[i].text=region.name+" • "+(region.relation if region.owner=="Rival" else region.owner)
		match region.relation:
			"Hostile":banners[i].modulate=Color("#f5a494")
			"Allied":banners[i].modulate=Color("#a4d9ed")
			_:banners[i].modulate=Color("#e7bc86") if region.owner=="Rival" else Color("#c8e2b4")
