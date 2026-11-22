extends RefCounted
const Controls=preload("res://scripts/controls.gd")
const Settings=preload("res://scripts/settings_manager.gd")

func run(app,suite,b) -> void:
	print("TEST: completion 0.6")
	var controls=Controls.new()
	controls.setup()
	suite.check(controls.label("fire","pad","Xbox")=="RT","Ajuda Xbox usa gatilho real RT")
	suite.check(controls.label("special","pad","DualSense")=="L2","Ajuda PlayStation usa gatilho real L2")
	controls.bind("fire",{"type":"key","code":KEY_K})
	suite.check(controls.label("fire","desktop")=="K" and "K" in controls.help_text("desktop"),"Ajuda acompanha remapeamento")
	controls.resolve_binding("dash",{"type":"key","code":KEY_K},false,false)
	suite.check(controls.label("fire","desktop")=="Sem atalho" and controls.label("fire","pad")=="RT","Substituir remove só atalho em conflito, preserva gatilho")
	var saved=controls.bindings.duplicate(true)
	controls.setup(saved)
	suite.check(controls.label("fire","desktop")=="Sem atalho","Atalho removido não reaparece ao carregar")
	controls.setup()
	controls.resolve_binding("dash",{"type":"key","code":KEY_SPACE},false,true)
	suite.check(controls.label("jump","desktop")=="Shift" and controls.label("dash","desktop")=="Space","Troca preserva ambas as ações")
	controls.bind("pause",{"type":"key","code":KEY_P})
	suite.check(controls.label("pause","desktop")=="P" and InputMap.has_action("ui_cancel"),"Pausa remapeável preserva retorno reservado")
	suite.check(Settings.clean({"input_preset":1},app.State.defaults()).aim_mode==1,"Migração mantém mira somente teclado")
	var restored=Settings.clean({"input_preset":4,"aim_mode":1,"menu_delay":99,"menu_interval":-2},app.State.defaults())
	suite.check(restored.input_preset==4 and restored.aim_mode==1 and restored.menu_delay==0.8 and restored.menu_interval==0.05,"Perfil personalizado e repetição validam limites")
	app.input.setup()
	app.state.slots=[app.State.fresh(),{},{}]
	app.state.active_slot=0
	app.state.difficulty=1
	app.state.settings=app.State.defaults()
	var mechanics=[]
	for intensity in [0.0,1.0]:
		app.state.settings.transition_intensity=intensity
		b.start(1,{"training":true})
		b.intro=0
		b.player.p=Vector2(640,380)
		b.player.parry_time=0.15
		var shot=b.add_bullet(Vector2(660,380),Vector2.LEFT*100,"circle",true)
		shot.age=0.6
		b.update_projectiles(1.0/60)
		var stop=b.hitstop
		for i in 6: b.step(1.0/60)
		mechanics.append([stop,b.elapsed,b.player.energy,b.player.rupture,b.player.p])
	suite.check(mechanics[0]==mechanics[1],"Intensidade visual não altera simulação do parry")
	b.start(1,{"training":true})
	b.player.parry_time=0.01
	b.player.parry_success=false
	b.player.update(0.02,b)
	suite.check(b.player.parry_miss_time>0 and b.player.hp==b.player.max_hp,"Parry falhado tem feedback sem dano extra")
	b.player.parry_time=0.01
	b.player.parry_success=true
	b.player.parry_miss_time=0
	b.player.update(0.02,b)
	suite.check(b.player.parry_miss_time==0,"Parry bem-sucedido não emite falha")
	app.state.profile().special=0
	b.player.charge=0
	b.player.special(b)
	var small=b.shots[-1].r
	b.player.energy=100
	b.player.charge=1
	b.player.special(b)
	suite.check(b.shots[-1].r>small and b.shots[-1].damage>65,"Núcleo carregado aumenta projétil e dano")
	app.state.settings=app.State.defaults()
	app.input.setup()

	var Definition=preload("res://scripts/attack_definition.gd")
	var attack=Definition.new()
	attack.identifier="test_emitter"
	attack.patterns.assign([4])
	attack.emitter_defaults={"count":5,"radius":11,"acceleration":75,"angle":PI/2,"spread":0.2,"origin":"arena","offset":Vector2(40,20),"warning":0.9,"damage":23,"lifetime":2,"harmful":false,"color":Color.CYAN}
	b.start(1,{"training":true})
	b.patterns.prepare(b,attack)
	b.patterns.fan(b,Vector2.ZERO,Vector2.RIGHT,3,100)
	suite.check(b.bullets.size()==5,"Quantidade configurada substitui leque da receita")
	var shot=b.bullets[2]
	suite.check(shot.p==Vector2(680,400) and shot.v.normalized().distance_to(Vector2.DOWN)<0.001,"Origem, deslocamento e ângulo são aplicados")
	suite.check(shot.r==11 and shot.damage==23 and shot.life==2 and shot.delay>=0.9,"Raio, dano, duração e aviso são aplicados")
	suite.check(shot.kind=="accelerated" and shot.accel==75 and not shot.harmful and shot.color==Color.CYAN,"Comportamento, aceleração, colisão e cor são aplicados")
	attack.pattern_overrides={"4":{"count":7,"interval":0.5}}
	suite.check(attack.emission(4).count==7 and attack.emission(4).radius==11,"Configuração específica herda parâmetros comuns")
	attack.emitter_defaults={"count":100000,"radius":-2,"angle":NAN,"behavior":"invalid","offset":Vector2(INF,0)}
	var config=attack.emission()
	suite.check(config.count==96 and config.radius==2 and not config.has("angle") and not config.has("behavior") and not config.has("offset"),"Recursos inválidos têm limites e campos não finitos rejeitados")
	attack.emitter_defaults={"harmful":false,"damage":90,"origin":"arena"}
	b.start(1,{"training":false})
	b.player.invulnerable=0
	b.player.p=Vector2(640,380)
	b.patterns.prepare(b,attack)
	b.patterns.beam(b,Vector2(640,380),Vector2(900,380),0,0.01)
	b.hazards[-1].warn=0
	b.update_hazards(0.01)
	suite.check(b.player.hp==b.player.max_hp,"Laser configurado sem dano respeita política de colisão")
	b.hazards[-1].harmful=true
	b.hazards[-1].damage=7
	b.update_hazards(0.01)
	suite.check(b.player.hp==b.player.max_hp-7,"Laser usa dano configurado")
	b.start(1,{"training":true})
	var recursive=b.add_bullet(Vector2(700,300),Vector2.LEFT*70,"recursive")
	recursive.harmful=false
	recursive.depth=1
	var prediction=preload("res://scripts/forecast.gd").trace(recursive,b,1.2)
	for track in prediction.tracks: suite.check(not 1 in track.active,"Ramos decorativos não viram perigos na previsão")
	for frame in 61: b.update_projectiles(1.0/60)
	suite.check(b.bullets.all(func(s): return not s.get("harmful",true)),"Filhos preservam política de colisão no combate")
	b.start(1,{"training":true})
	b.add_shot(Vector2(300,300),Vector2.RIGHT*100,8,11)
	for frame in 22: b.update_projectiles(1.0/60)
	suite.check(b.shots.size()==3 and b.stats.shots==1,"Divisão conserva tentativa de precisão da origem")
	b.intro=0
	for fragment in b.shots: fragment.p=b.boss_pos; fragment.v=Vector2.ZERO
	b.update_projectiles(0.001)
	suite.check(b.stats.hits==1,"Três filhos acertando contam uma tentativa bem-sucedida")
	b.add_shot(b.boss_pos,Vector2.ZERO,5,12,-1,{"ignored":true})
	b.update_projectiles(0.001)
	suite.check(b.stats.shots==1 and b.stats.hits==1 and b.stats.reflected_hits==1,"Reflexão não infla precisão da arma")
	var variants=preload("res://scripts/difficulty_variants.gd")
	for boss in 15:
		b.start(boss,{"training":true})
		var original=app.Library.for_phase(boss,1)[0]
		b.patterns.prepare(b,original)
		variants.apply(b.patterns,b)
		suite.check(not b.bullets.is_empty() or not b.hazards.is_empty(),"Variação exclusiva produz ameaça: "+str(boss))
		suite.check(b.bullets.all(func(s): return s.delay>=0.85),"Variação nasce anunciada: "+str(boss))
	for boss in 15:
		for original in app.Library.ATTACKS[boss]:
			suite.check(original.emission().is_empty(),"Recurso legado preserva receita: "+original.identifier)



	var Rules=preload("res://scripts/run_rules.gd")
	for wave in range(1,51):
		var rules=Rules.infinite_wave(wave)
		suite.check(rules.speed_scale<=1.8 and rules.density_scale<=1.8 and rules.phase<=app.Library.phases(rules.boss),"Onda %d respeita limites e fase válida" % wave)
		suite.check((rules.boss==12)==(wave%10==0) and rules.endless==(wave%10!=0),"Onda %d escolhe sobrevivência ou guardião" % wave)
	suite.check(Rules.infinite_wave(100000).speed_scale==1.8,"Infinito não aumenta velocidade sem limite")
	var p=app.State.fresh()
	Rules.record(p,"rush",[0,1],[1],false,120)
	Rules.record(p,"rush",[0,1],[1],false,130)
	Rules.record(p,"rush",[1,0],[1],false,100)
	Rules.record(p,"rush",[0,1],[1],true,80)
	Rules.record(p,"rush",[0,1],[1,2],false,90)
	suite.check(p.run_records.size()==4 and p.run_records.values()[0].value==120,"Rush separa ordem, assistência e dificuldades sem piorar recorde")
	Rules.record(p,"infinite",[],[1],false,10)
	Rules.record(p,"infinite",[],[1],false,20)
	Rules.record(p,"infinite",[],[1],true,30)
	suite.check(p.run_records.size()==6,"Infinito mantém recordes assistidos separados")
	app.state.settings=app.State.defaults()
	b.start(1,{"training":true})
	app.state.settings.assist=true
	b.step(1.0/60)
	app.state.settings.assist=false
	suite.check(b.is_assisted(),"Desligar assistência no final não apaga seu uso na tentativa")
	var old=app.State.new()
	old.root_path="user://tests/completion06/"
	DirAccess.make_dir_recursive_absolute(old.root_path)
	old.slots=[app.State.fresh(),{},{}]
	old.profile().weapon=11
	old.profile().weapons=[0]
	old.profile().passives=[1,2,3,4]
	old.profile().upgrades=["jump","unknown","jump"]
	old.profile().run_records=p.run_records
	old.profile().run_records["invalid"]={"kind":"rush","order":[99],"difficulties":[1],"assisted":false,"value":1}
	old.profile().boss_stats={"1":{"attempts":1,"wins":2,"losses":-3},"99":{"wins":1},"2":"invalid"}
	old.save_campaign()
	var loaded=app.State.new()
	loaded.root_path=old.root_path
	loaded.load_all()
	suite.check(loaded.profile().weapon==0 and loaded.profile().passives.size()==2 and loaded.profile().upgrades==["jump"],"Carregamento saneia loadout inválido preservando melhorias conhecidas")
	suite.check(loaded.profile().run_records.size()==6,"Novos recordes persistem em save real")
	suite.check(loaded.profile().boss_stats.size()==1 and loaded.profile().boss_stats["1"].attempts==2 and loaded.profile().boss_stats["1"].losses==0,"Estatísticas por boss rejeitam dados inválidos e preservam vitórias")
	var progress=preload("res://scripts/progression.gd")
	var boss_profile=app.State.fresh()
	progress.note_attempt(boss_profile,1)
	b.start(1,{"training":true})
	progress.record(boss_profile,b,"single",false,"D")
	suite.check(boss_profile.boss_stats["1"].attempts==1 and boss_profile.boss_stats["1"].losses==1 and boss_profile.boss_stats["1"].wins==0,"Contagem por boss registra tentativa e derrota sem inventar vitória")
	suite.check(old.last_saved_msec>=0 and old.save_error.is_empty(),"Gravação bem-sucedida alimenta indicador de salvamento")
	var denied=app.State.new()
	denied.root_path="user://tests/nonexistent06/nested/"
	suite.check(not denied.write_json("probe",{}) and not denied.save_error.is_empty(),"Falha de gravação é reportada sem confirmação falsa")
	app.state.settings=app.State.defaults()
