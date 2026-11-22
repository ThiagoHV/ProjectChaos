extends RefCounted
func run(app) -> void:
	app.state.settings=app.State.defaults()
	app.state.settings.assist=false
	app.state.slots=[app.State.fresh(),{},{}]
	app.state.active_slot=0
	var b=app.Battle.new()
	b.visible=false
	b.state=app.state
	b.audio=app.audio
	app.add_child(b)
	b.set_physics_process(false)
	var controller=preload("res://tests/evasion_replay.gd").new()
	var rows=[]
	var cases=[]
	for difficulty in [1,4,5]:
		app.state.difficulty=difficulty
		for boss in 15:
			for attack in app.Library.ATTACKS[boss]:
				if not preload("res://scripts/combination_plans.gd").has_plan(attack.display_name) and attack.display_name not in ["THE IMPOSSIBLE","TRUE IMPOSSIBLE"]: continue
				controller.scenario_attack=attack
				controller.scenario_ticks=ceili(attack.duration*60)
				for x in [160,640,1120]:
					var result=controller.attempt(app,b,boss,attack.phase,x,0)
					var attempts=1
					if not result.survived or result.damage>0:
						for policy in range(1,9):
							var next=controller.attempt(app,b,boss,attack.phase,x,policy)
							attempts+=1
							if next.damage<result.damage or (next.survived and not result.survived): result=next
							if result.survived and result.damage==0: break
					var replay=controller.attempt(app,b,boss,attack.phase,x,result.policy,result.inputs)
					result["replay_exact"]=result.positions==replay.positions
					result["difficulty"]=difficulty
					result["attack"]=attack.identifier
					result["name"]=attack.display_name
					result["attempts"]=attempts
					cases.append(result.duplicate(true))
					result.erase("inputs")
					result.erase("positions")
					rows.append(result)
				print("COMBINATION_REPLAY ",difficulty," / ",attack.display_name," / ",rows.size())
				await app.get_tree().process_frame
	var passed=rows.size()==99 and rows.all(func(r): return r.survived and r.damage==0 and r.finite and r.replay_exact and r.threat_peak>0)
	var report={"passed":passed,"method":"Nine authored combinations plus two final choreographies; Normal, Master and ???; three positions. Full attack duration at 60 Hz; damage enabled; no equipment or firing/dash/parry. Up to nine movement policies (including response to announced ground waves), replayed tick for tick. Normal hybrid-transition protection remains part of the game. Only covered scenarios certified.","without_damage":rows.filter(func(r): return r.survived and r.damage==0).size(),"rows":rows}
	var root="res://documentation/" if OS.has_feature("editor") else "user://tests/"
	for entry in [["combination-replay.json",report],["combination-inputs.json",{"format":1,"tick_rate":60,"cases":cases}]]:
		var file=FileAccess.open(root+entry[0],FileAccess.WRITE)
		file.store_string(JSON.stringify(entry[1],"\t"))
	print("COMBINATION_REPLAY_RESULTS ",report.without_damage," / ",rows.size(),"; passed=",passed)
	b.queue_free()
	app.get_tree().quit(0 if passed else 1)
