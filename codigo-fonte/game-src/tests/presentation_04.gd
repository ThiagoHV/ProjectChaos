extends RefCounted
func run(app,suite) -> void:
	app.state.settings=app.State.defaults()
	app.state.slots=[app.State.fresh(),{},{}]
	app.state.active_slot=0
	app.mode="campaign"
	app.show_chapter(3)
	suite.check(app.screen=="chapter" and app.cinematic.chapter==1,"Capítulo II possui cena própria")
	app.cinematic._process(8.1)
	suite.check(1 in app.state.profile().seen_chapters and app.battle.index==3,"Transição registra capítulo e inicia PRISM")
	app.clear_battle()
	app.show_main()

	# Upgrade rewards and independent records must never repeat merely by opening a menu.
	var p=app.state.profile()
	app.Progression.award(p,48)
	var fragments=p.fragments
	app.Progression.award(p,48)
	suite.check(p.fragments==fragments,"Conquista recompensa uma única vez")
	p.cores=[0,1,2]
	app.Progression.refresh(p)
	fragments=p.fragments
	app.Progression.refresh(p)
	suite.check(p.fragments==fragments and 20 in p.achievement_ids,"Bônus de capítulo não repete")
	for category in 7: app.extension.encyclopedia(category)
	app.extension.boss_page(0)
	suite.check(app.screen=="encyclopedia_boss","Sete categorias e página ilustrada abrem")
	app.mode="training"
	app.begin(0,{"training":true})
	var b=app.battle
	b.set_physics_process(false)
	b.stats.damage=12
	b.stats.max_combo=30
	app.Progression.record(p,b,"single",true,"A")
	b.stats.damage=20
	b.stats.max_combo=50
	app.Progression.record(p,b,"single",true,"B")
	var key="0_%d_0" % app.state.difficulty
	suite.check(p.best_damage[key]==12 and p.best_combo[key]==50 and p.best_ranks[key]==3,"Dano, combo e nota preservam melhores resultados independentes")
	b.camera_offset=Vector2(8,-3)
	b.view_zoom=0.94
	var point=Vector2(276,421)
	suite.check(b.screen_to_world(b.world_to_screen(point)).distance_to(point)<0.01,"Mira mantém coordenadas com zoom e câmera")
	b.fixed_pattern=app.Library.for_phase(0,1)[0].identifier
	b.custom.disabled_attacks=[b.fixed_pattern]
	b.stage="recover"
	b.timer=0
	b.update_director(0.1)
	suite.check(b.current_attack==null,"Ataque fixado também respeita desativação")
	app.state.settings.render_scale=1
	app.state.settings.msaa=2
	app.configure_world_view()
	suite.check(app.world_view.size==Vector2i(1920,1080) and app.world_view.msaa_2d==Viewport.MSAA_DISABLED,"SSAA funciona em Compatibility sem MSAA 2D incompatível")
	suite.check(app.hud.get_parent()==app.layer and app.world_container.scale.is_equal_approx(Vector2.ONE/1.5),"Suavização preserva tamanho do mundo e HUD independente")
	app.state.settings.msaa=0
	app.configure_world_view()
	var clean=preload("res://scripts/challenge.gd").clean({"no_parry":"false","damage":"bad","density":99,"disabled_attacks":[12,"one","one"]})
	suite.check(not clean.no_parry and clean.damage==1 and clean.density==2 and clean.disabled_attacks==["one"],"Preset rejeita tipos inválidos e limita valores")
	app.clear_battle()
	app.show_main()

	var manager=preload("res://scripts/settings_manager.gd")
	var settings=manager.clean({"msaa":999,"text_scale":-5,"master":"bad","fps":999,"contrast":"false","language":42,"bindings":[]},app.State.defaults())
	suite.check(settings.msaa==3 and settings.text_scale==0.85 and settings.master==0.8 and settings.fps==60 and not settings.contrast and settings.language==0 and settings.bindings is Dictionary,"Configurações tipadas rejeitam valores inválidos")
	suite.check(manager.schema(app.State.defaults()).size()==app.State.defaults().size(),"Todas as configurações possuem definição central")
	settings.music=0
	settings.shake=0.9
	settings=manager.restore(settings,app.State.defaults(),"AudioSettings")
	suite.check(settings.music==0.55 and settings.shake==0.9,"Restauração de categoria preserva demais valores")
	var arrangements=[]
	for stage in range(1,6): arrangements.append(app.Audio.arrangement_for(11,stage))
	suite.check(arrangements[0]!=arrangements[1] and arrangements[1]!=arrangements[2] and arrangements[2]!=arrangements[3] and arrangements[3]!=arrangements[4],"CHAOS possui cinco arranjos musicais distintos")
	for tab in app.settings_menu.NAMES.size():
		app.settings_menu.tab=tab
		app.show_settings(app.show_main)
	suite.check(app.settings_menu.NAMES.size()==7,"Sete categorias de configurações abrem")
	app.state.settings=app.State.defaults()
	app.show_main()

	app.mode="training"
	app.state.settings=app.State.defaults()
	app.state.difficulty=1
	app.begin(4,{"training":true})
	b=app.battle
	b.set_physics_process(false)
	b.slow_time=3
	b.slow_center=Vector2(600,350)
	b.slow_radius=230
	b.add_bullet(Vector2(600,350),Vector2.RIGHT*100)
	b.add_bullet(Vector2(1000,350),Vector2.RIGHT*100)
	b.update_projectiles(0.1)
	suite.check(is_equal_approx(b.bullets[0].p.x,603) and is_equal_approx(b.bullets[1].p.x,1010),"Pulso Temporal afeta somente tiros dentro do campo")
	app.state.profile().fragments=10000
	app.state.profile().cores=[]
	app.show_collection()
	suite.check(app.Data.WEAPON_CORE[3]==3 and app.Data.SPECIAL_REQUIREMENTS[1]==5 and app.Data.SPECIAL_REQUIREMENTS[3]==10,"Recompensas respeitam PRISM, TEMPO e ECLIPSE")
	app.state.settings.bindings={}
	app.input.setup()
	suite.check(app.input.bindings.fire.any(func(binding): return binding.type=="pad_axis" and binding.code==JOY_AXIS_TRIGGER_RIGHT),"Disparo padrão do controle usa gatilho direito")
	suite.check(app.input.bindings.has("info") and app.input.bindings.has("interact"),"Informação e interação são remapeáveis")
	app.mode="single"
	app.begin(0,{"training":true})
	b=app.battle
	b.set_physics_process(false)
	b.intro=0
	b.boss_hp=0
	b.ended=true
	b.stage="victory"
	b.elapsed=80
	app.on_complete(true)
	suite.check(app.result_details.new_record and app.result_details.fragments>0,"Resultado informa recorde e recompensa")
	app.show_results()
	suite.check(app.screen=="results","Tela completa de resultados abre")
	app.clear_battle()
	app.show_main()
