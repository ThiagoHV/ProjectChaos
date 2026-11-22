extends RefCounted
const Balance=preload("res://resources/combat_balance.tres")
## Four instanced batches preserve every projectile and its collision radius.
## Geometry is rasterized once; changing quality never removes dangerous objects.
const Data=preload("res://scripts/data.gd")
var batches: Array=[]
var textures: Array=[]
var buffers: Array[PackedFloat32Array]=[]
const SHAPES=[
	'<circle cx="32" cy="32" r="30" fill="white"/><circle cx="32" cy="32" r="12" fill="#593849"/>',
	'<path d="M62 32L17 58L17 6Z" fill="white" fill-opacity="0.12" stroke="white" stroke-width="5"/>',
	'<path d="M61 32L32 61L3 32L32 3Z" fill="white" fill-opacity="0.12" stroke="white" stroke-width="5"/>',
	'<rect x="10" y="10" width="44" height="44" fill="white" fill-opacity="0.12" stroke="white" stroke-width="6"/><path d="M20 32H44M32 20V44" stroke="white" stroke-width="5"/>'
]

func _init() -> void:
	for shape in SHAPES:
		var image=Image.new()
		image.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64">'+shape+'</svg>')
		textures.append(ImageTexture.create_from_image(image))
		var mesh=MultiMesh.new()
		mesh.transform_format=MultiMesh.TRANSFORM_2D
		mesh.use_colors=true
		var quad=QuadMesh.new()
		quad.size=Vector2(2,2)
		mesh.mesh=quad
		mesh.custom_aabb=AABB(Vector3(0,0,-1),Vector3(1280,720,2))
		mesh.instance_count=Balance.projectile_limit
		mesh.visible_instance_count=0
		batches.append(mesh)
		var buffer=PackedFloat32Array()
		buffer.resize(Balance.projectile_limit*12)
		buffers.append(buffer)

static func color_for(s,b) -> Color:
	if b.state.settings.color_profile==1: return Color("63cfff") if s.parry else Color("ff6b59")
	if b.state.settings.color_profile==2: return Color("fff27a") if s.parry else Color("c4a1ff")
	return Data.GOLD if s.parry else (Color("ff9fba") if b.state.settings.contrast else s.get("color",Data.PINK))

func prepare(b) -> Array:
	var groups: Array[Array]=[[],[],[],[]]
	for shot: Dictionary in b.bullets:
		var kind: String=shot.kind
		var group: int=3 if shot.parry else 1 if kind=="triangle" or kind=="split" else 2 if kind=="square" or kind=="zigzag" or kind=="lattice" else 0
		groups[group].append(shot)
	var colors: Array[Color]=[Data.PINK,Data.GOLD]
	var custom_color=b.state.settings.color_profile==0 and not b.state.settings.contrast
	if b.state.settings.color_profile==1: colors=[Color("ff6b59"),Color("63cfff")]
	elif b.state.settings.color_profile==2: colors=[Color("c4a1ff"),Color("fff27a")]
	elif b.state.settings.contrast: colors[0]=Color("ff9fba")
	var counts: Array[int]=[]
	for group in 4:
		var buffer: PackedFloat32Array=buffers[group]
		var at=0
		for shot: Dictionary in groups[group]:
			var radius: float=shot.r+(3 if group==3 else 2 if group>0 else 0)
			var position: Vector2=shot.p
			var c: Color=colors[1] if group==3 else shot.get("color",colors[0]) if custom_color else colors[0]
			var cosine: float=radius
			var sine: float=0.0
			if group==1:
				var velocity: Vector2=shot.v
				var direction: Vector2=Vector2.RIGHT if velocity==Vector2.ZERO else velocity.normalized()
				cosine=direction.x*radius
				sine=direction.y*radius
			elif group==2:
				var age: float=shot.age
				cosine=cos(age)*radius
				sine=sin(age)*radius
			buffer[at]=cosine
			buffer[at+1]=-sine
			buffer[at+3]=position.x
			buffer[at+4]=sine
			buffer[at+5]=cosine
			buffer[at+7]=position.y
			buffer[at+8]=c.r
			buffer[at+9]=c.g
			buffer[at+10]=c.b
			buffer[at+11]=c.a
			at+=12
		buffers[group]=buffer
		counts.append(groups[group].size())
	return counts

func draw(b) -> void:
	# One contiguous transform/RGBA upload per shape; never cull active threats.
	var counts=prepare(b)
	for group in 4:
		batches[group].visible_instance_count=counts[group]
		if counts[group]>0:
			batches[group].buffer=buffers[group]
			b.draw_multimesh(batches[group],textures[group])
