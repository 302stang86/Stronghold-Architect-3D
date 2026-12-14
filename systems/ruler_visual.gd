extends Node3D

const MODEL=preload("res://assets/characters/ruler.glb")
const STRIKE=&"MeleeSwing"
@export var model:PackedScene=MODEL
var player:AnimationPlayer
var airborne:=false
var work_until:=0

func _ready() -> void:
	if not has_node("Rig"):
		var rig:=model.instantiate() as Node3D
		rig.name="Rig"
		# Character Studio models face +Z. Resident actors face -Z.
		rig.rotation.y=PI
		add_child(rig)
		for mesh:MeshInstance3D in rig.find_children("*","MeshInstance3D",true,false):
			for surface in mesh.mesh.get_surface_count():
				var material:=mesh.get_active_material(surface) as StandardMaterial3D
				if material!=null and mesh.mesh.surface_get_arrays(surface)[Mesh.ARRAY_COLOR]!=null:
					material.vertex_color_use_as_albedo=true
	player=get_node("Rig/AnimationPlayer") as AnimationPlayer
	for clip in [&"Idle",&"Walk",&"Run"]:
		var animation:=player.get_animation(clip)
		animation.loop_mode=Animation.LOOP_LINEAR
		# The resident controller owns position. Keep vertical motion from the clip.
		for track in animation.get_track_count():
			if animation.track_get_type(track)!=Animation.TYPE_POSITION_3D or str(animation.track_get_path(track).get_concatenated_subnames())!="Hips":
				continue
			var origin:Vector3=animation.track_get_key_value(track,0)
			for key in animation.track_get_key_count(track):
				var point:Vector3=animation.track_get_key_value(track,key)
				animation.track_set_key_value(track,key,Vector3(origin.x,point.y,origin.z))
	var library:=player.get_animation_library(&"")
	if not library.has_animation(STRIKE):
		library.add_animation(STRIKE,make_strike(player.get_animation(&"Idle")))
	if not library.has_animation(&"Airborne"):
		var air:=Animation.new()
		air.length=.50
		air.loop_mode=Animation.LOOP_LINEAR
		var idle:=player.get_animation(&"Idle")
		for t in idle.get_track_count():
			var kind:=idle.track_get_type(t)
			var path:=idle.track_get_path(t)
			var track:=air.add_track(kind)
			air.track_set_path(track,path)
			var pose:Variant=idle.track_get_key_value(t,0)
			if kind==Animation.TYPE_ROTATION_3D:
				match path.get_concatenated_subnames():
					&"LeftUpperLeg":pose=Quaternion(Vector3.RIGHT,-.37)*pose
					&"RightUpperLeg":pose=Quaternion(Vector3.RIGHT,-.19)*pose
					&"LeftLowerLeg", &"RightLowerLeg":pose=Quaternion(Vector3.RIGHT,.44)*pose
					&"RightUpperArm", &"LeftUpperArm":pose=Quaternion(Vector3.RIGHT,.18)*pose
			air.track_insert_key(track,0.0,pose)
		library.add_animation(&"Airborne",air)
	player.play(&"Idle")

func make_strike(idle:Animation)->Animation:
	var strike:=Animation.new()
	strike.length=.43
	for track in idle.get_track_count():
		var kind:=idle.track_get_type(track)
		var path:=idle.track_get_path(track)
		var index:=strike.add_track(kind)
		strike.track_set_path(index,path)
		var rest:Variant=idle.track_get_key_value(track,0)
		strike.track_insert_key(index,0.0,rest)
		if kind==Animation.TYPE_ROTATION_3D:
			match path.get_concatenated_subnames():
				&"RightUpperArm":
					strike.track_insert_key(index,.13,Quaternion.from_euler(Vector3(-.42,-.48,-.12))*rest)
					strike.track_insert_key(index,.24,Quaternion.from_euler(Vector3(.82,.30,-.23))*rest)
				&"RightLowerArm":
					strike.track_insert_key(index,.13,Quaternion.from_euler(Vector3(.0,-.82,.10))*rest)
					strike.track_insert_key(index,.24,Quaternion.from_euler(Vector3(.0,-.30,0))*rest)
				&"Chest":
					strike.track_insert_key(index,.13,Quaternion(Vector3.UP,-.28)*rest)
					strike.track_insert_key(index,.24,Quaternion(Vector3.UP,.31)*rest)
		strike.track_insert_key(index,strike.length,rest)
	return strike

func play_motion(moving:bool,sprinting:bool=false,frozen:bool=false)->void:
	player.speed_scale=0.0 if frozen else 1.0
	if frozen or (player.assigned_animation==STRIKE and player.is_playing()):return
	var clip:=&"Idle"
	if moving:clip=&"Run" if sprinting else &"Walk"
	if airborne:clip=&"Airborne"
	elif not moving and Time.get_ticks_msec()<work_until and player.has_animation(&"Work"):
		clip=&"Work"
		if player.assigned_animation==clip:return
	if player.assigned_animation!=clip or not player.is_playing():player.play(clip,.14)

func swing()->void:
	player.stop()
	player.play(STRIKE,.08)

func jump_pose(value:bool)->void:
	if airborne==value:return
	airborne=value
	if airborne and player.assigned_animation!=STRIKE:player.play(&"Airborne",.08)

func work() -> void:
	if not player.has_animation(&"Work"):return
	work_until=Time.get_ticks_msec()+180
	if airborne or (player.assigned_animation==STRIKE and player.is_playing()):return
	if player.assigned_animation!=&"Work" or not player.is_playing():player.play(&"Work",.12)
