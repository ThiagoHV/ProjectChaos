extends RefCounted
## A distinct, announced accent per architect, replacing the universal high-difficulty echo.
## All emissions remain subject to CombatDirector review in Battle.update_director.
const NAMES=["TRÍADE SECUNDÁRIA","SATÉLITE INVERSO","FENDA QUADRADA","ECO REFRATADO","SEGUNDO SUSPENSO","VETOR LATERAL","PROJEÇÃO MARCADA","RAMO HEXAGONAL","MARGEM DO VAZIO","CONTRAPONTO DUAL","FRAGMENTO EM RUÍNA","LEI RECOMPOSTA","ORDEM RENASCIDA","CONTRA-DASH","MEMÓRIA TARDIA"]

static func apply(e,b,secret: bool=false) -> void:
	if secret:
		preload("res://scripts/secret_patterns.gd").apply(e,b)
		return
	var pos=Vector2(clampf(1280-e.origin.x,160,1120),210)
	var target: Vector2=e.target
	var count=3 if not secret else 5
	var speed=110.0+minf(3,b.phase)*8
	var delay=1.1 if secret else 0.85
	var serial=b.spawn_serial
	b.emitters.append({"p":pos,"life":delay+1.0,"false":false,"sides":int(b.boss.sides)})
	if b.phase>1:
		phase_pattern(e,b,pos,delay,secret)
		finish(b,serial,delay,secret)
		return
	match b.index:
		0: e.fan(b,pos,(target-pos).normalized(),count,speed,0.28,"triangle")
		1: e.radial(b,pos,12,speed,(target-pos).angle()-0.8,"curve",4,{"turn":-0.35})
		2:
			for side in [-1,1]: e.bullet(b,pos+Vector2(side*65,0),Vector2.DOWN*speed,"square",true)
		3: e.fan(b,pos,(target-pos).normalized(),count,speed,0.32,"bounce")
		4: e.radial(b,pos,12,speed,0,"frozen",4)
		5:
			pos=Vector2(110 if target.x>640 else 1170,200)
			e.fan(b,pos,(target-pos).normalized(),count,speed,0.22,"triangle")
		6:
			b.emitters.append({"p":Vector2(1280-pos.x,210),"life":delay+1,"false":true,"sides":5})
			e.fan(b,pos,(target-pos).normalized(),count,speed,0.3,"zigzag")
		7: e.bullet(b,pos,(target-pos).normalized()*85,"recursive",false,11,{"depth":1})
		8: b.zone(Vector2(clampf(target.x,210,1070),clampf(target.y,240,520)),45,delay,0.35)
		9:
			for side in [-1,1]:
				var p=Vector2(640+side*360,210)
				e.bullet(b,p,(target-p).normalized()*speed,"curve",side>0,8,{"turn":side*0.3})
		10: e.fan(b,pos,(target-pos).normalized(),count,speed,0.4,"accelerated")
		11: e.radial(b,pos,10+b.phase,speed,b.phase*0.4,"triangle" if b.mode==0 else "circle",5)
		12: e.radial(b,pos,14,speed,b.phase*0.6,"curve",5,{"turn":0.3 if b.phase%2 else -0.3})
		13:
			# A marked flank shot supports the rival without introducing an unannounced dash.
			pos=Vector2(180 if target.x>640 else 1100,clampf(target.y-100,190,480))
			e.fan(b,pos,(target-pos).normalized(),count,150,0.18,"square")
		14:
			if b.position_history.size()>60: target=b.position_history[b.position_history.size()-60]
			b.zone(target,50,delay+0.3,0.3)
	finish(b,serial,delay,secret)

static func finish(b,serial: int,delay: float,secret: bool) -> void:
	for shot in b.bullets:
		if shot.get("spawn_id",0)>serial: shot.delay=maxf(shot.delay,delay)
	b.message=NAMES[b.index]+" · FASE "+str(b.phase)+" · "+preload("res://scripts/data.gd").DIFFICULTIES[b.state.difficulty].name
	b.message_time=delay

