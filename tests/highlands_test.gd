extends SceneTree
const Map=preload("res://systems/medieval_map.gd")

func peaks(m: Node) -> int:
	var count:=0
	var half: int = m.map_size/2
	for x in range(-half+8,half-8,4):
		for z in range(-half+8,half-8,4):
			if max(abs(x),abs(z))<68: continue
			var h:float=m.base_height(x,z)
			if h<3: continue
			var peak:=true
			for dx in [-4,0,4]:
				for dz in [-4,0,4]:
					if (dx!=0 or dz!=0) and m.base_height(x+dx,z+dz)>=h: peak=false
			if peak: count+=1
	return count

func _initialize() -> void:
	var m=Map.new()
	var old_total:=0
	var new_total:=0
	for size in [256,512,1024]:
		var old:=0
		var fresh:=0
		for seed in [42,99,123,256,90821]:
			m.configure(seed,size,"Highlands",1)
			old+=peaks(m)
			m.configure(seed,size,"Highlands",2)
			fresh+=peaks(m)
		old_total+=old
		new_total+=fresh
		print("HIGHLANDS ",size,"m peaks old=",old," new=",fresh," reduction=",100.0*(1-float(fresh)/old))
	assert(new_total<old_total*0.28)
	m.configure(42,512,"Highlands",1)
	var prior:float=m.base_height(124,48)
	var legacy:Dictionary=m.snapshot()
	legacy.erase("terrain_generation")
	assert(Map.valid(legacy))
	m.configure(42,512,"Highlands",int(legacy.get("terrain_generation",1)))
	assert(is_equal_approx(prior,m.base_height(124,48)))
	for biome in Map.BIOMES:
		if biome=="Highlands":continue
		m.configure(42,512,biome,1)
		var h:float=m.base_height(124,48)
		m.configure(42,512,biome,2)
		assert(is_equal_approx(h,m.base_height(124,48)))
	m.free()
	print("HIGHLANDS_PASS")
	quit()
