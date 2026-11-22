extends Node2D
const Balance=preload("res://resources/combat_balance.tres")
const Data = preload("res://scripts/data.gd")
const Player = preload("res://scripts/player.gd")
const Patterns = preload("res://scripts/pattern_engine.gd")
const Library = preload("res://scripts/boss_library.gd")
var pool=preload("res://scripts/projectile_pool.gd").new()
signal completed(won: bool)
var state
var input
var audio
var player = Player.new()
var patterns = Patterns.new()
var index = 0
var boss: Dictionary
var boss_pos = Vector2(900,300)
var boss_hp = 900.0
var boss_max = 900.0
var boss_flash = 0.0
var hitstop=0.0
var phase = 1
var phase_count = 3
var mode = 0
var gravity = 1.0
var transition = 0.0
var elapsed = 0.0
var timer = 0.0
var attack_index = 0
var stage = "intro"
var attack_label = ""
var intro = 2.5
var bullets: Array = []
var shots: Array = []
var hazards: Array = []
var particles: Array = []
var ripples: Array = []
var platforms: Array[Rect2] = []
var paused = false
var ended = false
var result_recorded=false
var training = false
var pad_active = false
var assisted_used=false
var hitboxes = false
var slow_time = 0.0
var slow_center=Vector2.ZERO
var slow_radius=0.0
var force_time = 0.0
var force_dir = 1
var shrink_time = 0.0
var shrink_delay = 0.0
var arena_left = 60.0
var arena_right = 1220.0
var shake = 0.0
var combo = 0
var stats: Dictionary
var message = ""
var message_time = 0.0
var attack_speed = 1.0
var density = 1.0
var custom: Dictionary = {}
var fixed_pattern = ""
var max_bullets_seen = 0
var spawn_serial=0
var music_beat=0.0
var testing = false
var renderer = preload("res://scripts/render.gd").new()
var current_attack
var world_events: Array=[]
var position_history: Array[Vector2]=[]
var emitters: Array=[]
var platform_erase=0.0
var moving_platforms=0.0
var world_warning=0.0
var field_time=0.0
var field_center=Vector2.ZERO
var enemy_time=1.0
var enemy_time_left=0.0
var boss_move_time=0.0
var boss_move_target=Vector2.ZERO
var recorded_attack=""
var telegraph_target=Vector2.ZERO
var stun_meter=0
var shield_charges=0
var last_hit_reflected=false
var magnet_time=0.0
var eclipse_hp: Array[float]=[]
var tutorial
var profile_times: Dictionary={}
var profile_enabled=false
var director=preload("res://scripts/combat_director.gd").new()
var next_alternation=10.0
var camera_offset=Vector2.ZERO
var view_zoom=1.0
var external_hud=false
var mechanics=preload("res://scripts/boss_mechanics.gd").new()
var damage_numbers: Array=[]
var world_transition_fx=0.0
var world_transition_kind=""

func _draw() -> void:
	var before=Time.get_ticks_usec() if profile_enabled else 0
	if boss != null: renderer.battle(self)
	if profile_enabled: profile_times["draw_ms"]=(Time.get_ticks_usec()-before)/1000.0

