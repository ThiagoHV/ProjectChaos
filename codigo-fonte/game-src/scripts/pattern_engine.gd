extends RefCounted
const Balance=preload("res://resources/combat_balance.tres")
const Library=preload("res://scripts/boss_library.gd")
const Legacy=preload("res://scripts/patterns.gd")
var legacy=Legacy.new()
var spec
var duration=0.0
var target=Vector2.ZERO
var origin=Vector2.ZERO
var ticks: Dictionary={}
var seq=0
var active=""
var emission: Dictionary={}
var emission_cache: Dictionary={}
var geometry: Dictionary={}
var force_config: Dictionary={}
var hazard_cache: Dictionary={}
var signature=preload("res://scripts/signature_patterns.gd").new()

func prepare(b, attack) -> void:
	seq+=1
	duration=0
	ticks.clear()
	emission_cache.clear()
	emission={}
	geometry={}
	force_config={}
	hazard_cache.clear()
	target=b.player.p
	origin=b.boss_pos
	if b.index==14 and b.position_history.size()>30:
		var old: Vector2=b.position_history[b.position_history.size()-30]
		target=Vector2(clampf(b.player.p.x+(b.player.p.x-old.x)*0.5,110,1170),clampf(b.player.p.y+(b.player.p.y-old.y)*0.5,180,580))
	if attack is String:
		spec=null
		active=attack
		legacy.prepare(b,attack)
	else:
		spec=attack
		geometry=spec.geometry_values()
		force_config=spec.force_values()
		for kind in ["laser","zone","rect","rain","wave","void"]: hazard_cache[kind]=spec.hazard(kind)
		emission=spec.emission()
		emission_cache[0]=emission
		for id in spec.patterns: emission_cache[int(id)]=spec.emission(int(id))
		active=spec.identifier
		b.attack_label=spec.display_name
		b.recorded_attack=spec.identifier
		b.telegraph_target=target
		if b.index==4 and spec.display_name=="REVERSE SEQUENCE": b.mechanics.reverse(b)

func start(b) -> void:
	if spec==null: legacy.start(b)

func update(dt: float,b) -> void:
	var first=b.hazards.size()
	var force_first=b.mechanics.forces.size()
	update_recipe(dt,b)
	configure_new(b,first,force_first)

func configure_new(b,first: int,force_first: int) -> void:
	for h in b.hazards:
		if h.get("configured",false): continue
		h["configured"]=true
		var config: Dictionary=hazard_cache.get(h.kind,{})
		for pair in [["warning","warn"],["lifetime","life"],["damage","damage"],["harmful","harmful"],["color","color"],["growth","grow"]]:
			if config.has(pair[0]): h[pair[1]]=config[pair[0]]
		if config.has("radius") and h.kind!="rect": h.r=config.radius
		if h.kind=="laser" and config.has("width"): h.r=config.width
		if h.has("v"): h.v*=float(config.get("speed_scale",1))
		if h.kind=="laser" and config.has("rotation"): h.omega=config.rotation
		var offset: Vector2=config.get("offset",Vector2.ZERO)
		h.p+=offset
		if h.has("end"): h.end+=offset
		if h.has("origin"): h.origin+=offset
		if h.kind=="rect":
			var size: Vector2=h.rect.size*float(config.get("size_scale",1))
			h.rect=Rect2(h.rect.get_center()+offset-size/2,size)
			h.p=h.rect.position
	for force in b.mechanics.forces:
		if force.get("configured",false): continue
		force["configured"]=true
		force.strength*=float(force_config.get("strength_scale",1))
		for pair in [["rotation","rotation"],["warning","warn"],["lifetime","life"]]:
			if force_config.has(pair[0]): force[pair[1]]=force_config[pair[0]]

