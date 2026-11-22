extends RefCounted
## Indicators live in HUD coordinates; camera zoom/pan must be applied first.
## One batch retains every incoming offscreen projectile, independent of quality.
const LIMIT=preload("res://resources/combat_balance.tres").projectile_limit
const VISIBLE=Rect2(60,140,1160,480)
const MINIMUM=Vector2(72,152)
const MAXIMUM=Vector2(1208,608)
var mesh: MultiMesh
var texture: ImageTexture
var buffer=PackedFloat32Array()

func _init() -> void:
	var image=Image.new()
	image.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="32" height="32" viewBox="0 0 32 32"><path d="M30 16L9 28L9 4Z" fill="#f4ca66" fill-opacity="0.12" stroke="#f4ca66" stroke-width="2"/></svg>')
	texture=ImageTexture.create_from_image(image)
	mesh=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_2D
	var quad=QuadMesh.new()
	quad.size=Vector2(2,2)
	mesh.mesh=quad
	mesh.custom_aabb=AABB(Vector3(0,0,-1),Vector3(1280,720,2))
	mesh.instance_count=LIMIT
	mesh.visible_instance_count=0
	buffer.resize(LIMIT*8)

static func needs_warning(shot: Dictionary,b) -> bool:
	var position: Vector2=shot.p
	var velocity: Vector2=shot.v
	return not VISIBLE.has_point(b.world_to_screen(position)) and velocity.dot(b.player.p-position)>0

func prepare(b) -> int:
	var count=0
	for shot: Dictionary in b.bullets:
		if not needs_warning(shot,b): continue
		var edge: Vector2=b.world_to_screen(shot.p).clamp(MINIMUM,MAXIMUM)
		var direction: Vector2=shot.v.normalized()*8
		var at=count*8
		buffer[at]=direction.x
		buffer[at+1]=-direction.y
		buffer[at+3]=edge.x
		buffer[at+4]=direction.y
		buffer[at+5]=direction.x
		buffer[at+7]=edge.y
		count+=1
	return count

func draw(b,n: Node2D) -> void:
	var count=prepare(b)
	mesh.visible_instance_count=count
	if count>0:
		mesh.buffer=buffer
		n.draw_multimesh(mesh,texture)