func start(boss_index: int, options: Dictionary = {}) -> void:
	index = boss_index
	boss = Data.BOSSES[index]
	custom = options
	tutorial=null
	director=preload("res://scripts/combat_director.gd").new()
	mechanics=preload("res://scripts/boss_mechanics.gd").new()
	next_alternation=10
	damage_numbers.clear()
	world_transition_fx=0
	world_transition_kind=""
	training = options.get("training",false)
	hitboxes = options.get("hitboxes",false)
	fixed_pattern = options.get("pattern","")
	phase_count = Library.phases(index)
	phase = int(options.get("phase",1))
	mode = mode_for_phase(phase)
	boss_pos=Vector2(900,300) if mode==0 else Vector2(740,385)
	max_bullets_seen=0
	shake=0
	camera_offset=Vector2.ZERO
	view_zoom=1.0
	gravity = (-1 if index==2 and phase==3 else 1)*(-1 if custom.get("inverted_gravity",false) else 1)
	boss_max = boss.hp*Data.DIFFICULTIES[state.difficulty].boss*options.get("hp_scale",1.0)
	boss_hp = boss_max*Library.starting_fraction(index,phase)
	mechanics.sync_forms(self)
	eclipse_hp=[boss_hp/2,boss_hp/2]
	attack_speed = Data.DIFFICULTIES[state.difficulty].speed
	density = Data.DIFFICULTIES[state.difficulty].density
	density*=float(custom.get("density",1.0))
	result_recorded=false
	stats = {"shots":0,"hits":0,"damage":0.0,"dealt":0.0,"hits_taken":0,"parries":0,"dodges":0,"ruptures":0,"dashes":0,"max_combo":0}
	assisted_used=bool(state.settings.assist or state.settings.speed<1)
	player = Player.new()
	player.reset(self)
	player.max_charges=int(custom.get("dashes",2))
	player.charges=player.max_charges
	player.energy=float(custom.get("energy",100))
	player.rupture=float(custom.get("rupture",0))
	if options.has("player_hp"):
		player.max_hp = float(options.player_hp)
		player.hp = player.max_hp
	stage = "intro"
	intro = 2.3
	timer = 0
	elapsed = 0
	music_beat=0
	audio.combat_beat=0
	audio.last_combat_step=-1
	hitstop=0
	ended = false
	paused = false
	clear_bullets()
	shots.clear()
	hazards.clear()
	particles.clear()
	ripples.clear()
	patterns = Patterns.new()
	transition = 0
	attack_index = 0
	slow_radius=0
	slow_time = 0
	force_time = 0
	shrink_time = 0
	shrink_delay = 0
	arena_left = 60
	arena_right = 1220
	combo = 0
	message = ""
	world_events.clear()
	position_history.clear()
	emitters.clear()
	platform_erase=0
	moving_platforms=0
	world_warning=0
	field_time=0
	enemy_time=1
	enemy_time_left=0
	boss_move_time=0
	stun_meter=0
	magnet_time=0
	current_attack=null
	audio.battle = true
	audio.boss = index
	audio.phase = phase
	update_platforms()
	if options.has("tutorial"):
		tutorial=preload("res://scripts/tutorial.gd").new()
		intro=0
		tutorial.setup(self,int(options.tutorial))

func mode_for_phase(p: int) -> int:
	if int(custom.get("movement",0))>0: return int(custom.movement)-1
	if index in [2,10,11,12]: return 0 if p%2==1 else 1
	if index == 8: return 0 if p < 3 else 1
	return int(boss.mode)

func update_platforms(carry_player: bool=false) -> void:
	var previous=platforms.duplicate() if carry_player else []
	platforms.clear()
	if mode == 0:
		if platform_erase>0 and world_warning<=0: return
		var offset = sin(elapsed)*65 if index == 2 or moving_platforms>0 else 0.0
		platforms.append(Rect2(220+offset,490,200,12))
		platforms.append(Rect2(570-offset,400,160,12))
		platforms.append(Rect2(880,490,180,12))
		for i in range(platforms.size()-1,-1,-1):
			if mechanics.erased.has(i): platforms.remove_at(i)
	if carry_player: player.p=preload("res://scripts/platform_motion.gd").carry(player.p,player.grounded,gravity,previous,platforms)

func _physics_process(dt: float) -> void:
	if paused or ended: return
	var before=Time.get_ticks_usec() if profile_enabled else 0
	step(dt*float(state.settings.speed)*float(custom.get("speed",1.0)))
	if profile_enabled: profile_times["step_ms"]=(Time.get_ticks_usec()-before)/1000.0

