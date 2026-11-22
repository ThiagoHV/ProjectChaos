extends RefCounted
## Choreographies keyed by attack identity. Shared primitives retain collision rules.

func once(e,key: String,at: float=0.0) -> bool:
	if e.duration<at or e.ticks.has(key): return false
	e.ticks[key]=true
	return true

func pulse(e,key: String,interval: float,after: float=0.0) -> bool:
	if e.duration<after: return false
	interval=float(e.emission.get("interval",interval))
	var tick=int((e.duration-after)/interval)
	if e.ticks.get(key,-1)==tick: return false
	e.ticks[key]=tick
	return true

func fan(e,b,p: Vector2,n: int=3,speed: float=200,shape: String="triangle") -> void:
	var factor=float(b.custom.get("density",1.0))*e.spec.density
	e.fan(b,p,(e.target-p).normalized(),maxi(1,roundi(n*factor)),speed,0.18/maxf(1,factor),shape)

func ring(e,b,p: Vector2,n: int=16,speed: float=150,angle: float=0,kind: String="circle",gap: int=3) -> void:
	var factor=float(b.custom.get("density",1.0))*e.spec.density
	var count=maxi(4,roundi(n*factor))
	e.radial(b,p,count,speed,angle,kind,mini(count-1,roundi(gap*factor)),{"accel":90.0} if kind=="accelerated" else {})

func wave(b,delay: float=0.8,left: bool=false) -> void:
	b.hazards.append({"kind":"wave","p":Vector2(90 if left else 1190,600 if b.gravity>0 else 160),"v":Vector2(220 if left else -220,0)*b.attack_speed,"r":17.0,"warn":delay,"life":5.0,"active":false})

func polygon_ring(e,b,sides: int,radius: float,speed: float,angle: float=0,origin: Vector2=Vector2.INF) -> void:
	var center=b.boss_pos if origin==Vector2.INF else origin
	for side in sides:
		var a=Vector2.from_angle(angle+side*TAU/sides)*radius
		var z=Vector2.from_angle(angle+(side+1)*TAU/sides)*radius
		var samples=int(e.geometry.get("samples_per_side",5))
		for j in samples:
			if side==sides/2 and j>0 and j<samples-1: continue
			var offset=a.lerp(z,float(j)/samples)
			e.bullet(b,center+offset,offset.normalized()*speed,"square" if sides==4 else "triangle",j==0)

func mirror_layout(b) -> void:
	b.mechanics.mirrors=[
		{"center":Vector2(850,260),"angle":PI/4,"length":180.0,"life":8.0,"omega":0.0},
		{"center":Vector2(850,480),"angle":-PI/4,"length":180.0,"life":8.0,"omega":0.0},
		{"center":Vector2(400,480),"angle":PI/4,"length":180.0,"life":8.0,"omega":0.0}]

func mirror_beam(e,b,rotating: bool=false) -> void:
	mirror_layout(b)
	b.emitters.append({"p":Vector2(250,260),"life":2.0,"false":false,"sides":4})
	var paths=b.mechanics.trace(Vector2(250,260),Vector2.RIGHT,b.mechanics.mirrors,int(e.geometry.get("reflection_limit",3)))
	for path in paths:
		b.laser(path[0],path[1],1.1,0.65,10)
	if rotating:
		for mirror in b.mechanics.mirrors: mirror.omega=0.12

func grid(e,b,angle: float=0) -> void:
	for row in int(e.geometry.get("rows",5)):
		for col in int(e.geometry.get("columns",9)):
			if col in [3,4,5]: continue
			var p=Vector2(640,380)+Vector2((col-4)*95,(row-2)*75).rotated(angle)
			e.bullet(b,p,Vector2(0,65).rotated(angle),"square",col==0,7,{"delay":0.8})

