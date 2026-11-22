extends RefCounted
## Wall-clock rendered sessions complement accelerated Infinite tests.
func run(app) -> void:
	app.state.settings=app.State.defaults()
	app.state.settings.assist=true
	app.state.slots=[app.State.fresh(),{},{}]
	app.state.active_slot=0
	app.state.difficulty=1
	app.mode="training"
	var rows=[]
	var failures=[]
	var began=Time.get_ticks_msec()
	for cycle in 30:
		var boss=cycle%15
		preload("res://scripts/preferences.gd").preset(app.state.settings,[0,2,4][cycle%3])
		app.state.settings.render_scale=0.5 if cycle%2==0 else 1.0
		app.begin(boss,{"training":true,"phase":app.Library.phases(boss),"lock_phase":true,"hp_scale":100})
		var b=app.battle
		b.intro=0
		b.timer=0
		b.stage="recover"
		Input.action_press("chaos_fire")
		for tick in 360: await app.get_tree().physics_frame
		Input.action_release("chaos_fire")
		app.show_pause()
		var elapsed=b.elapsed
		var bullets=b.bullets.duplicate(true)
		preload("res://scripts/preferences.gd").preset(app.state.settings,4 if cycle%2==0 else 0)
		app.configure_world_view()
		for tick in 30: await app.get_tree().physics_frame
		var frozen=b.elapsed==elapsed and b.bullets==bullets
		if not frozen: failures.append("Pause changed combat at cycle "+str(cycle))
		app.resume()
		for tick in 30: await app.get_tree().physics_frame
		var limit=b.pool.created<=1400 and b.bullets.size()<=1400 and b.player.p.is_finite()
		if not limit: failures.append("Projectile/position limit at cycle "+str(cycle))
		var row={"cycle":cycle+1,"boss":boss,"phase":b.phase,"elapsed":b.elapsed,"pause_frozen":frozen,"limits":limit,"peak_bullets":b.max_bullets_seen,"pool_created":b.pool.created,"world_resolution":str(app.world_view.size)}
		app.show_main()
		for tick in 30: await app.get_tree().physics_frame
		row.menu_nodes=Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
		row.audio_voices=app.audio.voices.size()
		row.audio_cache=app.audio.cache.size()
		row.elapsed_wall_ms=Time.get_ticks_msec()-began
		rows.append(row)
		if app.audio.voices.size()!=24: failures.append("Audio voice growth")
		print("LIFECYCLE_CYCLE ",cycle+1," ",JSON.stringify(row))
	# Compare identical boss/menu cycles after all boss themes have warmed up.
	for cycle in range(15,30):
		if rows[cycle].menu_nodes>rows[cycle-15].menu_nodes+2: failures.append("Menu node growth: "+str(cycle+1))
	var report={"passed":failures.is_empty(),"checks":30*3+15,"method":"30 rendered sessions, 15 bosses twice, six seconds combat each, pause and graphics/SSAA/internal-scale change, resume, menu and teardown. Audio active; assisted/invulnerable. Node/voice limits asserted; OS process memory sampled separately. A bounded lifecycle test, not an overnight or hardware certification.","wall_seconds":(Time.get_ticks_msec()-began)/1000.0,"failures":failures,"rows":rows}
	var file=FileAccess.open(("res://documentation/" if OS.has_feature("editor") else "user://tests/")+"lifecycle-0.10.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"\t"))
	file.close()
	print("LIFECYCLE_RESULT ",report.passed," ",failures)
	await app.shutdown()
