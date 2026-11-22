extends RefCounted
## Exclusive ??? recipes. Low projectile counts, explicit warnings, normal director review.
const NAMES=["TRÍADE CONVERGENTE","ÓRBITAS ENCADEADAS","PORTAS DESENCONTRADAS","PRISMA CRUZADO","MEMÓRIA EM CONTRATEMPO","CISALHAMENTO VETORIAL","TESTEMUNHA FALSA","ÁRVORE ASSIMÉTRICA","ILHA ERRANTE","ECLIPSE EM TESOURA","RUÍNA EM CASCATA","AXIOMAS INTERCALADOS","NOVA LEI","RESPOSTA DO ORIGINAL","FUTURO OBSERVADO"]

static func apply(e,b) -> void:
	var target: Vector2=e.target
	var phase: int=b.phase
	var delay=1.2
	var serial=b.spawn_serial
	var origin: Vector2=Vector2(clampf(1280-e.origin.x,220,1060),200)
	match b.index:
		0:
			# Three vertices converge on the recorded point, then branch away from it.
			for i in 3:
				var p=Vector2(310+i*330,190+40*(i%2))
				e.bullet(b,p,(target-p).normalized()*(90+phase*5),"split",i==1,7)
		1:
			# Satellites orbit separate anchors and release at different moments.
			for side in [-1,1]:
				var anchor=Vector2(640+side*240,270)
				for i in 2:
					var angle=i*PI+side*0.4
					e.bullet(b,anchor+Vector2.from_angle(angle)*55,Vector2.ZERO,"orbital",i==0,7,{"anchor":anchor,"orbit_angle":angle,"orbit_radius":55.0,"orbit_speed":side*0.9,"release_at":delay+0.6+0.2*phase+0.4*i})
		2:
			# Two announced gates with a permanent broad central route; no mode switch.
			for side in [-1,1]:
				var x=640+side*(270-15*phase)
				e.beam(b,Vector2(x,150),Vector2(x,610),0,delay+(0.55 if side>0 else 0),0.4)
		3:
			# Diagonal reflected projectiles, unlike Master's straight fan/columns.
			for side in [-1,1]:
				var p=Vector2(640+side*420,220)
				e.bullet(b,p,Vector2(-side*105,45+phase*10),"bounce",true,8,{"reflection_limit":phase})
		4:
			# A recorded path and its reverse play in countertime; fallback is deterministic.
			var path: Array=[]
			if not b.mechanics.archived_paths.is_empty(): path=b.mechanics.archived_paths[-1].duplicate()
			else:
				for i in 60: path.append(origin+Vector2(i*2-60,sin(i*0.06)*45))
			e.bullet(b,path[0],Vector2.ZERO,"frozen",true,7,{"replay":path.duplicate(),"replay_warning":delay,"life":4.5})
			e.bullet(b,path[-1]+Vector2(0,90),Vector2.ZERO,"frozen",false,7,{"rewind":path.map(func(p): return p+Vector2(0,90)),"rewind_warning":delay+0.6,"life":4.5})
		5:
			for side in [-1,1]:
				var p=Vector2(640+side*400,300)
				b.mechanics.force_at(p,delay,0.8,side*18,side*0.2*phase)
				e.bullet(b,p,(target-p).normalized()*95,"curve",true,7,{"turn":side*0.5})
		6:
			for i in 3:
				var p=Vector2(270+i*370,220)
				var real=i==phase%3
				b.emitters.append({"p":p,"life":delay+0.9,"false":not real,"sides":5})
				if real: e.bullet(b,p,(target-p).normalized()*100,"split",true,9)
		7:
			for side in [-1,1]:
				var p=origin+Vector2(side*110,0)
				e.bullet(b,p,(target-p).normalized()*65,"recursive",false,9,{"depth":1 if side<0 else 2,"branch_turn":side*(0.35+phase*0.1)})
		8:
			var center=target.clamp(Vector2(260,300),Vector2(1020,460))
			b.hazards.append({"kind":"void","p":center,"origin":center,"r":205.0,"warn":delay+0.4,"life":0.65,"active":false,"age":0.0})
			# Off-centre mark forces a move within the safe island, with longer warning.
			b.zone(center+Vector2(75 if phase%2 else -75,0),30,delay+0.5,0.25)
		9:
			for side in [-1,1]:
				var p=Vector2(640+side*350,210)
				e.bullet(b,p,Vector2(-side*100,50),"sine",side<0,7,{"frequency":2.0+phase})
		10:
			for i in 3:
				var p=Vector2(340+i*300,190)
				e.bullet(b,p,Vector2(0,65+i*12),"explosive",i==1,8,{"delay":delay+i*0.45})
		11,12:
			# Alternates distinct mechanics by phase, never during the curated finale.
			match phase%3:
				0:
					for side in [-1,1]: e.bullet(b,origin+Vector2(side*95,0),Vector2(side*30,85),"split",true,8)
				1:
					e.bullet(b,origin,(target-origin).normalized()*70,"recursive",false,10,{"depth":2,"branch_turn":0.65 if b.index==12 else -0.65})
				2:
					for side in [-1,1]: e.beam(b,Vector2(640+side*300,150),Vector2(640+side*180,610),0,delay+0.3,0.4)
		13:
			# Visible counter window and two slow flank shots leave a central response.
			b.mechanics.charge=delay
			for side in [-1,1]: e.bullet(b,origin+Vector2(side*90,0),Vector2(side*25,100+phase*10),"trail",true,8)
		14:
			# Extrapolates only observed velocity. No knowledge of future player input.
			var future=(target+b.player.v*0.35).clamp(Vector2(150,200),Vector2(1130,560))
			b.zone(future,38,delay+0.4,0.3)
			e.beam(b,origin,target,0,delay+0.8,0.3)
	for shot in b.bullets:
		if shot.get("spawn_id",0)>serial: shot.delay=maxf(shot.delay,delay)
	b.message=NAMES[b.index]+" · ??? · FASE "+str(phase)
	b.message_time=delay