func update_recipe(dt: float,b) -> void:
	if spec==null:
		legacy.update(dt,b)
		return
	duration+=dt
	emission=spec.emission() if emission_cache.is_empty() else emission_cache.get(0,emission)
	if b.state.difficulty<emission.get("min_difficulty",0) or b.state.difficulty>emission.get("max_difficulty",5): return
	var cinematic=spec.display_name in ["THE IMPOSSIBLE","TRUE IMPOSSIBLE"]
	if preload("res://scripts/combination_plans.gd").apply(self,b): return
	if b.state.difficulty in [2,3] and duration>=1.8 and not cinematic and not ticks.has("advanced_accent") and (b.state.difficulty==3 or seq%2==0):
		ticks["advanced_accent"]=true
		preload("res://scripts/difficulty_variants.gd").apply(self,b,false)
	if b.state.difficulty>=4 and duration>=1.4 and not cinematic and not ticks.has("master_echo"):
		ticks["master_echo"]=true
		preload("res://scripts/difficulty_variants.gd").apply(self,b,false)
	if b.state.difficulty==5 and duration>=2.6 and not cinematic and not ticks.has("impossible_echo"):
		ticks["impossible_echo"]=true
		preload("res://scripts/difficulty_variants.gd").apply(self,b,true)
	if signature.apply(self,b): return
	for i in spec.patterns.size():
		if b.state.difficulty==0 and i>0: continue
		var offset=i*0.7
		if duration<offset: continue
		var id=int(spec.patterns[i])
		emission=emission_cache.get(id,{})
		if b.state.difficulty<emission.get("min_difficulty",0) or b.state.difficulty>emission.get("max_difficulty",5): continue
		var interval=0.15 if id in [8,9,10,61] else 0.8
		if id in [3,36,39,77]: interval=0.3 if int(duration*3)%3!=2 else 0.9
		interval=float(emission.get("interval",interval))/(1.0+0.08*b.state.difficulty)
		var tick=int((duration-offset)/interval)
		if id==77: tick=int(b.music_beat)
		if ticks.get(i,-1)==tick: continue
		var first=not ticks.has(i)
		ticks[i]=tick
		emit_pattern(id,b,first,tick,i)

func emitter_origin(b,p: Vector2) -> Vector2:
	match emission.get("origin","recipe"):
		"boss": p=b.boss_pos
		"recorded": p=target
		"arena": p=Vector2(640,380)
	return p+emission.get("offset",Vector2.ZERO)

func bullet(b,p: Vector2,v: Vector2,kind: String="circle",parry: bool=false,r: float=7,extra: Dictionary={}) -> void:
	p=emitter_origin(b,p)
	v=v.rotated(float(emission.get("angle",0)))*float(emission.get("speed_scale",1))
	kind=emission.get("behavior",kind)
	if emission.has("acceleration") and not emission.has("behavior"): kind="accelerated"
	r=float(emission.get("radius",r))
	var shot=b.add_bullet(p,v*(spec.speed/180.0 if spec!=null else 1.0),kind,emission.get("parry",parry),r)
	if shot.is_empty(): return
	if spec!=null:
		shot.damage=float(emission.get("damage",spec.damage))
		shot.life=float(emission.get("lifetime",spec.lifetime))
	for key in extra: shot[key]=extra[key]
	for key in ["seek_duration","seek_turn","release_at","orbit_radius","orbit_speed","reflection_limit"]:
		if geometry.has(key): shot[key]=geometry[key]
	if geometry.has("branch_depth") and kind=="recursive": shot.depth=int(geometry.branch_depth)
	for key in ["color","harmful","mirror","depth","turn","branch_turn","frequency"]:
		if emission.has(key): shot[key]=emission[key]
	if emission.has("acceleration"): shot.accel=emission.acceleration
	if emission.has("warning"): shot.delay=maxf(shot.delay,emission.warning)
	if p.distance_to(b.player.p)<r+55: shot.delay=maxf(shot.delay,Balance.close_spawn_warning)

func radial(b,p: Vector2,count: int,speed: float,angle: float=0,kind: String="circle",gap: int=2,extra: Dictionary={}) -> void:
	count=int(emission.get("count",count))
	gap=mini(gap,count-1)
	for i in count:
		if i<gap: continue
		bullet(b,p,Vector2.from_angle(angle+i*TAU/count)*speed,kind,i%5==0,7,extra)

