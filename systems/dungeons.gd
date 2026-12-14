extends Node3D
const TIERS=["Forgotten Crypt","Bandit Catacombs","Deep Citadel"]
const CELL:=3.0
const GRID:=Vector2i(29,19)
const LEVEL_Y:=-120.0
var ground:Node3D
var residents:Node3D
var economy:RefCounted
var campaign_seed:=42
var entrances:Array=[]
var entrance_markers:Array[Node3D]=[]
var records:Array=[]
var active:=-1
var party:Array=[]
var members:Array[Node3D]=[]
var foes:Array[Node3D]=[]
var chamber:Node3D
var open_cells:Dictionary={}
var rooms:Array[Vector2i]=[]
var nav:AStarGrid2D
var leader:=0
var pending:Dictionary={}
var gear:Array=[]
var trip_chests:Array[int]=[]
var attack_cd:=0.0
var assist_cd:Dictionary={}
var status:="Explore, defeat enemies and return with loot."
var exit_requested:=false
var rng:=RandomNumberGenerator.new()

func setup(w:Node3D,r:Node3D,e:RefCounted,seed_value:int)->void:
	ground=w;residents=r;economy=e;campaign_seed=seed_value
	rng.seed=seed_value+9187
	var direction:=rng.randf_range(0.0,TAU) if w.frontier else 0.0
	for i in 3:
		var p:=Vector2(-55+i*55,76)
		if w.frontier:
			p=Vector2.from_angle(direction+float(i)*TAU/3.0)*[56.0,84.0,111.0][i]
		for n in 100:
			var dry_land:bool=not (w.has_method("has_natural_water") and w.has_natural_water() and w.height(p.x,p.y)<.2)
			var separated:=true
			for q in entrances:
				if p.distance_to(q)<15:separated=false
			if dry_land and separated:break
			p=Vector2(rng.randf_range(-90,90),rng.randf_range(-90,90))
		entrances.append(p)
		var marker:=Node3D.new();ground.add_child(marker);marker.position=Vector3(p.x,w.height(p.x,p.y),p.y)
		entrance_markers.append(marker)
		var stone:Material=residents.material("#696868")
		for side in [-1,1]:residents.box(marker,Vector3(side*1.8,1.5,0),Vector3(1.2,3,2),stone)
		residents.box(marker,Vector3(0,3.2,0),Vector3(4.8,.8,2),stone)
		residents.box(marker,Vector3(0,1.4,.8),Vector3(2.3,2.8,.25),residents.material("#17171a"))
		var label:=Label3D.new();label.text=TIERS[i]+" • "+["I","II","III"][i];label.position.y=4.0;label.font_size=28;label.billboard=BaseMaterial3D.BILLBOARD_ENABLED;marker.add_child(label)
		records.append({"discovered":false,"defeated":[],"opened":[],"cleared":false,"visits":0})

func discover(i:int)->void:
	if i>=0 and i<3:records[i].discovered=true

func cell_at(p:Vector2)->Vector2i:
	return Vector2i(roundi(p.x/CELL),roundi(p.y/CELL))

func point(c:Vector2i)->Vector2:
	return Vector2(c)*CELL

func carve(c:Vector2i)->void:
	if c.x>0 and c.y>0 and c.x<GRID.x-1 and c.y<GRID.y-1:open_cells[c]=true

func corridor(a:Vector2i,b:Vector2i)->void:
	var at:=a
	while at.x!=b.x:
		carve(at);at.x+=1 if b.x>at.x else -1
	while at.y!=b.y:
		carve(at);at.y+=1 if b.y>at.y else -1
	carve(at)

func layout(tier:int)->void:
	open_cells.clear();rooms.clear()
	var gen:=RandomNumberGenerator.new();gen.seed=campaign_seed+10007*(tier+1)
	rooms.append(Vector2i(3,9))
	var count:=4+tier
	for i in range(1,count):
		var x:=3+int(float(i)*23/(count-1))
		rooms.append(Vector2i(x,gen.randi_range(4,14)))
	for i in rooms.size():
		var c:=rooms[i]
		for x in range(c.x-1,c.x+2):
			for z in range(c.y-1,c.y+2):carve(Vector2i(x,z))
		if i>0:corridor(rooms[i-1],c)
	nav=AStarGrid2D.new();nav.region=Rect2i(Vector2i.ZERO,GRID);nav.cell_size=Vector2(CELL,CELL);nav.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_NEVER;nav.update()
	for x in GRID.x:
		for z in GRID.y:
			var c:=Vector2i(x,z)
			if not open_cells.has(c):nav.set_point_solid(c)

