extends RefCounted
const ReplayInput=preload("res://tests/replay_input.gd")
const Secret=preload("res://scripts/secret_patterns.gd")
const TICKS=360
var scenario_attack
var scenario_options: Dictionary={}
var scenario_ticks=TICKS

func setup(app,b,boss: int,phase: int,x: int) -> Dictionary:
	seed(9072026+boss*100+phase*10+x)
	b.input=ReplayInput.new()
	var options={"phase":phase,"lock_phase":true}
	options.merge(scenario_options,true)
	b.start(boss,options)
	b.intro=0
	b.player.invulnerable=0
	b.player.p=Vector2(x,380 if b.mode==1 else 607 if b.gravity>0 else 153)
	b.player.grounded=b.mode==0
	b.stage="recover"
	b.timer=10
	b.patterns.prepare(b,app.Library.for_phase(boss,phase)[0])
	if scenario_attack!=null:
		b.current_attack=scenario_attack
		b.patterns.prepare(b,scenario_attack)
		b.stage="attack"
		b.timer=scenario_attack.duration+1
		return {"generated":0,"retained":0}
	var serial=b.spawn_serial
	Secret.apply(b.patterns,b)
	var count=b.bullets.size()+b.hazards.size()
	b.director.review(b,0)
	b.director.review_salvo(b,serial)
	return {"generated":count,"retained":b.bullets.size()+b.hazards.size()}

func sample_for(b,frame: int,policy: int,target: Vector2) -> Dictionary:
	if frame<9: return {}
	var delta=target-b.player.p
	var direction=delta.normalized() if b.mode==1 else Vector2(signf(delta.x),0)
	if absf(delta.x)<8: direction.x=0
	if absf(delta.y)<8: direction.y=0
	var sample={"x":direction.x,"y":direction.y}
	# A new jump is always a released->held edge; never modify player timers.
	if b.mode==0:
		var wants_jump=policy==1 or (b.player.p.y-target.y)*b.gravity>10
		if policy==8:
			wants_jump=false
			for hazard in b.hazards:
				if hazard.kind!="wave" or absf(hazard.v.x)<1: continue
				var arrival=(b.player.p.x-hazard.p.x)/hazard.v.x+maxf(0,hazard.warn)
				if arrival>0.05 and arrival<0.45 and absf(b.player.p.y-hazard.p.y)<45: wants_jump=true
		sample.jump=(wants_jump and b.player.grounded and not b.input.down("jump")) or b.player.v.y*b.gravity<0
	return sample

func attempt(app,b,boss: int,phase: int,x: int,policy: int,tape: Array=[]) -> Dictionary:
	var initial=setup(app,b,boss,phase,x)
	var inputs=[]
	var positions=[]
	var target=b.player.p
	# Fixed, declared destinations react only after 150ms. No search reads player inputs.
	if policy>=2 and policy<8:
		var destinations=[Vector2(100,600),Vector2(1180,600),Vector2(640,250),Vector2(640,600),Vector2(100,200),Vector2(1180,200)]
		target=destinations[policy-2]
	var pending=target
	var peak=b.bullets.size()+b.hazards.size()
	for frame in scenario_ticks:
		var sample: Dictionary
		if not tape.is_empty(): sample=tape[frame]
		else:
			if policy in [0,8] and frame%18==0:
				b.director.forecast_projectiles(b,1.3)
				var safe=b.director.safe_route(b,0.8)
				if safe!=Vector2.INF: pending=b.director.last_target
			if policy in [0,8] and frame%18==9: target=pending
			sample=sample_for(b,frame,policy,target)
		b.input.advance(sample)
		inputs.append(sample)
		b.step(1.0/60)
		peak=maxi(peak,b.bullets.size()+b.hazards.size())
		positions.append([b.player.p.x,b.player.p.y,b.player.hp])
		if b.ended: break
	return {"boss":boss,"phase":phase,"x":x,"policy":policy,"survived":not b.ended,"damage":b.stats.damage,"initial":initial,"inputs":inputs,"positions":positions,"ticks":positions.size(),"threat_peak":peak,"finite":b.player.p.is_finite(),"hazards_rejected":b.director.rejected_groups,"salvos_rejected":b.director.salvos_rejected}

func run(app) -> void:
	app.state.settings=app.State.defaults()
	app.state.settings.assist=false
	app.state.slots=[app.State.fresh(),{},{}]
	app.state.active_slot=0
	app.state.difficulty=5
	var b=app.Battle.new()
	b.visible=false
	b.state=app.state
	b.audio=app.audio
	app.add_child(b)
	b.set_physics_process(false)
	var rows=[]
	var failures=[]
	var cases=[]
	for boss in 15:
		for phase in range(1,app.Library.phases(boss)+1):
			for x in [160,640,1120]:
				var result=attempt(app,b,boss,phase,x,0)
				var first_survived=result.survived
				if not result.survived:
					failures.append(result.duplicate(true))
					for policy in range(1,8):
						result=attempt(app,b,boss,phase,x,policy)
						if result.survived: break
				var replay=attempt(app,b,boss,phase,x,result.policy,result.inputs)
				var exact=result.positions==replay.positions and result.survived==replay.survived
				cases.append(result.duplicate(true))
				result.erase("inputs")
				result.erase("positions")
				result["first_policy_survived"]=first_survived
				result["replay_exact"]=exact
				rows.append(result)
		await app.get_tree().process_frame
		print("REPLAY_EVASION ",boss," / 14; ",rows.size()," cases")
	var passed=rows.size()==150 and rows.all(func(r): return r.survived and r.finite and r.replay_exact and r.initial.retained>0)
	var root="res://documentation/" if OS.has_feature("editor") else "user://tests/"
	var report={"passed":passed,"survived":rows.filter(func(r): return r.survived).size(),"method":"150 isolated ??? recipes, 6 seconds at 60 Hz, 1 HP, no damage immunity, dash, parry, firing, upgrades or timer writes. Deterministic per-tick input, 150ms initial reaction. Up to eight declared movement policies tried; successful witnesses replayed from reset. This proves only the recorded scenarios, not universal evasion or human balance.","rows":rows}
	for entry in [["evasion-replay.json",report],["evasion-inputs.json",{"format":1,"tick_rate":60,"difficulty":5,"cases":cases,"failed_first_attempts":failures}]]:
		var file=FileAccess.open(root+entry[0],FileAccess.WRITE)
		file.store_string(JSON.stringify(entry[1],"\t"))
	print("REPLAY_EVASION_RESULTS ",report.survived," / 150; passed=",passed)
	b.queue_free()
	app.get_tree().quit(0 if passed else 1)
