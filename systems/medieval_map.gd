extends "res://systems/settlement.gd"
# Versioned map data independent of the visual scene. Inspired by FDFD's shared map builder.
const SIZES = [256,512,1024,2048]
const CHUNK := 128
const BIOMES = ["Plains","Woodland","Highlands","Riverlands","Drylands","Coastal"]
const ASSETS = ["Stone wall","Palisade","Tower","Cottage","Keep","Gate","Tree","Rock","Farm","Road","Pond","River","Well","Crate","Torch","Bridge"]
const STEP = 4
var map_size := 256
var biome := "Plains"
var seed_id := 42
# Legacy maps retain their original terrain. New Highlands use roughly double the feature wavelength.
var terrain_generation := 3
var edits := {}
var objects := []
var terrain_node: MeshInstance3D
var props: Node3D
var generated: Node3D
var terrain_chunks := {}
var chunk_signature := []
var dirty_chunks := {}
var incremental_rebuild := false

func configure(value: int, size_value: int, biome_value: String, generation: int = 3) -> void:
	seed_id=value
	map_size=size_value
	biome=biome_value
	terrain_generation=generation
	ground_noise.seed=value
	ground_noise.frequency=0.0085 if biome=="Highlands" and terrain_generation>=2 else 0.018
	ground_noise.fractal_octaves=3 if biome=="Highlands" and terrain_generation>=2 else 5
	rng.seed=value

func build_map() -> void:
	terrain_node=MeshInstance3D.new()
	add_child(terrain_node)
	props=Node3D.new()
	props.name="PlacedObjects"
	add_child(props)
	generated=Node3D.new()
	generated.name="NaturalScenery"
	add_child(generated)
	rebuild()

func has_natural_water() -> bool:
	return terrain_generation>=3 and biome in ["Riverlands","Coastal"]

func shoreline(z:float) -> float:
	var phase:=float(posmod(seed_id,997))/997.0*TAU
	var t:=z/float(map_size)
	var offset:=0.23 if biome=="Riverlands" else 0.18
	return map_size*(offset+0.045*sin(t*TAU*1.25+phase)+0.018*sin(t*TAU*2.8-phase))

func base_height(x: float,z: float) -> float:
	if has_natural_water():
		var land:=3.5+maxf(0.0,ground_noise.get_noise_2d(x,z)*6.0)
		if biome=="Riverlands":
			var span:=maxf(8.0,map_size*0.035)
			var d:=absf(x-shoreline(z))
			return lerpf(-3.5,land,smoothstep(span*0.65,span*1.4,d))
		var d:=shoreline(z)-x
		return lerpf(-7.0,land,smoothstep(-map_size*0.035,map_size*0.045,d))
	var blend:=smoothstep(28,65,maxf(absf(x),absf(z)))
	var amplitude:=9.0
	if biome=="Highlands": amplitude=32
	if biome=="Drylands": amplitude=14
	if biome=="Riverlands": amplitude=5
	if biome=="Coastal": amplitude=12
	return ground_noise.get_noise_2d(x,z)*amplitude*blend

func key(x: int,z: int) -> String:
	return "%d,%d"%[x,z]

func vertex_height(x: int,z: int) -> float:
	return base_height(x,z)+float(edits.get(key(x,z),0.0))

func height(x: float,z: float) -> float:
	var ax:=floori(x/STEP)*STEP
	var az:=floori(z/STEP)*STEP
	var tx:=(x-ax)/STEP
	var tz:=(z-az)/STEP
	var a:=vertex_height(ax,az)
	var b:=vertex_height(ax+STEP,az)
	var c:=vertex_height(ax,az+STEP)
	var d:=vertex_height(ax+STEP,az+STEP)
	return a+(b-a)*tx+(c-a)*tz if tx+tz<=1.0 else d+(c-d)*(1-tx)+(b-d)*(1-tz)

