extends RefCounted
func run(app) -> void:
	app.state.slots=[app.State.fresh(),{},{}]
	app.state.settings=app.State.defaults()
	app.state.settings.assist=true
	app.state.active_slot=0
	app.mode="training"
	var combat="--perf-combat" in OS.get_cmdline_user_args()
	var target=200 if "--perf-light" in OS.get_cmdline_user_args() else 1000
	var frames=1800 if "--perf-deep" in OS.get_cmdline_user_args() else 120 if "--perf-probe" in OS.get_cmdline_user_args() else 360
	if "--perf-unlocked" in OS.get_cmdline_user_args():
		app.state.settings.fps=0
		app.state.settings.vsync=false
	app.state.apply_video()
	var report=[]
	for quality in ([0] if "--perf-probe" in OS.get_cmdline_user_args() or "--perf-deep" in OS.get_cmdline_user_args() else [0,2,4]):
		preload("res://scripts/preferences.gd").preset(app.state.settings,quality)
		var options={"training":true,"hp_scale":100,"phase":6,"lock_phase":true}
		if not combat: options.disabled_attacks=app.Library.for_phase(12,6).map(func(attack): return attack.identifier)
		app.begin(12,options)
		var b=app.battle
		b.profile_enabled=true
		b.intro=0
		b.stage="recover"
		b.timer=0
		var samples=[]
		var physics=[]
		var detail={"director_ms":[],"projectiles_ms":[],"draw_ms":[]}
		var peak=0
		var minimum=1400
		var draw_peak=0
		var previous=Time.get_ticks_usec()
		for frame in frames:
			if frame%120==0: print("PERF_FRAME ",quality," / ",frame)
			if frame%30==0:
				for i in maxi(0,target-b.bullets.size()):
					var origin=Vector2(120+(i%40)*26,170+(i/40)*15)
					var bullet=b.add_bullet(origin,Vector2.from_angle(i*0.7)*60,["circle","triangle","square"][i%3],i%8==0,5)
					if not bullet.is_empty(): bullet.life=30
			await app.get_tree().process_frame
			var now=Time.get_ticks_usec()
			if frame>=60:
				samples.append((now-previous)/1000.0)
				physics.append(b.profile_times.get("step_ms",0))
				for key in detail: detail[key].append(b.profile_times.get(key,0))
				minimum=mini(minimum,b.bullets.size())
				draw_peak=maxi(draw_peak,int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
			previous=now
			peak=maxi(peak,b.bullets.size())
		samples.sort()
		physics.sort()
		var total=0.0
		for value in samples: total+=value
		var row={"quality":quality,"frames":samples.size(),"mean_ms":snappedf(total/samples.size(),0.01),"p95_ms":snappedf(samples[int(samples.size()*0.95)],0.01),"last_physics_step_p95_ms":physics[int(physics.size()*0.95)],"peak_bullets":peak,"minimum_bullets":minimum,"peak_draw_calls":draw_peak,"internal_resolution":str(app.world_view.size)}
		for key in detail:
			detail[key].sort()
			row[key+"_p95"]=detail[key][int(detail[key].size()*0.95)]
		row["p99_ms"]=samples[int(samples.size()*0.99)]
		report.append(row)
		print("RENDER_PERFORMANCE ",row)
	var file=FileAccess.open(("res://documentation/" if OS.has_feature("editor") else "user://tests/")+"performance"+("-combat" if combat else "-light" if target==200 else "")+".json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"renderer":RenderingServer.get_video_adapter_name(),"vsync":app.state.settings.vsync,"target_bullets":target,"cap":app.state.settings.fps,"logical_resolution":"1280x720","method":"Rendered frames per preset; 60 warmup frames discarded; three projectile shapes plus parry markers; replenished every 30 frames; invulnerable; real clock including audio. One machine, not a hardware matrix.","boss_attacks":combat,"runs":report},"\t"))
	file.close()
	await app.shutdown()
