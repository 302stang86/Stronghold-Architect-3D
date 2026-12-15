extends RefCounted

const Gameplay = preload("res://systems/gameplay.gd")

static func footprints(gameplay: Node, construction: Node, holds: Node, entrances: Array) -> Array:
	var rects: Array[Rect2] = []
	if is_instance_valid(holds):
		for i in range(1, holds.markers.size()):
			var at: Vector3 = holds.markers[i].position
			rects.append(Rect2(Vector2(at.x, at.z) - Vector2(9, 9), Vector2(18, 18)))
	for gate in entrances:
		rects.append(Rect2(gate - Vector2(4, 4), Vector2(8, 8)))
	if is_instance_valid(gameplay):
		for site in gameplay.sites:
			if Gameplay.RESOURCES.has(site.kind) or not str(site.get("native", "")).is_empty(): continue
			var size:= Vector2(8, 8)
			if site.kind in ["Stockpile", "Granary", "Treasury"]: size = Vector2(6, 6)
			rects.append(Rect2(site.pos - size / 2, size))
	if is_instance_valid(construction):
		for piece in construction.pieces:
			rects.append(Rect2(Vector2(piece.x, piece.z) * 4.0 - Vector2(2, 2), Vector2(4, 4)))
	return rects


static func pads(rects: Array, ground: Node3D) -> Array:
	var group: Array[int] = []
	for i in rects.size(): group.append(i)
	for i in rects.size():
		for j in i:
			if rects[i].grow(8.5).intersects(rects[j]):
				var from: int = maxi(group[i], group[j])
				var to: int = mini(group[i], group[j])
				for k in i + 1:
					if group[k] == from: group[k] = to
	var result: Array = []
	for i in rects.size():
		var centre: Vector2 = rects[group[i]].get_center()
		result.append([rects[i], ground.natural_height(centre.x, centre.y)])
	return result