func build_chamber()->void:
	chamber=Node3D.new();add_child(chamber);chamber.position.y=LEVEL_Y
	var floor_mat:Material=ground.mat("path")
	var wall_mat:Material=ground.mat("stone")
	var directions=[Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]
	for c in open_cells:
		var p:=point(c)
		residents.box(chamber,Vector3(p.x,-.15,p.y),Vector3(CELL,.3,CELL),floor_mat)
		for dir in directions:
			if open_cells.has(c+dir):continue
			var off:=Vector2(dir)*CELL*.5
			residents.box(chamber,Vector3(p.x+off.x,1.5,p.y+off.y),Vector3(.3,3,CELL) if dir.x!=0 else Vector3(CELL,3,.3),wall_mat)
	for i in rooms.size():
		var p:=point(rooms[i])
		var torch:=OmniLight3D.new();torch.light_color=Color("#ffbe75");torch.light_energy=1.6;torch.omni_range=10;chamber.add_child(torch);torch.position=Vector3(p.x,2.5,p.y)
		if i>0 and i not in records[active].opened:
			var chest:=make_chest(i);chest.position=Vector3(p.x+1.0,.35,p.y+1.0)
		if i>0 and i not in records[active].defeated:
			var foe:=make_foe(i,i==rooms.size()-1)
			foe.position=Vector3(p.x,0,p.y);foes.append(foe)
	var exit_marker:=Label3D.new();exit_marker.text="EXIT • E";exit_marker.position=Vector3(point(rooms[0]).x,2.5,point(rooms[0]).y);exit_marker.billboard=BaseMaterial3D.BILLBOARD_ENABLED;chamber.add_child(exit_marker)

func make_chest(i:int)->Node3D:
	var n:=Node3D.new();n.name="Chest%d"%i;chamber.add_child(n)
	residents.box(n,Vector3.ZERO,Vector3(1.0,.7,.65),residents.material("#815332"))
	residents.box(n,Vector3(0,.05,-.34),Vector3(.18,.35,.08),residents.material("#e0b661"))
	return n

func make_foe(i:int,boss:bool)->Node3D:
	var n:=Node3D.new();chamber.add_child(n)
	n.set_meta("id",i);n.set_meta("health",float(90+active*35 if boss else 32+active*15));n.set_meta("cooldown",0.0);n.set_meta("boss",boss)
	var m:Material=residents.material("#792f39" if boss else "#a59b82")
	residents.box(n,Vector3(0,1,0),Vector3(.75,1.3,.5),m)
	residents.ball(n,Vector3(0,1.85,0),.28,m)
	for x in [-.25,.25]:residents.box(n,Vector3(x,.3,0),Vector3(.25,.7,.3),m)
	if boss:n.scale=Vector3.ONE*1.45
	var tag:=Label3D.new();tag.text="Crypt guardian" if boss else "Underground sentinel";tag.position.y=2.6;tag.font_size=22;tag.billboard=BaseMaterial3D.BILLBOARD_ENABLED;n.add_child(tag)
	return n

func begin(tier:int,indices:Array)->String:
	if active>=0 or tier<0 or tier>=3 or not records[tier].discovered:return "Discover a dungeon entrance first."
	var chosen:Array=[]
	for i in indices:
		if i is int and i>=0 and i<residents.profiles.size() and residents.profiles[i].health>0 and not residents.away.has(i) and i not in chosen:chosen.append(i)
	if chosen.is_empty() or chosen.size()>4:return "Select 1–4 living residents."
	active=tier;party=chosen;leader=0;pending.clear();gear.clear();trip_chests.clear();attack_cd=0;assist_cd.clear();exit_requested=false
	records[tier].visits+=1
	layout(tier);build_chamber()
	var p:=point(rooms[0])
	for i in party.size():
		var original:Node3D=residents.actors[party[i]]
		var a:Node3D=original.duplicate()
		chamber.add_child(a);a.position=Vector3(p.x+float(i%2)*.8,0,p.y+float(i/2)*.8);a.show();members.append(a)
		for child_name in ["Cargo","Selection"]:
			var marker:=a.get_node_or_null(child_name)
			if marker!=null:a.remove_child(marker);marker.queue_free()
	status="WASD move • F attack • E interact • Tab switch leader"
	return ""

func living_member(i:int)->bool:
	return i>=0 and i<party.size() and residents.profiles[party[i]].health>0

func leader_world()->Vector3:
	return members[leader].global_position if active>=0 and leader<members.size() else Vector3.ZERO

func move_on_floor(a:Node3D,dir:Vector2,step:float)->bool:
	var p:=Vector2(a.position.x,a.position.z)
	var dest:=p+dir.normalized()*step
	for off in [Vector2(.22,.22),Vector2(-.22,.22),Vector2(.22,-.22),Vector2(-.22,-.22)]:
		if not open_cells.has(cell_at(dest+off)):return false
	a.position=Vector3(dest.x,0,dest.y)
	if dir.length_squared()>.001:a.rotation.y=atan2(-dir.x,-dir.y)
	return true

