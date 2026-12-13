extends RefCounted
# Regional strategy layer: connected territories, delayed missions and physical storage arrivals.
const TRUCE_COST=25
const GOODS=["wood","stone","food","iron"]
const PRICE={"wood":12,"stone":15,"food":10,"iron":25}
var regions:Array=[]
var requires_discovery:=false
var discovered:Dictionary={0:true}
var missions:Array=[]
var completed_trades:=0
var residents:Node3D
var economy:RefCounted
var gameplay:Node3D
var military:Node3D
var notice:="Select a territory to negotiate, trade or expand."
var seed_value:int

func setup(seed_number:int,r:Node3D,e:RefCounted,g:Node3D,m:Node3D)->void:
	seed_value=seed_number;residents=r;economy=e;gameplay=g;military=m
	var rng:=RandomNumberGenerator.new();rng.seed=seed_number
	var names=["Home Keep","Oakmere","Stoneford","Ravenwatch","Ashfield","Ironcrest","Westhaven","Greybrook","Highmoor","Northgate","Elmstead","Redwater","Goldreach"]
	var count:=rng.randi_range(7,13)
	for i in count:
		var angle:=TAU*float(i-1)/float(count-1)
		var pos:=Vector2(.5,.5) if i==0 else Vector2(.5,.5)+Vector2(cos(angle)*.40,sin(angle)*.38)
		regions.append({"name":names[i],"pos":pos,"owner":"Home" if i==0 else ("Neutral" if i%3==1 else "Rival"),"relation":"Neutral","defense":0 if i==0 else rng.randi_range(18,42),"good":GOODS[i%4],"timer":90.0})
func adjacent(a:int,b:int)->bool:
	return a!=b and (a==0 or b==0 or abs(a-b)==1 or abs(a-b)==regions.size()-2)
func known(i:int)->bool:
	return not requires_discovery or discovered.has(i)

func available(i:int)->bool:
	return i>0 and i<regions.size() and known(i)
func busy(i:int)->bool:
	for m in missions:
		if m.target==i and m.kind!="Supply":return true
	return false
func negotiate(i:int)->String:
	if not available(i) or regions[i].owner=="Home" or busy(i):return "Territory unavailable."
	var r:Dictionary=regions[i]
	if r.relation=="Allied":return "Already allied."
	if r.relation=="Hostile":return "Agree to a truce before negotiating an alliance."
	if not economy.spend("gold",20):return "Need 20 gold."
	r.relation="Allied";notice="Alliance agreed with "+r.name;return ""
func declare_war(i:int)->String:
	if not requires_discovery or not available(i) or regions[i].owner!="Rival" or regions[i].relation!="Neutral" or busy(i):
		return "Choose a discovered rival with neutral relations."
	if gameplay.difficulty==0:return "War is disabled in Peaceful mode."
	make_hostile(regions[i])
	notice="War declared against "+regions[i].name+". Prepare for retaliation."
	return ""

func make_hostile(region:Dictionary)->void:
	if region.relation=="Hostile":return
	region.relation="Hostile"
	region.raid_timer=raid_delay()

func truce(i:int)->String:
	if not requires_discovery or not available(i) or regions[i].relation!="Hostile" or busy(i):
		return "Choose a hostile rival with no active expedition."
	if not economy.spend("gold",TRUCE_COST):return "Need %d gold."%TRUCE_COST
	var region:Dictionary=regions[i]
	region.relation="Neutral"
	region.erase("raid_timer")
	notice="Truce agreed with "+region.name+". Raiders already in the field will continue fighting."
	return ""

func raid_delay()->float:
	return 120.0 if gameplay.difficulty==1 else 90.0 if gameplay.difficulty==2 else 65.0

func advance_rival_raids(dt:float)->void:
	if not requires_discovery or gameplay.difficulty==0 or not military.auto_raids:return
	for i in range(1,regions.size()):
		var region:Dictionary=regions[i]
		if not known(i) or region.owner!="Rival" or region.relation!="Hostile":continue
		region.raid_timer=maxf(0,float(region.get("raid_timer",raid_delay()))-dt)
		if region.raid_timer==0.0 and military.spawn_raid(false,3,region.world_position,region.name):
			region.raid_timer=raid_delay()
			notice="Raiders dispatched by "+region.name+"."

func trade_price(good:String,quantity:int,buy:bool)->int:
	if not PRICE.has(good) or quantity<5 or quantity>50:return 0
	var full_batch:int=PRICE[good] if buy else int(PRICE[good])-3
	var scaled:=float(full_batch*quantity)/20.0
	return ceili(scaled) if buy else floori(scaled)

func trade(i:int,good:String,buy:bool,quantity:int=20)->String:
	if not available(i) or not GOODS.has(good) or regions[i].owner=="Home" or busy(i):return "Trade route unavailable."
	if regions[i].owner=="Rival" and regions[i].relation!="Allied":return "Negotiate an alliance first."
	if quantity<5 or quantity>50:return "Choose a trade quantity from 5 to 50."
	var cost:=trade_price(good,quantity,buy)
	if buy:
		if not economy.spend("gold",cost):return "Need %d gold."%cost
	else:
		if not economy.spend(good,quantity):return "Need %d %s."%[quantity,good]
	missions.append({"kind":"Buy" if buy else "Sell","target":i,"time":30.0,"ids":[],"good":good if buy else "gold","amount":quantity if buy else cost})
	notice="Caravan dispatched.";return ""
func establish(i:int)->String:
	if not available(i) or regions[i].owner!="Neutral" or busy(i):return "Choose an unoccupied neutral territory."
	if economy.amount("wood")<40 or economy.amount("stone")<30 or economy.amount("gold")<20:return "Need 40 wood, 30 stone and 20 gold."
	economy.spend("wood",40);economy.spend("stone",30);economy.spend("gold",20)
	missions.append({"kind":"Outpost","target":i,"time":45.0,"ids":[],"good":"","amount":0});notice="Outpost builders dispatched.";return ""
