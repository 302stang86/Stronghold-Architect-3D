extends "res://systems/settlement.gd"

const WORLD_SIZE := 2048
const CORE := 128
const TILE := 128
const DETAIL := 8
var map_size := WORLD_SIZE

func terrain() -> void:
	super.terrain()
	var material := ground_mesh.get_active_material(0)
	for x in range(-WORLD_SIZE/2, WORLD_SIZE/2, TILE):
		for z in range(-WORLD_SIZE/2, WORLD_SIZE/2, TILE):
			if x>=-CORE and x<CORE and z>=-CORE and z<CORE:
				continue
			var tile := MeshInstance3D.new()
			tile.mesh = make_tile(x,z)
			tile.material_override = material
			add_child(tile)

func make_tile(left: int, top: int) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	var side := TILE/DETAIL+1
	for z in range(top,top+TILE+1,DETAIL):
		for x in range(left,left+TILE+1,DETAIL):
			var y := height(x,z)
			vertices.append(Vector3(x,y,z))
			normals.append(Vector3(height(x-2,z)-height(x+2,z),4.0,height(x,z-2)-height(x,z+2)).normalized())
			uvs.append(Vector2(x,z)*0.12)
			colors.append(Color.WHITE)
	for z in side-1:
		for x in side-1:
			var a: int = z*side+x
			var b := a+1
			var c: int = a+side
			indices.append_array(PackedInt32Array([a,b,c,b,c+1,c]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

func add_outer_forest() -> void:
	var generator := RandomNumberGenerator.new()
	generator.seed = 6158
	var forest: Array[Transform3D] = []
	for _i in 4200:
		var x := generator.randf_range(-WORLD_SIZE/2.0+8,WORLD_SIZE/2.0-8)
		var z := generator.randf_range(-WORLD_SIZE/2.0+8,WORLD_SIZE/2.0-8)
		if maxf(absf(x),absf(z))<=CORE or ground_noise.get_noise_2d(x*0.55,z*0.55)<0.015:
			continue
		var size := generator.randf_range(0.85,1.65)
		forest.append(Transform3D(Basis(Vector3.UP,generator.randf_range(0,TAU)).scaled(Vector3.ONE*size),Vector3(x,height(x,z),z)))
	batch_forest(forest)
