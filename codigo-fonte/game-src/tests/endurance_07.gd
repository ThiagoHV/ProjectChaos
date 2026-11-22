extends RefCounted
func run(app) -> void:
	app.state.slots=[app.State.fresh(),{},{}]
	app.state.active_slot=0
	app.state.settings=app.State.defaults()
	app.state.settings.assist=true
	app.state.difficulty=1
	app.state.profile().weapon=11
	app.state.profile().weapons=[0,11]
	app.mode="infinite"
	app.wave=1
	app.begin(1)
	var rows=[]
	var checks=0
	var failures=[]
	Input.action_press("chaos_fire")
	for wave in 50:
		var b=app.battle
		b.set_physics_process(false)
		b.training=true
		b.intro=0
		b.stage="recover"
		b.timer=0
		var frames=0
		while not b.ended and frames<36000:
			b.step(1.0/60)
			if b.custom.endless and b.elapsed>=25: b.finish(true)
			frames+=1
		var passed=b.ended and b.stage=="victory"
		checks+=1
		if not passed: failures.append("Onda "+str(wave+1))
		await app.get_tree().process_frame
		rows.append({"wave":wave+1,"boss":b.index,"phase":b.phase,"seconds":b.elapsed,"peak_projectiles":b.max_bullets_seen,"pool_created":b.pool.created,"node_count":Performance.get_monitor(Performance.OBJECT_NODE_COUNT),"memory_bytes":OS.get_static_memory_usage(),"passed":passed})
		if (wave+1)%5==0: print("ENDURANCE ",wave+1," / 50")
		if not passed or wave==49: break
		app.next_wave()
		if (wave+1)%5==0:
			var button=find_button(app.host,"ESTRUTURA")
			checks+=1
			if button==null: failures.append("Escolha de melhoria "+str(wave+1)); break
			button.pressed.emit()
		await app.get_tree().process_frame
	Input.action_release("chaos_fire")
	checks+=2
	if app.state.profile().infinite!=50: failures.append("Recorde de 50 ondas")
	if 43 not in app.state.profile().achievement_ids: failures.append("Conquista de 50 ondas")
	var reloaded=app.State.new()
	reloaded.root_path=app.state.root_path
	reloaded.load_all()
	checks+=1
	if reloaded.profile().infinite!=50 or reloaded.profile().run_records.is_empty(): failures.append("Persistência após 50 ondas")
	var report={"version":"0.10","checks":checks,"failures":failures,"passed":failures.is_empty(),"method":"50 complete waves through the real Infinite/results/upgrade flow. Assisted aiming and invulnerability; validates integration, limits and persistence, not human difficulty. Fixed 60 Hz simulation, accelerated wall-clock execution.","rows":rows}
	var file=FileAccess.open(("res://documentation/" if OS.has_feature("editor") else "user://tests/")+"endurance-0.10.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"\t"))
	file.close()
	print("ENDURANCE_RESULTS ",checks," checks; failures=",failures)
	app.get_tree().quit(0 if failures.is_empty() else 1)

func find_button(node: Node,text: String):
	if node is Button and text in node.text: return node
	for child in node.get_children():
		var found=find_button(child,text)
		if found!=null: return found
	return null
