extends RefCounted
## Todos os perigos usam relógios de aviso separados da duração ativa.
var seq = 0
var shot_tick = 0.0
var active = ""
var duration = 0.0
var target = Vector2.ZERO
var origin = Vector2.ZERO

func prepare(b, attack: String) -> void:
	active = attack
	shot_tick = 0
	duration = 0
	target = b.player.p
	origin = b.boss_pos
	seq += 1
	b.attack_label = preload("res://scripts/data.gd").ATTACK_NAMES[attack]

func start(b) -> void:
	var p = b.player.p
	var o = b.boss_pos
	match active:
		"beam": b.laser(o,target,0.75,0.65,16)
		"reflect":
			var edge = Vector2(1220,target.y)
			b.laser(o,edge,0.9,0.75,14)
			b.laser(edge,Vector2(60,clampf(700-target.y,170,590)),0.9,0.75,14)
		"pendulum":
			for i in 3:
				b.laser(o,o+Vector2.from_angle(1.0+i*0.55)*1000,0.7+i*0.5,0.35,12)
		"wave":
			for i in (3 if b.phase > 1 else 2):
				b.hazards.append({"kind":"wave","p":Vector2(1190,600),"v":Vector2(-280*b.attack_speed,0),"r":18.0,"warn":0.65+i*0.65,"life":5.0,"active":false})
		"rain":
			var safe = clampf(p.x,200,1080)
			for i in 13:
				var x = 90+i*90
				if absf(x-safe)<100: continue
				b.hazards.append({"kind":"rain","p":Vector2(x,150),"v":Vector2(0,300*b.attack_speed),"r":10.0,"warn":0.8+0.06*(i%3),"life":3.0,"active":false})
		"slam": b.zone(target,90,0.9,0.55)
		"void": b.zone(Vector2(clampf(p.x+120,220,1060),clampf(p.y,260,500)),135,1.0,1.5)
		"shrink":
			b.shrink_time = 5.5
			b.shrink_delay = 1.4
		"force":
			b.force_time = 4.0
			b.force_dir = 1 if seq%2 == 0 else -1
			b.attack_label = "CAMPO VETORIAL " + ("→" if b.force_dir>0 else "←")
		"wall":
			var safe_y = clampf(p.y,240,520)
			for i in 12:
				var y = 165+i*38
				if absf(y-safe_y)<70: continue
				b.add_bullet(Vector2(1190,y),Vector2(-180,0),"square",false,9)
		"orbit":
			for i in 12:
				var a = i*TAU/12
				b.add_bullet(o+Vector2.from_angle(a)*75,Vector2.from_angle(a+0.6)*140,"curve",i%4==0)
		"clock","frozen":
			for i in 12:
				var a = i*TAU/12
				b.add_bullet(o,Vector2.from_angle(a)*180,"frozen",i%4==0)

func update(dt: float, b) -> void:
	duration += dt
	shot_tick -= dt
	if shot_tick > 0: return
	shot_tick = maxf(0.14,0.65-0.06*b.phase-0.04*b.state.difficulty)
	var o = b.boss_pos
	var dir = (b.player.p-o).normalized()
	var count = maxi(5,int((8+b.phase*2)*b.density))
	match active:
		"fan","force":
			for i in (3 if b.phase == 1 else 5):
				var n = 3 if b.phase == 1 else 5
				b.add_bullet(o,dir.rotated((i-(n-1)*0.5)*0.19)*225,"triangle",i==1)
		"ring","shrink":
			shot_tick = 1.0
			for i in count:
				if i == seq%count or i == (seq+1)%count: continue
				b.add_bullet(o,Vector2.from_angle(i*TAU/count+duration*0.2)*160,"circle",i%5==0)
		"spiral":
			shot_tick = 0.13
			for i in 2:
				b.add_bullet(o,Vector2.from_angle(duration*2.5+i*PI+seq)*180,"circle",int(duration*10)%7==0)
		"seek": b.add_bullet(o,dir*135,"seek",false,8)
		"bounce":
			for i in 3: b.add_bullet(o,dir.rotated((i-1)*0.55)*190,"bounce",i==1)
		"cross":
			for side in [-1,1]:
				var pos = Vector2(640+side*560,240+sin(duration*2)*70)
				b.add_bullet(pos,(b.player.p-pos).normalized()*195,"square",seq%2==0)
		"clone":
			for i in 3:
				var pos = Vector2(300+i*340,240+sin(b.elapsed+i)*50)
				b.add_bullet(pos,(b.player.p-pos).normalized()*175,"square",i==1)
		"zigzag": b.add_bullet(o,dir*185,"zigzag",true)
		"split":
			shot_tick = 0.7
			b.add_bullet(o,dir.rotated(sin(duration)*0.4)*140,"split",false,12)
		"dual":
			for i in 2:
				var pos = Vector2(440+i*400,280)
				for j in 3: b.add_bullet(pos,Vector2.from_angle(duration*2+i*PI+j*0.3)*180,"curve",j==0)
