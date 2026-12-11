extends RefCounted
# One production/consumption cycle per ten simulated seconds.
const INTERVAL := 10.0
const DEFAULTS := {"food":100,"grain":30,"ore":0,"iron":0,"cloth":12,"leather":12,"research":0,"tools":0}
const RATIONS := ["Limited","Normal","Generous"]
var physical:=false
var gameplay:Node3D
const EXTRA={"gold_ore":0,"silver_ore":0,"copper_ore":0,"silver":0,"copper":0,"clay":0,"fish":0}
var stock:Dictionary=DEFAULTS.duplicate()
var elapsed:=0.0
var ration:=1
var cycles:=0
var report:Dictionary={}
var construction:Node3D
var residents:Node3D

func setup(c:Node3D,r:Node3D)->void:
	construction=c;residents=r
	stock.merge(EXTRA,false)

func capacity()->int:
	return 250+20*construction.rooms.values().count("Workshop")+20*construction.rooms.values().count("Treasury")

func housing()->int:
	if physical:return gameplay.housing()
	var beds:=0
	for p in construction.pieces:
		if p.kind=="Bed" and construction.rooms.get(construction.cell_key(p.x,p.z,p.level)) in ["Bedroom","Barracks"]:beds+=1
	return mini(75,12+beds*2)

func amount(k:String)->int:
	match k:
		"wood":return construction.wood
		"stone":return construction.stone
		"gold":return construction.gold
		_:return stock.get(k,0)

func set_amount(k:String,n:int)->void:
	match k:
		"wood":construction.wood=n
		"stone":construction.stone=n
		"gold":construction.gold=n
		_:stock[k]=n

func produce(k:String,n:int)->int:
	var actual:=mini(n,maxi(0,(gameplay.capacity_for(k) if physical else capacity())-amount(k)))
	set_amount(k,amount(k)+actual)
	report[k]=int(report.get(k,0))+actual
	return actual

func spend(k:String,n:int)->bool:
	if amount(k)<n:return false
	set_amount(k,amount(k)-n)
	report[k]=int(report.get(k,0))-n
	return true

func craft(input:String,cost:int,output:String,yield_count:int)->void:
	if amount(input)>=cost and amount(output)+yield_count<=capacity():
		spend(input,cost);produce(output,yield_count)

func advance(delta:float)->void:
	elapsed+=delta
	while elapsed>=INTERVAL:
		elapsed-=INTERVAL
		cycle()

func cycle()->void:
	report.clear();cycles+=1
	var workers:Dictionary={}
	for i in residents.profiles.size():
		var p:Dictionary=residents.profiles[i]
		if i==residents.controlled or p.job not in ["Work","Automatic"] or p.health<25 or p.energy<15:continue
		var role:String=p.role
		# Unassigned general workers cover basic supplies.
		if physical:continue
		if role=="Worker":role=["Farmer","Lumberjack","Miner"][i%3]
		workers[role]=int(workers.get(role,0))+1
	for _i in workers.get("Farmer",0):produce("grain",8);produce("food",16);produce("cloth",1);produce("leather",1)
	for _i in workers.get("Lumberjack",0):produce("wood",6)
	for _i in workers.get("Miner",0):produce("stone",5);produce("ore",3)
	for _i in workers.get("Cook",0):craft("grain",3,"food",10 if "Kitchen" in construction.rooms.values() else 7)
	for _i in workers.get("Blacksmith",0):
		craft("ore",2,"iron",3)
		if amount("iron")>=2 and amount("wood")>=1 and amount("tools")<capacity():
			spend("iron",2);spend("wood",1);produce("tools",1)
	for _i in workers.get("Scholar",0):produce("research",3 if "Library" in construction.rooms.values() else 1)
	for _i in workers.get("Servant",0):produce("gold",2)
	for p in residents.profiles:
		if p.health<=0:continue
		if physical and cycles%3!=0:continue
		var cost:int=[1,2,3][ration]
		if spend("food",cost):
			p.hunger=clampf(p.hunger+[2,8,12][ration],0,100)
			p.morale=clampf(p.morale+[-1,1,2][ration],0,100)
			p.health=clampf(p.health+1,0,100)
		else:
			p.hunger=clampf(p.hunger-12,0,100);p.morale=clampf(p.morale-5,0,100)
			if p.hunger<=0:p.health=clampf(p.health-5,0,100)
		if p.job=="Rest":p.energy=clampf(p.energy+12,0,100)
		else:p.energy=clampf(p.energy-1,0,100)
	if workers.get("Healer",0)>0:
		for p in residents.profiles:
			if p.health>0:p.health=clampf(p.health+2,0,100)

func morale()->float:
	var total:=0.0
	for p in residents.profiles:
		if p.health>0:total+=p.morale
	return total/maxi(1,living())

func recruit()->String:
	if living()>=housing():return "No housing available. Build houses to expand capacity."
	if morale()<40:return "Morale too low."
	if amount("gold")<20 or amount("food")<10:return "Requires 20 gold and 10 food."
	if not residents.recruit():return "Population limit reached."
	spend("gold",20);spend("food",10)
	return ""

func snapshot()->Dictionary:
	return {"version":1,"stock":stock.duplicate(),"elapsed":elapsed,"ration":ration,"cycles":cycles}

static func valid(d:Variant)->bool:
	if not d is Dictionary or d.get("version")!=1 or not d.get("stock") is Dictionary:return false
	for k in DEFAULTS:
		if not d.stock.get(k) is int or d.stock[k]<0 or d.stock[k]>1000000:return false
	for k in EXTRA:
		if d.stock.has(k) and (not d.stock[k] is int or d.stock[k]<0 or d.stock[k]>1000000):return false
	var e=d.get("elapsed")
	return (e is float or e is int) and is_finite(float(e)) and e>=0 and e<INTERVAL and d.get("ration") is int and d.ration>=0 and d.ration<3 and d.get("cycles") is int and d.cycles>=0

func restore(d:Dictionary)->void:
	stock=d.stock.duplicate();stock.merge(EXTRA,false);elapsed=d.elapsed;ration=d.ration;cycles=d.cycles
	report.clear()

func living()->int:
	var count:=0
	for p in residents.profiles:
		if p.health>0:count+=1
	return count