func step(dt: float) -> void:
	assisted_used=is_assisted()
	if ended: return
	if hitstop>0:
		hitstop=maxf(0,hitstop-dt)
		return
	if intro > 0:
		intro -= dt
		if intro <= 0: stage = "recover"; timer = 0.5
		queue_redraw()
		return
	elapsed += dt
	music_beat+=dt*preload("res://scripts/audio.gd").bpm_for(index,phase)/60.0*4
	audio.combat_beat=music_beat
	camera_offset=camera_offset.lerp((Vector2(640,380)-player.p)*0.04*float(state.settings.camera_motion),minf(1,dt*5))
	var zoom_target=0.94 if state.settings.camera_zoom and (transition>0 or (index in [0,9] and phase==3) or (index in [11,12] and phase>=5)) else 1.0
	view_zoom=lerpf(view_zoom,zoom_target,minf(1,dt*4))
	if float(custom.get("time_limit",0))>0 and elapsed>=float(custom.time_limit): finish(false); return
	if custom.get("alternate",false) and elapsed>=next_alternation:
		queue_world("mode",Vector2(1-mode,0),1.4)
		next_alternation+=10
	position_history.append(player.p)
	if position_history.size()>120: position_history.pop_front()
	var world_first=hazards.size()
	var world_serial=spawn_serial
	update_world(dt)
	mechanics.update(dt,self)
	review_new_hazards()
	director.review_salvo(self,world_serial)
	message_time = maxf(0,message_time-dt)
	shake = maxf(0,shake-30*dt)
	boss_flash = maxf(0,boss_flash-dt)
	slow_time = maxf(0,slow_time-dt)
	force_time = maxf(0,force_time-dt)
	shrink_delay = maxf(0,shrink_delay-dt)
	shrink_time = maxf(0,shrink_time-dt)
	var inset = 180.0 if shrink_time > 0 and shrink_delay <= 0 else float(custom.get("arena",0))*80
	arena_left = move_toward(arena_left,60+inset,100*dt)
	arena_right = move_toward(arena_right,1220-inset,100*dt)
	if tutorial!=null:
		boss_pos=Vector2(940,440)
	elif boss_move_time>0:
		boss_pos=boss_pos.move_toward(boss_move_target,750*dt)
	else:
		boss_pos = Vector2(900+sin(elapsed*0.65)*110,290+sin(elapsed*0.9)*65) if mode == 0 else Vector2(740+sin(elapsed*0.5)*180,300+cos(elapsed*0.7)*85)
		if index==13: boss_pos=Vector2(850+sin(elapsed*1.1)*210,300+cos(elapsed*1.3)*100)
		if index==9 and phase<3: boss_pos=core_position(0 if eclipse_hp[0]>0 else 1)
	if not mechanics.forms.is_empty():
		for form in mechanics.forms:
			if form.hp>0: boss_pos=form.p; break
	update_platforms(true)
	player.update(dt,self)
	if ended: return
	if tutorial!=null:
		tutorial.update(dt,self)
		update_projectiles(dt)
		update_fx(dt)
		queue_redraw()
		return
	if transition > 0:
		transition -= dt
		if transition <= 0:
			mode = mode_for_phase(phase)
			gravity = (-1 if index == 2 and phase == 3 else 1)*(-1 if custom.get("inverted_gravity",false) else 1)
			player.p = Vector2(clampf(player.p.x,160,1120),360)
			player.v = Vector2.ZERO
			player.jumps = 0
			player.dash_time = 0
			player.invulnerable = 1.2
			if "hybrid" in state.profile().upgrades: player.charges=mini(player.max_charges,player.charges+1)
			if "phase_heal" in state.profile().upgrades: player.hp=minf(player.max_hp,player.hp+5)
			attack_index=0
			stage = "recover"
			timer = 1.0
			update_platforms()
	else:
		var before=Time.get_ticks_usec() if profile_enabled else 0
		update_director(dt)
		if profile_enabled: profile_times["director_ms"]=(Time.get_ticks_usec()-before)/1000.0
		before=Time.get_ticks_usec() if profile_enabled else 0
		update_projectiles(dt)
		if profile_enabled: profile_times["projectiles_ms"]=(Time.get_ticks_usec()-before)/1000.0
		if not ended: update_hazards(dt)
	update_fx(dt)
	max_bullets_seen = maxi(max_bullets_seen,bullets.size())
	queue_redraw()

