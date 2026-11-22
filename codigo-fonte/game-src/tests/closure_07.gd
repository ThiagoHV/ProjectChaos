extends RefCounted
const Definition=preload("res://scripts/attack_definition.gd")
const Plans=preload("res://scripts/combination_plans.gd")
const Forecast=preload("res://scripts/forecast.gd")
const Scoring=preload("res://scripts/scoring.gd")

func run(app,suite,b) -> void:
	print("TEST: closure 0.7")
	app.state.settings=app.State.defaults()
	app.state.difficulty=1
	app.state.slots=[app.State.fresh(),{},{}]
	app.state.active_slot=0
	suite.check(b.Balance.special_costs is PackedFloat32Array and b.Balance.special_costs==PackedFloat32Array([40,45,50,50,35,70,45,60]),"Exportação preserva custos explícitos dos oito especiais")
	app.input.setup()
	app.input.bind("fire",{"type":"key","code":KEY_K},false)
	suite.check("Disparar: K" in app.input.keyboard_hint(),"Dica de dispositivo acompanha remapeamento")
	app.input.setup()
	var attack=Definition.new()
	attack.patterns.assign([48])
	attack.hazard_defaults={"damage":31,"harmful":false,"warning":0.7,"lifetime":1.4,"color":Color.CYAN}
	attack.hazard_overrides={"zone":{"radius":120,"offset":Vector2(30,20)},"laser":{"width":18},"rect":{"size_scale":0.5}}
	b.start(1,{"training":false})
	b.player.invulnerable=0
	b.patterns.prepare(b,attack)
	b.patterns.update(0.01,b)
	var zone=b.hazards[0]
	suite.check(zone.r==120 and zone.damage==31 and zone.p==b.patterns.target+Vector2(30,20),"Zona usa raio, dano e deslocamento configurados")
	suite.check(zone.warn==0.7 and zone.life==1.4 and zone.color==Color.CYAN,"Zona aplica aviso, duração e cor")
	zone.warn=0
	b.update_hazards(0.01)
	suite.check(b.player.hp==b.player.max_hp,"Zona decorativa não causa dano")
	b.hazards.clear()
	b.laser(Vector2(400,300),Vector2(800,300),1,2,10)
	b.rect_zone(Rect2(200,200,200,100),1,2)
	b.patterns.configure_new(b,0,0)
	suite.check(b.hazards[0].r==18 and b.hazards[1].rect.size==Vector2(100,50),"Laser e retângulo aplicam largura e escala")
	var stable=b.hazards.duplicate(true)
	b.patterns.configure_new(b,0,0)
	suite.check(stable==b.hazards,"Configuração geométrica não acumula ao atualizar novamente")
	attack.force_defaults={"strength_scale":-0.5,"warning":0.8,"lifetime":2,"rotation":0.3}
	attack.display_name="MAGNETIC PUSH"
	b.start(5,{"training":true})
	b.patterns.prepare(b,attack)
	b.patterns.update(0.01,b)
	var force=b.mechanics.forces[0]
	suite.check(force.strength==32.5 and force.warn==0.8 and force.life==2 and force.rotation==0.3,"Força do boss aplica direção, intensidade, aviso, duração e rotação")
	var before: Vector2=b.player.p
	b.mechanics.update(0.2,b)
	suite.check(b.player.p==before,"Campo não desloca NEX durante aviso")
	force.warn=0
	b.mechanics.update(0.1,b)
	suite.check(b.player.p!=before,"Campo parametrizado desloca NEX depois do aviso")
	attack.geometry={"reflection_limit":99,"branch_depth":9,"seek_duration":-1,"spacing":NAN,"safe_width":"bad"}
	var config=attack.geometry_values()
	suite.check(config.reflection_limit==6 and config.branch_depth==3 and config.seek_duration==0 and not config.has("spacing") and not config.has("safe_width"),"Configuração rejeita tipos inválidos e limita recursão/reflexão")
	attack.hazard_defaults={"warning":-1,"damage":INF,"radius":999}
	suite.check(attack.hazard("rain").warning==0.35 and attack.hazard("rain").radius==250 and not attack.hazard("rain").has("damage"),"Perigos preservam aviso mínimo e rejeitam valores não finitos")
	# Every migrated resource loads with identical ID, phase and bounded configuration.
	for boss in 15:
		for resource in app.Library.ATTACKS[boss]:
			suite.check(resource.schema_version==2 and resource.phase>=1 and resource.phase<=app.Library.phases(boss),"Migração preserva fase: "+resource.identifier)
			suite.check(app.Library.find_attack(boss,resource.identifier)==resource,"Migração preserva identidade: "+resource.identifier)
	# Homing forecast follows a hypothetical valid path; no future input is read.
	b.start(1,{"training":false})
	b.player.p=Vector2(640,380)
	var shot=b.add_bullet(Vector2(300,250),Vector2.RIGHT*160,"seek")
	var path=preload("res://scripts/route_forecast.gd").path(b,Vector2(640,580),0.8)
	var traced=Forecast.trace(shot,b,0.8,true,64,path)
	var live=shot.duplicate(true)
	for frame in 48:
		b.player.p=path[frame+1]
		preload("res://scripts/projectile_motion.gd").advance(live,1.0/60,b,[])
	suite.check(traced.tracks[0].points[-1].distance_to(live.p)<0.02,"Perseguição prevista coincide com alvo em movimento")
	b.player.p=Vector2(640,380)
	b.director.forecast_projectiles(b,1)
	suite.check(b.director.dependent_shots.size()==1,"Diretor separa perseguição para validar contra cada rota")
	# A single dangerous emission must be reviewed; throttle must retain new births.
	b.start(1,{"training":false})
	b.player.p=Vector2(640,380)
	b.rect_zone(Rect2(60,140,1160,480),0,10)
	var serial=b.spawn_serial
	b.add_bullet(Vector2(640,300),Vector2.DOWN*100)
	b.director.review_salvo(b,serial)
	suite.check(b.director.salvo_checks==1 and b.director.salvos_rejected==1 and b.bullets.is_empty(),"Diretor revisa emissão perigosa de apenas um projétil")
	serial=b.spawn_serial
	b.add_bullet(Vector2(640,300),Vector2.DOWN*100)
	b.director.review_salvo(b,serial)
	suite.check(b.bullets.size()==1,"Emissão é acumulada durante intervalo de revisão")
	b.elapsed=0.26
	b.director.review_salvo(b,b.spawn_serial)
	suite.check(b.bullets.is_empty() and b.director.salvos_rejected==2,"Emissão acumulada não é esquecida sem novos nascimentos")
	suite.check(b.director.incidents.size()==2 and b.director.incidents[0].position==str(b.player.p),"Intervenção registra cenário e configuração")
	# Stress removal must preserve older threats and harmless markers, in their order.
	b.start(1,{"training":true})
	var survivors=[]
	for i in 20:
		var old=b.add_bullet(Vector2(200+i*20,200),Vector2.DOWN*50)
		survivors.append(old.spawn_id)
	serial=b.spawn_serial
	for i in 900:
		var fresh=b.add_bullet(Vector2(200+i%40*20,250),Vector2.DOWN*50)
		if i%17==0:
			fresh.harmful=false
			survivors.append(fresh.spawn_id)
	b.director.discard_salvo(b,serial)
	suite.check(b.bullets.map(func(item): return item.spawn_id)==survivors,"Rejeição em massa preserva ordem, tiros antigos e marcadores inofensivos")
	suite.check(b.bullets.all(func(item): return not item.is_empty()),"Compactação não conserva referências devolvidas ao pool")
	# All authored steps must execute, including final windows, at every difficulty.
	for difficulty in 6:
		app.state.difficulty=difficulty
		for boss in 15:
			for resource in app.Library.ATTACKS[boss]:
				if not Plans.has_plan(resource.display_name): continue
				b.start(boss,{"training":true,"phase":resource.phase,"lock_phase":true})
				b.patterns.prepare(b,resource)
				for frame in ceili(resource.duration*20):
					b.elapsed+=0.05
					b.update_world(0.05)
					b.patterns.update(0.05,b)
					b.update_hazards(0.05)
				var plan=Plans.PLANS[resource.display_name]
				suite.check(b.patterns.ticks.has("plan_"+str(plan.size()-1)),"Sequência completa: "+resource.identifier+" / "+str(difficulty))
				suite.check(not b.patterns.ticks.has("master_echo"),"Sequência preserva seus intervalos: "+resource.identifier+" / "+str(difficulty))
	app.state.difficulty=1
	# High grades are possible with offense, parry or precision; no style is required.
	b.start(0)
	b.elapsed=100
	for style in ["precision","combo","defense"]:
		b.stats.hits=100 if style=="precision" else 0
		b.stats.shots=100
		b.stats.max_combo=180 if style=="combo" else 0
		b.stats.parries=10 if style=="defense" else 0
		suite.check(Scoring.assessment(b,true).rank=="S+","S+ possível por "+style)
	b.stats.damage=b.player.max_hp
	b.elapsed=Scoring.target_time(0,1)*8
	suite.check(Scoring.assessment(b,true).rank=="D","Faixa D disponível também em vitória com desempenho baixo")
	for difficulty in 6:
		suite.check(Scoring.target_time(11,difficulty)>Scoring.target_time(0,difficulty),"Tempo-alvo considera boss e dificuldade "+str(difficulty))
	# Idempotent result notifications must never grant the same victory twice.
	app.mode="single"
	app.begin(0)
	app.battle.set_physics_process(false)
	app.battle.intro=0
	app.battle.damage_boss(999999)
	var profile=app.state.profile().duplicate(true)
	app.on_complete(true)
	suite.check(app.state.profile()==profile,"Notificação repetida não duplica moedas, vitórias, histórico ou conquistas")
	await app.get_tree().process_frame
	app.clear_battle()
	# Nested save corruption is isolated without erasing legitimate progression.
	var malformed=app.State.fresh()
	malformed.cores=[0,1]
	malformed.records={"0_1_0":{"time":123.0,"damage":0,"rank":"A"},"1_1_0":{"time":"oops","damage":3},"invalid":5}
	malformed.best_ranks={"0_1_0":4,"1_1_0":"bad"}
	malformed.history=[{"boss":"bad"},null]
	malformed.best_attempts={"0_1_0":{"hp":-4,"phase":1,"time":4}}
	preload("res://scripts/save_validation.gd").clean(malformed)
	suite.check(malformed.cores==[0,1] and malformed.records.size()==1 and malformed.best_ranks.size()==1 and malformed.history.is_empty() and malformed.best_attempts.is_empty(),"Corrupção aninhada não quebra telas nem apaga núcleos válidos")
	# Pattern 77 must not depend on rendered frames or the audible sequencer.
	var signatures=[]
	for audio_step in [0,9876]:
		b.start(1,{"training":true})
		b.intro=0
		b.stage="attack"
		b.timer=3
		var rhythmic=Definition.new()
		rhythmic.patterns.assign([77])
		b.current_attack=rhythmic
		b.patterns.prepare(b,rhythmic)
		var initial=b.spawn_serial
		for frame in 120:
			b.audio.step=audio_step
			b.step(1.0/60)
		signatures.append([b.spawn_serial-initial,b.music_beat,b.bullets.size()])
	suite.check(signatures[0]==signatures[1],"Ataques rítmicos independem da frequência de áudio/renderização")
	# New special primitives differ functionally, rather than only by their names.
	b.start(1,{"training":true})
	var primitive=Definition.new()
	primitive.patterns.assign([51])
	b.patterns.prepare(b,primitive)
	b.patterns.update(0.01,b)
	suite.check(b.bullets.size()==3 and b.world_events.is_empty() and b.bullets[0].delay>=1,"Portal emite projéteis anunciados sem teleportar o boss")
	b.start(0,{"training":true})
	primitive.patterns.assign([47])
	b.patterns.prepare(b,primitive)
	b.patterns.update(0.01,b)
	suite.check(b.hazards.size()==1 and b.hazards[0].get("moving_platform",false) and b.platform_erase==0,"Plataforma perigosa move-se sem virar remoção de plataforma")
	await preload("res://tests/progression_07.gd").new().run(app,suite,b)
	precision_sources(app,suite,b)
	await phase_variants(app,suite,b)
	await preload("res://tests/survival_07.gd").new().run(app,suite,b)

