extends RefCounted
func run(app) -> void:
	app.state.slots=[app.State.fresh(),{},{}]
	app.state.active_slot=0
	app.state.settings=app.State.defaults()
	app.state.settings.assist=true
	var b=app.Battle.new()
	b.state=app.state
	b.audio=app.audio
	b.input=app.input
	app.add_child(b)
	b.set_physics_process(false)
	var rows=[]
	var passed=true
	Input.action_press("chaos_fire")
	for difficulty in 6:
		app.state.difficulty=difficulty
		for boss in 15:
			b.start(boss,{"training":true})
			b.intro=0
			b.stage="recover"
			var frames=0
			while not b.ended and frames<60000:
				b.step(1.0/60)
				frames+=1
			var ok=b.ended and b.boss_hp<=0 and b.phase==b.phase_count
			passed=passed and ok
			rows.append({"boss":boss,"difficulty":difficulty,"seconds":snappedf(b.elapsed,0.1),"peak":b.max_bullets_seen,"passed":ok,"safety_deferred":b.director.deferred_groups,"safety_rejected":b.director.rejected_groups,"salvos_deferred":b.director.salvos_deferred,"salvos_rejected":b.director.salvos_rejected,"prediction_limited":b.director.prediction_limited})
			print("BALANCE ",difficulty," / ",boss," ",rows[-1])
			await app.get_tree().process_frame
	Input.action_release("chaos_fire")
	var file=FileAccess.open(("res://documentation/" if OS.has_feature("editor") else "user://tests/")+"balance-matrix.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"passed":passed,"method":"Stationary assisted firing, invulnerable. Tests completion, not human dodgeability.","rows":rows},"\t"))
	file.close()
	app.get_tree().quit(0 if passed else 1)
