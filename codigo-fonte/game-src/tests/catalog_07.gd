extends RefCounted
func run(app) -> void:
	app.state.slots=[app.State.fresh(),{},{}]
	app.state.active_slot=0
	app.state.settings=app.State.defaults()
	var b=app.Battle.new()
	b.state=app.state
	b.input=app.input
	b.audio=app.audio
	app.add_child(b)
	b.set_physics_process(false)
	var rows=[]
	for difficulty in 6:
		app.state.difficulty=difficulty
		for boss in 15:
			for attack in app.Library.ATTACKS[boss]:
				b.start(boss,{"training":true,"phase":attack.phase,"lock_phase":true})
				b.intro=0
				b.current_attack=attack
				b.patterns.prepare(b,attack)
				b.stage="attack"
				b.timer=attack.duration
				var peak=0
				var peak_hazards=0
				var peak_forces=0
				var steps=ceili(attack.duration*60)
				var first_serial=b.spawn_serial
				var started=Time.get_ticks_usec()
				for frame in steps:
					b.step(1.0/60)
					peak=maxi(peak,b.bullets.size())
					peak_hazards=maxi(peak_hazards,b.hazards.size())
					peak_forces=maxi(peak_forces,b.mechanics.forces.size())
				rows.append({"id":attack.identifier,"name":attack.display_name,"boss":boss,"phase":attack.phase,"difficulty":difficulty,"frames":steps,"peak_projectiles":peak,"peak_hazards":peak_hazards,"peak_forces":peak_forces,"spawns":b.spawn_serial-first_serial,"hazards_deferred":b.director.deferred_groups,"hazards_rejected":b.director.rejected_groups,"salvos_checked":b.director.salvo_checks,"salvos_rejected":b.director.salvos_rejected,"prediction_limited":b.director.prediction_limited,"events":b.director.audit.duplicate(true),"wall_ms":(Time.get_ticks_usec()-started)/1000.0,"finite":b.player.p.is_finite() and is_finite(b.boss_hp),"scheduled_steps":b.patterns.ticks.keys()})
			print("CATALOG ",difficulty," / ",boss," · ",rows.size()," attacks sampled")
			await app.get_tree().process_frame
	var ok=rows.all(func(row): return row.finite and row.peak_projectiles<=b.Balance.projectile_limit)
	var f=FileAccess.open(("res://documentation/" if OS.has_feature("editor") else "user://tests/")+"catalog-runtime-0.10.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"version":"0.10","passed":ok,"method":"Each of 180 attacks at all six difficulties, full 60 Hz duration, static NEX, damage disabled, no firing. Runtime coverage and safety intervention counts; not human balance, semantic certification or a dodgeability proof.","rows":rows},"\t"))
	f.close()
	b.queue_free()
	app.get_tree().quit(0 if ok else 1)