func precision_sources(app,suite,b) -> void:
	app.state.slots=[app.State.fresh(),{},{}]
	for special in [4,5]:
		for hit in [false,true]:
			app.state.profile().special=special
			b.start(0,{"training":true,"lock_phase":true})
			b.intro=0
			b.player.p=b.boss_pos-Vector2(150,0)
			b.player.aim=Vector2.RIGHT if hit else Vector2.LEFT
			b.player.special(b)
			suite.check(b.stats.special_shots==1 and b.stats.get("special_hits",0)==int(hit) and b.stats.shots==1,"Precisão do especial direto %d / %s" % [special,hit])
	app.state.profile().passives=[9]
	b.start(0)
	b.intro=0
	b.player.invulnerable=0
	b.player.hit(10,b)
	for shot in b.shots: shot.p=b.boss_pos; shot.v=Vector2.ZERO
	b.update_projectiles(0.001)
	suite.check(b.stats.get("passive_hits",0)==2 and b.stats.hits==0 and b.stats.shots==0 and b.stats.get("reflected_hits",0)==0,"Retaliação não infla precisão nem contagem de parry")
	b.start(7,{"training":true})
	var shot=b.add_bullet(Vector2(640,300),Vector2.RIGHT*100,"recursive")
	shot.depth=2
	shot.age=0.99
	shot.branch_turn=0.9
	var children=[]
	preload("res://scripts/projectile_motion.gd").advance(shot,0.05,b,children)
	suite.check(children.size()==3 and children.all(func(child): return child[3]==1 and child[4].branch_turn==0.9),"Espiral recursiva transmite rotação com profundidade decrescente")
	app.state.slots=[app.State.fresh(),{},{}]

