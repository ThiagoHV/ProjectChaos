extends RefCounted
## Executar: Godot --headless --path . -- --self-test
var failures: Array[String] = []
var checks = 0

func check(value: bool, message: String) -> void:
	checks+=1
	if not value:
		failures.append(message)
		push_error(message)

func run(app) -> void:
	print("TEST: begin")
	app.state.slots=[app.State.fresh(),{},{}]
	app.state.active_slot=0
	app.state.difficulty=1
	app.state.settings=app.State.defaults()
	app.mode="training"
	app.begin(0,{"training":true})
	app.battle.set_physics_process(false)
	var b=app.battle
	b.intro=0
	b.stage="recover"
	check(b.boss_hp==900,"Axiom HP Normal")
	check(b.mode==0,"Axiom plataforma")
	b.player.invulnerable=0
	b.training=false
	b.player.hit(12,b)
	b.player.hit(12,b)
	check(b.player.hp==88,"Invulnerabilidade impede dano repetido")
	b.training=true
	b.player.invulnerable=0
	b.player.hit(12,b)
	check(b.player.hp==88,"Treinamento sem dano")
	b.player.p=Vector2(300,607)
	Input.action_press("chaos_right")
	for i in 60: b.player.update(1.0/60,b)
	Input.action_release("chaos_right")
	check(b.player.p.x>540,"Movimento real por entrada")
	b.player.grounded=true
	Input.action_press("chaos_jump")
	await app.get_tree().physics_frame
	b.player.update(1.0/60,b)
	Input.action_release("chaos_jump")
	check(b.player.v.y<0,"Pulo")
	b.player.charges=2
	Input.action_press("chaos_dash")
	await app.get_tree().physics_frame
	b.player.update(1.0/60,b)
	Input.action_release("chaos_dash")
	check(b.player.charges==1 and b.player.dash_time>0,"Dash com carga")
	await app.get_tree().physics_frame
	await app.get_tree().physics_frame
	for i in 90: b.player.update(1.0/60,b)
	check(b.player.charges==2,"Dash recarrega")
	b.player.p=Vector2(300,350)
	b.player.parry_time=0.15
	b.bullets.clear()
	b.add_bullet(Vector2(320,350),Vector2(-150,0),"circle",true)["age"]=0.6 # Already in flight, beyond spawn warning.
	b.update_projectiles(1.0/60)
	check(b.stats.parries==1 and b.bullets.is_empty(),"Parry reflete e remove")
	check(b.player.rupture==20,"Parry concede energia")
	b.player.parry_time=0
	b.player.dash_time=0.16
	b.player.invulnerable=0.12
	b.add_bullet(Vector2(325,350),Vector2(180,0),"circle",false)["age"]=0.6
	for i in 15: b.update_projectiles(1.0/60)
	check(b.stats.dodges==1,"Perfect Dodge valida afastamento")
	for i in 15: b.update_projectiles(1.0/60)
	check(b.stats.dodges==1,"Mesmo projétil só recompensa uma vez")
	b.training=false
	b.boss_hp=900
	b.damage_boss(310)
	check(b.phase==2 and b.transition>0 and b.bullets.is_empty(),"Transição limpa ataques")
	var protected_hp=b.boss_hp
	b.damage_boss(500)
	check(b.boss_hp==protected_hp,"Boss protegido durante transição")
	# Todas as famílias: avisos, atualização, limites e estados válidos.
	for idx in 15:
		print("TEST: boss ",idx)
		b.start(idx,{"training":true})
		b.intro=0
		for phase in range(1,b.phase_count+1):
			b.phase=phase
			b.mode=b.mode_for_phase(phase)
			for attack in b.boss.attacks:
				b.bullets.clear()
				b.hazards.clear()
				b.patterns.prepare(b,attack)
				b.patterns.start(b)
				for frame in 180:
					b.patterns.update(1.0/60,b)
					b.update_projectiles(1.0/60)
					b.update_hazards(1.0/60)
				check(b.bullets.size()<=1400,"Limite de projéteis %s/%s" % [idx,attack])
				check(is_finite(b.player.p.x),"Posição finita")
	b.start(2)
	b.intro=0
	b.damage_boss(410)
	for i in 120: b.step(1.0/60)
	check(b.mode==1,"SHIFT transição para livre")
	b.damage_boss(410)
	for i in 120: b.step(1.0/60)
	check(b.mode==0 and b.gravity==-1,"SHIFT plataforma invertida")
	check(b.player.p.y>=153 and b.player.p.y<=607,"Transição preserva limites")
	b.start(0,{"training":true})
	b.intro=0
	for i in 2000: b.add_bullet(Vector2(640,350),Vector2(80,0))
	check(b.bullets.size()==1400,"Teto de 1400 projéteis")
	var started=Time.get_ticks_usec()
	for i in 300: b.update_projectiles(1.0/60)
	print("STRESS_MS=",(Time.get_ticks_usec()-started)/1000.0)
	# Todas as armas causam dano por colisão real.
	for weapon in 12:
		b.start(0,{"training":true,"lock_phase":true})
		b.intro=0
		app.state.profile().weapon=weapon
		b.player.p=b.boss_pos-Vector2(180,0)
		b.player.aim=Vector2.RIGHT
		b.player.fire(b)
		for frame in 180: b.update_projectiles(1.0/60)
		check(b.boss_hp<900,"Arma causa dano: "+app.Data.WEAPONS[weapon].name)
	app.state.profile().weapon=0
	# Completar todos os bosses com a arma básica e mira assistida, sem dano no teste.
	var simulation=app.Battle.new()
	simulation.state=app.state
	simulation.input=app.input
	simulation.audio=app.audio
	app.add_child(simulation)
	simulation.set_physics_process(false)
	app.state.settings.assist=true
	Input.action_press("chaos_fire")
	for idx in 15:
		simulation.start(idx,{"training":true})
		simulation.intro=0
		simulation.stage="recover"
		var frames=0
		while not simulation.ended and frames<36000:
			simulation.step(1.0/60)
			frames+=1
		check(simulation.ended and simulation.boss_hp<=0,"Boss vencível com arma padrão: "+app.Data.BOSSES[idx].name)
		check(simulation.phase==simulation.phase_count,"Todas as fases alcançadas: "+str(idx))
		print("COMBAT ",app.Data.BOSSES[idx].name," seconds=",snappedf(simulation.elapsed,0.1)," peak_bullets=",simulation.max_bullets_seen)
	Input.action_release("chaos_fire")
	app.remove_child(simulation)
	simulation.queue_free()
	app.state.settings.assist=false
	app.mode="campaign"
	app.begin(0)
	app.battle.set_physics_process(false)
	app.battle.intro=0
	app.battle.damage_boss(900)
	check(app.state.profile().unlocked==1,"Vitória desbloqueia Orbit")
	check(app.state.profile().cores.size()==1,"Núcleo persistente único")
	var reward=app.state.profile().fragments
	app.battle.finish(true)
	check(app.state.profile().fragments==reward,"Vitória não recompensa duas vezes")
	await app.get_tree().process_frame
	app.begin(0)
	app.battle.set_physics_process(false)
	app.battle.intro=0
	app.battle.player.invulnerable=0
	app.battle.player.hp=1
	app.battle.player.hit(20,app.battle)
	check(app.battle.ended and app.battle.stage=="defeat","Derrota encerra combate")
	await app.get_tree().process_frame
	app.mode="infinite"
	app.begin(1)
	app.battle.set_physics_process(false)
	app.battle.intro=0
	app.battle.damage_boss(99999)
	check(not app.battle.ended and app.battle.boss_hp==app.battle.boss_max,"Infinito permanece até o tempo da onda")
	app.battle.elapsed=25
	app._process(1.0/60)
	check(app.battle.ended,"Onda termina aos 25 segundos")
	await app.get_tree().process_frame
	app.clear_battle()
	# Persistência e backup usam uma pasta exclusiva de testes.
	app.state.settings.music=0.2
	app.state.settings.quality=3
	app.input.bind("dash",{"type":"key","code":KEY_K})
	app.save_bindings()
	app.state.profile().fragments=321
	app.state.save_campaign()
	app.state.save_campaign()
	var other=app.State.new()
	other.root_path=app.state.root_path
	other.load_all()
	check(is_equal_approx(other.settings.music,0.2),"Volume persistente")
	check(int(other.settings.quality)==3,"Qualidade persistente")
	check(other.profile().fragments==321,"Progresso persistente")
	check(other.settings.bindings.dash[1].code==KEY_K or other.settings.bindings.dash[0].code==KEY_K,"Remapeamento persistente")
	var corrupt=FileAccess.open(app.state.root_path+"campaigns.json",FileAccess.WRITE)
	corrupt.store_string("{invalid")
	corrupt.close()
	other.load_all()
	check(other.recovered and other.profile().fragments==321,"Recuperação de backup")
	# Telas devem construir sem erros e oferecer foco navegável.
	for method in ["show_main","show_play","show_slots","show_bosses","show_collection","show_stats","show_credits"]:
		app.call(method)
		check(app.ui.first!=null,"Foco em "+method)
	app.show_settings(app.show_main)
	var previous_music=app.state.settings.music
	app.state.settings.music=0.13
	var escape=InputEventKey.new()
	escape.physical_keycode=KEY_ESCAPE
	escape.keycode=KEY_ESCAPE
	escape.pressed=true
	app._input(escape)
	check(app.screen=="main" and app.state.settings.music==previous_music,"Escape cancela alterações de configurações")
	app.mode="training"
	app.begin(0,{"training":true})
	app.battle.set_physics_process(false)
	app.show_pause()
	app.show_settings(app.show_pause)
	app._input(escape)
	check(app.screen=="pause" and app.battle.paused,"Escape retorna à pausa sem retomar combate")
	app.clear_battle()
	app.show_controls(app.show_main)
	app.show_custom(true)
	app.show_custom(false)
	var expansion=preload("res://tests/expansion.gd").new()
	var expanded_battle=app.Battle.new()
	expanded_battle.state=app.state
	expanded_battle.input=app.input
	expanded_battle.audio=app.audio
	app.add_child(expanded_battle)
	expanded_battle.set_physics_process(false)
	expansion.run(app,self,expanded_battle)
	preload("res://tests/bosses_04.gd").new().run(app,self,expanded_battle)
	preload("res://tests/director_04.gd").new().run(app,self,expanded_battle)
	await preload("res://tests/fairness_05.gd").new().run(app,self,expanded_battle)
	preload("res://tests/completion_06.gd").new().run(app,self,expanded_battle)
	await preload("res://tests/survival_06.gd").new().run(app,self,expanded_battle)
	await preload("res://tests/closure_07.gd").new().run(app,self,expanded_battle)
	preload("res://tests/revision_08.gd").new().run(app,self,expanded_battle)
	preload("res://tests/revision_09.gd").new().run(app,self,expanded_battle)
	preload("res://tests/revision_10.gd").new().run(app,self,expanded_battle)
	app.remove_child(expanded_battle)
	expanded_battle.queue_free()
	app.state.slots=[app.State.fresh(),{},{}]
	app.state.active_slot=0
	app.state.profile().unlocked=3
	app.mode="single"
	app.begin(13)
	app.battle.set_physics_process(false)
	app.battle.intro=0
	app.battle.damage_boss(99999)
	check(app.state.profile().unlocked==3,"Boss secreto não pula progressão principal")
	check(13 in app.state.profile().secret_wins and app.state.profile().cores.is_empty(),"Boss secreto registra vitória sem núcleo principal")
	await app.get_tree().process_frame
	app.clear_battle()
	var history_count=app.state.profile().history.size()
	app.mode="custom"
	app.begin(0,{"training":true})
	app.battle.set_physics_process(false)
	app.battle.intro=0
	app.battle.damage_boss(99999)
	check(app.state.profile().cores.is_empty() and app.state.profile().history.size()==history_count,"Batalha personalizada não concede progresso")
	await app.get_tree().process_frame
	app.clear_battle()
	await preload("res://tests/features_03.gd").new().run(app,self)
	preload("res://tests/presentation_04.gd").new().run(app,self)
	await preload("res://tests/navigation_06.gd").new().run(app,self)
	var report={"checks":checks,"failures":failures,"passed":failures.is_empty()}
	var f=FileAccess.open(("res://documentation/" if OS.has_feature("editor") else "user://tests/")+"test-results.json",FileAccess.WRITE)
	f.store_string(JSON.stringify(report,"\t"))
	f.close()
	print("TEST_RESULTS ",JSON.stringify(report))
	app.get_tree().quit(0 if failures.is_empty() else 1)
