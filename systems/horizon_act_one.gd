extends RefCounted

enum Stage { FALL, ARRIVAL, WRECK, CREATE, SHELTER, CHOICE, GATHER, BUILD, SMOKE, LEGACY_OVERLOOK, VILLAGE, RETURN, COMPLETE }

const Village = preload("res://systems/horizon_village.gd")
const SAVE := "user://shattered_horizon_act1.cfg"
const RECOVERY_SECONDS := [60.0, 120.0, 240.0]
const DOSE_SECONDS := [45.0, 40.0, 30.0]
const BACKGROUNDS := ["Paramedic", "Civil Engineer", "Security Officer"]
const PERSONALITIES := ["Pragmatist", "Optimist", "Skeptic"]
const MODELS := ["Ruler", "Cedric", "Elara", "Rowan", "Mira", "Gareth", "Lysa", "Bran", "Nessa", "Finch"]

static var resume_requested := false
static var selected_difficulty := 0

var stage := Stage.FALL
var difficulty := 0
var wood := 0
var stone := 0
var berries := 0
var meds := 0
var village_clues := 0
var water := 0
var repaired := false
var blueprint := false
var work := 0.0
var recovery := 0.0
var health := 100.0
var player_name := "Alex"
var companion_name := "Morgan"
var player_model := 0
var companion_model := 2
var background := 0
var personality := 0
var order := "Follow"
var gathering := 0.0
var player_position := Vector2(-12, 49)
var companion_position := Vector2(-14, 50)

func recover(delta: float) -> bool:
	if recovery <= 0.0:
		return false
	recovery = maxf(0.0, recovery - delta)
	if recovery == 0.0:
		health = 100.0
		order = "Follow"
		return true
	return false

func injure(damage: float) -> void:
	if recovery > 0.0:
		return
	health = maxf(0.0, health - damage)
	if health == 0.0:
		recovery = RECOVERY_SECONDS[difficulty]
		order = "Hold"

func treat() -> bool:
	if recovery <= 0.0 or meds <= 0:
		return false
	meds -= 1
	return recover(DOSE_SECONDS[difficulty])

var wildlife: Dictionary = {}
var journal: Dictionary = {}

func snapshot() -> Dictionary:
	return {
		"stage": stage, "difficulty": difficulty, "wood": wood, "stone": stone,
		"berries": berries, "meds": meds, "water": water, "village_clues": village_clues,
		"repaired": repaired, "blueprint": blueprint,
		"work": work, "health": health, "recovery": recovery, "order": order,
		"gathering": gathering, "player_name": player_name, "companion_name": companion_name,
		"player_model": player_model, "companion_model": companion_model, "background": background,
		"personality": personality, "player_position": player_position, "companion_position": companion_position, "wildlife": wildlife, "journal": journal
	}

static func read_checkpoint(path: String = SAVE) -> Dictionary:
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return {}
	var version: Variant = file.get_value("campaign", "version", 0)
	if version not in [1, 2, 3, 4]:
		return {}
	var values: Variant = file.get_value("campaign", "state", {})
	if not values is Dictionary:
		return {}
	if version == 1:
		if not values.get("stage") is int or values.stage > Stage.LEGACY_OVERLOOK:
			return {}
		if values.stage == Stage.LEGACY_OVERLOOK:
			values.stage = Stage.VILLAGE
		values.water = 0
		values.village_clues = 0
	if version<3:
		values.wildlife = {}
	if not preload("res://systems/horizon_wildlife.gd").valid_snapshot(values.get("wildlife")):
		return {}
	if version<4:
		values.journal = {}
	if not preload("res://systems/horizon_journal.gd").valid_snapshot(values.get("journal")):
		return {}
	var template := new().snapshot()
	for key in template:
		if not values.has(key) or typeof(values[key]) != typeof(template[key]):
			return {}
		if values[key] is float and not is_finite(values[key]):
			return {}
		if values[key] is Vector2 and (not values[key].is_finite() or maxf(absf(values[key].x),absf(values[key].y)) > 1024):
			return {}
	if values.stage not in range(Stage.COMPLETE + 1) or values.stage == Stage.LEGACY_OVERLOOK or values.difficulty not in [0, 1, 2]:
		return {}
	if values.village_clues not in range(Village.ALL_CLUES + 1) or values.water not in [0, 2]:
		return {}
	if (values.village_clues & Village.WELL_CLUE != 0) != (values.water == 2):
		return {}
	if values.stage >= Stage.RETURN and values.village_clues != Village.ALL_CLUES:
		return {}
	if values.stage < Stage.VILLAGE and values.village_clues != 0:
		return {}
	if values.player_model not in range(MODELS.size()) or values.companion_model not in range(MODELS.size()):
		return {}
	if values.background not in range(BACKGROUNDS.size()) or values.personality not in range(PERSONALITIES.size()):
		return {}
	if values.order not in ["Follow", "Hold", "Scavenge", "Build"]:
		return {}
	for key in ["wood", "stone", "berries", "meds", "health", "recovery", "work", "gathering"]:
		if values[key] < 0:
			return {}
	return values

static func has_checkpoint(path: String = SAVE) -> bool:
	return not read_checkpoint(path).is_empty() or not read_checkpoint(path + ".bak").is_empty()

func restore(path: String = SAVE) -> bool:
	var values := read_checkpoint(path)
	if values.is_empty():
		values = read_checkpoint(path + ".bak")
	if values.is_empty():
		return false
	for key in snapshot():
		set(key, values[key])
	return true

func write_checkpoint(path: String = SAVE) -> Error:
	var file := ConfigFile.new()
	file.set_value("campaign", "version", 4)
	file.set_value("campaign", "state", snapshot())
	var temporary := ProjectSettings.globalize_path(path + ".tmp")
	var target := ProjectSettings.globalize_path(path)
	var backup := target + ".bak"
	var error := file.save(temporary)
	if error != OK:
		return error
	if not read_checkpoint(path).is_empty():
		error = DirAccess.copy_absolute(target, backup)
		if error != OK:
			return error
	return DirAccess.rename_absolute(temporary, target)
