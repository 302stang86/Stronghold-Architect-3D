extends Node3D
# Construction data is independent of the map editor and survives save/load.
const PIECES=["Stone floor","Wood floor","Stone wall","Wood wall","Doorway","Window","Stairs","Roof","Bed","Table","Torch"]
const ROOMS=["Unassigned","Throne room","Barracks","Bedroom","Kitchen","Dining hall","Library","Treasury","Armory","Blacksmith","Infirmary","Prison","Workshop"]
const COSTS={"Stone floor":[0,8],"Wood floor":[6,0],"Stone wall":[0,10],"Wood wall":[8,0],"Doorway":[5,4],"Window":[3,4],"Stairs":[12,0],"Roof":[10,0],"Bed":[5,0],"Table":[4,0],"Torch":[2,0]}
const STEP=4.0
const STORY=3.0
var pieces: Array = []
var rooms: Dictionary = {}
var wood:=150
var stone:=90
var gold:=220
var shown_floor:=4
var ground: Node3D

func setup(w: Node3D) -> void:
	ground=w

func cell_key(x:int,z:int,level:int)->String:
	return "%d,%d,%d"%[x,z,level]

func wall_key(x:int,z:int,level:int,side:int)->String:
	match side:
		0: return "%d,%d,%d,H"%[x,z,level]
		1: return "%d,%d,%d,V"%[x+1,z,level]
		2: return "%d,%d,%d,H"%[x,z+1,level]
		_: return "%d,%d,%d,V"%[x,z,level]

func slot(p:Dictionary)->String:
	var kind:String=p.kind
	if kind in ["Stone wall","Wood wall","Doorway","Window"]: return wall_key(int(p.x),int(p.z),int(p.level),int(p.side))
	var group: String = "floor" if kind in ["Stone floor","Wood floor"] else "roof" if kind=="Roof" else "stairs" if kind=="Stairs" else "furniture"
	return cell_key(int(p.x),int(p.z),int(p.level))+","+group

func find_slot(k:String)->int:
	for i in pieces.size():
		if slot(pieces[i])==k:return i
	return -1

func has_floor(x:int,z:int,l:int)->bool:
	return find_slot(cell_key(x,z,l)+",floor")>=0

func can_build(p:Dictionary)->String:
	if pieces.size()>=500:return "Building limit reached."
	var x:int=p.x;var z:int=p.z;var l:int=p.level
	if l<0 or l>3:return "Invalid floor."
	var bound:float=128.0
	if ground.get("map_size")!=null:bound=float(ground.get("map_size"))/2
	if abs(x*STEP)>bound-STEP or abs(z*STEP)>bound-STEP:return "Outside map."
	if find_slot(slot(p))>=0:return "Space occupied."
	if l>0 and not has_floor(x,z,l-1):return "Needs a floor beneath."
	if p.kind not in ["Stone floor","Wood floor"] and not has_floor(x,z,l):return "Place a floor first."
	var c:Array=COSTS[p.kind]
	if wood<c[0] or stone<c[1]:return "Insufficient timber or stone."
	return ""

func build_piece(kind:String,x:int,z:int,l:int,side:int)->String:
	if kind not in PIECES:return "Invalid part."
	var p={"kind":kind,"x":x,"z":z,"level":l,"side":posmod(side,4)}
	var error:=can_build(p)
	if not error.is_empty():return error
	var c:Array=COSTS[kind]
	wood-=c[0];stone-=c[1]
	pieces.append(p)
	rebuild()
	return ""

func remove_piece(x:int,z:int,l:int,kind:String,side:int)->String:
	var i:=find_slot(slot({"kind":kind,"x":x,"z":z,"level":l,"side":side}))
	if i<0:return "No matching part."
	var p:Dictionary=pieces[i]
	if p.kind in ["Stone floor","Wood floor"]:
		for other in pieces:
			if other==p:continue
			if other.x==p.x and other.z==p.z and other.level>=p.level:return "Remove supported parts first."
	pieces.remove_at(i)
	# Room designations are kept only for still-enclosed cells.
	for k in rooms.keys():
		var xyz:PackedStringArray=k.split(",")
		if xyz.size()!=3 or not enclosed(xyz[0].to_int(),xyz[1].to_int(),xyz[2].to_int()):rooms.erase(k)
	rebuild()
	return ""

func enclosed(x:int,z:int,l:int)->bool:
	return not room_cells(x,z,l).is_empty()

# Flood linked floor cells; boundary walls/doors/windows close the room.
func room_cells(x:int,z:int,l:int)->Array:
	if not has_floor(x,z,l):return []
	var pending:Array[Vector2i]=[Vector2i(x,z)]
	var visited:Dictionary={}
	var dirs=[Vector2i(0,-1),Vector2i(1,0),Vector2i(0,1),Vector2i(-1,0)]
	while not pending.is_empty():
		var at:Vector2i=pending.pop_back()
		if visited.has(at):continue
		visited[at]=true
		for side in 4:
			if find_slot(wall_key(at.x,at.y,l,side))>=0:continue
			var n:Vector2i=at+dirs[side]
			if not has_floor(n.x,n.y,l):return []
			if not visited.has(n):pending.append(n)
	return visited.keys()

