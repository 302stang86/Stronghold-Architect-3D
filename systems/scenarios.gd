extends RefCounted
## Progress is stored alongside the settlement. Each objective observes the existing simulation.
const CATALOG={
	"guided":{"title":"First Settlement","seed":42,"summary":"Learn to place a house, build a barracks, and train your first soldier."},
	"siege":{"title":"Hold the Keep","seed":42,"summary":"Position your garrison, launch a siege raid, and protect the keep."},
	"dungeon":{"title":"The Lost Cache","seed":77,"summary":"Enter a known dungeon, defeat its guardian, and bring its final cache home."},
	"kingdom":{"title":"Beyond the Walls","seed":42,"summary":"Secure an alliance, establish an outpost, and complete a caravan trade."}
}
const STEPS={"guided":3,"siege":2,"dungeon":1,"kingdom":3}

var id:=""
var step:=0
var result:="active"

func title()->String:
	return CATALOG[id].title

func start(key:String)->void:
	id=key
	step=0
	result="active"

func snapshot()->Dictionary:
	return {"id":id,"step":step,"result":result}

static func valid(data:Variant)->bool:
	if not data is Dictionary or not CATALOG.has(data.get("id")):
		return false
	var count:int=STEPS[data.id]
	var number:Variant=data.get("step")
	if not number is int or number<0 or number>count:
		return false
	var state:Variant=data.get("result")
	if state=="won":
		return number==count
	return state in ["active","lost"] and number<count

func restore(data:Dictionary)->void:
	id=data.id
	step=data.step
	result=data.result

func advance()->void:
	if result!="active":
		return
	step+=1
	if step==STEPS[id]:
		result="won"

func rally_raid_started()->void:
	if id=="siege" and step==0:
		advance()

func tick(gameplay:Node3D,residents:Node3D,military:Node3D,kingdom:RefCounted)->void:
	if result!="active":
		return
	match id:
		"guided":
			match step:
				0:
					if gameplay.sites.any(func(site):return site.kind=="House" and site.complete and not site.destroyed and site.native.is_empty()):
						advance()
				1:
					if gameplay.sites.any(func(site):return site.kind=="Barracks" and site.complete and not site.destroyed):
						advance()
				2:
					if residents.profiles.any(func(profile):return profile.health>0 and profile.role in ["Swordsman","Spearman","Archer"]):
						advance()
		"siege":
			if gameplay.sites.any(func(site):return site.kind=="Keep" and not site.native.is_empty() and site.destroyed):
				result="lost"
			elif step==1 and military.enemies.is_empty():
				advance()
		"kingdom":
			match step:
				0:
					if kingdom.regions.any(func(region):return region.relation=="Allied"):
						advance()
				1:
					if kingdom.regions.slice(1).any(func(region):return region.owner=="Home" and region.get("claimed_by","")=="outpost"):
						advance()
				2:
					if kingdom.completed_trades>0:
						advance()

func dungeon_return(final_cache:bool,banked:bool)->void:
	if id!="dungeon" or result!="active" or not final_cache:
		return
	if banked:
		advance()
	else:
		result="lost"

func instructions(difficulty:int)->String:
	if result=="won":
		return "Objectives complete. You can keep playing this settlement."
	if result=="lost":
		return "The objective failed. Start a new attempt from Scenarios."
	match id:
		"guided":
			return [
				"Open Build and place a House outside the keep. Wait for your builders to finish.",
				"Place a Barracks from the Military building category. Wait for it to complete.",
				"Click the completed Barracks and queue one troop. Keep one civilian free to train."
			][step]
		"siege":
			return [
				"Position your soldiers near the gate. Select Begin siege when your defenses are ready.",
				"Repel the entire raid and keep the main Keep standing."
			][step]
		"dungeon":
			var tier:String=["I","II","III"][clampi(difficulty-1,0,2)]
			return "In Dungeons, select Tier %s and take up to four residents. Open the guardian’s chest, then return via the entrance."%tier
		"kingdom":
			return [
				"Open Kingdom and make an alliance. It costs 20 gold.",
				"Choose a neutral territory, then establish an outpost and wait for it to complete.",
				"Buy or sell goods through the Kingdom map. Wait for the caravan delivery."
			][step]
	return ""


static func read_records(raw:Variant)->Dictionary:
	var valid_records:Dictionary={}
	if not raw is Dictionary:return valid_records
	for key in CATALOG:
		var difficulty:Variant=raw.get(key)
		if difficulty is int and difficulty>=0 and difficulty<=3:
			valid_records[key]=difficulty
	return valid_records

static func next_unfinished(records:Dictionary)->String:
	for key in CATALOG:
		if not records.has(key):
			return key
	return ""

static func record_win(records:Dictionary,key:String,difficulty:int)->bool:
	if not CATALOG.has(key) or difficulty<0 or difficulty>3 or difficulty<=records.get(key,-1):
		return false
	records[key]=difficulty
	return true
