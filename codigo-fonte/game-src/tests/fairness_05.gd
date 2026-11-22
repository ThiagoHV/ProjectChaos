extends RefCounted
const Forecast=preload("res://scripts/forecast.gd")
const Routes=preload("res://scripts/route_forecast.gd")

func run(app,suite,b) -> void:
	print("TEST: fairness 0.5")
	app.state.difficulty=1
	app.state.profile().upgrades=[]
	app.state.profile().passives=[]
	for kind in ["circle","curve","sine","tri_wave","accelerated","seek","zigzag","frozen","bounce","orbital","lattice"]:
		b.start(1,{"training":true})
		b.player.p=Vector2(100,600)
		var shot=b.add_bullet(Vector2(1100,300),Vector2(180,15),kind)
		shot.accel=80.0
		shot.merge({"anchor":Vector2(900,300),"offset":Vector2(70,0),"omega":0.7,"orbit_angle":0.0,"orbit_radius":60.0})
		var original=shot.duplicate(true)
		var prediction=Forecast.path(shot,b,1)
		suite.check(shot==original,"Previsão não altera projétil: "+kind)
		for step in 60: b.update_projectiles(1.0/60)
		suite.check(prediction[-1].distance_to(shot.p)<0.02,"Previsão e movimento real coincidem: "+kind)
	for rotation in [0.0,0.6]:
		b.start(3,{"training":true})
		b.player.p=Vector2(100,600)
		b.mechanics.mirrors=[{"center":Vector2(700,300),"angle":PI/2,"length":220.0,"life":3.0,"omega":rotation}]
		var shot=b.add_bullet(Vector2(600,300),Vector2.RIGHT*200)
		shot["mirror"]=true
		var prediction=Forecast.path(shot,b,1)
		for step in 60:
			b.mechanics.update(1.0/60,b)
			b.update_projectiles(1.0/60)
		suite.check(shot.bounces==1 and prediction[-1].distance_to(shot.p)<0.02,"Previsão respeita reflexão e rotação do espelho: "+str(rotation))
	for kind in ["split","explosive","recursive","trail"]:
		b.start(1,{"training":true})
		b.player.p=Vector2(100,600)
		var shot=b.add_bullet(Vector2(600,300),Vector2.RIGHT*60,kind)
		shot.depth=2 if kind=="recursive" else 0
		var result=Forecast.trace(shot,b,2.2)
		var expected=13 if kind=="recursive" else 9 if kind=="explosive" else 4 if kind=="split" else 11
		suite.check(result.complete and result.tracks.size()==expected,"Previsão inclui descendentes: "+kind)
		for step in 132: b.update_projectiles(1.0/60)
		for live in b.bullets:
			var matched=result.tracks.any(func(track): return absf(track.times[-1]-2.2)<0.02 and track.points[-1].distance_to(live.p)<0.02)
			suite.check(matched,"Filho previsto coincide com simulação real: "+kind)
	b.start(1,{"training":true})
	b.player.p=Vector2(100,600)
	var delayed=b.add_bullet(Vector2(600,300),Vector2.RIGHT*60,"recursive")
	delayed.delay=2.0
	delayed.depth=2
	suite.check(Forecast.trace(delayed,b,1.5).tracks.size()==1,"Divisão espera terminar aviso de nascimento")
	for step in 90: b.update_projectiles(1.0/60)
	suite.check(b.bullets.size()==1,"Projétil adiado não cria filhos perigosos durante aviso")
	suite.check(not Forecast.trace(delayed,b,2,true,2).complete,"Limite de ramos é informado, não tratado como previsão completa")
	b.start(1,{"training":true})
	b.player.p=Vector2(640,380)
	var split=b.add_bullet(Vector2(500,380),Vector2.RIGHT*80,"split")
	split.age=0.9
	b.director.forecast_projectiles(b,1)
	suite.check(b.director.forecast_tracks==4 and b.director.blocked(b,Vector2(570,380),0.7),"Diretor inclui ameaça produzida após divisão")
	b.clear_bullets()
	b.zone(Vector2(640,380),40,0,0.1)
	b.hazards[0].warn=-0.016
	b.director.forecast_projectiles(b,1)
	suite.check(b.director.blocked(b,Vector2(640,380),0.095),"Perigo ativo mantém tempo restante apesar de aviso negativo")
	b.hazards.clear()
	b.player.v=Vector2.ZERO
	var route=Routes.path(b,Vector2(1000,380),0.17)
	suite.check(route[-1].x-640<5,"Rota respeita reação e aceleração, sem velocidade instantânea")
	b.player.v=Vector2.RIGHT*330
	route=Routes.path(b,Vector2(200,380),0.2)
	suite.check(route[1].x>640,"Rota conserva inércia inicial antes de inverter movimento")
	b.start(0,{"training":true})
	b.player.p=Vector2(640,300)
	b.player.v=Vector2.ZERO
	b.player.grounded=false
	b.player.coyote=0
	b.player.jumps=2
	route=Routes.path(b,Vector2(640,220),0.3)
	suite.check(route[-1].y>300,"Sem salto disponível a rota cai em vez de levitar")
	app.state.profile().upgrades=["jump"]
	route=Routes.path(b,Vector2(640,220),0.3)
	suite.check(route[-1].y>300,"Pulo duplo esgotado não é inventado pela previsão")
	b.player.jumps=1
	route=Routes.path(b,Vector2(640,220),0.3)
	suite.check(route[-1].y<300,"Rota utiliza segundo salto somente quando disponível")
	app.state.profile().upgrades=[]
	b.gravity=-1
	b.player.p=Vector2(640,153)
	b.player.grounded=true
	route=Routes.path(b,Vector2(640,233),0.3)
	suite.check(route[-1].y>153,"Salto previsto respeita gravidade invertida")
	b.start(2,{"training":true})
	suite.check(Routes.platforms_at(b,0)[0].position.x!=Routes.platforms_at(b,1)[0].position.x,"Previsão usa plataforma na posição futura")
	b.queue_world("erase",Vector2(0,2),0.5)
	suite.check(Routes.platforms_at(b,0.4).size()==3 and Routes.platforms_at(b,0.6).size()==2,"Remoção anunciada altera plataformas previstas")
	b.queue_world("gravity",Vector2(0,-1),0.2)
	suite.check(Routes.path(b,Vector2(900,400),1).is_empty(),"Rota não é certificada durante mudança de gravidade pendente")
	b.start(1,{"training":true})
	b.player.p=Vector2(640,380)
	b.rect_zone(Rect2(60,140,1160,480),0,10)
	var old=b.add_bullet(Vector2(1100,200),Vector2.ZERO)
	var serial=b.spawn_serial
	for i in 6: b.add_bullet(Vector2(600+i*20,300),Vector2.DOWN*100)
	b.director.review_salvo(b,serial)
	suite.check(b.bullets.size()==1 and b.bullets[0]==old and b.director.salvos_rejected==1,"Rajada sem saída é rejeitada preservando projéteis anteriores")
	app.state.profile().upgrades=[]

	# Extreme loads must reject certification cheaply instead of silently dropping forecast bullets.
	b.start(1,{"training":true})
	for i in 1000: b.add_bullet(Vector2(120+i%40*26,170+i/40*15),Vector2.RIGHT*80)
	var before=Time.get_ticks_usec()
	b.director.forecast_projectiles(b,2)
	suite.check(not b.director.prediction_complete and b.director.prediction_limited==1,"Densidade extrema não produz certificação com previsão truncada")
	print("SAFETY_EXTREME_MS ",(Time.get_ticks_usec()-before)/1000.0)
	b.start(1,{"training":true})
	for i in 60: b.add_bullet(Vector2(120+i%15*65,190+i/15*90),Vector2.RIGHT*100)
	before=Time.get_ticks_usec()
	b.director.forecast_projectiles(b,1.6)
	suite.check(b.director.prediction_complete and b.director.forecast_tracks==60,"Carga comum mantém previsão de todos os projéteis")
	print("SAFETY_60_PROJECTILES_MS ",(Time.get_ticks_usec()-before)/1000.0)

	# Validate complete movement witnesses against Player, not only geometric bounds.
	for inverted in [false,true]:
		await app.get_tree().physics_frame
		await app.get_tree().physics_frame # Advance beyond the prior input tick before the next case.
		b.start(0,{"training":true})
		b.gravity=-1 if inverted else 1
		b.player.p=Vector2(100,153 if inverted else 607)
		b.player.v=Vector2.ZERO
		b.player.grounded=true
		var predicted=Routes.path(b,b.player.p+Vector2(0,80 if inverted else -80),0.4)
		for frame in 24:
			if frame==8:
				b.player.jump_buffer=0.12 # Buffered input; no frame boundary in this synchronous physics comparison.
				Input.action_press("chaos_jump")
			b.player.update(1.0/60,b)
		Input.action_release("chaos_jump")
		suite.check(b.player.p.distance_to(predicted[-1])<0.02,"Salto previsto coincide com Player: gravidade "+str(b.gravity))
	await app.get_tree().physics_frame
	b.start(1,{"training":true})
	var predicted=Routes.path(b,Vector2(1100,b.player.p.y),0.5)
	for frame in 30:
		if (frame+1)/60.0>=0.15: Input.action_press("chaos_right")
		b.player.update(1.0/60,b)
	Input.action_release("chaos_right")
	suite.check(b.player.p.distance_to(predicted[-1])<0.02,"Aceleração prevista coincide com Player em arena livre")
