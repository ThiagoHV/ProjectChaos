extends RefCounted

func run(app,suite,b) -> void:
	print("TEST: expanded catalog")
	var identifiers={}
	var used_patterns={}
	var total=0
	app.state.settings.assist=false
	for idx in 15:
		for attack in app.Library.ATTACKS[idx]:
			total+=1
			suite.check(not identifiers.has(attack.identifier),"Identificador único: "+attack.identifier)
			identifiers[attack.identifier]=true
			suite.check(attack.warning>=0.55 and attack.recovery>=0.5,"Aviso e recuperação: "+attack.identifier)
			for id in attack.patterns: used_patterns[id]=true
			b.start(idx,{"training":true,"phase":attack.phase,"lock_phase":true})
			b.intro=0
			b.patterns.prepare(b,attack)
			b.patterns.start(b)
			var visible=false
			var valid=true
			for frame in int((attack.duration+2)*60):
				if frame<attack.duration*60: b.patterns.update(1.0/60,b)
				visible=visible or not b.bullets.is_empty() or not b.hazards.is_empty() or not b.world_events.is_empty() or b.field_time>0 or b.shrink_time>0 or b.enemy_time_left>0
				b.update_world(1.0/60)
				b.update_projectiles(1.0/60)
				b.update_hazards(1.0/60)
				valid=valid and b.bullets.size()<=1400 and b.hazards.size()<200 and b.player.p.is_finite()
				for bullet in b.bullets:
					if not bullet.p.is_finite() or not bullet.v.is_finite(): valid=false
			suite.check(visible,"Ataque produz efeito: "+attack.identifier)
			suite.check(valid,"Ataque mantém limites e posições válidas: "+attack.identifier)
	suite.check(total==180,"180 recursos de ataques")
	suite.check(used_patterns.size()==80,"Todos os 80 comportamentos usados no catálogo")
	# Reutilização precisa limpar também campos específicos da trajetória anterior.
	b.clear_bullets()
	var created=b.pool.created
	var reused=b.pool.reused
	b.add_bullet(Vector2(200,200),Vector2.RIGHT,"recursive")["custom_marker"]=123
	b.clear_bullets()
	var clean=b.add_bullet(Vector2(200,200),Vector2.RIGHT)
	suite.check(not clean.has("custom_marker") and clean.depth==0,"Pool limpa estado de trajetórias anteriores")
	suite.check(b.pool.created==created and b.pool.reused>reused,"Pool reutiliza projéteis")
	# ECLIPSE: tiros em um núcleo não alteram a vida do outro.
	b.start(9,{"training":true,"lock_phase":true})
	b.intro=0
	var before=b.eclipse_hp.duplicate()
	b.damage_boss(100,1)
	suite.check(b.eclipse_hp[0]==before[0] and b.eclipse_hp[1]==before[1]-100,"Núcleos de ECLIPSE recebem dano independente")
	b.start(2,{"training":true,"phase":3})
	b.intro=0
	b.player.p=Vector2(300,540)
	b.player.v=Vector2.ZERO
	for frame in 35: b.player.update(1.0/60,b)
	suite.check(b.player.grounded and is_equal_approx(b.player.p.y,514),"Plataforma sustenta NEX com gravidade invertida")
	# Cada especial precisa consumir energia e produzir seu efeito, sem depender do menu.
	for special in 8:
		app.state.profile().special=special
		b.start(0,{"training":true,"lock_phase":true})
		b.intro=0
		b.player.p=b.boss_pos-Vector2(170,0)
		b.player.aim=Vector2.RIGHT
		b.player.invulnerable=0
		b.player.special(b)
		var effect=not b.shots.is_empty() or b.slow_time>0 or b.player.invulnerable>0 or b.player.beam_time>0 or b.magnet_time>0
		suite.check(b.player.energy<100 and effect,"Especial integrado: "+str(special))
	app.state.profile().special=0
	app.state.profile().passives=[5]
	b.start(0)
	b.intro=0
	b.player.invulnerable=0
	b.player.hit(20,b)
	suite.check(b.player.hp==100 and not b.player.shield_ready,"Escudo passivo absorve primeiro golpe")
	b.player.invulnerable=0
	b.player.hit(20,b)
	suite.check(b.player.hp==80,"Escudo passivo não absorve infinitamente")
	app.state.profile().passives=[8]
	b.start(0,{"training":true})
	b.player.hp=50
	for frame in 4201: b.player.update(1.0/60,b)
	suite.check(b.player.hp==62,"Regeneração limitada a 12 HP por combate")
	app.state.profile().passives=[6,11]
	b.start(0,{"training":true})
	b.player.energy=50
	b.player.update(1.0,b)
	suite.check(b.player.energy==55,"Passiva aumenta regeneração de energia")
	b.player.special(b)
	suite.check(b.player.energy==23,"Passiva reduz custo especial em 20%")
	app.state.profile().passives=[9,12]
	b.start(0)
	b.intro=0
	b.player.invulnerable=0
	b.player.hit(10,b)
	suite.check(b.shots.size()==2 and b.slow_time==1,"Dano ativa retaliação e proteção temporal")
	app.state.profile().passives=[10]
	app.state.profile().weapon=4
	b.start(0,{"training":true})
	b.player.fire(b)
	suite.check(b.shots.size()==7,"Fragmentador recebe dois projéteis extras")
	app.state.profile().weapon=0
	app.state.profile().passives=[]
	app.state.profile().upgrades=["emergency"]
	b.start(0)
	b.intro=0
	b.player.invulnerable=0
	b.player.hit(200,b)
	suite.check(b.player.hp==1 and not b.ended,"Defesa de emergência impede uma derrota")
	b.player.invulnerable=0
	b.player.hit(200,b)
	suite.check(b.ended,"Defesa de emergência só funciona uma vez")
	app.state.profile().upgrades=[]
	var profile=app.State.fresh()
	suite.check(not app.Progression.unlocked(profile,12),"TRUE CHAOS inicialmente bloqueado")
	profile.cores=range(12)
	profile.stats.parries=20
	profile.stats.dodges=30
	suite.check(app.Progression.unlocked(profile,13) and app.Progression.unlocked(profile,14),"Requisitos dos guardiões")
	suite.check(not app.Progression.unlocked(profile,12),"Só núcleos não liberam TRUE CHAOS")
	profile.secret_wins=[13,14]
	profile.master_bosses=[11]
	suite.check(app.Progression.unlocked(profile,12),"TRUE CHAOS após CHAOS Mestre e guardiões")
	app.Progression.refresh(profile)
	suite.check(59 not in profile.achievement_ids,"Domínio Absoluto exige todas as outras conquistas")
	for i in 59: app.Progression.award(profile,i)
	app.Progression.refresh(profile)
	suite.check(profile.achievement_ids.size()==60,"Coleção fecha exatamente 60 conquistas")
	# Arquivo no formato 0.1, sem novos campos, em pasta exclusiva.
	var old=app.State.fresh()
	for key in ["achievement_ids","secret_wins","endings","perfect_bosses","hard_bosses","master_bosses","history","best_ranks","chapter_failures"]: old.erase(key)
	old.stats.erase("distance")
	old.stats.erase("dealt")
	old.fragments=789
	old.cores=[0,1]
	old.records={"0_1_0":{"time":45.0,"rank":"A","damage":10}}
	var migration=app.State.new()
	migration.root_path=app.state.root_path+"migration/"
	DirAccess.make_dir_recursive_absolute(migration.root_path)
	migration.write_json("campaigns",{"version":1,"active":0,"slots":[old,{},{}]})
	migration.load_all()
	suite.check(migration.profile().fragments==789 and migration.profile().cores==[0,1],"Migração preserva economia e núcleos 0.1")
	suite.check(migration.profile().history.is_empty() and migration.profile().stats.distance==0,"Migração inicializa campos novos")
	suite.check(migration.profile().best_ranks["0_1_0"]==3,"Migração preserva nota do recorde anterior")
	migration.save_campaign()
	suite.check(migration.read_json("campaigns").version==3,"Save migrado gravado em versão 3")
	for method in ["show_secrets","show_history","show_rush"]:
		app.call(method)
		suite.check(app.ui.first!=null,"Foco da tela nova: "+method)