func phase_variants(app,suite,b) -> void:
	var variants=preload("res://scripts/difficulty_variants.gd")
	var rows=[]
	for difficulty in [4,5]:
		app.state.difficulty=difficulty
		for boss in 15:
			for phase in range(1,app.Library.phases(boss)+1):
				b.start(boss,{"training":true,"phase":phase,"lock_phase":true})
				b.mechanics.sync_forms(b)
				b.position_history.assign([Vector2(220,380),Vector2(640,380),Vector2(1050,380)])
				b.patterns.prepare(b,app.Library.for_phase(boss,phase)[0])
				variants.apply(b.patterns,b,difficulty==5)
				var label="Variação boss %d / fase %d / dificuldade %d" % [boss,phase,difficulty]
				var count=b.bullets.size()+b.hazards.size()
				suite.check(count>0,label+" tem ameaça funcional")
				suite.check(b.bullets.all(func(s): return s.delay>=0.85) and b.hazards.all(func(h): return h.warn>=0.85),label+" preserva aviso")
				var row={"boss":boss,"phase":phase,"difficulty":difficulty,"shots":b.bullets.size(),"hazards":b.hazards.size(),"forces":b.mechanics.forces.size(),"kinds":[],"label":b.message}
				for shot in b.bullets:
					if shot.kind not in row.kinds: row.kinds.append(shot.kind)
				for frame in 180:
					b.elapsed+=1.0/60
					b.mechanics.update(1.0/60,b)
					b.update_projectiles(1.0/60)
					b.update_hazards(1.0/60)
				suite.check(b.player.p.is_finite() and b.bullets.all(func(s): return s.p.is_finite()),label+" executa três segundos sem posição inválida")
				rows.append(row)
	var f=FileAccess.open(("res://documentation/" if OS.has_feature("editor") else "user://tests/")+"phase-variants-0.8.json",FileAccess.WRITE)
	f.store_string(JSON.stringify({"method":"Isolated phase-specific variations, all bosses, Master and ???, three seconds at 60 Hz, damage disabled. Full compositions separately exercised by catalog-runtime-0.7.json.","rows":rows},"\t"))
	f.close()
	app.state.difficulty=1
