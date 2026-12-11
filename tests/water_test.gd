extends SceneTree
const Map=preload("res://systems/medieval_map.gd")

func _initialize() -> void:
	var m=Map.new()
	root.add_child(m)
	m.configure(42,256,"Riverlands")
	m.build_map()
	for size in Map.SIZES:
		for seed in [42,99,123,90821]:
			for biome in ["Riverlands","Coastal"]:
				m.configure(seed,size,biome)
				var half:int=size/2
				for z in range(-half,half+1,4):
					if biome=="Riverlands":
						assert(m.height(m.shoreline(z),z)<0)
						assert(m.height(-half,z)>0 and m.height(half,z)>0)
					else:
						assert(m.height(half,z)<0 and m.height(-half,z)>0)
				assert(m.height(0,-10)>0 and m.height(20,8)>0)
				assert(Map.valid(JSON.parse_string(JSON.stringify(m.snapshot()))))
	m.configure(42,256,"Coastal")
	m.rebuild()
	assert(m.generated.has_node("NaturalWater"))
	for child in m.generated.get_children():
		if child is MeshInstance3D and child.name!="NaturalWater":
			assert(m.height(child.position.x,child.position.z)>=2.2)
	var saved:Dictionary=m.snapshot()
	m.restore(saved)
	assert(m.height(120,0)<0)
	m.configure(42,256,"Riverlands",2)
	assert(not m.has_natural_water())
	m.free()
	print("WATER_BIOMES_PASS")
	quit()