func rebuild_terrain() -> void:
	if map_size==2048:
		rebuild_chunked_terrain()
		return
	for tile in terrain_chunks.values():
		tile.queue_free()
	terrain_chunks.clear()
	chunk_signature.clear()
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half:=map_size/2
	for x in range(-half,half,STEP):
		for z in range(-half,half,STEP):
			var a:=Vector3(x,vertex_height(x,z),z)
			var b:=Vector3(x+STEP,vertex_height(x+STEP,z),z)
			var c:=Vector3(x,vertex_height(x,z+STEP),z+STEP)
			var d:=Vector3(x+STEP,vertex_height(x+STEP,z+STEP),z+STEP)
			for p in [a,b,c,b,d,c]:
				st.set_uv(Vector2(p.x,p.z)*0.12)
				var tint:=Color("#788d53") if biome!="Drylands" else Color("#b8a06b")
				if biome=="Woodland": tint=Color("#536d43")
				if biome=="Highlands": tint=tint.lerp(Color("#a5a29a"),smoothstep(3,12,p.y))
				if has_natural_water(): tint=Color("#b6a17a").lerp(tint,smoothstep(0.1,2.6,p.y))
				st.set_color(tint.darkened(0.12+0.10*ground_noise.get_noise_2d(p.x*3,p.z*3)))
				st.add_vertex(p)
	st.index()
	st.generate_normals()
	terrain_node.mesh=st.commit()
	terrain_node.material_override=Visuals.surface("grass",true)

func rebuild_chunked_terrain() -> void:
	terrain_node.mesh = null
	var signature := [seed_id,biome,terrain_generation]
	var refresh_all := not incremental_rebuild or chunk_signature!=signature
	chunk_signature = signature
	var half := map_size/2
	var surface := Visuals.surface("grass",true)
	for x in range(-half,half,CHUNK):
		for z in range(-half,half,CHUNK):
			var key_xy := Vector2i(x,z)
			if not refresh_all and not dirty_chunks.has(key_xy):
				continue
			var tile: MeshInstance3D = terrain_chunks.get(key_xy)
			if tile==null:
				tile = MeshInstance3D.new()
				terrain_chunks[key_xy] = tile
				terrain_node.add_child(tile)
			tile.material_override = surface
			tile.mesh = make_chunk(x,z)
	dirty_chunks.clear()
	incremental_rebuild = false