func update_director(dt: float) -> void:
	timer -= dt*(float(custom.get("frequency",1.0)) if stage=="recover" else 1.0)
	if stage == "attack":
		var first=hazards.size()
		var serial=spawn_serial
		patterns.update(dt,self)
		review_new_hazards()
		director.review_salvo(self,serial)
	if timer > 0: return
	match stage:
		"recover":
			var choices=Library.for_phase(index,phase)
			var enabled=choices.filter(func(a): return a.identifier not in custom.get("disabled_attacks",[]))
			choices=enabled
			current_attack=null
			if not fixed_pattern.is_empty():
				if fixed_pattern not in custom.get("disabled_attacks",[]): current_attack=Library.find_attack(index,fixed_pattern)
			else: current_attack=director.choose(self,choices)
			if current_attack==null:
				attack_label="SEM ATAQUES HABILITADOS · PRATIQUE LIVREMENTE"
				timer=0.5
				return
			attack_index += 1
			patterns.prepare(self,current_attack if current_attack!=null else fixed_pattern)
			stage = "warning"
			timer = maxf(Balance.minimum_attack_warning,(current_attack.warning if current_attack!=null else 1.0)+(0.3 if state.difficulty==0 else 0.0)-state.difficulty*0.04)
		"warning":
			patterns.start(self)
			if custom.get("extra_patterns",false): patterns.radial(self,boss_pos,8,130,elapsed)
			stage = "attack"
			timer = current_attack.duration if current_attack!=null else 3.0
		_:
			stage = "recover"
			timer = maxf(Balance.minimum_attack_warning,(current_attack.recovery if current_attack!=null else 1.1)+(0.3 if state.difficulty==0 else 0.0)-state.difficulty*0.05)
			attack_label = "JANELA DE CONTRA-ATAQUE"

func review_new_hazards() -> void:
	for first in hazards.size():
		if not hazards[first].get("reviewed",false):
			director.review(self,first)
			break
	for hazard in hazards: hazard["reviewed"]=true

func add_bullet(pos: Vector2, velocity: Vector2, kind: String = "circle", parry: bool = false, radius: float = 7) -> Dictionary:
	if bullets.size() >= Balance.projectile_limit: return {}
	var s=pool.acquire(pos,velocity*attack_speed,kind,parry,radius)
	spawn_serial+=1
	s["spawn_id"]=spawn_serial
	if pos.distance_to(player.p)<radius+55: s.delay=Balance.close_spawn_warning
	bullets.append(s)
	return s

func clear_bullets() -> void:
	for bullet in bullets: mechanics.remember(bullet)
	pool.clear(bullets)

func add_shot(pos: Vector2, velocity: Vector2, damage: float, weapon: int, radius: float=-1, credit: Dictionary={}) -> void:
	if shots.size() >= 300: return
	if credit.is_empty():
		credit={"hit":false}
		stats.shots+=1
		var category="special" if weapon==12 else "projectile"
		credit["category"]=category
		stats[category+"_shots"]=stats.get(category+"_shots",0)+1
	shots.append({"credit":credit,"p":pos,"v":velocity,"damage":damage,"weapon":weapon,"age":0.0,"hit_time":0.0,"bounces":0,"counted":false,"r":radius if radius>0 else (12.0 if weapon in [6,12] else 4.0)})

static func distance_segment(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))

