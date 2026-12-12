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
	var trunks:MultiMeshInstance3D=m.generated.get_node("ForestTrunks")
	var tree_transforms:Array=trunks.get_meta("tree_positions")
	assert(not tree_transforms.is_empty())
	for transform in tree_transforms:
		var tree:Vector3=transform.origin
		assert(m.height(tree.x,tree.z)>=2.2)
	var saved:Dictionary=m.snapshot()
	m.restore(saved)
	assert(m.height(120,0)<0)
	m.configure(42,256,"Riverlands",2)
	assert(not m.has_natural_water())
	m.free()
	print("WATER_BIOMES_PASS")
	quit()
