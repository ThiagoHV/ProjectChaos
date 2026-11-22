extends RefCounted
func run(app,suite,b) -> void:
	print("TEST: survival 0.6 · damage enabled")
	app.state.settings=app.State.defaults()
	app.state.difficulty=1
	app.state.profile().passives=[]
	app.state.profile().upgrades=[]
	app.input.setup()
	for scenario in ["arena","jump","inverted"]:
		await app.get_tree().physics_frame
		await app.get_tree().physics_frame
		b.start(1 if scenario=="arena" else 0,{"training":false})
		b.intro=0
		b.timer=100
		b.player.invulnerable=0
		b.player.p=Vector2(300,380 if scenario=="arena" else 153 if scenario=="inverted" else 607)
		b.player.grounded=scenario!="arena"
		b.gravity=-1 if scenario=="inverted" else 1
		var target=b.player.p+Vector2(300,0) if scenario=="arena" else b.player.p+Vector2(0,-b.gravity*80)
		if scenario=="arena": b.rect_zone(Rect2(240,300,120,160),0.65,0.15)
		else: b.rect_zone(Rect2(60,140 if scenario=="inverted" else 580,1160,40),0.35,0.18)
		b.director.forecast_projectiles(b,1.2)
		suite.check(b.director.route_clear(b,target,0.6),"Planejamento encontra saída para "+scenario)
		for frame in 55:
			if frame==8:
				if scenario=="arena": Input.action_press("chaos_right")
				else: b.player.jump_buffer=0.12; Input.action_press("chaos_jump")
			b.step(1.0/60)
		Input.action_release("chaos_right")
		Input.action_release("chaos_jump")
		suite.check(b.player.hp==b.player.max_hp and not b.ended,"Entradas reais evitam dano sem proteção: "+scenario)
	b.start(1,{"training":false})
	b.intro=0
	b.player.invulnerable=0
	b.zone(b.player.p,100,0,1)
	b.update_hazards(0.01)
	suite.check(b.player.hp<b.player.max_hp,"Controle positivo confirma colisão com dano ativo")
