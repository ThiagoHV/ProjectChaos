extends RefCounted
const Balance=preload("res://resources/combat_balance.tres")
const Data = preload("res://scripts/data.gd")
var p = Vector2(300,570)
var v = Vector2.ZERO
var aim = Vector2.RIGHT
var hp = 100.0
var max_hp = 100.0
var base_max_hp=100.0
var energy = 100.0
var rupture = 0.0
var charges = 2
var max_charges=2
var dash_time = 0.0
var dash_reload = 0.0
var invulnerable = 0.0
var parry_time = 0.0
var parry_reload = 0.0
var fire_reload = 0.0
var special_reload = 0.0
var coyote = 0.0
var jump_buffer = 0.0
var jumps = 0
var grounded = false
var trail: Array = []
var charge = 0.0
var charge_active = false
var beam_time=0.0
var beam_length=950.0
var regen_timer=0.0
var healed=0.0
var shield_ready=true
var emergency_used=false
var parry_success=false
var parry_miss_time=0.0
var air_jump_time=0.0
var fire_toggled=false
var rupture_fx=0.0

func reset(b) -> void:
	p = Vector2(300,570) if b.mode == 0 else Vector2(350,450)
	v = Vector2.ZERO
	max_hp = float(Data.DIFFICULTIES[b.state.difficulty].hp)
	if 0 in b.state.profile().passives: max_hp += 20
	if 2 in b.state.profile().passives: max_hp -= 10
	if "vital" in b.state.profile().upgrades: max_hp += 15
	max_hp = maxf(max_hp,1)
	if b.state.difficulty==5: max_hp=1
	base_max_hp=max_hp
	hp = max_hp
	energy = 100
	rupture = 0
	charges = 2
	invulnerable = 1.5
	trail.clear()

