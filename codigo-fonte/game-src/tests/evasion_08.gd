extends RefCounted
## Damage-enabled observation, not a proof that every accepted attack is dodgeable.
func run(app) -> void:
	app.state.settings=app.State.defaults()
	app.state.settings.assist=false
	app.state.slots=[app.State.fresh(),{},{}]
	app.state.active_slot=0
	app.state.difficulty=5
	app.input.setup()
	var b=app.Battle.new()
	b.visible=false
	b.state=app.state
	b.input=app.input
	b.audio=app.audio
	app.add_child(b)
	b.set_physics_process(false)
	var rows=[]
	for boss in 15:
		for phase in range(1,app.Library.phases(boss)+1):
			for x in [160,640,1120]:
				await app.get_tree().physics_frame
				b.start(boss,{"phase":phase,"lock_phase":true})
				b.intro=0
				b.player.invulnerable=0
				b.player.p=Vector2(x,380 if b.mode==1 else 607 if b.gravity>0 else 153)
				b.player.grounded=b.mode==0
				b.stage="recover"
				b.timer=10
				b.patterns.prepare(b,app.Library.for_phase(boss,phase)[0])
				var serial=b.spawn_serial
				preload("res://scripts/secret_patterns.gd").apply(b.patterns,b)
				var generated=b.bullets.size()+b.hazards.size()
				b.director.review(b,0)
				b.director.review_salvo(b,serial)
				var retained=b.bullets.size()+b.hazards.size()
				var target: Vector2=b.player.p
				var pending: Vector2=target
				for frame in 360:
					release()
					if frame%18==0:
						b.director.forecast_projectiles(b,1.3)
						var safe=b.director.safe_route(b,0.8)
						if safe!=Vector2.INF: pending=safe
					if frame%18==9: target=pending
					if frame>=9:
						var direction=(target-b.player.p).normalized()
						if absf(target.x-b.player.p.x)>8: Input.action_press("chaos_right" if direction.x>0 else "chaos_left",absf(direction.x) if b.mode==1 else 1)
						if b.mode==1 and absf(target.y-b.player.p.y)>8: Input.action_press("chaos_down" if direction.y>0 else "chaos_up",absf(direction.y))
						if b.mode==0 and b.player.grounded and (b.player.p.y-target.y)*b.gravity>10:
							b.player.jump_buffer=0.12
							Input.action_press("chaos_jump")
						elif b.mode==0 and b.player.v.y*b.gravity<0: Input.action_press("chaos_jump")
					b.step(1.0/60)
					if b.ended: break
				release()
				rows.append({"boss":boss,"phase":phase,"x":x,"survived":not b.ended,"damage":b.stats.damage,"generated":generated,"retained_after_review":retained,"hazards_rejected":b.director.rejected_groups,"salvos_rejected":b.director.salvos_rejected,"finite":b.player.p.is_finite()})
		print("EVASION ",boss," / 14; ",rows.size()," scenarios")
	var report={"version":"0.8","passed":rows.size()==150 and rows.all(func(r): return r.finite),"method":"150 isolated exclusive ??? phase scenarios, three start positions, 6 seconds at 60 Hz, damage enabled (1 HP), automatic walk/jump with reaction delay, no dash/parry/firing/upgrades. Director remains active; rejected threats explicitly counted. Survived is an observation, not the report's pass criterion or a human/full-composition proof.","survived":rows.filter(func(r): return r.survived).size(),"rows":rows}
	var file=FileAccess.open(("res://documentation/" if OS.has_feature("editor") else "user://tests/")+"evasion-0.8.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(report,"\t"))
	file.close()
	print("EVASION_RESULTS ",report.survived," / ",rows.size()," survived")
	b.queue_free()
	app.get_tree().quit(0 if report.passed else 1)

func release() -> void:
	for action in ["left","right","up","down","jump"]: Input.action_release("chaos_"+action)
