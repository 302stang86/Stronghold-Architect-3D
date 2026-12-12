extends RefCounted
# Each context has independent bindings; shared actions retain the same defaults.
const DEFAULTS = {
	"Strategy":{"Forward":KEY_W,"Back":KEY_S,"Left":KEY_A,"Right":KEY_D,"Rotate left":KEY_Q,"Rotate right":KEY_E,"View":KEY_TAB,"Build":KEY_B,"People":KEY_N,"Economy":KEY_M,"Military":KEY_K,"Dungeons":KEY_J,"Kingdom":KEY_L,"Direct control":KEY_C,"Rotate blueprint":KEY_R,"Center":KEY_HOME,"Pause":KEY_SPACE,"Save":KEY_F5,"Speed 1":KEY_F1,"Speed 2":KEY_F2,"Speed 3":KEY_F3,"Hold":KEY_H},
	"Character":{"Forward":KEY_W,"Back":KEY_S,"Left":KEY_A,"Right":KEY_D,"Rotate left":KEY_Q,"Rotate right":KEY_R,"Direct control":KEY_C,"Attack":KEY_F,"Interact":KEY_E,"Pause":KEY_SPACE,"Save":KEY_F5},
	"Dungeon":{"Forward":KEY_W,"Back":KEY_S,"Left":KEY_A,"Right":KEY_D,"Rotate left":KEY_Q,"Rotate right":KEY_R,"Attack":KEY_F,"Interact":KEY_E,"View":KEY_TAB,"Pause":KEY_SPACE},
	"Editor":{"Forward":KEY_W,"Back":KEY_S,"Left":KEY_A,"Right":KEY_D,"Rotate left":KEY_Q,"Rotate right":KEY_E,"View":KEY_TAB,"Delete":KEY_DELETE}
}
var bindings:Dictionary=DEFAULTS.duplicate(true)
func key(mode:String,action:String)->int:
	return bindings.get(mode,{}).get(action,0)
func change(mode:String,action:String,new_key:int)->String:
	if not DEFAULTS.has(mode) or not DEFAULTS[mode].has(action):return "Unknown action."
	if new_key in [KEY_ESCAPE,KEY_CTRL,KEY_SHIFT,KEY_ALT,KEY_META,KEY_NONE] or (mode=="Strategy" and new_key>=KEY_1 and new_key<=KEY_9) or (mode=="Editor" and new_key in [KEY_Z,KEY_Y]):return "Reserved key."
	for other in bindings[mode]:
		if other!=action and bindings[mode][other]==new_key:return "Already assigned to "+other+"."
	bindings[mode][action]=new_key
	return ""
func load_config(config:ConfigFile)->void:
	var saved:Variant=config.get_value("controls","bindings",{})
	if not saved is Dictionary:return
	for mode in DEFAULTS:
		var candidate:Variant=saved.get(mode,{})
		if not candidate is Dictionary:continue
		candidate=candidate.duplicate()
		# The original character rotation used E. Free E for interaction when
		# upgrading a default configuration, while keeping genuinely custom keys.
		if mode=="Character" and not candidate.has("Interact") and candidate.get("Rotate right")==KEY_E and KEY_R not in candidate.values():
			candidate["Rotate right"]=KEY_R
		var occupied:Array=[]
		var result:Dictionary={}
		for action in DEFAULTS[mode]:
			if not candidate.has(action) or not candidate[action] is int:continue
			var key_code:int=candidate[action]
			var reserved:bool=key_code in [KEY_ESCAPE,KEY_CTRL,KEY_SHIFT,KEY_ALT,KEY_META,KEY_NONE]
			reserved=reserved or (mode=="Strategy" and key_code>=KEY_1 and key_code<=KEY_9)
			reserved=reserved or (mode=="Editor" and key_code in [KEY_Z,KEY_Y])
			if not reserved and key_code not in occupied:
				result[action]=key_code
				occupied.append(key_code)
		for action in DEFAULTS[mode]:
			if result.has(action):continue
			for option in [DEFAULTS[mode][action],KEY_G,KEY_V,KEY_Z,KEY_X,KEY_T,KEY_Y,KEY_F6,KEY_F7,KEY_F8,KEY_F9,KEY_F10,KEY_F11,KEY_F12]:
				if option in [KEY_Z,KEY_Y] and mode=="Editor":continue
				if option in occupied:continue
				result[action]=option
				occupied.append(option)
				break
		bindings[mode]=result
