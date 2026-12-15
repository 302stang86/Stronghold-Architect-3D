extends RefCounted

const SIDE := 128
const CELL := 16
const HALF := SIDE*CELL/2
const QUEST_IDS := ["shelter","tutorial","smoke","hunt","goats"]

class BookButton extends Button:
	func _ready() -> void:
		custom_minimum_size = Vector2(44,42)
		focus_mode = Control.FOCUS_NONE
		tooltip_text = "Journal [J] · Tab releases the cursor"
		accessibility_name = "Open journal"

	func _draw() -> void:
		var center := size*0.5
		var paper := Color("#ebd3a2") if is_hovered() else Color("#c7ad80")
		var left := PackedVector2Array([center+Vector2(-11,-8),center+Vector2(-2,-7),center+Vector2(-1,9),center+Vector2(-11,7)])
		var right := PackedVector2Array([center+Vector2(2,-7),center+Vector2(11,-8),center+Vector2(11,7),center+Vector2(1,9)])
		draw_colored_polygon(left,paper)
		draw_colored_polygon(right,paper)
		for y in [-4,0,4]:
			draw_line(center+Vector2(-9,y),center+Vector2(-4,y+1),Color("#685139"),1.1,true)
			draw_line(center+Vector2(4,y+1),center+Vector2(9,y),Color("#685139"),1.1,true)

class MapView extends Control:
	var ground: Node3D
	var seen := {}
	var palette := {}
	var player := Vector2.ZERO
	var center := Vector2.ZERO
	var span := 224.0
	var sites: Array = []
	var drag := false

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		custom_minimum_size = Vector2(475,360)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL

	func local_point(point: Vector2) -> Vector2:
		var scale_factor := minf(size.x,size.y)/span
		return size*0.5+(point-center)*scale_factor

	func change_zoom(multiplier: float) -> void:
		span = clampf(span*multiplier,96.0,2300.0)
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			match event.button_index:
				MOUSE_BUTTON_LEFT:
					drag = event.pressed
					accept_event()
				MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
					if event.pressed:
						change_zoom(0.80 if event.button_index==MOUSE_BUTTON_WHEEL_UP else 1.25)
						accept_event()
		elif event is InputEventMouseMotion and drag:
			center = (center-event.relative*span/minf(size.x,size.y)).clamp(Vector2.ONE*-HALF,Vector2.ONE*HALF)
			queue_redraw()
			accept_event()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO,size),Color("#141d20"))
		var scale_factor := minf(size.x,size.y)/span
		var margin := CELL*scale_factor
		for key in seen:
			var point := Vector2(int(key)%SIDE,int(key)/SIDE)*CELL-Vector2.ONE*HALF
			var pixel := local_point(point)
			var tile := Rect2(pixel,Vector2.ONE*margin)
			if not tile.intersects(Rect2(Vector2.ZERO,size)):
				continue
			if not palette.has(key):
				var sample := point+Vector2.ONE*CELL*0.5
				var altitude: float = ground.height(sample.x,sample.y)
				var tone := Color("#5e7457").lerp(Color("#aa9b76"),smoothstep(0.0,16.0,altitude))
				palette[key] = tone.darkened(0.08+float(posmod(key*37,9))*0.013)
			draw_rect(tile.intersection(Rect2(Vector2.ZERO,size)),palette[key])
		var font: Font = ThemeDB.fallback_font
		for site in sites:
			if not seen.has(site[2]):
				continue
			var at := local_point(site[0])
			if not Rect2(Vector2(6,10),size-Vector2(12,20)).has_point(at):
				continue
			draw_circle(at,3.5,Color("#f4cf87"))
			draw_string(font,at+Vector2(7,-4),site[1],HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("#fff1cd"))
		var here := local_point(player)
		if Rect2(Vector2.ZERO,size).has_point(here):
			draw_circle(here,5.5,Color("#e9f7ff"))
			draw_circle(here,3.0,Color("#457c9e"))
		draw_rect(Rect2(Vector2.ZERO,size),Color("#8c7957"),false,1.0)
		draw_string(font,Vector2(12,20),"N ↑",HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("#ead7b0"))

static func cell_id(point: Vector2) -> int:
	var x := clampi(floori((point.x+HALF)/CELL),0,SIDE-1)
	var z := clampi(floori((point.y+HALF)/CELL),0,SIDE-1)
	return z*SIDE+x

static func reveal(point: Vector2, seen: Dictionary) -> void:
	var current := cell_id(point)
	var x := current%SIDE
	var z := current/SIDE
	for column in range(maxi(0,x-2),mini(SIDE,x+3)):
		for row in range(maxi(0,z-2),mini(SIDE,z+3)):
			var sample := Vector2(column+0.5,row+0.5)*CELL-Vector2.ONE*HALF
			if sample.distance_squared_to(point)<=27.0*27.0 or row*SIDE+column==current:
				seen[row*SIDE+column] = true

static func valid_snapshot(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	if data.is_empty():
		return true
	if not data.get("seen") is PackedInt32Array or data.seen.size()>SIDE*SIDE or not data.get("cooked") is bool:
		return false
	if data.get("tracked") not in [""]+QUEST_IDS:
		return false
	for key in data.seen:
		if key<0 or key>=SIDE*SIDE:
			return false
	return true
