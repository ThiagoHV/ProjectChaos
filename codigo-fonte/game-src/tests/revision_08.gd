extends RefCounted
const Renderer=preload("res://scripts/projectile_renderer.gd")
const Variants=preload("res://scripts/difficulty_variants.gd")

func run(app,suite,b) -> void:
	print("TEST: revision 0.8")
	app.state.settings=app.State.defaults()
	app.state.slots=[app.State.fresh(),{},{}]
	app.state.active_slot=0
	app.state.difficulty=1
	b.start(1,{"training":true})
	var renderer=Renderer.new()
	var kinds=["circle","triangle","square","split","zigzag","lattice","seek","bounce","recursive"]
	for i in 36:
		var shot=b.add_bullet(Vector2(100+i*25,200+i*7),Vector2.from_angle(i*0.37)*100,kinds[i%kinds.size()],i%5==0,3+i%8)
		shot.age=i*0.13
		shot.color=Color(0.3,0.7,0.8,0.9)
	var original=b.bullets.duplicate(true)
	for profile in 3:
		app.state.settings.color_profile=profile
		for contrast in [false,true]:
			app.state.settings.contrast=contrast
			var counts=renderer.prepare(b)
			var seen=[0,0,0,0]
			for shot in b.bullets:
				var group=3 if shot.parry else 1 if shot.kind in ["triangle","split"] else 2 if shot.kind in ["square","zigzag","lattice"] else 0
				var radius: float=shot.r+(3 if group==3 else 2 if group>0 else 0)
				var angle: float=shot.v.angle() if group==1 else shot.age if group==2 else 0.0
				var expected=Transform2D(angle,shot.p).scaled_local(Vector2.ONE*radius)
				var data=renderer.buffers[group]
				var at=seen[group]*12
				var actual=Transform2D(Vector2(data[at],data[at+4]),Vector2(data[at+1],data[at+5]),Vector2(data[at+3],data[at+7]))
				suite.check(actual.is_equal_approx(expected),"Buffer preserva posição, rotação e raio visual")
				suite.check(Color(data[at+8],data[at+9],data[at+10],data[at+11]).is_equal_approx(Renderer.color_for(shot,b)),"Buffer preserva cor, contraste e símbolo de parry")
				seen[group]+=1
			suite.check(counts==seen,"Todas as ameaças presentes nos quatro lotes")
	suite.check(original==b.bullets,"Preparar desenho não altera simulação")
	b.clear_bullets()
	suite.check(renderer.prepare(b)==[0,0,0,0],"Limpar tiros não deixa instâncias visíveis")
	app.state.settings=app.State.defaults()
	# Far broadphase must retain expiration, children, temporal history and dodge awards.
	b.start(4,{"training":true})
	b.player.p=Vector2(100,600)
	var far=b.add_bullet(Vector2(1000,200),Vector2.RIGHT*30)
	for i in 20: b.update_projectiles(1.0/60)
	suite.check(far.p.distance_to(Vector2(1010,200))<0.02 and far.path.size()==20,"Otimização distante preserva movimento e memória temporal")
	far.near=true
	far.prev_dist=30
	b.update_projectiles(1.0/60)
	suite.check(b.stats.dodges==1,"Perfect Dodge pendente é creditado mesmo após afastar")
	far.life=0.001
	b.update_projectiles(1.0/60)
	suite.check(b.bullets.is_empty(),"Projétil distante expira e retorna ao pool")
	b.start(1,{"training":true})
	b.player.p=Vector2(100,500)
	var parent=b.add_bullet(Vector2(1000,200),Vector2.DOWN*20,"recursive")
	parent.age=0.99
	parent.depth=1
	b.update_projectiles(1.0/60)
	suite.check(b.bullets.size()==3,"Projétil distante ainda produz todos os filhos")
	b.start(1,{"training":false})
	b.player.p=Vector2(640,380)
	b.player.invulnerable=0
	var large=b.add_bullet(Vector2(850,380),Vector2.ZERO,"circle",false,220)
	large.age=1.0 # The spawn warning has already elapsed.
	b.update_projectiles(1.0/60)
	suite.check(b.stats.hits_taken==1,"Raio grande não usa descarte de proximidade inadequado")
	var distinct=0
	for boss in 15:
		for phase in range(1,app.Library.phases(boss)+1):
			var signatures=[]
			for difficulty in [4,5]:
				app.state.difficulty=difficulty
				b.start(boss,{"training":true,"phase":phase,"lock_phase":true})
				b.patterns.prepare(b,app.Library.for_phase(boss,phase)[0])
				Variants.apply(b.patterns,b,difficulty==5)
				var signature=[]
				for shot in b.bullets: signature.append([shot.kind,shot.p,shot.v,shot.get("replay",[]).size(),shot.get("rewind",[]).size(),shot.depth,shot.delay])
				for hazard in b.hazards: signature.append([hazard.kind,hazard.p,hazard.warn])
				signatures.append(signature)
				suite.check(not signature.is_empty(),"Variação emite ameaça funcional: %d/%d/%d" % [boss,phase,difficulty])
				suite.check(b.bullets.all(func(s): return s.delay>=0.85) and b.hazards.all(func(h): return h.warn>=0.85),"Variação mantém aviso: %d/%d/%d" % [boss,phase,difficulty])
			if signatures[0]!=signatures[1]: distinct+=1
			suite.check(signatures[0]!=signatures[1],"??? tem composição diferente de Mestre: %d/%d" % [boss,phase])
	suite.check(distinct==50,"Cinquenta fases têm composições próprias em ???")
	app.state.difficulty=1
	app.input.setup()
	app.input.bind("pause",{"type":"key","code":KEY_P},false)
	suite.check("P" in app.input.label("pause","desktop"),"Rótulo de pausa acompanha remapeamento")
	app.input.setup()