func fan(b,p: Vector2,direction: Vector2,count: int,speed: float,spread: float=0.16,kind: String="triangle") -> void:
	count=int(emission.get("count",count))
	spread=float(emission.get("spread",spread))
	for i in count: bullet(b,p,direction.rotated((i-(count-1)*0.5)*spread)*speed,kind,i==count/2)

func rain(b,safe_x: float,spacing: float=85,diagonal: float=0) -> void:
	spacing=float(geometry.get("spacing",spacing))
	for i in int(1160/spacing):
		var x=85+i*spacing
		if absf(x-safe_x)<float(geometry.get("safe_width",100)): continue
		b.hazards.append({"kind":"rain","p":Vector2(x,150),"v":Vector2(diagonal,270*b.attack_speed),"r":9.0,"warn":0.8+(i%3)*0.06,"life":3.0,"active":false})

func wall(b,gap_y: float,x: float=1190,direction: float=-1,slant: float=0) -> void:
	for i in 12:
		var y=166+i*float(geometry.get("spacing",38))
		if y>610: continue
		if absf(y-gap_y)<float(geometry.get("safe_width",78)): continue
		bullet(b,Vector2(x,y),Vector2(direction*170,slant),"square",i%5==0,9)

func beam(b,p: Vector2,end: Vector2,rotate: float=0,delay: float=0.8,life: float=0.8) -> void:
	var origin_point=emitter_origin(b,p)
	end=origin_point+(end-p).rotated(float(emission.get("angle",0)))
	b.laser(origin_point,end,maxf(0.2,float(emission.get("warning",delay))),float(emission.get("lifetime",life)),float(emission.get("radius",6))*2)
	b.hazards[-1]["damage"]=float(emission.get("damage",20))
	b.hazards[-1]["harmful"]=emission.get("harmful",true)
	if rotate!=0: b.hazards[-1]["omega"]=rotate