func update_projectiles(dt: float) -> void:
	var split_queue: Array = []
	for i in range(shots.size()-1,-1,-1):
		var s = shots[i]
		s.age += dt
		s.hit_time = maxf(0,s.hit_time-dt)
		var old: Vector2 = s.p
		if s.weapon == 9 and s.age<0.6:
			s.p=player.p+Vector2.from_angle(s.age*10)*45
			s.v=player.aim*620
		if s.weapon == 10: s.v = s.v.normalized()*minf(1300,s.v.length()+dt*1300)
		if not (s.weapon==9 and s.age<0.6): s.p += s.v*dt
		var remove = s.age > (0.65 if s.weapon == 4 else 3.0)
		if s.weapon == 11 and s.age >= 0.35:
			for j in 3: split_queue.append([s.p,s.v.rotated((j-1)*0.24),s.damage,0,s.credit])
			remove = true
		if s.p.x < 65 or s.p.x > 1215 or s.p.y < 140 or s.p.y > 620:
			if s.weapon == 5 and s.bounces < 2:
				if s.p.x<65 or s.p.x>1215: s.v.x *= -1
				if s.p.y<140 or s.p.y>620: s.v.y *= -1
				s.p = Vector2(clampf(s.p.x,65,1215),clampf(s.p.y,140,620))
				s.bounces += 1
			else: remove = true
		if mechanics.intercept(self,s,old):
			shots.remove_at(i)
			continue
		var core=hit_core(old,s.p,s.r)
		if s.hit_time <= 0 and core>=0 and transition <= 0:
			if not s.counted:
				if s.credit.get("ignored",false):
					var category="passive_hits" if s.credit.get("passive",false) else "reflected_hits"
					stats[category]=stats.get(category,0)+1
				elif not s.credit.hit:
					stats.hits += 1
					var category=s.credit.get("category","projectile")
					stats[category+"_hits"]=stats.get(category+"_hits",0)+1
					s.credit.hit=true
				s.counted=true
			last_hit_reflected=s.get("reflected",false)
			damage_boss(s.damage,core)
			if ended or transition > 0: return
			combo = mini(999,combo+1)
			stats.max_combo = maxi(stats.max_combo,combo)
			player.rupture = minf(100,player.rupture+0.55)
			if s.weapon == 8: s.hit_time = 0.15
			else: remove = true
		if remove: shots.remove_at(i)
		if ended or transition > 0: return
	for s in split_queue: add_shot(s[0],s[1],s[2],s[3],-1,s[4])
	var children: Array = []
	var child_serial=spawn_serial
	var linear_world=slow_time<=0 and enemy_time==1 and magnet_time<=0
	var player_position: Vector2=player.p
	for i in range(bullets.size()-1,-1,-1):
		var s: Dictionary = bullets[i]
		var old: Vector2=s.p
		if linear_world and (s.kind=="circle" or s.kind=="triangle" or s.kind=="square") and not s.get("mirror",false) and not s.has("replay") and not s.has("rewind"):
			# Identical constant-velocity step without repeated world-property lookups.
			s.age+=dt
			s.life-=dt
			if s.age>=s.delay:
				var velocity: Vector2=s.v
				s.p=old+velocity*dt
		else:
			preload("res://scripts/projectile_motion.gd").advance(s,dt,self,children)
		var position: Vector2=s.p
		if index==4 and not s.has("rewind") and not s.has("replay"):
			if not s.has("path"): s["path"]=[]
			s["path_clock"]=s.get("path_clock",0.0)+dt
			while s.path_clock>=1.0/60:
				s.path_clock-=1.0/60
				s.path.append(old.lerp(s.p,clampf(1-s.path_clock/dt,0,1)))
				if s.path.size()>120: s.path.pop_front()
		# A segment shorter than 40px with both endpoints beyond 200px cannot enter
		# the 120px training/dodge neighborhood. Never skip long or reflected sweeps.
		var far=s.r<=100 and player_position.distance_squared_to(old)>40000 and player_position.distance_squared_to(position)>40000 and old.distance_squared_to(position)<1600
		var remove = s.life<=0 or position.x<20 or position.x>1260 or position.y<100 or position.y>660
		# Motion, child births and TEMPO history are already updated. Outside the
		# interaction radius, no hit/parry/graze can occur; keep pending dodge awards.
		if far and not remove and not s.near: continue
		var dist = 200.0 if far else distance_segment(player.p,old,s.p)
		s.closest=minf(s.get("closest",9999.0),dist)
		var armed=s.get("harmful",true) and s.age>=s.delay and s.get("rewind_warning",0)<=0 and s.get("replay_warning",0)<=0
		if armed and s.parry and player.parry_time>0 and dist<38+s.r:
			add_shot(s.p,(boss_pos-s.p).normalized()*800,30,12,-1,{"ignored":true})
			if not shots.is_empty(): shots[-1]["reflected"]=true
			player.energy = minf(100,player.energy+(23 if 14 in state.profile().passives else 15))
			player.rupture = minf(100,player.rupture+20)
			stats.parries += 1
			player.parry_success=true
			stats.parry_streak=stats.get("parry_streak",0)+1
			stats.max_parry_streak=maxi(stats.get("max_parry_streak",0),stats.parry_streak)
			stun_meter+=1
			if stun_meter>=3 and transition<=0:
				stage="stunned"
				timer=1.3
				stun_meter=0
				attack_label="ATORDOADO · CONTRA-ATAQUE"
			combo = mini(999,combo+5)
			stats.max_combo=maxi(stats.max_combo,combo)
			burst(s.p,Data.GOLD,18)
			message = "PARRY +20"
			message_time = 0.8
			audio.cue("parry")
			if "armor" in state.profile().upgrades: player.invulnerable=maxf(player.invulnerable,0.2)
			hitstop=Balance.parry_hitstop
			remove = true
		elif armed and dist < 7+s.r:
			s["touched"]=true
			player.hit(s.damage,self)
			if player.dash_time<=0: remove = true
		if armed and player.dash_time>0 and player.invulnerable>0 and dist<35 and not s.awarded:
			s.near = true
		if s.near and not s.awarded and dist>42 and dist>s.prev_dist:
			s.awarded = true
			player.rupture = minf(100,player.rupture+(12 if 15 in state.profile().passives else 8))
			player.energy = minf(100,player.energy+4)
			stats.dodges += 1
			combo=mini(999,combo+3)
			stats.max_combo=maxi(stats.max_combo,combo)
			stats.dodge_streak=stats.get("dodge_streak",0)+1
			stats.max_dodge_streak=maxi(stats.get("max_dodge_streak",0),stats.dodge_streak)
			message = "PERFECT +8"
			message_time = 0.7
			ripple(player.p,Data.CYAN,65)
			audio.cue("perfect")
		s.prev_dist = dist
		if remove:
			if s.get("harmful",true) and not s.get("touched",false) and not s.awarded and s.closest<120 and s.closest>7+s.r: stats.avoided=stats.get("avoided",0)+1
			if index==4: mechanics.remember(s)
			pool.release(s)
			bullets.remove_at(i)
		if ended: return
	for child in children:
		var s=add_bullet(child[0],child[1],child[2],child[2]=="triangle",6)
		if not s.is_empty():
			s.depth=child[3]
			if child.size()>4: s.merge(child[4],true)
			if child[1]==Vector2.ZERO: s.life=1.0

	director.review_salvo(self,child_serial)