func rotating_grid(e,b) -> void:
	var center=Vector2(640,380)
	for row in int(e.geometry.get("rows",5)):
		for col in int(e.geometry.get("columns",9)):
			if col in [3,4,5]: continue
			var offset=Vector2((col-4)*95,(row-2)*65)
			e.bullet(b,center+offset,Vector2.ZERO,"lattice",col==0,7,{"anchor":center,"offset":offset,"omega":0.16,"delay":0.8,"life":3.8})

func erase_platform(b,index: int,duration: float) -> void:
	var platforms=[Rect2(210,480,220,35),Rect2(560,390,180,35),Rect2(870,480,200,35)]
	b.rect_zone(platforms[index],1.1,0.15)
	b.world_events.append({"kind":"erase","value":Vector2(index,duration),"wait":1.1})

func four_sides(e,b) -> void:
	for p in [Vector2(90,300),Vector2(1190,450),Vector2(450,160),Vector2(850,600)]: fan(e,b,p,2,150,"square")

func apply(e,b) -> bool:
	var name=e.spec.display_name
	var t=e.duration
	var o: Vector2=b.boss_pos
	match name:
		"TRIANGLE SHOT":
			if pulse(e,"fan",0.9): fan(e,b,o)
		"GROUND WAVE","TRIPLE PULSE":
			if once(e,"waves"):
				for i in (3 if name=="TRIPLE PULSE" else 1): wave(b,0.75+i*0.8)
		"TRIPLE FORMATION","CROSSFIRE","ROTATING TRIANGLE":
			if pulse(e,"forms",0.65):
				var turn=int(e.ticks.forms)
				for i in b.mechanics.forms.size():
					var f=b.mechanics.forms[i]
					if f.hp<=0: continue
					if name=="CROSSFIRE" and i!=1: fan(e,b,f.p,2,180)
					elif name=="ROTATING TRIANGLE": ring(e,b,f.p,9,120,t*0.65,"triangle",2)
					elif name=="TRIPLE FORMATION" and i==turn%3: fan(e,b,f.p,3,185)
		"DESCENDING SPIKES","TRIANGLE STORM":
			if pulse(e,"rain",1.8): e.rain(b,e.target.x,90 if name=="TRIANGLE STORM" else 120)
		"PERFECT GEOMETRY":
			if once(e,"triangle"):
				var vertices=[Vector2(640,200),Vector2(320,540),Vector2(960,540)]
				for i in 3: b.laser(vertices[i],vertices[(i+1)%3],1.1,1.1,12)
		"THREEFOLD COLLAPSE":
			if once(e,"fan"): fan(e,b,o)
			if once(e,"wave",1): wave(b)
			if once(e,"beam",2): e.beam(b,o,e.target,0,1.0,0.6)
		"FINAL AXIOM":
			if once(e,"prepare"): b.mechanics.countdown=2.5; b.zone(Vector2(850,380),180,2.5,0.8)
			if pulse(e,"final",0.65,2.5): polygon_ring(e,b,3,40,160,t*0.2)
		"SATELLITE STORM":
			if pulse(e,"satellite",0.55):
				for i in 3:
					var p=o+Vector2.from_angle(t*1.2+i*TAU/3)*120
					b.emitters.append({"p":p,"life":0.58,"false":false,"sides":12})
					fan(e,b,p,2,150,"circle")
		"ROTATING WALLS","ROTATING WALL":
			if pulse(e,"walls",0.45):
				for i in 2:
					var angle=t*0.4+i*PI
					for j in 4: e.bullet(b,Vector2(640,380)+Vector2.from_angle(angle)*(100+j*25),Vector2.from_angle(angle+PI/2)*110,"curve",j==0,7,{"turn":0.4})
		"DUAL CORE","SPIRAL COLLISION":
			if pulse(e,"duo",0.18):
				for i in 2:
					var p=Vector2(420+i*420,300)
					if not b.mechanics.forms.is_empty():
						if b.mechanics.forms[i].hp<=0: continue
						p=b.mechanics.forms[i].p
					e.bullet(b,p,Vector2.from_angle(t*(2 if i==0 else -2)+i*PI)*160,"circle",int(t*6)%5==0)
		"REVERSE ROTATION":
			if once(e,"reverse_notice",0.8): b.message="ÓRBITAS INVERTEM EM 1s"; b.message_time=1
			if pulse(e,"spiral",0.16):
				var angle=t*2 if t<1.8 else 3.6-(t-1.8)*2
				ring(e,b,o,8,145,angle,"circle",2)
		"MOVING FLOOR":
			if once(e,"floor"): b.mechanics.floor_warning=1; b.mechanics.floor_time=4; b.moving_platforms=5; b.message="CHÃO MÓVEL · DESLOCAMENTO LATERAL"; b.message_time=1.2
			if pulse(e,"floor_fan",1.2,1): fan(e,b,o,3,170,"square")
		"SQUARE RAIN","PIXEL RAIN","GEOMETRIC RAIN":
			if pulse(e,"shaped_rain",1.6):
				var first=b.hazards.size()
				e.rain(b,e.target.x,95)
				for i in range(first,b.hazards.size()): b.hazards[i]["shape"]=4 if name!="GEOMETRIC RAIN" else 3+i%4
		"CUBE SLAM":
			if once(e,"slam"):
				b.queue_world("dash",Vector2(e.target.x,550),1.2)
				b.zone(Vector2(e.target.x,570),75,1.5,0.4)
			if once(e,"impact",1.7): wave(b,0.7)
		"FOUR-SIDE BARRAGE","NULL STORM":
			if pulse(e,"sides",1): four_sides(e,b)
		"ROTATING GRID":
			if once(e,"grid"): rotating_grid(e,b)
		"EXPANDING SQUARE":
			if pulse(e,"square",1): polygon_ring(e,b,4,45,145,PI/4)
		"TELEPORT STRIKE":
			if once(e,"teleport"): b.queue_world("teleport",Vector2(300 if o.x>640 else 1000,300),1)
			if once(e,"strike",1.2): fan(e,b,b.boss_pos,5,200,"square")
		"ROTATING ARENA","SPATIAL INVERSION":
			if once(e,"spin"): b.mechanics.scenery_spin=0.35; b.message="ROTAÇÃO VISUAL · CONTROLES PRESERVADOS"; b.message_time=1.5
			if pulse(e,"spin_fan",0.9,1): fan(e,b,o,3,170,"square")
		"LIGHT SPLIT":
			if once(e,"split"):
				for i in 3: e.beam(b,o,o+(e.target-o).normalized().rotated((i-1)*0.4)*1300,0,1.2,0.8)
		"TRIPLE REFLECTION","INFINITE REFLECTION","PRISMS REFLECTION","PRISM'S REFLECTION":
			if once(e,"reflected"): mirror_beam(e,b)
		"ROTATING MIRRORS":
			if once(e,"mirror_setup"):
				mirror_layout(b)
				for mirror in b.mechanics.mirrors: mirror.omega=0.22
				b.emitters.append({"p":Vector2(250,260),"life":4,"false":false,"sides":4})
			if pulse(e,"reflected_rotating",0.5): e.bullet(b,Vector2(250,260),Vector2.RIGHT*230,"circle",true,8,{"mirror":true})
		"REFLECTED SHOT":
			if once(e,"mirror_setup"): mirror_layout(b)
			if pulse(e,"reflected_shots",0.6): e.bullet(b,Vector2(250,260),Vector2.RIGHT*230,"circle",true,8,{"mirror":true})
		"MIRROR PULSE","MIRROR FIELD":
			if once(e,"mirror_setup"): mirror_layout(b)
			if pulse(e,"mirror_pulses",1):
				for mirror in b.mechanics.mirrors: ring(e,b,mirror.center,10,110,t*0.2,"circle",3)
		"LIGHT MAZE":
			if once(e,"maze"):
				for x in [280,1000]: b.laser(Vector2(x,150),Vector2(x,610),1.3,1.5,12)
				for y in [250,510]: b.laser(Vector2(300,y),Vector2(620,y),1.3,1.5,12)
		"RAINBOW BARRAGE":
			if pulse(e,"spectrum",0.65):
				for i in 3: e.bullet(b,o,(e.target-o).normalized().rotated((i-1)*0.4)*170,["circle","curve","split"][i],i==0,8,{"turn":0.4})
		"PRISM CATASTROPHE":
			if once(e,"mirrors"): mirror_beam(e,b)
			if once(e,"finalbeam",2): e.beam(b,o,e.target,0,1.1,0.6)
			if pulse(e,"passages",0.9,2): ring(e,b,o,18,140,(e.target-o).angle()-TAU/18,"circle",4)
		"CLOCK SHOT":
			if pulse(e,"hours",1): ring(e,b,o,12,150,-PI/2,"circle",0)
		"PENDULUM STRIKE":
			if once(e,"pendulum"):
				b.laser(o,o+Vector2.DOWN*1000,1.2,2.5,12)
				b.hazards[-1].merge({"swing":0.7,"age":0.0,"base":Vector2.DOWN*1000})
		"TIME WAVE":
			if pulse(e,"timewave",0.8): ring(e,b,o,12,90,0,"accelerated",3)
		"ACCELERATED STORM":
			if once(e,"accelnotice"): b.message="ACELERAÇÃO EM 1s"; b.message_time=1
			if pulse(e,"accelerate",0.55,1):
				for i in 5: e.bullet(b,o,(e.target-o).normalized().rotated((i-2)*0.2)*80,"accelerated",i==2,8,{"accel":130.0})
		"TEMPORAL ECHO":
			if once(e,"echo"):
				for path in b.mechanics.archived_paths.slice(0,16):
					var shot=b.add_bullet(path[0],Vector2.ZERO,"circle",false,7)
					if not shot.is_empty(): shot.merge({"replay":path.duplicate(),"replay_warning":0.9,"life":4.0})
			if b.mechanics.archived_paths.is_empty() and pulse(e,"fallback",1): ring(e,b,o,12,130,0,"frozen",3)
		"REVERSE SEQUENCE":
			if once(e,"reverse"): b.mechanics.reverse(b)
			if b.bullets.is_empty() and once(e,"record_seed",0.3): ring(e,b,o,12,100,0,"frozen",3)
			if once(e,"seed_reverse",1.7) and e.ticks.has("record_seed"): b.mechanics.reverse(b)
		"FINAL COUNTDOWN":
			if once(e,"countdown"): b.mechanics.countdown=3
			if pulse(e,"countdown_burst",0.4,3): ring(e,b,o,20,175,(e.target-o).angle()-TAU/20,"circle",4)
		"MAGNETIC PUSH","GRAVITY PULL","ROTATING FORCES","VECTOR COLLAPSE","DIRECTION CHAOS":
			if once(e,"forces"):
				var count=3 if name=="VECTOR COLLAPSE" else 1
				for i in count: b.mechanics.force_at(Vector2(300+i*330,350) if count>1 else o,1.2,3.2,(-65 if name=="MAGNETIC PUSH" else 45),1.1 if name=="ROTATING FORCES" else 0.0)
				b.message="VETORES ATIVAM EM 1,2s"; b.message_time=1.2
			if name=="DIRECTION CHAOS" and once(e,"opposite",2): b.mechanics.force_at(Vector2(300,350),1,2,-60)
			if pulse(e,"arrows",1.3,1.2): fan(e,b,o,3,160,"triangle")
		"REVERSE MOVEMENT":
			if once(e,"invert"): b.mechanics.invert_warning=1.2; b.mechanics.invert_time=3; b.message="EIXO HORIZONTAL INVERTE EM 1,2s"; b.message_time=1.2
			if pulse(e,"reverse_fan",1.2,1.3): fan(e,b,o,2,140)
		"DIRECTION SWAP":
			if once(e,"orientation"): b.queue_world("gravity",Vector2(0,-b.gravity),1.2); b.mechanics.scenery_spin=0.25
		"CLONE OVERLOAD":
			if once(e,"roles"):
				for i in 3: b.emitters.append({"p":Vector2(280+i*350,260),"life":4.0,"false":false,"sides":int(b.boss.sides)})
			if once(e,"clone1"): fan(e,b,Vector2(280,260),3,145,"square")
			if once(e,"clone2",0.9): ring(e,b,Vector2(630,260),10,105,(e.target-Vector2(630,260)).angle()-TAU/10,"circle",4)
			if once(e,"clone3",1.9): e.beam(b,Vector2(980,260),e.target,0,1.4,0.5)
		"GLITCH SHOT":
			if pulse(e,"glitch",0.7): e.bullet(b,o,(e.target-o).normalized()*155,"zigzag",true,8,{"turn_warning":true})
		"CORRUPTED BEAM":
			if once(e,"corrupted"):
				e.beam(b,o,o+(e.target-o).normalized()*1300,0,1.2,1.4)
				b.hazards[-1]["glitch"]=true
		"DATA COLLAPSE":
			if once(e,"obstacles"):
				for i in 3: b.zone(Vector2(300+i*320,300),38,1.2,0.3)
			if once(e,"fragments",1.5):
				for i in 3: ring(e,b,Vector2(300+i*320,300),8,130,0,"square",3)
		"HEXAGON RING":
			if pulse(e,"hex",1.3): polygon_ring(e,b,6,45,125,PI/6)
		"SPLITTING BURST":
			if pulse(e,"split_burst",1.2): fan(e,b,o,3,115,"split")
		"ENTROPIC STORM":
			if pulse(e,"entropic_split",1.4): e.bullet(b,o,(e.target-o).normalized()*115,"split",false,11)
			if pulse(e,"entropic_trail",0.8,0.6): e.bullet(b,o,(e.target-o).normalized().rotated(0.3 if int(e.ticks.entropic_trail)%2 else -0.3)*130,"trail",false,7)
		"RECURSIVE SPIRAL":
			if pulse(e,"recspiral",0.4): e.bullet(b,o,Vector2.from_angle(t*2.2)*110,"recursive",false,10,{"depth":2,"branch_turn":0.9})
		"FRACTAL GRID":
			if once(e,"fractal_grid"): grid(e,b)
			if pulse(e,"grid_split",1.1): e.bullet(b,o,(e.target-o).normalized()*100,"recursive",false,10,{"depth":1})
		"FRACTAL PRISON":
			if pulse(e,"branches",1.0):
				for y in [220,550]:
					for x in [260,1000]: e.bullet(b,Vector2(x,y),Vector2(90 if x<640 else -90,0),"recursive",false,9,{"depth":1})
		"BLACK SPHERE":
			if pulse(e,"sphere",1.1): e.bullet(b,o,(e.target-o).normalized()*75,"circle",false,25)
		"VOID EXPANSION":
			if once(e,"expand"):
				b.zone(Vector2(clampf(e.target.x+190,250,1050),350),45,1.3,2.0)
				b.hazards[-1]["grow"]=65.0
		"DISAPPEARING FLOOR":
			if once(e,"floor_erasure"):
				b.platform_erase=4.0
				b.world_warning=1.2
				for platform in b.platforms: b.rect_zone(platform.grow(7),1.2,0.35)
		"COLLAPSING PLATFORMS":
			for i in 3:
				if once(e,"collapse"+str(i),i*0.8): erase_platform(b,i,2.5)
			if once(e,"collapse_wave",2.0): wave(b,1.0)
		"PLATFORM ERASE","FRACTURED ARENA":
			for i in 3:
				if once(e,"erase"+str(i),i*0.9): erase_platform(b,i,2.5)
		"ABSOLUTE VOID":
			if once(e,"void"):
				b.hazards.append({"kind":"void","p":e.target.clamp(Vector2(200,240),Vector2(1080,520)),"r":115.0,"warn":1.8,"life":3.0,"active":false,"age":0.0,"origin":e.target.clamp(Vector2(200,240),Vector2(1080,520))})
		"EXISTENCE BREAK":
			if once(e,"erase_arena"): b.queue_world("mode",Vector2(1,0),1.3); b.shrink_time=4; b.shrink_delay=1.3
			if pulse(e,"void_fan",1.2,1.5): fan(e,b,o,3,150,"circle")
			if once(e,"restore",4): b.queue_world("mode",Vector2.ZERO,1.3)
		"LIGHT BARRAGE","SOLAR BEAM","RADIANT PULSE","WHITE SPIRAL","SHADOW RING","DARK WAVE","LUNAR STRIKE","ECLIPSE FIELD":
			var source=b.core_position(0 if b.phase==1 else 1)
			if b.eclipse_hp[0 if b.phase==1 else 1]<=0: source=b.core_position(1 if b.phase==1 else 0)
			if name=="LIGHT BARRAGE" and pulse(e,"sol",0.8): fan(e,b,source,5,190,"circle")
			elif name=="SOLAR BEAM" and once(e,"solar"): e.beam(b,source,source+(e.target-source).normalized()*1300,0,1.1,0.9)
			elif name in ["RADIANT PULSE","SHADOW RING"] and pulse(e,"core_ring",0.9): ring(e,b,source,16,135,t*0.15,"circle",3)
			elif name=="WHITE SPIRAL" and pulse(e,"sol_spiral",0.16): e.bullet(b,source,Vector2.from_angle(t*2)*160,"circle",int(t*6)%6==0)
			elif name=="DARK WAVE" and pulse(e,"umbra_wave",0.6): e.bullet(b,source,(e.target-source).normalized()*140,"sine")
			elif name=="LUNAR STRIKE" and pulse(e,"lunar",0.6): e.bullet(b,source,(e.target-source).normalized()*150,"curve",false,9,{"turn":0.5})
			elif name=="ECLIPSE FIELD" and once(e,"eclipse_field"): b.zone(e.target,85,1.3,1.2); b.mechanics.force_at(source,1.3,2,35)
		"PRIME DASH","PHANTOM RUSH":
			if once(e,"dash"): b.queue_world("dash",e.target,1.0)
			if name=="PHANTOM RUSH" and once(e,"dash2",1.8): b.queue_world("dash",b.player.p,0.9)
		"PERFECT COUNTER":
			if once(e,"counter_announce"): b.message="NEX PRIME · PARRY EM 0,8s"; b.message_time=0.8
			if once(e,"counter_window",0.8): b.mechanics.parry_window=0.55
			if once(e,"counter_end",1.5): fan(e,b,o,3,190,"square")
		"PRIME BURST":
			if once(e,"charge"): b.mechanics.charge=1.5; b.message="NÚCLEO CARREGANDO"; b.message_time=1.5
			if once(e,"release",1.5): e.bullet(b,o,(e.target-o).normalized()*290,"explosive",true,16)
		"NEX ASCENSION":
			if once(e,"rupture_warning"): b.mechanics.charge=1.8; b.zone(o,190,1.8,0.5); b.message="RUPTURA DE NEX PRIME"; b.message_time=1.8
			if once(e,"rupture",1.8): b.shots.clear(); b.ripple(o,Color("b184fa"),380); ring(e,b,o,18,180,(e.target-o).angle()-TAU/18,"square",4)
			if once(e,"ascend",3): b.queue_world("mode",Vector2(1-b.mode,0),1.2)
		"ECHO POSITION":
			if once(e,"echoes"):
				for i in [30,60,90]:
					var p=b.position_history[maxi(0,b.position_history.size()-i)] if not b.position_history.is_empty() else e.target+Vector2(i,0)
					b.zone(p,45,1.2+i/100.0,0.4)
		"PREDICTION GRID":
			if once(e,"prediction"):
				for offset in [-150,0,150]: b.rect_zone(Rect2(Vector2(clampf(e.target.x+offset,120,1120),145),Vector2(32,465)),1.5,0.65)
		"PERFECT FRACTURE":
			if once(e,"fracture"):
				for i in 6:
					var offset=Vector2.from_angle(i*TAU/6)*80
					b.emitters.append({"p":o+offset,"life":1.2,"false":false,"sides":3})
					e.bullet(b,o+offset,offset.normalized()*110,"recursive",i%2==0,11,{"depth":1,"delay":0.8})
			if once(e,"rebuild",2): polygon_ring(e,b,6,40,145,PI/6)
		"ABSOLUTE ORDER":
			if once(e,"ordered_grid"): grid(e,b)
			if once(e,"order_beams",1.5):
				for x in [230,1050]: b.laser(Vector2(x,145),Vector2(x,615),1.2,0.65,10)
			if once(e,"order_pulse",3): ring(e,b,o,16,120,(e.target-o).angle()-TAU/16,"square",4)
		"SINGULARITY ZERO":
			var center=Vector2(640,380)
			if once(e,"convergence"):
				var gap_angle=(e.target-center).angle()-TAU/20
				for i in range(4,20):
					var ray=Vector2.from_angle(gap_angle+i*TAU/20)
					e.bullet(b,center+ray*270,-ray*100,"circle",i%5==0,8,{"delay":0.7,"life":3})
			if once(e,"zero",2.8):
				b.clear_bullets()
				b.mechanics.countdown=1.2
			if once(e,"rebirth",4): ring(e,b,center,20,145,(e.target-center).angle()-TAU/20,"circle",4)
		"CHAOTIC REBIRTH":
			if once(e,"origins"):
				for i in 4: b.emitters.append({"p":Vector2(250+i*260,220),"life":4.5,"false":false,"sides":3+i})
			for i in 4:
				if once(e,"birth"+str(i),0.7+i*0.8):
					var source=Vector2(250+i*260,220)
					fan(e,b,source,3,145,"triangle" if i%2==0 else "square")
			if once(e,"reborn",4): polygon_ring(e,b,8,50,120,0)
		"REALITY OVERRIDE":
			if once(e,"override"): b.queue_world("mode",Vector2(1-b.mode,0),1.2); b.mechanics.countdown=1.2
			if once(e,"new_rules",1.5): ring(e,b,o,16,120,0,"frozen",4)
			if once(e,"override_again",3): b.queue_world("mode",Vector2(b.mode_for_phase(b.phase),0),1.2)
			if once(e,"new_path",4.5): e.wall(b,clampf(e.target.y,240,520))
		"THE IMPOSSIBLE","TRUE IMPOSSIBLE":
			if once(e,"cinematic"): b.mechanics.countdown=2; b.message="A ÚLTIMA REGRA · PREPARE-SE"; b.message_time=2; b.clear_bullets(); b.hazards.clear(); b.queue_world("mode",Vector2.ZERO,1.5)
			if once(e,"platform",2): wave(b,0.8); wave(b,1.7,true)
			if once(e,"corridor",4.5): b.rect_zone(Rect2(500,140,90,190),1.1,0.65); b.rect_zone(Rect2(500,490,90,130),1.1,0.65)
			if once(e,"free",6): b.queue_world("mode",Vector2.ONE,1.3)
			if t>=7.5 and t<10 and pulse(e,"spiral",0.25):
				e.bullet(b,o,Vector2.from_angle(t*2.4)*155,"circle",int(t*4)%4==0)
				if name=="TRUE IMPOSSIBLE": e.bullet(b,Vector2(1280-o.x,o.y),Vector2.from_angle(-t*2.4)*145,"triangle",int(t*4)%4==0)
			if once(e,"laser",8.5): e.beam(b,o,e.target,0,1.3,0.6)
			if once(e,"parry",10):
				for i in 4: e.bullet(b,o,(b.player.p-o).normalized()*140,"circle",true,9,{"delay":i*0.35})
			if once(e,"opening",12): b.message="ÚLTIMA JANELA · CONTRA-ATAQUE"; b.message_time=3; b.clear_bullets(); b.hazards.clear()
		_:
			return false
	return true
