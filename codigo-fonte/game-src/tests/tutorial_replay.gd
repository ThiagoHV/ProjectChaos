extends RefCounted
const ReplayInput=preload("res://tests/replay_input.gd")

func command(b,tick: int) -> Dictionary:
	var sample={}
	var step: int=b.tutorial.step
	match step:
		0: sample.x=1
		1: sample.jump=tick%60>=2 and tick%60<40
		2: sample={"x":1,"dash":tick%90==2}
		3,4:
			sample.aim_x=1
			sample.aim_y=-1
			if b.player.p.x<760: sample.x=1
			if step==4 and b.player.p.x>=720: sample.fire=true
		5,6,7:
			if not b.bullets.is_empty():
				var shot: Dictionary=b.bullets[0]
				var distance: float=shot.p.x-b.player.p.x
				if step==5: sample.jump=(distance<110 and distance>0) or not b.player.grounded
				elif step==6: sample.parry=distance<48 and distance>0
				elif distance<90 and distance>0: sample={"x":1,"dash":true}
		8: sample.rupture=tick==2
		9: sample.y=-1
		10:
			if b.mode==1:
				sample.x=1 if b.player.p.x<b.tutorial.marker.x-10 else 0
				sample.y=-1 if b.player.p.y>b.tutorial.marker.y+10 else 0
	return sample

func run(app) -> void:
	var tapes=[]
	var rows=[]
	var passed=true
	for repeat in 2:
		seed(1102026)
		app.state.settings=app.State.defaults()
		app.state.settings.assist=false
		app.state.settings.input_preset=1
		app.state.slots=[app.State.fresh(),{},{}]
		app.state.active_slot=0
		app.state.difficulty=1
		app.mode="training"
		app.begin(0,{"training":true,"tutorial":0,"hp_scale":100,"lock_phase":true})
		var b=app.battle
		b.set_physics_process(false)
		var input=ReplayInput.new()
		b.input=input
		var tape=[]
		var step_tick=0
		var last_step=0
		var completed=[]
		var exact=true
		for tick in 12000:
			if b.ended: break
			var sample: Dictionary=command(b,step_tick) if repeat==0 else (tapes[0][tick].input if tick<tapes[0].size() else {})
			input.advance(sample)
			b.step(1.0/60)
			var observation={"input":sample,"position":[b.player.p.x,b.player.p.y],"step":b.tutorial.step,"hp":b.player.hp}
			tape.append(observation)
			if repeat==1 and (tick>=tapes[0].size() or observation!=tapes[0][tick]): exact=false
			step_tick+=1
			if b.tutorial.step!=last_step:
				completed.append({"exercise":last_step,"ticks":step_tick})
				print("TUTORIAL_REPLAY ",repeat," completed ",last_step," ticks ",step_tick)
				last_step=b.tutorial.step
				step_tick=0
			if step_tick>1800: break
			if tick%120==0: await app.get_tree().process_frame
		var ok=b.tutorial.done and completed.size()==11 and exact
		passed=passed and ok
		rows.append({"repeat":repeat,"passed":ok,"exact":exact,"completed":completed,"last_step":last_step,"ticks":tape.size(),"training_contacts":b.stats.get("training_hits",0),"damage":b.stats.damage,"parries":b.stats.parries,"dodges":b.stats.dodges,"ruptures":b.stats.ruptures})
		tapes.append(tape)
		await app.get_tree().process_frame
		app.clear_battle()
	var prefix="res://documentation/" if OS.has_feature("editor") else "user://tests/"
	var f=FileAccess.open(prefix+"tutorial-replay.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"passed":passed,"method":"Eleven exercises in sequence, normal tutorial protection, no aim assist, keyboard-equivalent digital movement and aiming. No counter, position, HP or timer writes after setup. Second run replays exact input and compares every tick. Automated evidence, not human usability certification.","rows":rows},"\t"))
	f.close()
	f=FileAccess.open(prefix+"tutorial-inputs.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(tapes))
	f.close()
	print("TUTORIAL_REPLAY_RESULT ",passed," ",rows)
	app.get_tree().quit(0 if passed else 1)