## Phase-dependent replacements, not an extra density multiplier. No world transition
## is added here: curated hybrid/cinematic schedules own their transition windows.
static func phase_pattern(e,b,pos: Vector2,delay: float,secret: bool) -> void:
	var late=b.phase>=3
	var direction: Vector2=(e.target-pos).normalized()
	var sign_value=-1.0 if secret else 1.0
	match b.index:
		0:
			if not late:
				for form in b.mechanics.forms:
					if form.hp>0: e.bullet(b,form.p,(e.target-form.p).normalized()*125,"triangle",true)
			else:
				e.signature.polygon_ring(e,b,3,65,110,sign_value*PI/6,pos)
		1:
			if not late:
				for i in 3:
					var ray=Vector2.from_angle(i*TAU/3)
					e.bullet(b,pos+ray*65,ray*100,"orbital",i==0,7,{"anchor":pos,"orbit_angle":ray.angle(),"orbit_radius":65.0,"orbit_speed":sign_value*1.2,"release_at":1.6})
			else:
				for form in b.mechanics.forms:
					if form.hp>0: e.fan(b,form.p,(e.target-form.p).normalized(),3,120,0.3,"curve")
		2:
			if not late:
				e.beam(b,pos,Vector2(pos.x,610),0,delay+0.3,0.4)
			else:
				for side in [-1,1]: e.bullet(b,Vector2(640+side*380,210),Vector2(-side*90,60),"square",true)
		3:
			if not late:
				e.fan(b,pos,direction,3,115,0.35,"bounce")
				for shot in b.bullets:
					if shot.get("spawn_id",0)>b.spawn_serial-3: shot.reflection_limit=2 if secret else 1
			else:
				for side in [-1,1]: e.beam(b,Vector2(640+side*350,150),Vector2(640+side*350,610),0,delay+0.4,0.45)
		4:
			if not late:
				e.fan(b,pos,direction,3,95,0.3,"frozen")
			else:
				var paths=b.mechanics.archived_paths
				if not paths.is_empty():
					var path: Array=paths[-1]
					e.bullet(b,path[-1] if secret else path[0],Vector2.ZERO,"circle",true,7,{"rewind" if secret else "replay":path.duplicate(),"rewind_warning" if secret else "replay_warning":delay,"life":3.0})
				else: e.fan(b,pos,direction,3,80,0.4,"accelerated")
		5:
			b.mechanics.force_at(pos,delay+0.3,0.9,(22 if late else -22)*sign_value,0.45 if late else 0.0)
			e.fan(b,pos,direction,3,100,0.4,"triangle")
		6:
			var real=Vector2(260 if secret else 1020,220)
			b.emitters.append({"p":Vector2(1280-real.x,220),"life":delay+1.3,"false":true,"sides":5})
			b.emitters.append({"p":real,"life":delay+1.3,"false":false,"sides":5})
			if late: e.beam(b,real,e.target,0,delay+0.4,0.45)
			else: e.fan(b,real,(e.target-real).normalized(),3,110,0.3,"zigzag")
		7:
			if late: e.signature.polygon_ring(e,b,6,50,100,sign_value*PI/6,pos)
			else: e.bullet(b,pos,direction*75,"recursive",false,10,{"depth":2})
		8:
			if late:
				b.hazards.append({"kind":"void","p":e.target.clamp(Vector2(220,250),Vector2(1060,500)),"origin":e.target.clamp(Vector2(220,250),Vector2(1060,500)),"r":180.0,"warn":delay+0.8,"life":0.6,"active":false,"age":0.0})
			else:
				b.zone(Vector2(clampf(e.target.x+sign_value*100,180,1100),e.target.y),40,delay+0.3,0.4)
		9:
			if not late: e.fan(b,b.core_position(1),(e.target-b.core_position(1)).normalized(),3,105,0.3,"sine")
			else:
				for side in [-1,1]: e.bullet(b,pos+Vector2(side*70,0),direction*115,"curve",side>0,7,{"turn":side*0.35*sign_value})
		10:
			if not late: e.bullet(b,pos,direction*80,"recursive",false,10,{"depth":1})
			else: e.signature.wave(b,delay+0.3,secret)
		11,12:
			match (b.phase-2)%4:
				0: e.fan(b,pos,direction,3,110,0.3,"curve")
				1: e.fan(b,pos,direction,3,105,0.4,"bounce")
				2: e.bullet(b,pos,direction*75,"recursive",false,10,{"depth":1})
				3: e.signature.polygon_ring(e,b,6 if b.index==12 else 4,50,105,sign_value*PI/6,pos)
		13:
			if late: e.bullet(b,pos,direction*130,"explosive",true,14)
			else: e.fan(b,pos,direction,3,130,0.18,"square")
		14:
			var history=b.position_history
			var sample: Vector2=history[maxi(0,history.size()-(90 if secret else 45))] if not history.is_empty() else e.target
			if late: e.beam(b,pos,sample,0,delay+0.5,0.4)
			else: b.zone(sample,42,delay+0.4,0.35)