func laser(a: Vector2, b: Vector2, warning: float, life: float, width: float) -> void:
	audio.cue("laser")
	hazards.append({"kind":"laser","p":a,"end":b,"warn":warning,"life":life,"r":width,"active":false})

func zone(p: Vector2, radius: float, warning: float, life: float) -> void:
	hazards.append({"kind":"zone","p":p,"warn":warning,"life":life,"r":radius,"active":false})

func update_hazards(dt: float) -> void:
	for i in range(hazards.size()-1,-1,-1):
		var h = hazards[i]
		if h.warn > 0:
			h.warn -= dt
			continue
		h.active = true
		h.life -= dt
		if h.has("grow"): h.r=minf(220,h.r+h.grow*dt)
		if h.has("swing"):
			h.age+=dt
			h.end=h.p+h.base.rotated(sin(h.age*2)*h.swing)
		var collides = false
		if h.get("moving_platform",false):
			h.rect.position.x=220+sin(elapsed)*65
			h.p=h.rect.position
		if h.kind == "laser": collides = distance_segment(player.p,h.p,h.end)<h.r/2+7
		elif h.kind == "rect": collides=h.rect.grow(7).has_point(player.p)
		elif h.kind == "zone": collides = player.p.distance_to(h.p)<h.r+7
		elif h.kind == "void":
			h.age+=dt
			h.p=h.origin+Vector2(sin(h.age*0.7)*65,0)
			collides=player.p.distance_to(h.p)>h.r-7
		else:
			var old: Vector2 = h.p
			h.p += h.v*dt
			collides = distance_segment(player.p,old,h.p)<h.r+7
		if h.kind=="laser" and h.has("omega"):
			h.end=h.p+(h.end-h.p).rotated(h.omega*dt)
		if collides and h.get("harmful",true): player.hit(float(h.get("damage",20)),self)
		if h.life<=0 or h.p.x<20 or h.p.y>670: hazards.remove_at(i)
		if ended: return