func update(dt: float, b) -> void:
	var input = b.input
	var move: Vector2 = input.movement(b.state.settings.move_deadzone,b.state.settings)
	if b.mechanics.invert_time>0 and b.mechanics.invert_warning<=0: move.x*=-1
	var passives=b.state.profile().passives
	var upgrades=b.state.profile().upgrades
	beam_time=maxf(0,beam_time-dt)
	rupture_fx=maxf(0,rupture_fx-dt)
	if 8 in passives and healed<12:
		regen_timer+=dt
		if regen_timer>=10:
			var heal=minf(minf(2,12-healed),max_hp-hp)
			hp+=heal
			healed+=heal
			regen_timer=0
	var speed = Balance.arena_speed if b.mode == 1 else Balance.platform_speed
	if 1 in b.state.profile().passives: speed *= 1.12
	invulnerable = maxf(0,invulnerable-dt)
	dash_time = maxf(0,dash_time-dt)
	parry_miss_time=maxf(0,parry_miss_time-dt)
	air_jump_time=maxf(0,air_jump_time-dt)
	if parry_time>0 and parry_time<=dt and not parry_success:
		b.stats.parry_streak=0
		parry_miss_time=0.35
		b.audio.cue("parry_miss")
	parry_time = maxf(0,parry_time-dt)
	parry_reload = maxf(0,parry_reload-dt)
	fire_reload = maxf(0,fire_reload-dt)
	special_reload = maxf(0,special_reload-dt)
	energy = minf(100,energy+dt*(Balance.improved_energy_regeneration if 6 in passives else Balance.energy_regeneration))
	if charges < max_charges:
		dash_reload += dt
		if dash_reload >= (Balance.upgraded_dash_recharge if "dash" in b.state.profile().upgrades else Balance.dash_recharge)*(1.75 if b.custom.get("slow_dash",false) else 1.0):
			charges += 1
			dash_reload = 0
	if b.state.settings.assist:
		aim = (b.boss_pos-p).normalized()
	elif b.input.profile_mode(b.state.settings)==1:
		var direction: Vector2=b.input.aim_direction()
		if direction.length()>0: aim=direction.normalized()
	elif (b.pad_active or b.input.profile_mode(b.state.settings)==3) and not Input.get_connected_joypads().is_empty():
		var id = Input.get_connected_joypads()[0]
		var stick = Vector2(Input.get_joy_axis(id,int(b.state.settings.aim_x_axis)),Input.get_joy_axis(id,int(b.state.settings.aim_y_axis)))
		if b.state.settings.invert_x: stick.x*=-1
		if b.state.settings.invert_y: stick.y*=-1
		if stick.length() > b.state.settings.aim_deadzone:
			aim=Vector2.from_angle(lerp_angle(aim.angle(),stick.angle(),clampf(dt*35*b.state.settings.aim_response,0,1)))
	else:
		var offset: Vector2 = b.screen_to_world(b.get_global_mouse_position())-p
		if offset.length() > 5: aim = offset.normalized()
	if input.pressed("jump"): jump_buffer = Balance.jump_buffer
	else: jump_buffer = maxf(0,jump_buffer-dt)
	if grounded: coyote = Balance.coyote_time
	else: coyote = maxf(0,coyote-dt)
	if input.pressed("dash") and charges > 0:
		charges -= 1
		dash_time = Balance.upgraded_dash_duration if "dash_length" in upgrades else Balance.dash_duration
		invulnerable = maxf(invulnerable,Balance.improved_dash_invulnerability if 4 in passives else Balance.dash_invulnerability)
		v = (move.normalized() if move.length()>0.1 and not b.state.settings.dash_aim else aim)*Balance.dash_speed
		b.stats.dashes += 1
		b.audio.cue("dash")
		input.rumble(0.2,0.08,b.state.settings.vibration)
	if input.pressed("parry") and parry_reload <= 0 and not b.custom.get("no_parry",false):
		parry_success=false
		parry_time = Balance.improved_parry_window if 3 in b.state.profile().passives else Balance.parry_window
		parry_reload = Balance.parry_recharge
		b.burst(p,Data.GOLD,8)
	if input.pressed("rupture") and rupture >= 100 and b.transition <= 0 and not b.custom.get("no_rupture",false):
		rupture = 0
		b.clear_bullets()
		b.last_hit_reflected=false
		b.stats.ruptures += 1
		b.damage_boss(Balance.improved_rupture_damage if 13 in passives else Balance.rupture_damage)
		b.interrupt_by_rupture()
		rupture_fx=0.65
		invulnerable = maxf(invulnerable,Balance.rupture_invulnerability)
		input.rumble(0.8,0.3,b.state.settings.vibration)
		b.burst(p,Data.PURPLE,70)
		b.ripple(p,Data.PURPLE,500)
		b.audio.cue("rupture")
		b.shake = 12
	if dash_time <= 0:
		if b.mode == 1:
			v = v.move_toward(move*speed,Balance.acceleration*dt)
		else:
			v.x = move_toward(v.x,move.x*speed,(Balance.acceleration if move.x != 0 else Balance.friction)*dt*(1.25 if "air" in upgrades and not grounded else 1.0))
			v.y += Balance.gravity*dt*b.gravity*float(b.custom.get("gravity_scale",1.0))
			var can_jump = coyote > 0 or ("jump" in b.state.profile().upgrades and jumps < 2)
			if jump_buffer > 0 and can_jump:
				v.y = -Balance.jump_speed*b.gravity
				jumps += 1
				if jumps==2:
					air_jump_time=0.3
					b.audio.cue("double_jump")
				jump_buffer = 0
				coyote = 0
				grounded = false
				b.audio.cue("jump")
				b.burst(p,Data.CYAN,6)
			if not input.down("jump") and v.y*b.gravity < -Balance.jump_cut_speed: v.y = -Balance.jump_cut_speed*b.gravity
	var old = p
	p += v*dt
	if b.force_time > 0: p.x += b.force_dir*90*dt
	grounded = false
	if b.mode == 0:
		if b.gravity > 0:
			if p.y >= 607:
				p.y = 607
				v.y = 0
				grounded = true
			for platform in b.platforms:
				if v.y >= 0 and old.y+12 <= platform.position.y+4 and p.y+12 >= platform.position.y and p.x>platform.position.x-8 and p.x<platform.end.x+8:
					p.y = platform.position.y-12
					v.y = 0
					grounded = true
		else:
			if p.y <= 153:
				p.y = 153
				v.y = 0
				grounded = true
			for platform in b.platforms:
				if v.y<=0 and old.y-12>=platform.end.y-4 and p.y-12<=platform.end.y and p.x>platform.position.x-8 and p.x<platform.end.x+8:
					p.y=platform.end.y+12
					v.y=0
					grounded=true
	if grounded and jumps>0 and "recovery" in upgrades: dash_reload+=0.15
	if grounded: jumps = 0
	b.stats.distance=b.stats.get("distance",0.0)+old.distance_to(p)
	if old.distance_to(p)>0.2 and (grounded or b.mode==1): b.audio.cue("move")
	p.x = clampf(p.x,b.arena_left+12,b.arena_right-12)
	p.y = clampf(p.y,153,607)
	if b.state.settings.toggle_fire and input.pressed("fire"): fire_toggled=not fire_toggled
	if (fire_toggled if b.state.settings.toggle_fire else input.down("fire")) and fire_reload <= 0: fire(b)
	# Segurar especial carrega; soltar dispara o especial equipado.
	if input.down("special") and special_reload <= 0:
		charge_active = true
		charge = minf(1.0,charge+dt)
	elif charge_active:
		special(b)
		charge = 0
		charge_active = false
	trail.push_front(p)
	if trail.size() > 14: trail.pop_back()