func make_chunk(left: int, top: int) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	var width := CHUNK/STEP+1
	var tint := Color("#788d53")
	if biome=="Drylands":
		tint = Color("#b8a06b")
	elif biome=="Woodland":
		tint = Color("#536d43")
	var water := has_natural_water()
	for z in range(top,top+CHUNK+1,STEP):
		for x in range(left,left+CHUNK+1,STEP):
			var y := vertex_height(x,z)
			var color := tint
			if biome=="Highlands":
				color = color.lerp(Color("#a5a29a"),smoothstep(3,12,y))
			if water:
				color = Color("#b6a17a").lerp(color,smoothstep(0.1,2.6,y))
			vertices.append(Vector3(x,y,z))
			normals.append(Vector3(vertex_height(x-STEP,z)-vertex_height(x+STEP,z),STEP*2.0,
				vertex_height(x,z-STEP)-vertex_height(x,z+STEP)).normalized())
			colors.append(color.darkened(0.12+0.10*ground_noise.get_noise_2d(x*3,z*3)))
			uvs.append(Vector2(x,z)*0.12)
	for z in width-1:
		for x in width-1:
			var a: int = z*width+x
			var b := a+1
			var c: int = a+width
			indices.append_array(PackedInt32Array([a,b,c,b,c+1,c]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func clear_nodes(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func rebuild() -> void:
	rebuild_terrain()
	clear_nodes(generated)
	if has_natural_water(): add_natural_water()
	rng.seed=seed_id
	var count:=4200 if map_size==2048 else clampi(map_size*2,180,1100)
	if biome=="Woodland":count*=2
	if biome=="Drylands":count/=4
	var forest:Array[Transform3D]=[]
	for i in count:
		var x:=rng.randf_range(-map_size/2+4,map_size/2-4)
		var z:=rng.randf_range(-map_size/2+4,map_size/2-4)
		if absf(x)<32 and absf(z)<32:continue
		var y:=height(x,z)
		if has_natural_water() and y<2.2:continue
		# Variation comes from the coordinates so map generation retains the same tree distribution.
		var tree_scale:=.76+absf(sin(x*6.12+z*1.38))*.44
		forest.append(Transform3D(Basis(Vector3.UP,x).scaled(Vector3.ONE*tree_scale),Vector3(x,y,z)))
	batch_forest(forest)
	get_node("ForestTrunks").reparent(generated,false)
	get_node("ForestCanopies").reparent(generated,false)
	rebuild_props()

func add_natural_water() -> void:
	var plane:=PlaneMesh.new()
	plane.size=Vector2(map_size,map_size)
	var n:=MeshInstance3D.new()
	n.name="NaturalWater"
	n.mesh=plane
	n.position.y=0.0
	n.material_override=Visuals.water()
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	generated.add_child(n)

func sculpt(point: Vector2,radius: float,amount: float,mode: String) -> void:
	var half:=map_size/2
	var target:=height(point.x,point.y)
	var next:=edits.duplicate()
	for x in range(maxi(-half,floori((point.x-radius)/STEP)*STEP),mini(half,ceili((point.x+radius)/STEP)*STEP)+1,STEP):
		for z in range(maxi(-half,floori((point.y-radius)/STEP)*STEP),mini(half,ceili((point.y+radius)/STEP)*STEP)+1,STEP):
			var w:=1.0-smoothstep(0,radius,point.distance_to(Vector2(x,z)))
			if w<=0: continue
			var old:=vertex_height(x,z)
			var h:=old
			match mode:
				"Raise": h+=amount*w
				"Lower": h-=amount*w
				"Flatten": h=lerpf(old,target,w)
				"Smooth": h=lerpf(old,(vertex_height(x-STEP,z)+vertex_height(x+STEP,z)+vertex_height(x,z-STEP)+vertex_height(x,z+STEP))/4,w)
			next[key(x,z)]=clampf(h-base_height(x,z),-40,40)
	edits=next
	if map_size==2048:
		var reach := radius+STEP
		for x in range(floori((point.x-reach)/CHUNK)*CHUNK,floori((point.x+reach)/CHUNK)*CHUNK+1,CHUNK):
			for z in range(floori((point.y-reach)/CHUNK)*CHUNK,floori((point.y+reach)/CHUNK)*CHUNK+1,CHUNK):
				dirty_chunks[Vector2i(x,z)] = true
		incremental_rebuild = true
	rebuild()

func place_asset(kind: String, point: Vector2, angle: float, scale_value: float) -> void:
	objects.append({"kind":kind,"x":point.x,"z":point.y,"rotation":angle,"scale":scale_value})
	rebuild_props()

func rebuild_props() -> void:
	clear_nodes(props)
	for data in objects:
		var root:=Node3D.new()
		props.add_child(root)
		var before:=get_child_count()
		var kind:String=data.kind
		match kind:
			"Stone wall": wall(Vector3(0,2,0),Vector3(8,4,1.2))
			"Palisade":
				for i in range(-4,5): box(Vector3(i*0.8,1.5,0),Vector3(0.65,3,0.65),"wood")
			"Tower": tower(Vector3.ZERO)
			"Cottage": house(Vector3.ZERO,Vector3(9,3.5,7),false)
			"Keep": house(Vector3.ZERO,Vector3(14,5.5,10),true)
			"Gate":
				for x in [-4.0,4.0]: box(Vector3(x,2.8,0),Vector3(2,5.6,2),"stone")
				box(Vector3(0,5,0),Vector3(8,1,1.5),"wood")
			"Tree": tree(Vector3.ZERO,1)
			"Rock":
				var mesh:=SphereMesh.new()
				mesh.radial_segments=8
				add_mesh(mesh,Vector3(0,0.6,0),Vector3(2,1,1.5),"stone")
			"Farm":
				box(Vector3(0,0.04,0),Vector3(12,0.08,10),"dirt")
				for i in range(-4,5,2): box(Vector3(i,0.2,0),Vector3(1,0.4,9),"crop")
			"Road": box(Vector3(0,0.08,0),Vector3(5,0.12,12),"path")
			"Pond": water(Vector3(12,0.2,9))
			"River": water(Vector3(7,0.2,24))
			"Well":
				var mesh:=CylinderMesh.new()
				mesh.top_radius=1.2
				mesh.bottom_radius=1.2
				mesh.height=1
				add_mesh(mesh,Vector3(0,0.5,0),Vector3.ONE,"stone")
				for x in [-1.0,1.0]: box(Vector3(x,1.7,0),Vector3(0.2,2.4,0.2),"wood")
				box(Vector3(0,3,0),Vector3(3,0.3,2),"roof")
			"Crate": box(Vector3(0,0.6,0),Vector3(1.2,1.2,1.2),"wood")
			"Torch":
				box(Vector3(0,1.1,0),Vector3(0.2,2.2,0.2),"wood")
				var light:=OmniLight3D.new()
				light.light_color=Color("#ffb45b")
				light.omni_range=8
				light.position=Vector3(0,2.4,0)
				root.add_child(light)
			"Bridge":
				box(Vector3(0,0.7,0),Vector3(5,0.4,12),"wood")
				for x in [-2.2,2.2]: box(Vector3(x,1.5,0),Vector3(0.2,1.2,12),"wood")
		while get_child_count()>before:
			get_child(before).reparent(root,false)
		root.position=Vector3(data.x,height(data.x,data.z),data.z)
		root.rotation_degrees.y=data.rotation
		root.scale=Vector3.ONE*float(data.scale)

func water(size: Vector3) -> void:
	var n:=box(Vector3(0,0.09,0),size,"grass")
	n.material_override=Visuals.water()
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func snapshot() -> Dictionary:
	return {"version":1,"terrain_generation":terrain_generation,"seed":str(seed_id),"size":map_size,"biome":biome,"terrain":edits.duplicate(true),"objects":objects.duplicate(true)}

static func valid(data: Variant) -> bool:
	if not data is Dictionary or data.get("version")!=1 or not str(data.get("seed","")).is_valid_int(): return false
	if not number(data.get("size")) or float(data.size)!=int(data.size) or int(data.size) not in SIZES or data.get("biome") not in BIOMES: return false
	var gen=data.get("terrain_generation",1)
	if not number(gen) or gen!=int(gen) or int(gen) not in [1,2,3]: return false
	var t=data.get("terrain")
	var o=data.get("objects")
	if not t is Dictionary or not o is Array or t.size()>(263169 if int(data.size)==2048 else 70000) or o.size()>500: return false
	var half:float=float(data.size)/2
	for k in t:
		var p:=str(k).split(",")
		if p.size()!=2 or not p[0].is_valid_int() or not p[1].is_valid_int(): return false
		if abs(p[0].to_int())>half or abs(p[1].to_int())>half or p[0].to_int()%STEP!=0 or p[1].to_int()%STEP!=0: return false
		if not number(t[k]) or absf(t[k])>40: return false
	for obj in o:
		if not obj is Dictionary or obj.get("kind") not in ASSETS: return false
		for k in ["x","z","rotation","scale"]:
			if not number(obj.get(k)): return false
		if absf(obj.x)>half or absf(obj.z)>half or obj.scale<0.25 or obj.scale>4: return false
	return true

static func number(v: Variant) -> bool:
	return (v is int or v is float) and is_finite(float(v))

func restore(data: Dictionary) -> void:
	configure(str(data.seed).to_int(),int(data.size),data.biome,int(data.get("terrain_generation",1)))
	edits=data.terrain.duplicate(true)
	objects=data.objects.duplicate(true)
	rebuild()