func damage_boss(amount: float, core: int = -1) -> void:
	if ended or transition>0 or intro>0: return
	if index==13 and mechanics.parry_window>0 and stage!="stunned":
		return
	if stage=="stunned": amount*=1.2
	amount*=float(custom.get("damage",1.0))
	mechanics.sync_forms(self)
	if not mechanics.forms.is_empty():
		if core<0:
			for i in mechanics.forms.size():
				if mechanics.forms[i].hp>0: core=i; break
		if core<0 or core>=mechanics.forms.size(): return
		amount=minf(amount,mechanics.forms[core].hp)
		mechanics.forms[core].hp=maxf(0,mechanics.forms[core].hp-amount)
	if index==9 and phase<3:
		if core<0: core=0 if eclipse_hp[0]>0 else 1
		amount=minf(amount,eclipse_hp[core])
		eclipse_hp[core]=maxf(0,eclipse_hp[core]-amount)
	amount=minf(amount,boss_hp)
	boss_hp = maxf(0,boss_hp-amount)
	if boss_hp<0.000001: boss_hp=0
	stats.dealt += amount
	audio.cue("boss_hit")
	if boss_flash<=0: burst(boss_pos,Color(boss.color),4)
	if state.settings.get("damage_numbers",true): damage_numbers.append({"p":boss_pos,"amount":amount,"life":0.8})
	boss_flash = 0.06
	if boss_hp<=0:
		if custom.get("repeat",false):
			phase=int(custom.get("phase",1))
			mode=mode_for_phase(phase)
			gravity=(-1 if index==2 and phase==3 else 1)*(-1 if custom.get("inverted_gravity",false) else 1)
			attack_index=0
			world_events.clear()
			emitters.clear()
			shots.clear()
			mechanics=preload("res://scripts/boss_mechanics.gd").new()
			patterns=Patterns.new()
			current_attack=null
			transition=0
			force_time=0
			shrink_time=0
			shrink_delay=0
			field_time=0
			slow_time=0
			platform_erase=0
			moving_platforms=0
			enemy_time=1
			enemy_time_left=0
			boss_move_time=0
			world_warning=0
			stun_meter=0
			player.invulnerable=maxf(player.invulnerable,1.5)
			update_platforms()
			audio.phase=phase
			boss_hp=boss_max*Library.starting_fraction(index,phase)
			eclipse_hp=[boss_hp/2,boss_hp/2]
			clear_bullets()
			hazards.clear()
			stage="recover"
			timer=1
			stats.cycles=stats.get("cycles",0)+1
			return
		if custom.get("endless",false):
			boss_hp=boss_max
			return
		finish(true)
		return
	var next = Library.phase_at(index,boss_hp/boss_max)
	if next > phase and not custom.get("lock_phase",false):
		phase = next
		mechanics.sync_forms(self)
		transition = 1.8
		stage = "transition"
		clear_bullets()
		hazards.clear()
		shots.clear()
		force_time = 0
		shrink_time = 0
		world_events.clear()
		emitters.clear()
		field_time=0
		platform_erase=0
		enemy_time=1
		enemy_time_left=0
		player.invulnerable = 2.5
		player.dash_time = 0
		player.parry_time = 0
		player.charge_active = false
		player.energy = minf(100,player.energy+20)
		audio.phase = phase
		audio.cue("phase")
		ripple(boss_pos,Color(boss.color),220)

func interrupt_by_rupture() -> void:
	# Final choreographies and phase transitions retain their structural sequence.
	if ended or transition>0 or stage!="attack": return
	if current_attack!=null and current_attack.display_name in ["THE IMPOSSIBLE","TRUE IMPOSSIBLE"]: return
	stage="recover"
	timer=0.65
	attack_label="RUPTURA · ATAQUE INTERROMPIDO"
	stats["interruptions"]=stats.get("interruptions",0)+1

func finish(won: bool) -> void:
	if ended: return
	ended = true
	stage = "victory" if won else "defeat"
	audio.battle = false
	audio.cue("win" if won else "lose")
	burst(boss_pos if won else player.p,Data.CYAN if won else Data.PINK,80)
	completed.emit(won)

func burst(p: Vector2, color: Color, count: int) -> void:
	var factor = float(state.settings.particles)*float(state.settings.explosion_fx if count>=30 else state.settings.impact_fx)
	for i in int(count*factor):
		if particles.size() >= int(Balance.particle_limit*float(state.settings.decorations)): break
		var angle = randf()*TAU
		particles.append({"p":p,"v":Vector2.from_angle(angle)*randf_range(50,240),"life":randf_range(0.2,0.7),"color":color})
func ripple(p: Vector2, c: Color, r: float) -> void:
	ripples.append({"p":p,"color":c,"r":r,"age":0.0})
