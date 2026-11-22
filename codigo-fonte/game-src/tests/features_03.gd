extends RefCounted
const Challenge=preload("res://scripts/challenge.gd")
const Mechanics=preload("res://scripts/boss_mechanics.gd")
const Forecast=preload("res://scripts/forecast.gd")

func run(app,suite) -> void:
	print("TEST: 0.3 systems")
	app.state.settings=app.State.defaults()
	app.state.slots=[app.State.fresh(),{},{}]
	app.state.active_slot=0
	app.state.difficulty=1
	app.mode="custom"
	var invalid=Challenge.clean({"damage":99,"dashes":100,"arena":-5,"time_limit":900})
	suite.check(invalid.damage==2 and invalid.dashes==4 and invalid.arena==0 and invalid.time_limit==600,"Editor limita parâmetros fora de faixa")
	app.begin(0,{"training":true,"energy":25,"rupture":75,"dashes":4,"damage":0.5,"density":1.5,"lock_phase":true})
	var b=app.battle
	b.set_physics_process(false)
	b.intro=0
	suite.check(b.player.energy==25 and b.player.rupture==75 and b.player.charges==4,"Recursos iniciais do desafio aplicados")
	suite.check(b.density==1.5,"Densidade do desafio aplicada")
	b.damage_boss(100)
	suite.check(b.boss_hp==850,"Modificador de dano aplicado")
	b.custom.time_limit=1
	b.step(1.1)
	suite.check(b.ended and b.stage=="defeat","Limite de tempo encerra desafio")
	await app.get_tree().process_frame
	app.begin(0,{"training":true,"alternate":true})
	b=app.battle
	b.set_physics_process(false)
	b.intro=0
	b.elapsed=10
	b.step(1.0/60)
	suite.check(not b.world_events.is_empty(),"Alternância de arena é anunciada")
	b.update_world(1.5)
	suite.check(b.mode==1 and b.player.invulnerable>0,"Alternância protege jogador")
	# Geometria verificável: raio horizontal reflete para cima num espelho diagonal.
	var paths=Mechanics.trace(Vector2(0,0),Vector2.RIGHT,[{"center":Vector2(100,0),"angle":-PI/4,"length":100.0}])
	suite.check(paths.size()==2 and paths[0][1].distance_to(Vector2(100,0))<0.1,"Raio intersecta espelho no ponto correto")
	suite.check(paths[1][1].y<paths[1][0].y-100,"Raio usa direção refletida")
	b.start(4,{"training":true})
	b.intro=0
	var bullet=b.add_bullet(Vector2(600,300),Vector2.LEFT*100)
	for i in 30: b.update_projectiles(1.0/60)
	var position_before=bullet.p
	b.mechanics.reverse(b)
	for i in 75: b.update_projectiles(1.0/60)
	suite.check(bullet.p.x>position_before.x,"TEMPO percorre posições anteriores em sentido inverso")
	b.clear_bullets()
	bullet=b.add_bullet(Vector2(640,300),Vector2.RIGHT*100,"curve")
	var future=Forecast.path(bullet,b)
	suite.check(future.size()==21 and future[-1].y>300,"Treino prevê curva, não apenas velocidade linear")
	app.state.settings.render_scale=0.5
	app.configure_world_view()
	suite.check(app.world_view.size==Vector2i(640,360),"Combate usa resolução interna de 50%")
	suite.check(app.hud.get_parent()==app.layer,"HUD permanece fora do viewport reduzido")
	app.state.settings.render_scale=1
	app.configure_world_view()
	var axis=InputEventJoypadMotion.new()
	axis.axis=JOY_AXIS_TRIGGER_RIGHT
	axis.axis_value=0.95
	var binding=app.input.encode(axis)
	suite.check(binding.type=="pad_axis" and binding.code==JOY_AXIS_TRIGGER_RIGHT,"Remapeamento captura gatilho analógico")
	suite.check(app.input.event_from(binding) is InputEventJoypadMotion,"Gatilho recria evento persistível")
	app.preset_slot=3
	app.custom_hp=150
	app.custom_extra=Challenge.defaults()
	app.custom_extra.no_parry=true
	app.save_preset()
	app.preset_slot=4
	app.custom_hp=250
	app.save_preset()
	app.preset_slot=3
	app.load_preset()
	suite.check(app.custom_hp==150 and app.custom_extra.no_parry,"Presets distintos preservam regras e HP")
	app.preset_slot=4
	app.load_preset()
	suite.check(app.custom_hp==250,"Quinto preset carrega independente")
	app.begin(0,{"training":true,"repeat":true,"inverted_gravity":true,"lock_phase":true})
	b=app.battle
	b.set_physics_process(false)
	b.intro=0
	suite.check(b.gravity==-1,"Modificador inicia arena com gravidade invertida")
	b.gravity=1
	b.field_time=10
	b.slow_time=10
	b.damage_boss(999999)
	suite.check(not b.ended and b.stats.get("cycles",0)==1 and b.boss_hp>0,"Repetição reinicia boss sem encerrar treino")
	suite.check(b.gravity==-1 and b.field_time==0 and b.slow_time==0 and b.transition==0,"Repetição limpa efeitos e restaura gravidade configurada")
	b.start(0,{"training":false})
	b.player.invulnerable=0
	var hp_before=b.player.hp
	b.player.hit(10,b)
	suite.check(b.player.hp<hp_before,"Treino com dano habilitado usa dano real")
	b.start(0,{"training":true})
	b.player.invulnerable=0
	hp_before=b.player.hp
	b.player.hit(10,b)
	suite.check(b.player.hp==hp_before and b.stats.get("training_hits",0)==1,"Invulnerabilidade registra contato sem retirar HP")
	app.state.settings.input_preset=1
	Input.action_press("chaos_aim_up")
	b.player.update(1.0/60,b)
	Input.action_release("chaos_aim_up")
	suite.check(b.player.aim.dot(Vector2.UP)>0.99,"Preset de teclado usa ação remapeável de mira")
	app.state.settings.input_preset=0
	b.start(0,{"training":true,"tutorial":1})
	b.step(1.0/60)
	suite.check(b.boss_pos==Vector2(940,440),"Alvo do tutorial permanece no local anunciado")
	Input.action_press("chaos_jump")
	b.player.jump_buffer=0.12
	for i in 30: b.step(1.0/60)
	Input.action_release("chaos_jump")
	suite.check(b.tutorial.step==2,"Marca de pulo alcançável pela física real do jogador")
	app.mode="training"
	app.begin(0,{"training":true,"tutorial":0,"hp_scale":100,"lock_phase":true})
	b=app.battle
	b.set_physics_process(false)
	for exercise in 11:
		suite.check(b.tutorial.step==exercise,"Exercício do tutorial: "+str(exercise))
		match exercise:
			0,1,9: b.player.p=b.tutorial.marker
			2: b.stats.dashes+=1; b.player.p.x=600
			3: b.player.aim=(b.tutorial.marker-b.player.p).normalized(); b.tutorial.age=1
			4: b.stats.hits+=1
			5: b.stats.avoided=b.stats.get("avoided",0)+1
			6: b.stats.parries+=1
			7: b.stats.dodges+=1
			8: b.stats.ruptures+=1
			10: b.mode=1; b.player.p=b.tutorial.marker
		b.tutorial.update(1.0/60,b)
	suite.check(b.tutorial.done and b.ended and app.state.profile().tutorial_complete,"Tutorial conclui e guarda conclusão")
	await app.get_tree().process_frame
	app.mode="infinite"
	app.wave=10
	app.begin(12)
	b=app.battle
	b.set_physics_process(false)
	b.intro=0
	b.elapsed=30
	app._process(0.1)
	suite.check(not b.ended and not b.custom.endless,"Décima onda exige derrotar guardião")
	b.damage_boss(999999)
	suite.check(b.ended,"Guardião da décima onda pode ser derrotado")
	await app.get_tree().process_frame
	suite.check(app.screen=="results","Guardião retorna aos resultados do Infinito")
	app.clear_battle()
	for method in ["tutorial_menu","custom_advanced","rush_editor","encyclopedia","skill_tree"]:
		app.extension.call(method)
		suite.check(app.ui.first!=null,"Nova tela navegável: "+method)
	for tab in 6:
		app.settings_menu.tab=tab
		app.show_settings(app.show_main)
		suite.check(app.screen=="settings" and app.ui.first!=null,"Aba funcional: "+str(tab))
	app.state.settings.ambient=0.2
	app.audio.apply()
	suite.check(absf(db_to_linear(AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Ambient")))-0.2)<0.01,"Volume ambiente ligado ao barramento")
	app.state.settings.mute=true
	app.audio.apply()
	suite.check(AudioServer.is_bus_mute(0),"Silenciar controla saída geral")
	app.state.settings.mute=false
	app.audio.apply()
	app.ending_kind="normal"
	app.show_ending()
	suite.check(is_instance_valid(app.cinematic),"Final inicia sequência animada")
	app.cinematic._process(21)
	suite.check("normal" in app.state.profile().endings,"Final animado conclui e registra galeria")
	suite.check(app.extension.skin_conditions(app.state.profile())[5],"Final normal libera sua recompensa cosmética")
	app.ending_kind="true"
	var captions=[]
	for choice in preload("res://scripts/cinematic.gd").CHOICES:
		app.state.profile().ending_choice=choice
		app.show_ending()
		captions.append(app.cinematic.caption_at(3))
	suite.check(captions[0]!=captions[1] and captions[1]!=captions[2] and captions[0]!=captions[2],"Escolhas do final verdadeiro têm desfechos distintos")
	suite.check(app.audio.narrative=="true","Cena seleciona trilha própria do final")
	app.clear_battle()
	suite.check(app.audio.narrative.is_empty(),"Sair da cena restaura trilha de navegação")
	app.show_main()