func follow(a:Node3D,target:Vector2,dt:float)->void:
	var p:=Vector2(a.position.x,a.position.z)
	if p.distance_to(target)<1.2:return
	var from:=cell_at(p);var to:=cell_at(target)
	if not open_cells.has(from) or not open_cells.has(to):return
	var path:=nav.get_point_path(from,to)
	var next:=path[1] if path.size()>1 else target
	if p.distance_to(next)<.2:next=target
	if not move_on_floor(a,p.direction_to(next),minf(dt*2.8,p.distance_to(next))):
		var center:=point(from)
		if p.distance_to(center)>.05:move_on_floor(a,p.direction_to(center),minf(dt*2.8,p.distance_to(center)))

func attack(facing_only:bool=false)->bool:
	if active<0 or not living_member(leader):
		return false
	if attack_cd>0:
		status="Weapon recovering."
		return false
	var a:=members[leader]
	var reach:float=12.0 if residents.profiles[party[leader]].role=="Archer" else 2.7
	var target:Node3D=null;var best:=reach
	for f in foes:
		var dist:=a.position.distance_to(f.position)
		var facing:=(-a.basis.z).dot((f.position-a.position).normalized())
		if dist<=best and (not facing_only or facing>=.30) and sight(a.position,f.position):target=f;best=dist
	residents.show_attack(a)
	attack_cd=.7
	if target==null:
		status="Attack missed. No clear enemy in reach."
		return false
	var offset:=a.position-target.position
	if Vector2(offset.x,offset.z).length_squared()>.001:
		a.rotation.y=atan2(offset.x,offset.z)
	var role:String=residents.profiles[party[leader]].role
	var dmg:float=20.0 if role in ["Guard","Swordsman","Spearman","Archer"] else 12.0
	status="Attack landed."
	damage_foe(target,dmg+float(residents.profiles[party[leader]].get("weapon_bonus",0)))
	var flash:MeshInstance3D=residents.ball(chamber,target.position+Vector3.UP,.22,residents.material("#ffd681"))
	get_tree().create_timer(.1).timeout.connect(flash.queue_free)
	return true

func sight(a:Vector3,b:Vector3)->bool:
	var steps:=maxi(1,ceili(a.distance_to(b)/.4))
	for i in steps+1:
		var p:=a.lerp(b,float(i)/steps)
		if not open_cells.has(cell_at(Vector2(p.x,p.z))):return false
	return true

func damage_foe(f:Node3D,amount:float)->void:
	if f not in foes:return
	f.set_meta("health",maxf(0,float(f.get_meta("health"))-amount))
	if float(f.get_meta("health"))<=0:
		var id:int=f.get_meta("id")
		records[active].defeated.append(id)
		if f.get_meta("boss"):
			records[active].cleared=true;status="Guardian defeated! Open the final chest."
		else:status="Sentinel defeated."
		foes.erase(f);f.queue_free()

func switch_leader()->void:
	for offset in range(1,party.size()+1):
		var i:=(leader+offset)%party.size()
		if living_member(i):leader=i;return

func tick(delta:float,dir:Vector2,leader_speed:float=4.0)->void:
	if active<0:return
	if not living_member(leader):switch_leader()
	if not living_member(leader):status="Party defeated. Loot lost.";exit_requested=true;return
	attack_cd=maxf(0,attack_cd-delta)
	for i in assist_cd:assist_cd[i]=maxf(0,assist_cd[i]-delta)
	var leader_moved:=dir.length_squared()>.001 and move_on_floor(members[leader],dir,minf(delta*leader_speed,0.8))
	var lp:=Vector2(members[leader].position.x,members[leader].position.z)
	for i in members.size():
		if not living_member(i):members[i].hide();continue
		var start:=members[i].position
		if i!=leader:follow(members[i],lp+Vector2(float(i%2)*.7,float(i/2)*.7),delta)
		var visual:=members[i].get_node_or_null("Body") as Node3D
		if visual!=null and visual.has_method("play_motion"):
			var moved:=leader_moved if i==leader else not start.is_equal_approx(members[i].position)
			visual.play_motion(moved,i==leader and leader_speed>4.0)
	for f in foes.duplicate():
		var target:=-1;var closest:=INF
		for i in members.size():
			if living_member(i):
				var dist:=members[i].position.distance_to(f.position)
				if dist<closest:closest=dist;target=i
		if target<0:continue
		var a:=members[target]
		if closest>16 or (closest>6 and not sight(f.position,a.position)):continue
		if closest>1.4:follow(f,Vector2(a.position.x,a.position.z),delta*.65)
		var cd:float=maxf(0,float(f.get_meta("cooldown"))-delta)
		if closest<=1.8 and cd<=0 and sight(f.position,a.position):
			var p:Dictionary=residents.profiles[party[target]]
			var armor:float={"Tunic":1.0,"Robe":1.0,"Leather armor":.8,"Chainmail":.6,"Plate armor":.4}.get(p.outfit,1.0)
			p.health=maxf(0,p.health-(7+active*3)*armor);cd=1.3
		f.set_meta("cooldown",cd)
		# Followers assist the controlled hero against nearby enemies.
		for i in members.size():
			if i==leader or not living_member(i):continue
			var member:=members[i]
			var reach:float=10.0 if residents.profiles[party[i]].role=="Archer" else 2.7
			if member.position.distance_to(f.position)<=reach and sight(member.position,f.position) and float(assist_cd.get(i,0))<=0:
				damage_foe(f,9.0+float(residents.profiles[party[i]].get("weapon_bonus",0)));assist_cd[i]=1.0
				if f not in foes:break