func update_fx(dt: float) -> void:
	world_transition_fx=maxf(0,world_transition_fx-dt)
	for i in range(damage_numbers.size()-1,-1,-1):
		damage_numbers[i].life-=dt
		damage_numbers[i].p.y-=dt*35
		if damage_numbers[i].life<=0: damage_numbers.remove_at(i)
	for i in range(particles.size()-1,-1,-1):
		var fx = particles[i]
		fx.p += fx.v*dt
		fx.life -= dt
		if fx.life<=0: particles.remove_at(i)
	for i in range(ripples.size()-1,-1,-1):
		ripples[i].age += dt
		if ripples[i].age>0.7: ripples.remove_at(i)

func rect_zone(rect: Rect2, warning: float, life: float) -> void:
	hazards.append({"kind":"rect","rect":rect,"p":rect.position,"warn":warning,"life":life,"r":0.0,"active":false})

func queue_world(kind: String, value: Vector2, warning: float) -> void:
	world_events.append({"kind":kind,"value":value,"wait":warning})
	message={"mode":"TRANSFORMAÇÃO HÍBRIDA","gravity":"GRAVIDADE VAI MUDAR","teleport":"TELEPORTE MARCADO","dash":"NEX PRIME · AVANÇO"}.get(kind,"ALTERAÇÃO DA ARENA")
	message_time=warning

func update_world(dt: float) -> void:
	for field in ["platform_erase","moving_platforms","world_warning","field_time","enemy_time_left","boss_move_time","magnet_time"]:
		set(field,maxf(0,float(get(field))-dt))
	if enemy_time_left<=0: enemy_time=1
	if field_time>0 and world_warning<=0:
		player.p+=(field_center-player.p).normalized()*75*dt
	for i in range(emitters.size()-1,-1,-1):
		emitters[i].life-=dt
		if emitters[i].life<=0: emitters.remove_at(i)
	for i in range(world_events.size()-1,-1,-1):
		var e=world_events[i]
		e.wait-=dt
		if e.wait>0: continue
		match e.kind:
			"erase": mechanics.erased[int(e.value.x)]=e.value.y
			"mode":
				world_transition_kind="mode"
				world_transition_fx=0.7
				mode=int(e.value.x)
				player.p.y=clampf(player.p.y,190,570)
				player.v=Vector2.ZERO
				player.invulnerable=maxf(player.invulnerable,0.8)
				clear_bullets()
				hazards.clear()
			"gravity":
				world_transition_kind="gravity"
				world_transition_fx=0.7
				gravity=e.value.y
				player.v.y=0
				player.invulnerable=maxf(player.invulnerable,0.6)
			"teleport":
				boss_pos=e.value
				boss_move_target=e.value
				boss_move_time=1.5
			"dash":
				boss_move_target=e.value
				boss_move_time=0.8
		world_events.remove_at(i)
	if index==13 and boss_move_time>0 and boss_pos.distance_to(player.p)<42: player.hit(18,self)

func core_position(core: int) -> Vector2:
	return Vector2(400+core*480,290+sin(elapsed*0.7+core*PI)*50)

func hit_core(a: Vector2,z: Vector2,radius: float) -> int:
	if not mechanics.forms.is_empty():
		for i in mechanics.forms.size():
			var form=mechanics.forms[i]
			if form.hp>0 and distance_segment(form.p,a,z)<form.radius+radius: return i
		return -1
	if index==9 and phase<3:
		for i in 2:
			if eclipse_hp[i]>0 and distance_segment(core_position(i),a,z)<52+radius: return i
		return -1
	var boss_radius=80 if (index in [0,9] and phase==3) or (index in [11,12] and phase>=5) else 52
	return 0 if distance_segment(boss_pos,a,z)<boss_radius+radius else -1

func world_to_screen(p: Vector2) -> Vector2:
	return p*view_zoom+Vector2(640,380)*(1-view_zoom)+camera_offset

func screen_to_world(p: Vector2) -> Vector2:
	return (p-Vector2(640,380)*(1-view_zoom)-camera_offset)/view_zoom

func is_assisted() -> bool:
	return assisted_used or bool(state.settings.assist or state.settings.speed<1)
