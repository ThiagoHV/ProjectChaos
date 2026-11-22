extends RefCounted

func run(app,suite,b) -> void:
	print("TEST: boss identities")
	app.state.settings=app.State.defaults()
	app.state.slots=[app.State.fresh(),{},{}]
	app.state.active_slot=0
	app.state.difficulty=1
	b.start(0,{"training":true,"phase":2})
	b.intro=0
	suite.check(b.mechanics.forms.size()==3,"AXIOM divide em três formas atingíveis")
	var hp=b.boss_hp
	var second=b.mechanics.forms[1].hp
	b.damage_boss(30,0)
	suite.check(b.mechanics.forms[1].hp==second and b.mechanics.forms[0].hp==second-30,"Dano de AXIOM pertence à forma atingida")
	suite.check(is_equal_approx(b.boss_hp,hp-30),"Dano de uma forma desconta uma vez da vida total")
	for i in 3: b.damage_boss(9999,i)
	suite.check(b.phase==3 and is_equal_approx(b.boss_hp,b.boss_max*0.35),"Reconstrução preserva os 35% finais de AXIOM")
	b.start(1,{"training":true,"phase":3})
	b.intro=0
	suite.check(b.mechanics.forms.size()==2,"ORBIT possui dois núcleos reais na última fase")
	var p=b.mechanics.forms[1].p
	suite.check(b.hit_core(p-Vector2(100,0),p+Vector2(100,0),3)==1,"Feixe pode atingir segundo núcleo")
	b.damage_boss(9999,0)
	suite.check(not b.ended and b.mechanics.forms[1].hp>0,"Destruir um núcleo de ORBIT mantém o outro")
	b.damage_boss(9999,1)
	suite.check(b.ended,"ORBIT termina após os dois núcleos")
	var choreography=preload("res://scripts/signature_patterns.gd").new()
	b.start(3,{"training":true})
	b.intro=0
	choreography.mirror_layout(b)
	var segments=b.mechanics.trace(Vector2(250,260),Vector2.RIGHT,b.mechanics.mirrors)
	suite.check(segments.size()==4,"PRISM possui três reflexões geométricas consecutivas")
	var shot=b.add_bullet(Vector2(820,260),Vector2.RIGHT*230,"circle",true)
	shot["mirror"]=true
	for i in 12: b.update_projectiles(1.0/60)
	suite.check(shot.bounces==1 and absf(shot.v.y)>200,"Projétil reflete no espelho, não na borda da arena")
	b.start(4,{"training":true,"phase":3})
	b.intro=0
	b.patterns.prepare(b,app.Library.find_attack(4,"b04_a11"))
	b.patterns.update(0.1,b)
	suite.check(b.mechanics.countdown==3 and b.bullets.is_empty(),"Contagem final precede a tempestade de TEMPO")
	b.patterns.update(3.1,b)
	suite.check(not b.bullets.is_empty(),"Tempestade começa depois da contagem")
	b.start(5,{"training":true,"phase":2})
	b.intro=0
	b.patterns.prepare(b,app.Library.find_attack(5,"b05_a04"))
	b.patterns.update(0.1,b)
	suite.check(b.mechanics.invert_warning>1 and b.mechanics.invert_time==3,"VECTOR anuncia inversão antes de aplicá-la")
	Input.action_press("chaos_right")
	b.player.v=Vector2.ZERO
	b.player.update(0.1,b)
	suite.check(b.player.v.x>0,"Controle mantém direção durante aviso")
	b.mechanics.update(1.3,b)
	b.player.v=Vector2.ZERO
	b.player.update(0.1,b)
	suite.check(b.player.v.x<0,"Inversão horizontal modifica movimento após aviso")
	b.mechanics.update(3.1,b)
	b.player.v=Vector2.ZERO
	b.player.update(0.1,b)
	Input.action_release("chaos_right")
	suite.check(b.player.v.x>0,"Controle volta ao normal ao acabar inversão")
	b.start(8,{"training":false,"phase":3})
	b.intro=0
	b.player.invulnerable=0
	b.patterns.prepare(b,app.Library.find_attack(8,"b08_a08"))
	b.patterns.update(0.1,b)
	var zone=b.hazards[0]
	zone.warn=0
	b.player.p=zone.p
	b.update_hazards(0.01)
	suite.check(b.player.hp==b.player.max_hp,"NULL preserva jogador dentro da região segura")
	b.player.p=Vector2(1150,570)
	b.update_hazards(0.01)
	suite.check(b.player.hp<b.player.max_hp,"Campo de NULL causa dano fora da região segura")
	b.start(8,{"training":true,"phase":2})
	suite.check(b.mode==0 and not b.platforms.is_empty(),"NULL mantém plataformas na fase de remoção")
	b.start(9,{"training":true,"phase":2})
	b.intro=0
	b.patterns.prepare(b,app.Library.find_attack(9,"b09_a04"))
	b.patterns.update(0.1,b)
	suite.check(b.bullets[0].origin.distance_to(b.core_position(1))<1,"Ataques da fase Sombra saem de UMBRA")
	var total=b.boss_hp
	b.damage_boss(100,1)
	suite.check(is_equal_approx(b.boss_hp,total-100),"ECLIPSE preserva soma das vidas ao receber dano")
	b.start(13,{"training":true,"phase":2})
	b.intro=0
	b.patterns.prepare(b,app.Library.find_attack(13,"b13_a02"))
	b.patterns.update(0.1,b)
	suite.check(b.mechanics.parry_window==0,"NEX PRIME não apara durante aviso inicial")
	b.patterns.update(0.8,b)
	b.add_shot(b.boss_pos-Vector2(70,0),Vector2.RIGHT*600,10,0)
	b.update_projectiles(0.02)
	suite.check(b.shots.is_empty() and not b.bullets.is_empty() and b.boss_hp==b.boss_max*app.Library.starting_fraction(13,2),"Parry de NEX PRIME rebate um tiro real sem perder vida")
	suite.check(b.mechanics.parry_window==0,"Parry de NEX PRIME consome a janela e não devolve infinitos tiros")
	b.start(13,{"training":true,"phase":3})
	b.intro=0
	b.patterns.prepare(b,app.Library.find_attack(13,"b13_a05"))
	b.patterns.update(0.1,b)
	b.add_shot(Vector2(150,200),Vector2.RIGHT*100,10,0)
	b.patterns.update(1.8,b)
	suite.check(b.shots.is_empty() and not b.bullets.is_empty(),"Ruptura anunciada de NEX PRIME limpa tiros e emite padrão")
	b.start(11,{"training":true,"phase":5})
	b.intro=0
	b.patterns.prepare(b,app.Library.find_attack(11,"b11_a29"))
	b.patterns.update(0.1,b)
	suite.check(b.mechanics.countdown>0,"THE IMPOSSIBLE começa com preparação")
	b.update_world(1.6)
	suite.check(b.mode==0,"Sequência final começa em plataforma")
	b.patterns.update(2,b)
	suite.check(b.hazards.any(func(h): return h.kind=="wave"),"Sequência final emite ondas de plataforma")
	b.patterns.update(4,b)
	b.update_world(1.4)
	suite.check(b.mode==1,"Sequência final transforma para arena livre")
	b.patterns.update(6.1,b)
	suite.check(b.bullets.is_empty() and b.hazards.is_empty() and b.message.begins_with("ÚLTIMA"),"Final abre janela explícita de contra-ataque")

	# Independently depleted forms must cross the boundary despite floating-point roundoff.
	for difficulty in 6:
		app.state.difficulty=difficulty
		b.start(0,{"training":true,"phase":2})
		b.intro=0
		for core in 3: b.damage_boss(100000,core)
		suite.check(b.phase==3 and b.mechanics.forms.is_empty(),"AXIOM reconstrói após zerar três formas: dificuldade "+str(difficulty))
		b.start(1,{"training":true,"phase":3})
		b.intro=0
		for core in 2: b.damage_boss(100000,core)
		suite.check(b.ended and b.boss_hp==0,"ORBIT termina após zerar os dois núcleos: dificuldade "+str(difficulty))
	app.state.difficulty=1
