extends RefCounted

const SURFACE=preload("res://shaders/medieval_surface.gdshader")
const WATER=preload("res://shaders/water.gdshader")
const COLORS={
	"grass":"#718355","dirt":"#8c7454","path":"#a5997b",
	"stone":"#a39b86","wood":"#785a40","roof":"#815643",
	"leaf":"#43613e","crop":"#b0a254","plaster":"#b6a48c"
}
const KINDS={"stone":1,"wood":2,"roof":3,"grass":4,"dirt":4,"path":4,"crop":4}
static var materials:Dictionary={}
static var detailed:=true

static func surface(kind:String,vertex_tint:bool=false)->ShaderMaterial:
	var key:=kind+"/vertices" if vertex_tint else kind
	if materials.has(key):
		return materials[key]
	var material:=ShaderMaterial.new()
	material.shader=SURFACE
	material.set_shader_parameter("tint",Color.WHITE if vertex_tint else Color(COLORS.get(kind,"#ffffff")))
	material.set_shader_parameter("surface_kind",KINDS.get(kind,0))
	material.set_shader_parameter("terrain_colors",vertex_tint)
	material.set_shader_parameter("detailed",detailed)
	materials[key]=material
	return material

static func water()->ShaderMaterial:
	if materials.has("water"):
		return materials.water
	var material:=ShaderMaterial.new()
	material.shader=WATER
	material.set_shader_parameter("detailed",detailed)
	materials.water=material
	return material

static func set_detail(enabled:bool)->void:
	detailed=enabled
	for material in materials.values():
		material.set_shader_parameter("detailed",enabled)

static func batch(parent:Node3D,mesh:Mesh,material:Material,transforms:Array[Transform3D])->MultiMeshInstance3D:
	var batch_node:=MultiMeshInstance3D.new()
	var instances:=MultiMesh.new()
	instances.transform_format=MultiMesh.TRANSFORM_3D
	instances.mesh=mesh
	instances.instance_count=transforms.size()
	for i in transforms.size():
		instances.set_instance_transform(i,transforms[i])
	batch_node.multimesh=instances
	batch_node.material_override=material
	parent.add_child(batch_node)
	return batch_node