func assign_room(x:int,z:int,l:int,purpose:String)->String:
	if purpose not in ROOMS:return "Unknown room."
	var cells:=room_cells(x,z,l)
	if cells.is_empty():return "Room needs enclosed floors and walls."
	for c in cells:rooms[cell_key(c.x,c.y,l)]=purpose
	rebuild()
	return ""

func snapshot()->Dictionary:
	return {"version":1,"wood":wood,"stone":stone,"gold":gold,"pieces":pieces.duplicate(true),"rooms":rooms.duplicate(true)}

static func valid(d:Variant)->bool:
	if not d is Dictionary or d.get("version")!=1:return false
	for k in ["wood","stone","gold"]:
		var v=d.get(k)
		if not v is int or v<0 or v>1000000:return false
	if not d.get("pieces") is Array or d.pieces.size()>500 or not d.get("rooms") is Dictionary:return false
	for p in d.pieces:
		if not p is Dictionary or p.get("kind") not in PIECES:return false
		for k in ["x","z","level","side"]:
			if not p.get(k) is int:return false
		if abs(p.x)>128 or abs(p.z)>128 or p.level<0 or p.level>3 or p.side<0 or p.side>3:return false
	for k in d.rooms:
		if not k is String or d.rooms[k] not in ROOMS:return false
	return true

func restore(d:Dictionary)->void:
	wood=d.wood;stone=d.stone;gold=d.gold
	pieces=d.pieces.duplicate(true);rooms=d.rooms.duplicate(true)
	rebuild()

func block(root:Node3D,pos:Vector3,size:Vector3,key:String,collision:bool=true)->void:
	var mesh:=BoxMesh.new();mesh.size=size
	var b:=MeshInstance3D.new();b.mesh=mesh;b.material_override=ground.mat(key)
	root.add_child(b);b.position=pos
	if collision:
		var body:=StaticBody3D.new();b.add_child(body)
		var shape:=CollisionShape3D.new();var box_shape:=BoxShape3D.new();box_shape.size=size
		shape.shape=box_shape;body.add_child(shape)

func rebuild()->void:
	for child in get_children():
		remove_child(child);child.queue_free()
	for p in pieces:
		var r:=Node3D.new();add_child(r)
		var x:float=p.x*STEP;var z:float=p.z*STEP
		# Ground-level and upper construction share one datum for each cell.
		r.position=Vector3(x,ground.height(x,z)+p.level*STORY,z)
		r.visible=p.level<=shown_floor and not (p.kind=="Roof" and p.level==shown_floor)
		var kind:String=p.kind
		if kind in ["Stone wall","Wood wall","Doorway","Window"]:
			r.rotation_degrees.y=-p.side*90.0
			var key:String="wood" if kind=="Wood wall" else "stone"
			if kind=="Doorway":
				for a in [-1.5,1.5]:block(r,Vector3(a,1.5,-2),Vector3(1,3,.35),key)
				block(r,Vector3(0,2.7,-2),Vector3(2,.6,.35),key)
			elif kind=="Window":
				block(r,Vector3(0,.5,-2),Vector3(4,1,.35),key)
				block(r,Vector3(0,2.65,-2),Vector3(4,.7,.35),key)
				for a in [-1.5,1.5]:block(r,Vector3(a,1.65,-2),Vector3(1,1.3,.35),key)
			else:block(r,Vector3(0,1.5,-2),Vector3(4,3,.35),key)
		elif kind in ["Stone floor","Wood floor"]:
			block(r,Vector3(0,.05,0),Vector3(4,.1,4),"stone" if kind=="Stone floor" else "wood")
		elif kind=="Roof":
			block(r,Vector3(0,3.05,0),Vector3(4,.2,4),"roof")
		elif kind=="Stairs":
			r.rotation_degrees.y=-p.side*90.0
			for i in 12:block(r,Vector3(0,(i+1)*.125,-1.83+i/3.0),Vector3(1.6,(i+1)*.25,.34),"wood")
		elif kind=="Bed":
			block(r,Vector3(0,.3,0),Vector3(1.1,.6,2.1),"wood")
			block(r,Vector3(0,.65,0),Vector3(1,.2,2),"cloth")
		elif kind=="Table":
			block(r,Vector3(0,.85,0),Vector3(1.8,.15,1),"wood")
			for a in [-.7,.7]:
				for b in [-.35,.35]:block(r,Vector3(a,.4,b),Vector3(.15,.8,.15),"wood")
		else:
			block(r,Vector3(0,1,0),Vector3(.15,2,.15),"wood")
			var light:=OmniLight3D.new();light.position=Vector3(0,2,0);light.light_color=Color("#ffb45b");light.omni_range=6;r.add_child(light)

	if shown_floor<=3:
		for k in rooms:
			var xyz:PackedStringArray=k.split(",")
			if xyz.size()!=3 or xyz[2].to_int()!=shown_floor or rooms[k]=="Unassigned":continue
			var x:float=xyz[0].to_int()*STEP
			var z:float=xyz[1].to_int()*STEP
			var tag:=Label3D.new()
			tag.text=rooms[k]
			tag.font_size=32
			tag.pixel_size=.025
			tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			tag.position=Vector3(x,ground.height(x,z)+shown_floor*STORY+1.0,z)
			add_child(tag)
