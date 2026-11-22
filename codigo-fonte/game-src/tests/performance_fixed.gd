extends RefCounted
## Same physics ticks and deterministic load at every render cap.
func summary(values: Array) -> Dictionary:
	if values.is_empty(): return {}
	values.sort()
	var total=0.0
	for value in values: total+=value
	return {"samples":values.size(),"mean":total/values.size(),"p95":values[mini(values.size()-1,int(values.size()*0.95))],"p99":values[mini(values.size()-1,int(values.size()*0.99))],"max":values[-1]}

func run(app) -> void:
	app.state.slots=[app.State.fresh(),{},{}]
	app.state.active_slot=0
	app.state.settings=app.State.defaults()
	app.state.settings.assist=true
	app.state.difficulty=1
	preload("res://scripts/preferences.gd").preset(app.state.settings,0)
	if "--perf-unlocked" in OS.get_cmdline_user_args():
		app.state.settings.fps=0
		app.state.settings.vsync=false
	app.state.apply_video()
	app.mode="training"
	seed(52026)
	app.begin(12,{"training":true,"hp_scale":100,"phase":6,"lock_phase":true})
	var b=app.battle
	b.intro=0
	b.stage="recover"
	b.timer=0
	b.profile_enabled=true
	var target=200 if "--perf-light" in OS.get_cmdline_user_args() else 1000
	var frames=[]
	var draw=[]
	var physics=[]
	var director=[]
	var projectiles=[]
	var counts=[]
	var capture={"enabled":false,"previous":Time.get_ticks_usec()}
	var sample=func():
		var now=Time.get_ticks_usec()
		if capture.enabled: frames.append((now-capture.previous)/1000.0)
		capture.previous=now
	var draw_sample=func():
		if capture.enabled: draw.append(b.profile_times.get("draw_ms",0))
	app.get_tree().process_frame.connect(sample)
	RenderingServer.frame_post_draw.connect(draw_sample)
	var started=0
	for tick in 1920:
		await app.get_tree().physics_frame
		if tick==120:
			capture.enabled=true
			capture.previous=Time.get_ticks_usec()
			started=Time.get_ticks_usec()
		elif tick>120:
			physics.append(b.profile_times.get("step_ms",0))
			director.append(b.profile_times.get("director_ms",0))
			projectiles.append(b.profile_times.get("projectiles_ms",0))
			counts.append(b.bullets.size())
		if tick%30==0:
			for i in maxi(0,target-b.bullets.size()):
				var shot=b.add_bullet(Vector2(120+(i%40)*26,170+(i/40)*15),Vector2.from_angle(i*0.7)*60,["circle","triangle","square"][i%3],i%8==0,5)
				if not shot.is_empty(): shot.life=30
		if tick%300==0: print("FIXED_PERF_TICK ",tick)
	var wall=(Time.get_ticks_usec()-started)/1000000.0
	capture.enabled=false
	app.get_tree().process_frame.disconnect(sample)
	RenderingServer.frame_post_draw.disconnect(draw_sample)
	var report={"method":"1920 physics ticks at 60 Hz; first 120 warmup; target replenished each 30 physics ticks; seed 52026; TRUE CHAOS phase 6 plus artificial load; low preset; same combat duration regardless of render FPS. Frame intervals and CPU component costs reported separately.","adapter":RenderingServer.get_video_adapter_name(),"target":target,"cap":app.state.settings.fps,"vsync":app.state.settings.vsync,"wall_seconds":wall,"combat_seconds":b.elapsed,"frame_ms":summary(frames),"draw_cpu_ms":summary(draw),"physics_cpu_ms":summary(physics),"director_cpu_ms":summary(director),"projectile_cpu_ms":summary(projectiles),"bullets":summary(counts)}
	var suffix="-unlocked" if app.state.settings.fps==0 else "-capped"
	if target==200: suffix+="-light"
	var file=FileAccess.open(("res://documentation/" if OS.has_feature("editor") else "user://tests/")+"performance-fixed"+suffix+".json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"\t"))
	print("FIXED_PERF_RESULT ",report)
	await app.shutdown()