func fire(b) -> void:
	var index = int(b.state.profile().weapon)
	var w = Data.WEAPONS[index]
	fire_reload = w.rate * (0.9 if "attack" in b.state.profile().upgrades else 1.0)
	var dmg: float = w.damage*(1.15 if 2 in b.state.profile().passives else 1.0)
	if "combo_power" in b.state.profile().upgrades and b.combo>=25: dmg*=1.1
	if index==3:
		b.audio.cue("laser")
		beam_time=0.12
		beam_length=950.0
		b.stats.shots+=1
		b.stats.laser_shots=b.stats.get("laser_shots",0)+1
		var core=b.hit_core(p,p+aim*950,3)
		if b.transition<=0 and b.intro<=0 and core>=0:
			b.stats.hits+=1
			b.stats.laser_hits=b.stats.get("laser_hits",0)+1
			b.last_hit_reflected=false
			b.damage_boss(dmg,core)
			b.combo=mini(999,b.combo+1)
			b.stats.max_combo=maxi(b.stats.max_combo,b.combo)
			rupture=minf(100,rupture+0.55)
		return
	var n=int(w.count)+(2 if index==4 and 10 in b.state.profile().passives else 0)
	for j in n:
		var spread=w.spread*(0.6 if 7 in b.state.profile().passives else 1.0)*(0.85 if "precision" in b.state.profile().upgrades else 1.0)
		var angle = (j-(float(n)-1)/2)*spread
		if index == 7: angle = sin(b.elapsed*97)*0.06
		var origin: Vector2 = p+aim*20
		if index == 1: origin += aim.orthogonal()*(j*12-6)
		b.add_shot(origin,aim.rotated(angle)*w.speed,dmg,index)
	b.audio.weapon_shot(index)

func special(b) -> void:
	b.last_hit_reflected=false
	var which = int(b.state.profile().special)
	var cost: float = Balance.get("special_costs")[which]
	if 11 in b.state.profile().passives: cost*=0.8
	if "energy_cost" in b.state.profile().upgrades: cost*=0.9
	if energy < cost: return
	energy -= cost
	special_reload = Balance.special_recharge
	var first_shot=b.shots.size()
	var mult=1.15 if "special_damage" in b.state.profile().upgrades else 1.0
	if which!=0: mult*=1.0+charge*0.5
	match which:
		0: b.add_shot(p,aim*700,65+charge*(55 if "charge" in b.state.profile().upgrades else 35),12,12+8*charge)
		1: b.slow_time = 3+charge*1.5; b.slow_center=p; b.slow_radius=230+charge*70
		2: invulnerable = maxf(invulnerable,1.6+charge*0.8)
		3:
			for i in 16: b.add_shot(p,Vector2.from_angle(i*TAU/16)*700,14,12)
		4:
			v=aim*1000
			dash_time=0.2
			invulnerable=maxf(invulnerable,0.2)
			var core=b.hit_core(p,p+aim*230,12)
			record_special_ray(b,core>=0 and b.transition<=0 and b.intro<=0)
			if core>=0: b.damage_boss(60*mult,core)
		5:
			beam_time=0.55
			beam_length=1200.0
			var core=b.hit_core(p,p+aim*1200,12)
			record_special_ray(b,core>=0 and b.transition<=0 and b.intro<=0)
			if core>=0: b.damage_boss(90*mult,core)
		6: b.magnet_time=3+charge*1.5
		7:
			for i in 15: b.add_shot(p,aim.rotated((i-7)*0.065)*720,9,12)
	for i in range(first_shot,b.shots.size()): b.shots[i].damage*=mult
	b.ripple(p,Data.CYAN,150)
	b.audio.cue("phase")

func record_special_ray(b,hit: bool) -> void:
	b.stats.shots+=1
	b.stats.special_shots=b.stats.get("special_shots",0)+1
	if hit:
		b.stats.hits+=1
		b.stats.special_hits=b.stats.get("special_hits",0)+1

func hit(amount: float, b) -> void:
	if invulnerable > 0 or b.ended or b.transition > 0: return
	if b.training:
		b.stats.training_hits=b.stats.get("training_hits",0)+1
		invulnerable=0.7
		return
	var passives=b.state.profile().passives
	var upgrades=b.state.profile().upgrades
	if 5 in passives and shield_ready and b.state.difficulty!=5:
		shield_ready=false
		invulnerable=0.8
		b.ripple(p,Data.GOLD,70)
		b.audio.cue("shield")
		return
	if b.state.difficulty==5: amount=hp
	elif "armor" in upgrades: amount*=0.9
	if "emergency" in upgrades and not emergency_used and amount>=hp and b.state.difficulty!=5:
		amount=maxf(0,hp-1)
		emergency_used=true
		invulnerable=1.2
	if "defense_energy" in upgrades: energy=minf(100,energy+8)
	if 12 in passives: b.slow_time=maxf(b.slow_time,1); b.slow_radius=0
	if 9 in passives:
		for angle in [-0.15,0.15]: b.add_shot(p,(b.boss_pos-p).normalized().rotated(angle)*750,10,12,-1,{"ignored":true,"passive":true})
	hp = maxf(0,hp-amount)
	invulnerable = maxf(invulnerable,0.7)
	b.stats.damage += amount
	b.stats.hits_taken += 1
	b.stats.parry_streak=0
	b.stats.dodge_streak=0
	b.combo = 0
	b.shake = 8
	b.burst(p,Data.PINK,18)
	b.audio.cue("hit")
	b.input.rumble(0.65,0.18,b.state.settings.vibration)
	if hp <= 0: b.finish(false)
