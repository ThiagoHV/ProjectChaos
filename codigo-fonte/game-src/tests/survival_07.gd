extends RefCounted
## Input-driven attack survival, with damage enabled and no equipment, dash or parry.
## This reports observed damage rather than presenting the controller as a human tester.
func run(app,suite,b) -> void:
	app.state.settings=app.State.defaults()
	app.state.difficulty=1
	app.state.slots=[app.State.fresh(),{},{}]
	app.state.active_slot=0
	app.input.setup()
	var rows=[]
	for boss in 15:
		for attack in app.Library.ATTACKS[boss]:
			if not preload("res://scripts/combination_plans.gd").has_plan(attack.display_name): continue
			for x in [160,640,1120]:
				await app.get_tree().physics_frame
				b.start(boss,{"training":false,"phase":attack.phase,"lock_phase":true})
				b.intro=0
				b.player.invulnerable=0
				b.player.p=Vector2(x,380 if b.mode==1 else 607 if b.gravity>0 else 153)
				b.player.grounded=b.mode==0
				b.current_attack=attack
				b.patterns.prepare(b,attack)
				b.stage="attack"
				b.timer=attack.duration+0.1
				var target: Vector2=b.player.p
				for frame in ceili(attack.duration*60):
					for action in ["left","right","up","down","jump"]: Input.action_release("chaos_"+action)
					if frame%30==0:
						b.director.forecast_projectiles(b,1.3)
						var safe=b.director.safe_route(b,0.8)
						if safe!=Vector2.INF: target=safe
					if frame%30>=9:
						var direction=(target-b.player.p).normalized()
						if absf(target.x-b.player.p.x)>8: Input.action_press("chaos_right" if direction.x>0 else "chaos_left",absf(direction.x) if b.mode==1 else 1)
						if b.mode==1 and absf(target.y-b.player.p.y)>8: Input.action_press("chaos_down" if direction.y>0 else "chaos_up",absf(direction.y))
						if b.mode==0 and b.player.grounded and (b.player.p.y-target.y)*b.gravity>10:
							b.player.jump_buffer=0.12
							Input.action_press("chaos_jump")
						elif b.mode==0 and b.player.v.y*b.gravity<0: Input.action_press("chaos_jump")
					b.step(1.0/60)
					if b.ended: break
				for action in ["left","right","up","down","jump"]: Input.action_release("chaos_"+action)
				var survived=not b.ended and b.player.hp>0
				rows.append({"attack":attack.identifier,"x":x,"survived":survived,"damage":b.stats.damage,"time":b.elapsed,"salvos_rejected":b.director.salvos_rejected,"hazards_rejected":b.director.rejected_groups})
				suite.check(survived,"Sobrevive com dano ativo: "+attack.identifier+" / "+str(x))
	var file=FileAccess.open(("res://documentation/" if OS.has_feature("editor") else "user://tests/")+"survival-0.7.json",FileAccess.WRITE)
	file.store_string(JSON.stringify({"method":"27 Normal attack scenarios; valid movement/jump input; no invulnerability option, no upgrades, no firing; normal transition protection remains active. Survival is not damage-free evasion, full boss victory or human balance.","rows":rows},"\t"))
	file.close()