func invade(i:int,ids:Array)->String:
	if not available(i) or regions[i].owner!="Rival" or regions[i].relation=="Allied" or busy(i):return "Choose an unallied rival territory."
	if gameplay.difficulty==0:return "Conquest is disabled in Peaceful mode."
	var chosen:Array=[]
	for id in ids:
		if id in military.soldiers() and not gameplay.jobs.has(id) and id!=residents.controlled and id not in chosen:chosen.append(id)
	if chosen.is_empty():return "Select available soldiers."
	if not economy.spend("food",5*chosen.size()):return "Need 5 food per soldier."
	if requires_discovery:make_hostile(regions[i])
	for id in chosen:
		residents.away[id]=true;residents.actors[id].hide();military.orders.erase(id);gameplay.move_orders.erase(id);gameplay.move_queue.erase(id);gameplay.clear_travel(id);gameplay.selected_ids.erase(id)
	missions.append({"kind":"Attack","target":i,"time":35.0,"ids":chosen,"good":"","amount":0});notice="Army marching to "+regions[i].name;return ""
func tick(dt:float)->void:
	for i in range(1,regions.size()):
		var r:Dictionary=regions[i]
		if r.owner!="Home":continue
		r.timer-=dt
		if r.timer<=0:
			var pending:=false
			for m in missions:
				if m.target==i and m.kind=="Supply":pending=true
			if not pending:missions.append({"kind":"Supply","target":i,"time":30.0,"ids":[],"good":r.good,"amount":15})
			r.timer=90.0
	for m in missions.duplicate():
		m.time=maxf(0,m.time-dt)
		if m.time>0:continue
		var r:Dictionary=regions[m.target]
		match m.kind:
			"Attack":
				var power:=0.0
				for id in m.ids:
					power+=residents.profiles[id].health*.18+float(residents.profiles[id].get("weapon_bonus",0))
				var victory:bool=power>=r.defense
				for id in m.ids:
					var p:Dictionary=residents.profiles[id]
					p.health=maxf(0,p.health-(18.0 if victory else 65.0))
				if victory:
					r.owner="Home"
					r.relation="Neutral"
					r.claimed_by="conquest"
					r.erase("raid_timer")
				notice=("Captured " if victory else "Defeated at ")+r.name+"; army returning."
				m.kind="Return";m.time=35.0;continue
			"Return":
				for id in m.ids:
					residents.away.erase(id)
					if residents.profiles[id].health>0:residents.actors[id].show()
				notice="Army returned from "+r.name
			"Outpost":
				r.owner="Home";r.timer=90.0;r.claimed_by="outpost";notice="Outpost established at "+r.name
			_:
				# Wait at the home storage if full; no cargo is lost.
				m.amount-=economy.produce(m.good,m.amount)
				if m.amount>0:continue
				if m.kind in ["Buy","Sell"]:completed_trades+=1
				notice="Caravan delivered from "+r.name
		missions.erase(m)
	advance_rival_raids(dt)

func snapshot()->Dictionary:
	return {"version":1,"regions":regions.duplicate(true),"missions":missions.duplicate(true),"completed_trades":completed_trades}
static func valid(d:Variant)->bool:
	if not d is Dictionary or d.get("version")!=1 or not d.get("regions") is Array or not d.get("missions") is Array:return false
	var delivered:Variant=d.get("completed_trades",0)
	if not delivered is int or delivered<0:return false
	if d.regions.size()<7 or d.regions.size()>13 or d.missions.size()>40:return false
	for r in d.regions:
		if not r is Dictionary or not r.get("name") is String or not r.get("pos") is Vector2 or not r.pos.is_finite() or r.get("owner") not in ["Home","Neutral","Rival"] or r.get("relation") not in ["Neutral","Allied","Hostile"] or r.get("good") not in GOODS:return false
		var world_point:Variant=r.get("world_position",Vector2.ZERO)
		if not world_point is Vector2 or not world_point.is_finite() or absf(world_point.x)>128 or absf(world_point.y)>128:return false
		if r.relation=="Hostile":
			var timer:Variant=r.get("raid_timer")
			if r.owner!="Rival" or not r.has("world_position") or not (timer is float or timer is int) or not is_finite(float(timer)) or timer<0 or timer>120:return false
		if r.get("claimed_by","") not in ["","outpost","conquest"]:return false
		for k in ["defense","timer"]:
			if not (r.get(k) is int or r.get(k) is float) or not is_finite(float(r[k])):return false
	var used:Array=[]
	for m in d.missions:
		if not m is Dictionary or m.get("kind") not in ["Attack","Return","Outpost","Buy","Sell","Supply"] or not m.get("target") is int or m.target<1 or m.target>=d.regions.size() or not m.get("ids") is Array:return false
		if not (m.get("time") is float or m.get("time") is int) or not is_finite(float(m.time)) or m.time<0 or not m.get("amount") is int or m.amount<0:return false
		if m.kind in ["Buy","Sell","Supply"] and m.get("good") not in GOODS+["gold"]:return false
		for id in m.ids:
			if not id is int or id<0 or id>=75 or id in used:return false
			used.append(id)
	return true
func restore(d:Dictionary)->void:
	completed_trades=d.get("completed_trades",0)
	regions=d.regions.duplicate(true);missions=d.missions.duplicate(true)
	for m in missions:
		for id in m.ids.duplicate():
			if id>=residents.profiles.size():m.ids.erase(id);continue
			residents.away[id]=true;residents.actors[id].hide()