func interact(room:int=-2)->String:
	if active<0:return ""
	var a:=members[leader]
	var exit_pos:=point(rooms[0])
	if room in [-2,-1] and Vector2(a.position.x,a.position.z).distance_to(exit_pos)<2.2:
		exit_requested=true
		return "Returning to settlement."
	for i in range(1,rooms.size()):
		if (room!=-2 and room!=i) or i in records[active].opened:continue
		var chest:=chamber.get_node_or_null("Chest%d"%i) as Node3D
		if chest==null or a.position.distance_to(chest.position)>2.6:continue
		if room>=0 and not sight(a.position,chest.position):continue
		if i not in records[active].defeated:return "Defeat the guardian of this chamber first."
		records[active].opened.append(i);trip_chests.append(i);chest.queue_free()
		pending["gold"]=int(pending.get("gold",0))+12+active*8
		pending["iron"]=int(pending.get("iron",0))+2+active
		pending["food"]=int(pending.get("food",0))+6
		if i==rooms.size()-1:gear.append({"member":party[leader],"outfit":"Plate armor" if active==2 else "Chainmail","weapon_bonus":3+active})
		return "Chest looted. Return to the entrance to bank supplies."
	return "No chest or exit nearby."

func finish(bank:bool)->String:
	if active<0:return ""
	var report:="Party returned."
	var record:Dictionary=records[active]
	if bank and party.any(func(i):return residents.profiles[i].health>0):
		for k in pending:
			var amount:int=pending[k]
			# Returned treasure is direct delivery; preserve overflow in the inventory.
			economy.set_amount(k,mini(1000000,economy.amount(k)+amount))
		for g in gear:
			if residents.profiles[g.member].health>0:
				residents.profiles[g.member].outfit=g.outfit
				residents.profiles[g.member]["weapon_bonus"]=maxi(int(residents.profiles[g.member].get("weapon_bonus",0)),g.weapon_bonus)
		record.returns=int(record.get("returns",0))+1
		record.recovered_gold=int(record.get("recovered_gold",0))+int(pending.get("gold",0))
		var rewards:Array[String]=[]
		for good in pending:rewards.append("%d %s"%[pending[good],good])
		report="Party returned safely." if rewards.is_empty() else "Loot delivered: "+", ".join(rewards)
	else:
		for chest_id in trip_chests:record.opened.erase(chest_id)
		record.retreats=int(record.get("retreats",0))+1
		report="Expedition ended. Unbanked chests can be recovered on another visit."
	for i in party:residents.update_model(i)
	remove_child(chamber);chamber.queue_free();chamber=null
	members.clear();foes.clear();party.clear();gear.clear();pending.clear();trip_chests.clear();active=-1;exit_requested=false
	return report

func snapshot()->Dictionary:
	return {"version":1,"records":records.duplicate(true)}
static func valid(d:Variant)->bool:
	if not d is Dictionary or d.get("version")!=1 or not d.get("records") is Array or d.records.size()!=3:return false
	for r in d.records:
		if not r is Dictionary or not r.get("discovered") is bool or not r.get("cleared") is bool or not r.get("visits") is int or r.visits<0:return false
		for counter in ["returns","recovered_gold","retreats"]:
			if not r.get(counter,0) is int or r.get(counter,0)<0:return false
		for key in ["defeated","opened"]:
			if not r.get(key) is Array or r[key].size()>6:return false
			for i in r[key]:
				if not i is int or i<1 or i>5:return false
	return true
func restore(d:Dictionary)->void:
	records=d.records.duplicate(true)
