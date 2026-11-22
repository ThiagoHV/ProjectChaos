extends RefCounted
func run(app,suite,b) -> void:
	print("TEST: combat director")
	b.start(1,{"training":false})
	b.intro=0
	b.player.p=Vector2(350,380)
	b.player.invulnerable=0
	var shot=b.add_bullet(b.player.p,Vector2.RIGHT*100)
	b.update_projectiles(0.1)
	suite.check(shot.delay>=0.45 and b.player.hp==b.player.max_hp,"Projétil próximo nasce anunciado e não causa dano durante aviso")
	shot.age=0.5
	b.update_projectiles(0.01)
	suite.check(b.player.hp<b.player.max_hp,"Projétil passa a causar dano depois do aviso")
	b.start(1,{"training":true})
	b.intro=0
	b.player.p=Vector2(640,380)
	b.rect_zone(Rect2(60,140,1160,480),0.9,2)
	b.director.review(b,0)
	suite.check(b.hazards.is_empty() and b.director.rejected_groups==1,"Diretor rejeita grupo que cobre toda a arena")
	b.rect_zone(Rect2(100,140,300,480),1,2)
	b.director.review(b,0)
	suite.check(b.hazards.size()==1 and b.director.last_safe!=Vector2.INF,"Diretor mantém perigo com rota segura acessível")
	b.hazards.clear()
	b.player.p=Vector2(350,380)
	b.rect_zone(Rect2(60,140,500,480),0.6,2)
	b.director.review(b,0)
	suite.check(b.hazards.size()==1 and b.hazards[0].warn>0.6 and b.director.deferred_groups==1,"Aviso aumenta quando é necessário tempo para alcançar corredor")
	var choices=app.Library.for_phase(1,1)
	var first=b.director.choose(b,choices)
	var second=b.director.choose(b,choices)
	suite.check(first.identifier!=second.identifier,"Diretor evita repetir ataque quando existem alternativas")
	b.start(0,{"training":true,"disabled_attacks":app.Library.for_phase(0,1).map(func(a): return a.identifier)})
	b.intro=0
	b.stage="recover"
	b.timer=0
	b.update_director(0.1)
	suite.check(b.current_attack==null and b.bullets.is_empty(),"Desabilitar todos os ataques não reativa a lista original")
	b.start(11,{"training":true,"phase":5,"frequency":2.0})
	b.intro=0
	b.stage="attack"
	b.current_attack=app.Library.find_attack(11,"b11_a29")
	b.patterns.prepare(b,b.current_attack)
	b.timer=14
	b.update_director(1)
	suite.check(b.timer==13,"Frequência não corta duração de sequência cinematográfica")
	app.state.difficulty=5
	app.state.profile().passives=[0,5]
	app.state.profile().upgrades=["vital","emergency","armor"]
	b.start(0)
	b.intro=0
	b.player.invulnerable=0
	suite.check(b.player.max_hp==1,"Modo ??? mantém um HP apesar de melhorias")
	b.player.hit(1,b)
	suite.check(b.ended and b.player.hp==0,"Modo ??? encerra ao receber um golpe apesar de escudo e emergência")
	app.state.difficulty=4
	app.state.profile().passives=[]
	app.state.profile().upgrades=[]
	b.start(0,{"training":true})
	b.patterns.prepare(b,app.Library.find_attack(0,"b00_a00"))
	b.patterns.update(1.5,b)
	suite.check(b.patterns.ticks.has("master_echo") and not b.emitters.is_empty(),"Mestre acrescenta emissor exclusivo")
	app.state.difficulty=1

	b.start(1,{"training":true})
	b.player.p=Vector2(640,380)
	b.add_bullet(Vector2(500,380),Vector2.RIGHT*100)
	b.director.forecast_projectiles(b,2)
	suite.check(b.director.blocked(b,Vector2(640,380),1.4),"Rota considera posição futura de projétil existente")
	suite.check(not b.director.blocked(b,Vector2(640,180),1.4),"Previsão preserva corredor distante do projétil")
