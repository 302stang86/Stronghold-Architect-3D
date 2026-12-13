extends RefCounted

const SIDE=64
const EXTENT=128.0
const CELL=2.0*EXTENT/SIDE
const HIDDEN=0
const EXPLORED=1
const VISIBLE=2

var explored:=PackedByteArray()
var current:=PackedByteArray()
var texture:ImageTexture
var map_texture:ImageTexture

func _init()->void:
	explored.resize(SIDE*SIDE)
	current.resize(SIDE*SIDE)
	texture=ImageTexture.create_from_image(Image.create_empty(SIDE,SIDE,false,Image.FORMAT_L8))
	map_texture=ImageTexture.create_from_image(Image.create_empty(SIDE,SIDE,false,Image.FORMAT_RGBA8))

func cell(point:Vector2)->Vector2i:
	var mapped:Vector2=(point+Vector2.ONE*EXTENT)/CELL
	return Vector2i(floori(mapped.x),floori(mapped.y)).clamp(Vector2i.ZERO,Vector2i.ONE*(SIDE-1))

func state_at(point:Vector2)->int:
	var index:=cell(point)
	var i:=index.y*SIDE+index.x
	if current[i]!=0:return VISIBLE
	return EXPLORED if explored[i]!=0 else HIDDEN

func reveal(point:Vector2,radius:float)->void:
	var low:=cell(point-Vector2.ONE*radius)
	var high:=cell(point+Vector2.ONE*radius)
	for y in range(low.y,high.y+1):
		for x in range(low.x,high.x+1):
			var center:=(Vector2(x,y)+Vector2(0.5,0.5))*CELL-Vector2.ONE*EXTENT
			if center.distance_squared_to(point)>radius*radius:continue
			var i:=y*SIDE+x
			current[i]=1
			explored[i]=1

func begin_update()->void:
	current.fill(0)

func publish()->void:
	var values:=PackedByteArray()
	values.resize(SIDE*SIDE)
	var map_colors:=PackedByteArray()
	map_colors.resize(SIDE*SIDE*4)
	for i in values.size():
		values[i]=255 if current[i]!=0 else 106 if explored[i]!=0 else 0
		var j:=i*4
		map_colors[j]=24
		map_colors[j+1]=35
		map_colors[j+2]=45
		map_colors[j+3]=0 if current[i]!=0 else 166 if explored[i]!=0 else 255
	map_texture.update(Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_RGBA8,map_colors))
	texture.update(Image.create_from_data(SIDE,SIDE,false,Image.FORMAT_L8,values))

static func valid(data:Variant)->bool:
	if not data is PackedByteArray or data.size()!=SIDE*SIDE:return false
	for value in data:
		if value>1:return false
	return true