func emit_pattern(id: int,b,first: bool,tick: int,component: int=0) -> void:
	var o: Vector2=b.boss_pos
	var dir: Vector2=(b.player.p-o).normalized()
	var count=clampi(int((10+b.phase)*b.density*(spec.density if spec!=null else 1.0)),8,28)
	var angle=duration*1.7+seq*0.31+component
	var shape=spec.shape if spec!=null else "circle"
	# Event patterns have their own telegraphs; emit only once per sequence component.
	if id>=41 and id not in [53,54,61,62,63,66,67,70,71,72,73,74,77] and not first: return
	match id:
		1: bullet(b,o,Vector2.LEFT*220,shape)
		2: bullet(b,o,dir*230,shape,true)
		3: fan(b,o,dir,3,250,0.05,shape)
		4: fan(b,o,dir,7,190,0.13,shape)
		5: fan(b,o,dir,3+b.phase/2*2,220,0.19,shape)
		6: radial(b,o,count,170,angle*0.15)
		7:
			radial(b,o,count,155,angle*0.12)
			radial(b,o,count,195,angle*0.12+PI/count)
		8: bullet(b,o,Vector2.from_angle(angle)*185,shape,tick%6==0)
		9:
			for i in 2: bullet(b,o,Vector2.from_angle(angle+i*PI)*185,shape,tick%7==0)
		10: bullet(b,o,Vector2.from_angle(-angle)*200,shape,tick%5==0)
		11: bullet(b,o,dir*190,"sine",false,8,{"frequency":5.0})
		12: bullet(b,o,dir*180,"tri_wave",true,8)
		13,14:
			if tick%2!=0: return
			var safe=target.x
			for i in 14:
				var x=90+i*80+(40 if id==14 and tick%4==2 else 0)
				if absf(x-safe)<90: continue
				bullet(b,Vector2(x,155),Vector2(0,150),"square",i%5==0)
		15,16:
			for i in 4: bullet(b,o,Vector2.from_angle(i*PI/2+(PI/4 if id==16 else 0))*220,shape,i==0)
		17:
			for i in 6: fan(b,o,Vector2.from_angle(i*TAU/6+angle*0.1),2,190,0.08,shape)
		18,31:
			if not first: return
			for i in 10:
				var a=i*TAU/10
				bullet(b,o+Vector2.from_angle(a)*85,Vector2.from_angle(a)*140,"orbital",i%3==0,8,{"anchor":o,"orbit_angle":a,"orbit_radius":85.0,"release_at":2.0 if id==18 else 3.0})
		19: if first: rain(b,target.x,95,35)
		20: if tick%2==0: wall(b,clampf(target.y,240,520))
		21: bullet(b,o,dir*145,"seek",false,9)
		22:
			var snapshot=target
			if b.index==14 and b.position_history.size()>60: snapshot=b.position_history[b.position_history.size()-60]
			fan(b,o,(snapshot-o).normalized(),3,210,0.09)
		23: fan(b,o,dir,3,180,0.5,"bounce")
		24: bullet(b,o,dir*145,"explosive",false,11)
		25: bullet(b,o,dir*140,"split",false,12)
		26: bullet(b,o,dir*110,"recursive",false,12,{"depth":2})
		27: bullet(b,o,dir*95,"accelerated",true,8,{"accel":130.0})
		28: bullet(b,o,dir*260,"accelerated",false,12,{"accel":-70.0})
		29: radial(b,o,12,180,0,"frozen",2)
		30: bullet(b,o,dir*170,"curve",true,8,{"turn":0.7})
		32: bullet(b,o,dir*180,"zigzag",true)
		33:
			if not first: return
			for i in count:
				if i<3: continue
				var a=i*TAU/count
				bullet(b,Vector2(640,380)+Vector2.from_angle(a)*250,-Vector2.from_angle(a)*95,"circle",i%4==0)
		34: if tick%2==0: radial(b,o,count,120+tick*15,0)
		35:
			for side in [-1,1]:
				var p=Vector2(640+side*555,220+sin(duration*2)*50)
				bullet(b,p,(target-p).normalized()*185,"sine",side==1)
		36: fan(b,o,dir.rotated(0.3 if tick%2==0 else -0.3),3,220)
		37:
			for sector in 3: fan(b,o,Vector2.from_angle(angle*0.45+sector*TAU/3),3,170,0.08)
		38:
			if first:
				wall(b,260,1190,-1)
				wall(b,500,90,1)
		39: if tick%3!=2: radial(b,o,8,200,seq*0.2)
		40:
			for side in [-1,1]:
				var p=Vector2(640+side*480,210)
				fan(b,p,(target-p).normalized(),2,190)
		41: beam(b,o,Vector2(80,o.y+60))
		42: beam(b,o,o+Vector2.DOWN*900,0.32,1.0,1.6)
		43: beam(b,o,o+(target-o).normalized()*1300)
		44:
			b.mechanics.reflected_laser(b,false)
		45:
			for i in 3: beam(b,Vector2(200+i*350,150),Vector2(200+i*350,620),0,1.0+i*0.65,0.32)
		46:
			for i in 3:
				b.hazards.append({"kind":"wave","p":Vector2(1190,600 if b.gravity>0 else 160),"v":Vector2(-270*b.attack_speed,0),"r":18.0,"warn":0.8+i*0.75,"life":5.0,"active":false})
		47:
			b.moving_platforms=4.0
			var rectangle=Rect2(220+sin(b.elapsed)*65,483,200,26)
			b.rect_zone(rectangle,1.2,2.5)
			b.hazards[-1]["moving_platform"]=true
		48: b.zone(target,85,1.0,0.8)
		49: b.rect_zone(Rect2(target-Vector2(95,45),Vector2(190,90)),1.1,1.0)
		50:
			b.mechanics.force_at(o,1.0,3.0,75)
		51:
			var destination=Vector2(260 if o.x>640 else 1020,260)
			b.emitters.append({"p":destination,"life":2.0,"false":false,"sides":8,"role":"portal"})
			b.audio.cue("portal")
			var serial=b.spawn_serial
			fan(b,destination,(target-destination).normalized(),3,170)
			for shot in b.bullets:
				if shot.spawn_id>serial: shot.delay=maxf(shot.delay,1.0)
		52: if first: bullet(b,o,dir*100,"recursive",false,14,{"depth":2})
		53:
			if first:
				for i in 3: b.emitters.append({"p":Vector2(300+i*340,250),"life":3.0,"false":i!=seq%3,"sides":int(b.boss.sides)})
			var real=Vector2(300+(seq%3)*340,250)
			fan(b,real,(target-real).normalized(),3,185)
		54:
			var p=o+Vector2.from_angle(angle)*110
			bullet(b,p,Vector2.from_angle(angle+PI/2)*120,"curve",false,14,{"turn":0.8})
		55:
			b.shrink_time=6.0
			b.shrink_delay=1.4
		56: b.queue_world("gravity",Vector2(0,-b.gravity),1.2)
		57:
			b.enemy_time=0.35
			b.enemy_time_left=3.5
			b.world_warning=0.8
		58:
			for i in 5: bullet(b,o,(target-o).normalized()*(130+i*15),"circle",true,9,{"delay":i*0.2})
		59:
			# Corredor largo e marcado; duas faixas deixam uma rota de dash.
			b.rect_zone(Rect2(420,140,120,150),1.1,1.3)
			b.rect_zone(Rect2(420,465,120,155),1.1,1.3)
			if b.index==13: b.queue_world("dash",target,1.0)
		60: b.queue_world("mode",Vector2(1-b.mode,0),1.4)
		61:
			for i in 3:
				var p=Vector2(350+i*280,250)
				bullet(b,p,Vector2.from_angle(angle+i*TAU/3)*170,"circle",tick%8==0)
		62:
			radial(b,o,count,150,(target-o).angle()-TAU/count+duration*0.08,"circle",3)
		63: if first: signature.rotating_grid(self,b)
		64:
			b.mechanics.reflected_laser(b,true)
		65: rain(b,target.x,75,0)
		66:
			for i in 3:
				var p=Vector2(300+i*340,230+sin(duration+i)*25)
				if first: b.emitters.append({"p":p,"life":3.0,"false":false,"sides":int(b.boss.sides)})
				if i==tick%3: fan(b,p,(target-p).normalized(),3,170)
		67:
			if tick%3==0: fan(b,o,Vector2.from_angle(seq+tick*0.4),5,180,0.12)
		68:
			for i in 4: b.zone(Vector2(clampf(target.x+(i-1)*100,140,1140),clampf(target.y,220,540)),55,0.9+i*0.4,0.35)
		69:
			for i in 3: b.rect_zone(Rect2(100+i*130,140,35,480),0.8+i*0.5,0.35)
		70:
			var p=o+Vector2.from_angle(duration*1.3)*100
			if first: b.emitters.append({"p":p,"life":3.5,"false":false,"sides":3})
			fan(b,p,(target-p).normalized(),3,185)
		71: bullet(b,o,dir*155,"trail",false,8)
		72: bullet(b,o,dir.rotated(sin(duration)*0.2)*100,"accelerated",true,7,{"accel":minf(200,80+duration*30)})
		73:
			for i in 2:
				var p=Vector2(400+i*480,280)
				fan(b,p,Vector2.from_angle(angle+i*PI),3,170)
		74:
			if tick%2==0: bullet(b,o,dir.rotated(sin(duration)*0.5)*105,"recursive",false,13,{"depth":2})
		75:
			b.moving_platforms=5.0
			fan(b,o,dir,3,180)
		76:
			b.shrink_time=5.0
			b.shrink_delay=1.4
			b.queue_world("mode",Vector2(1-b.mode,0),1.4)
		77: if tick%4 in [0,2]: radial(b,o,10,200,angle*0.12)
		78:
			b.queue_world("gravity",Vector2(0,-b.gravity),1.0)
			b.queue_world("gravity",Vector2(0,b.gravity),3.5)
		79:
			radial(b,o,count,140,0,"circle",3)
			beam(b,o,o+(target-o).normalized()*1200,0,1.2,0.4)
		80:
			b.moving_platforms=5.0
			if b.mode!=0: b.queue_world("mode",Vector2.ZERO,1.0)
			for i in 8: bullet(b,o,Vector2.from_angle(i*TAU/8)*150,"curve",i%3==0)
