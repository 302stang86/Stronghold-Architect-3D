extends Control

const Gameplay = preload("res://systems/gameplay.gd")

signal center_requested(point: Vector2)

var terrain: Texture2D
var world: Node3D
var extent := 128.0
var camera_center := Vector2.ZERO
var camera_area := Vector2.ONE
var sites: Array = []
var residents: Node3D
var military: Node3D
var selected: Array = []

func set_world(new_world: Node3D, half_size: float) -> void:
	world = new_world
	extent = half_size
	var image := Image.create_empty(72, 72, false, Image.FORMAT_RGB8)
	var natural_water: bool = world.has_method("has_natural_water") and world.has_natural_water()
	for y in 72:
		for x in 72:
			var point := to_world((Vector2(x, y) + Vector2(0.5, 0.5)) / 72.0)
			var elevation: float = world.height(point.x, point.y)
			var tint := Color("#344838").lerp(Color("#a79c76"), clampf((elevation + 1.5) / 22.0, 0.0, 1.0))
			if natural_water and elevation < 0.2:
				tint = Color("#456979")
			image.set_pixel(x, y, tint)
	terrain = ImageTexture.create_from_image(image)
	queue_redraw()

func to_world(normalized: Vector2) -> Vector2:
	return (normalized * 2.0 - Vector2.ONE) * extent

func to_map(point: Vector2) -> Vector2:
	return (point / (2.0 * extent) + Vector2(0.5, 0.5)) * size

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		center_requested.emit(to_world((event.position / size).clamp(Vector2.ZERO, Vector2.ONE)))
		accept_event()

func _draw() -> void:
	if terrain == null or not is_instance_valid(world):
		return
	draw_texture_rect(terrain, Rect2(Vector2.ZERO, size), false)
	for site in sites:
		if site.get("destroyed", false):
			continue
		var p := to_map(site.pos)
		var deposit: bool = Gameplay.RESOURCES.has(site.kind)
		if deposit:
			draw_circle(p, 2.2, Color("#f4c271"))
		else:
			draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 4)), Color("#b7b0a0"))
	if is_instance_valid(residents):
		for i in residents.actors.size():
			if residents.profiles[i].health <= 0 or residents.away.has(i):
				continue
			var p: Vector3 = residents.actors[i].position
			draw_circle(to_map(Vector2(p.x, p.z)), 2.8 if i in selected else 1.6, Color("#d6ffa1") if i in selected else Color("#a7d6a8"))
	if is_instance_valid(military):
		for actor in military.actors:
			var p: Vector3 = actor.position
			draw_circle(to_map(Vector2(p.x, p.z)), 2.8, Color("#ff795d"))
	var half := camera_area / (4.0 * extent) * size
	var view := Rect2(to_map(camera_center) - half, 2.0 * half).intersection(Rect2(Vector2.ZERO, size))
	draw_rect(view, Color("#fff2d0"), false, 1.5)
	draw_rect(Rect2(Vector2.ZERO, size), Color("#ad9871"), false, 1.0)
